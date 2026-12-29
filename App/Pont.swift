import SwiftUI
import WebKit
import EventKit
import WidgetKit
import CryptoKit
import UniformTypeIdentifiers

/// Le pont entre l'interface web et l'appareil.
/// - schéma prepa-app://app/… : sert les fichiers de Web/ et, sur /doc?u=…, les PDF des sites
///   (téléchargés une fois puis gardés dans Caches/docs, donc lisibles hors ligne) ;
/// - messages « prepa » envoyés par la page (voir NAT dans index.html).
@MainActor
final class Pont: NSObject, ObservableObject {
    static let partage = Pont()
    static var cochesMenu: [String: [String]] = [:]   // choix en cours des menus à coches (Mac)
    let orga = Organisation()
    #if os(iOS) && compiler(>=6.2)
    let barre = EtatBarre()                // barre d'onglets d'Apple (iOS 26), voir BarreApple.swift
    #endif
    private var verres: AnyObject?         // choix à bulle et roue en verre d'Apple (iOS 26, macOS 26), voir Verres.swift
    private(set) weak var web: WKWebView?
    private var pagePrete = false          // la page a envoyé « pret »
    private var lienEnAttente: URL?        // lien d'un widget reçu avant que la page soit prête
    private var taches = Set<ObjectIdentifier>()
    private var prechargement: Task<Void, Never>?
    private var prechargementBM: Task<Void, Never>?

    private let groupe = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: groupeApp)
    private var fichierDonnees: URL? { groupe?.appendingPathComponent("donnees.json") }

    // Documents ajoutés par l'utilisateur : gardés à côté de ses données, d'une version à l'autre.
    private var dossierMesDocs: URL {
        let base = groupe ?? FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        let u = base.appendingPathComponent("MesDocuments", isDirectory: true)
        try? FileManager.default.createDirectory(at: u, withIntermediateDirectories: true)
        return u
    }
    private func fichierMien(_ id: String) -> URL? {
        guard !id.isEmpty, id.allSatisfy({ $0.isLetter || $0.isNumber }) else { return nil }
        return dossierMesDocs.appendingPathComponent(id)
    }

    func creer() -> WKWebView {
        if let w = web { return w }
        pagePrete = false          // fenêtre rouverte : attendre la nouvelle page
        let config = WKWebViewConfiguration()
        config.setURLSchemeHandler(self, forURLScheme: "prepa-app")
        config.websiteDataStore = .default()
        let ucc = config.userContentController
        ucc.add(self, name: "prepa")
        // Appareil : l'interface choisit sa mise en page (barre du bas, barre latérale iPad, fenêtre Mac).
        #if os(macOS)
        let appareil = "mac"
        #else
        let appareil = UIDevice.current.userInterfaceIdiom == .pad ? "ipad" : "iphone"
        #endif
        ucc.addUserScript(WKUserScript(source: "window.PREPA_PLATFORM='\(appareil)';", injectionTime: .atDocumentStart, forMainFrameOnly: true))
        #if os(iOS) && compiler(>=6.2)
        if #available(iOS 26.0, *) {
            ucc.addUserScript(WKUserScript(source: "window.PREPA_BARRE_NATIVE=true;", injectionTime: .atDocumentStart, forMainFrameOnly: true))
            barre.allerA = { [weak self] id in self?.appelerJS("prepaNative.onglet('\(id)')") }
        }
        #endif
        #if compiler(>=6.2)
        if #available(iOS 26.0, macOS 26.0, *) {
            ucc.addUserScript(WKUserScript(source: "window.PREPA_VERRE_NATIF=true;", injectionTime: .atDocumentStart, forMainFrameOnly: true))
        }
        #endif
        // Données gardées par Swift (en plus du stockage de la page) : rendues à la page avant tout.
        if let u = fichierDonnees, let d = try? Data(contentsOf: u), let json = String(data: d, encoding: .utf8) {
            ucc.addUserScript(WKUserScript(source: "window.PREPA_RESTORE=\(json);", injectionTime: .atDocumentStart, forMainFrameOnly: true))
        }
        #if os(iOS)
        config.allowsInlineMediaPlayback = true
        #endif
        let w = WKWebView(frame: .zero, configuration: config)
        #if compiler(>=6.2)
        let agir: (String, String) -> Void = { [weak self] id, v in guard let self else { return }; self.appelerJS("prepaNative.verre(\(self.texteJS(id)),\(self.texteJS(v)))") }
        let prets: (Bool) -> Void = { [weak self] oui in self?.appelerJS("prepaNative.verresPrets(\(oui))") }
        #if os(iOS)
        if #available(iOS 26.0, *) { verres = Verres(web: w, agir: agir, prets: prets) }
        #else
        if #available(macOS 26.0, *) { verres = VerresMac(web: w, agir: agir, prets: prets) }
        #endif
        #endif
        w.navigationDelegate = self
        w.uiDelegate = self
        #if os(iOS)
        w.isOpaque = false
        w.backgroundColor = UIColor(red: 0.039, green: 0.086, blue: 0.157, alpha: 1)
        w.scrollView.backgroundColor = w.backgroundColor
        w.scrollView.contentInsetAdjustmentBehavior = .never
        #else
        w.setValue(false, forKey: "drawsBackground")
        #endif
        if #available(iOS 16.4, macOS 13.3, *) { w.isInspectable = true }
        // Lancée par un widget : la page s'ouvre directement sur la matière.
        let depart = lienEnAttente.map { "#" + route($0) } ?? ""
        lienEnAttente = nil
        w.load(URLRequest(url: URL(string: "prepa-app://app/index.html" + depart) ?? URL(string: "prepa-app://app/index.html")!))
        web = w
        return w
    }

    // Liens prepa://c-p-C3, prepa://s-maths… venus des widgets.
    func ouvrir(_ url: URL) {
        guard url.scheme == "prepa" else { return }
        guard pagePrete, let web else { lienEnAttente = url; return }
        web.evaluateJavaScript("prepaNative.go(\(texteJS("#" + route(url))))") { [weak self] _, erreur in
            // Page déchargée par le système pendant que l'appli dormait : le lien repart dès son retour.
            if erreur != nil { self?.pagePrete = false; self?.lienEnAttente = url }
        }
    }
    // Tel quel après « prepa:// » : url.host décoderait les adresses de notebooks.
    private func route(_ url: URL) -> String { String(url.absoluteString.dropFirst("prepa://".count)) }

    // MARK: Vers la page
    private func appelerJS(_ code: String) { web?.evaluateJavaScript(code, completionHandler: nil) }
    private func texteJS(_ s: String) -> String {
        let d = try? JSONSerialization.data(withJSONObject: [s])
        let t = d.flatMap { String(data: $0, encoding: .utf8) } ?? "[\"\"]"
        return String(t.dropFirst().dropLast())
    }
    private func envoyerAgenda() async {
        guard orga.acces || orga.accesRappels else { return }
        await orga.rafraichir()
        guard let d = try? JSONSerialization.data(withJSONObject: orga.pourInterface()),
              let json = String(data: d, encoding: .utf8) else { return }
        appelerJS("prepaNative.agenda(\(json))")
    }
    // Réponses données depuis le widget Vocabulaire (« Je savais » / « À revoir »).
    private func envoyerReponsesWidget() {
        guard let u = groupe?.appendingPathComponent("reponses.json"), let d = try? Data(contentsOf: u),
              let json = String(data: d, encoding: .utf8) else { return }
        // Effacées seulement une fois reçues par la page, et si le widget n'en a pas ajouté entre-temps.
        web?.evaluateJavaScript("prepaNative.reponses(\(json));true") { _, erreur in
            if erreur == nil, (try? Data(contentsOf: u)) == d { try? FileManager.default.removeItem(at: u) }
        }
    }
}

// MARK: - Messages de la page
extension Pont: WKScriptMessageHandler {
    func userContentController(_ ucc: WKUserContentController, didReceive message: WKScriptMessage) {
        guard let m = message.body as? [String: Any], let type = m["type"] as? String else { return }
        Task { await self.traiter(type, m) }
    }

    private func traiter(_ type: String, _ m: [String: Any]) async {
        switch type {
        case "pret":
            #if os(iOS) && compiler(>=6.2)
            if #available(iOS 26.0, *) { (verres as? Verres)?.recommencer() }
            #elseif compiler(>=6.2)
            if #available(macOS 26.0, *) { (verres as? VerresMac)?.recommencer() }
            #endif
            if EKEventStore.authorizationStatus(for: .event) == .fullAccess { orga.acces = true }
            // Le lien d'abord : l'agenda peut être long à lire.
            pagePrete = true
            if let u = lienEnAttente { lienEnAttente = nil; ouvrir(u) }
            await envoyerAgenda()
            envoyerReponsesWidget()
        case "verres", "verresHaut":
            #if os(iOS) && compiler(>=6.2)
            if #available(iOS 26.0, *), let v = verres as? Verres {
                if type == "verres" { v.recevoir(m) } else { v.defiler(CGFloat((m["haut"] as? NSNumber)?.doubleValue ?? 0)) }
            }
            #elseif compiler(>=6.2)
            if #available(macOS 26.0, *), let v = verres as? VerresMac {
                if type == "verres" { v.recevoir(m) } else { v.defiler(CGFloat((m["haut"] as? NSNumber)?.doubleValue ?? 0)) }
            }
            #endif
        case "barre":
            #if os(iOS) && compiler(>=6.2)
            barre.pageDit(section: m["section"] as? String ?? "", visible: m["visible"] as? Bool ?? false)
            #endif
        case "acces":
            await orga.demanderAcces()
            if orga.acces || orga.accesRappels { await envoyerAgenda() } else { appelerJS("prepaNative.refus()") }
        case "cocher":
            if let id = m["id"] as? String { try? orga.cocher(id: id) }
            await envoyerAgenda()
        case "evenement":
            if !orga.acces { await orga.demanderAcces() }
            let debut = Date(timeIntervalSince1970: ((m["debut"] as? Double) ?? 0) / 1000)
            var ok = orga.acces
            do {
                try orga.planifier(titre: m["titre"] as? String ?? "Révision", notes: m["notes"] as? String,
                                   debut: debut, minutes: m["minutes"] as? Int ?? 60,
                                   lien: (m["lien"] as? String).flatMap(URL.init(string:)))
            } catch { ok = false }
            appelerJS("prepaNative.planifie(\(ok),false,\(orga.acces))")
            await envoyerAgenda()
        case "rappelQuotidien":
            if !orga.accesRappels { await orga.demanderAcces() }
            var ok = orga.accesRappels
            do { try orga.rappelQuotidien(heure: m["heure"] as? Int ?? 18, minute: m["minute"] as? Int ?? 0) } catch { ok = false }
            appelerJS("prepaNative.planifie(\(ok),true)")
        case "menuCoches":
            #if os(macOS)
            menuCoches(cle: m["cle"] as? String ?? "", items: m["items"] as? [String] ?? [], choisis: m["choisis"] as? [String] ?? [])
            #endif
        case "ouvrirEncore":
            ouvrirEncore()
        case "reglagesOrga":
            if let c = m["calendrier"] as? String { reglagesOrga.set(c, forKey: CleOrga.calendrier) }
            if let l = m["liste"] as? String { reglagesOrga.set(l, forKey: CleOrga.listeRappels) }
            if let a = m["listesAccueil"] as? [String] { reglagesOrga.set(a, forKey: CleOrga.listesAccueil) }
            if let e = m["encore"] as? String { reglagesOrga.set(e, forKey: CleOrga.encore) }
            await envoyerAgenda()
        case "sauver":
            if let o = m["data"], let u = fichierDonnees, let d = try? JSONSerialization.data(withJSONObject: o) {
                try? d.write(to: u, options: .atomic)
            }
        case "widgets":
            guard var o = m["data"] as? [String: Any] else { return }
            o["date"] = Date().timeIntervalSinceReferenceDate
            if let d = try? JSONSerialization.data(withJSONObject: o),
               let i = try? JSONDecoder().decode(Instantane.self, from: d) {
                i.ecrire()
                WidgetCenter.shared.reloadAllTimelines()
            }
        case "fichierAjout":
            if let id = m["id"] as? String, let b = m["data"] as? String,
               let d = Data(base64Encoded: b), let u = fichierMien(id) {
                try? d.write(to: u, options: .atomic)
            }
        case "fichierSuppr":
            if let id = m["id"] as? String, let u = fichierMien(id) { try? FileManager.default.removeItem(at: u) }
        case "lirePhoto":
            // Scanner : lecture hors du fil principal, réponse à la page avec le numéro de sa demande.
            let n = m["n"] as? Int ?? 0, langues = m["langues"] as? [String] ?? ["fr"]
            var json = "null"
            if let d = (m["data"] as? String).flatMap({ Data(base64Encoded: $0) }) {
                json = await Task.detached(priority: .userInitiated) { () -> String in
                    guard let r = Lecture.lire(d, langues: langues),
                          let o = try? JSONSerialization.data(withJSONObject: r) else { return "null" }
                    return String(data: o, encoding: .utf8) ?? "null"
                }.value
            }
            appelerJS("prepaNative.lu(\(n),\(json))")
        case "telechargerTout":
            if let l = m["urls"] as? [String] { prechargerTout(l) }
        case "bibmathTout":
            if let l = m["urls"] as? [String] { prechargerBibmath(l) }
        case "export":
            if let json = m["json"] as? String { partager(json) }
        default: break
        }
    }

    // Sauvegarde : feuille de partage (iPhone, iPad) ou fenêtre Enregistrer (Mac).
    private func partager(_ json: String) {
        let f = DateFormatter(); f.dateFormat = "yyyy-MM-dd"
        let u = FileManager.default.temporaryDirectory.appendingPathComponent("prepa-sauvegarde-\(f.string(from: .now)).json")
        try? json.data(using: .utf8)?.write(to: u)
        #if os(iOS)
        guard let w = web, let vc = w.window?.rootViewController else { return }
        let a = UIActivityViewController(activityItems: [u], applicationActivities: nil)
        a.popoverPresentationController?.sourceView = w
        a.popoverPresentationController?.sourceRect = CGRect(x: w.bounds.midX, y: w.bounds.midY, width: 1, height: 1)
        vc.present(a, animated: true)
        #else
        let p = NSSavePanel()
        p.nameFieldStringValue = u.lastPathComponent
        p.allowedContentTypes = [.json]
        if p.runModal() == .OK, let dest = p.url {
            do { try Data(contentsOf: u).write(to: dest, options: .atomic) } catch { NSAlert(error: error).runModal() }
        }
        #endif
    }
}

// MARK: - Fichiers de l'appli et PDF des sites
extension Pont: WKURLSchemeHandler {
    func webView(_ webView: WKWebView, start tache: WKURLSchemeTask) {
        taches.insert(ObjectIdentifier(tache))
        guard let url = tache.request.url else { return }
        if url.path == "/doc",
           let u = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems?.first(where: { $0.name == "u" })?.value,
           let distant = URL(string: u) {
            servirDoc(distant, tache)
            return
        }
        if url.path == "/mien" {
            let id = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems?.first(where: { $0.name == "id" })?.value ?? ""
            if let u = fichierMien(id), let d = try? Data(contentsOf: u) {
                repondre(tache, url: url, code: 200, type: "application/octet-stream", data: d)
            } else {
                repondre(tache, url: url, code: 404, type: "text/plain", data: Data())
            }
            return
        }
        let chemin = url.path.isEmpty || url.path == "/" ? "index.html" : String(url.path.dropFirst())
        guard let base = Bundle.main.resourceURL?.appendingPathComponent("Web"),
              let d = try? Data(contentsOf: base.appendingPathComponent(chemin)) else {
            repondre(tache, url: url, code: 404, type: "text/plain", data: Data())
            return
        }
        let type = UTType(filenameExtension: (chemin as NSString).pathExtension)?.preferredMIMEType ?? "application/octet-stream"
        repondre(tache, url: url, code: 200, type: type, data: d)
    }

    func webView(_ webView: WKWebView, stop tache: WKURLSchemeTask) {
        taches.remove(ObjectIdentifier(tache))
    }

    private func repondre(_ tache: WKURLSchemeTask, url: URL, code: Int, type: String, data: Data) {
        let id = ObjectIdentifier(tache)
        guard taches.contains(id) else { return }   // la page a pu annuler entre-temps
        let r = HTTPURLResponse(url: url, statusCode: code, httpVersion: "HTTP/1.1",
                                headerFields: ["Content-Type": type, "Content-Length": "\(data.count)", "Access-Control-Allow-Origin": "*"])!
        tache.didReceive(r)
        tache.didReceive(data)
        tache.didFinish()
        taches.remove(id)
    }

    // PDF : copie locale dans Caches/docs (téléchargée une fois, puis hors ligne).
    // Documents des sites : gardés dans Application Support/docs (pas dans les caches que le système peut vider),
    // téléchargés une fois puis lus hors ligne. Les anciennes copies dans Caches/docs restent lues.
    private var dossierDocs: URL {
        let u = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0].appendingPathComponent("docs", isDirectory: true)
        if !FileManager.default.fileExists(atPath: u.path) {
            try? FileManager.default.createDirectory(at: u, withIntermediateDirectories: true)
            var v = u; var r = URLResourceValues(); r.isExcludedFromBackup = true; try? v.setResourceValues(r)
        }
        return u
    }
    private func nomDoc(_ distant: URL) -> String {
        SHA256.hash(data: Data(distant.absoluteString.utf8)).map { String(format: "%02x", $0) }.joined()
    }
    private func lireDoc(_ distant: URL) -> Data? {
        let nom = nomDoc(distant)
        if let d = try? Data(contentsOf: dossierDocs.appendingPathComponent(nom)) { return d }
        let ancien = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)[0].appendingPathComponent("docs").appendingPathComponent(nom + ".pdf")
        return try? Data(contentsOf: ancien)
    }
    // Présence seulement : sans lire le fichier (des centaines de PDF à chaque lancement).
    private func aDoc(_ distant: URL) -> Bool {
        let nom = nomDoc(distant), fm = FileManager.default
        if fm.fileExists(atPath: dossierDocs.appendingPathComponent(nom).path) { return true }
        return fm.fileExists(atPath: fm.urls(for: .cachesDirectory, in: .userDomainMask)[0].appendingPathComponent("docs").appendingPathComponent(nom + ".pdf").path)
    }
    private func estNotebook(_ u: URL) -> Bool { u.path.hasSuffix(".ipynb") }
    // Feuilles d'exercices BibMath : page HTML lue par l'appareil et mise en forme par l'interface.
    private func estBibmath(_ u: URL) -> Bool { (u.host ?? "").hasSuffix("bibmath.net") && (u.query ?? "").contains("type=fexo") }
    private func valide(_ d: Data, _ u: URL) -> Bool {
        if estBibmath(u) { return d.range(of: Data("id=\"exo-".utf8)) != nil }
        return estNotebook(u) ? d.first == UInt8(ascii: "{") : d.starts(with: Array("%PDF".utf8))
    }
    private func telecharger(_ distant: URL) async -> Data? {
        guard let (d, r) = try? await URLSession.shared.data(from: distant),
              ((r as? HTTPURLResponse)?.statusCode ?? 200) < 400, valide(d, distant) else { return nil }
        try? d.write(to: dossierDocs.appendingPathComponent(nomDoc(distant)), options: .atomic)
        return d
    }

    private func servirDoc(_ distant: URL, _ tache: WKURLSchemeTask) {
        let url = tache.request.url!
        let type = estBibmath(distant) ? "text/html; charset=utf-8" : estNotebook(distant) ? "application/json" : "application/pdf"
        if let d = lireDoc(distant) {
            repondre(tache, url: url, code: 200, type: type, data: d)
            return
        }
        Task {
            if let d = await telecharger(distant) {
                repondre(tache, url: url, code: 200, type: type, data: d)
            } else {
                repondre(tache, url: url, code: 502, type: "text/plain", data: Data())
            }
        }
    }

    // Téléchargement de tous les documents en arrière-plan (à chaque lancement : seuls les manquants).
    func prechargerTout(_ liste: [String]) {
        guard prechargement == nil else { return }
        let urls = Array(Set(liste)).compactMap(URL.init(string:))
        prechargement = Task { [weak self] in
            guard let self else { return }
            let manquants = urls.filter { !self.aDoc($0) }
            var faits = urls.count - manquants.count
            self.signaler(faits, urls.count)
            for u in manquants {
                if Task.isCancelled { break }
                if await self.telecharger(u) != nil {
                    faits += 1
                    if faits % 5 == 0 { self.signaler(faits, urls.count) }
                }
            }
            self.signaler(faits, urls.count)
            self.prechargement = nil
        }
    }
    // Feuilles BibMath (Réglages) : une à la fois, en douceur, seules les manquantes.
    func prechargerBibmath(_ liste: [String]) {
        guard prechargementBM == nil else { return }
        let urls = Array(Set(liste)).compactMap(URL.init(string:)).filter { self.estBibmath($0) }
        prechargementBM = Task { [weak self] in
            guard let self else { return }
            let manquants = urls.filter { !self.aDoc($0) }
            var faits = urls.count - manquants.count
            self.signalerBM(faits, urls.count)
            for u in manquants {
                if Task.isCancelled { break }
                if await self.telecharger(u) != nil { faits += 1; self.signalerBM(faits, urls.count) }
                try? await Task.sleep(nanoseconds: 1_500_000_000)
            }
            self.signalerBM(faits, urls.count)
            self.prechargementBM = nil
        }
    }
    private func signalerBM(_ n: Int, _ total: Int) {
        web?.evaluateJavaScript("window.prepaNative&&window.prepaNative.bm&&window.prepaNative.bm(\(n),\(total))")
    }
    private func signaler(_ n: Int, _ total: Int) {
        web?.evaluateJavaScript("window.prepaNative&&window.prepaNative.dl&&window.prepaNative.dl(\(n),\(total))")
    }
}

// MARK: - Liens externes (boussole « Ouvrir sur le web ») et sélection de fichiers sur Mac
extension Pont: WKNavigationDelegate, WKUIDelegate {
    // Le système a déchargé la page (mémoire) : la recharger, et garder les liens en attendant.
    func webViewWebContentProcessDidTerminate(_ webView: WKWebView) {
        pagePrete = false
        webView.reload()
    }

    func webView(_ webView: WKWebView, decidePolicyFor action: WKNavigationAction,
                 decisionHandler: @escaping @MainActor @Sendable (WKNavigationActionPolicy) -> Void) {
        if let u = action.request.url, ["http", "https", "mailto"].contains(u.scheme ?? "") {
            ouvrirDehors(u)
            decisionHandler(.cancel)
            return
        }
        decisionHandler(.allow)
    }

    func webView(_ webView: WKWebView, createWebViewWith configuration: WKWebViewConfiguration,
                 for action: WKNavigationAction, windowFeatures: WKWindowFeatures) -> WKWebView? {
        if let u = action.request.url { ouvrirDehors(u) }
        return nil
    }

    #if os(macOS)
    // Menu système à coches (Réglages : listes de Rappels et calendriers affichés sur l'Accueil).
    private func menuCoches(cle: String, items: [String], choisis: [String]) {
        Pont.cochesMenu[cle] = choisis
        let menu = NSMenu()
        for it in items {
            let mi = NSMenuItem(title: it, action: #selector(basculerCoche(_:)), keyEquivalent: "")
            mi.target = self
            mi.state = choisis.contains(it) ? .on : .off
            mi.representedObject = cle
            menu.addItem(mi)
        }
        menu.popUp(positioning: nil, at: NSEvent.mouseLocation, in: nil)
    }
    @objc private func basculerCoche(_ mi: NSMenuItem) {
        guard let cle = mi.representedObject as? String else { return }
        var l = Pont.cochesMenu[cle] ?? []
        if let i = l.firstIndex(of: mi.title) { l.remove(at: i) } else { l.append(mi.title) }
        Pont.cochesMenu[cle] = l
        guard let d = try? JSONSerialization.data(withJSONObject: ["cle": cle, "choisis": l]),
              let json = String(data: d, encoding: .utf8) else { return }
        appelerJS("prepaNative.coches&&prepaNative.coches(\(json))")
    }
    #endif

    // Minuteur Encore (Thomas Dockwiller, com.thomasd.encore) : sur Mac on lance l'app ; sur iPhone et iPad elle ne publie
    // aucun lien d'ouverture, on passe par sa fiche App Store (bouton « Ouvrir »).
    private func ouvrirEncore() {
        let fiche = URL(string: "itms-apps://apps.apple.com/app/id6834788040")!
        #if os(macOS)
        if let app = NSWorkspace.shared.urlForApplication(withBundleIdentifier: "com.thomasd.encore") {
            NSWorkspace.shared.openApplication(at: app, configuration: NSWorkspace.OpenConfiguration())
        } else {
            NSWorkspace.shared.open(URL(string: "macappstore://apps.apple.com/app/id6834788040")!)
        }
        #else
        UIApplication.shared.open(fiche)
        #endif
    }

    private func ouvrirDehors(_ u: URL) {
        #if os(iOS)
        UIApplication.shared.open(u)
        #else
        NSWorkspace.shared.open(u)
        #endif
    }

    #if os(macOS)
    func webView(_ webView: WKWebView, runOpenPanelWith parameters: WKOpenPanelParameters,
                 initiatedByFrame frame: WKFrameInfo, completionHandler: @escaping @MainActor @Sendable ([URL]?) -> Void) {
        let p = NSOpenPanel()
        p.allowsMultipleSelection = parameters.allowsMultipleSelection
        p.canChooseDirectories = false
        completionHandler(p.runModal() == .OK ? p.urls : nil)
    }
    #endif
}

// MARK: - La vue
#if os(iOS)
struct VueWeb: UIViewRepresentable {
    let pont: Pont
    func makeUIView(context: Context) -> WKWebView { pont.creer() }
    func updateUIView(_ v: WKWebView, context: Context) {}
}
#else
struct VueWeb: NSViewRepresentable {
    let pont: Pont
    func makeNSView(context: Context) -> WKWebView { pont.creer() }
    func updateNSView(_ v: WKWebView, context: Context) {}
}
#endif
