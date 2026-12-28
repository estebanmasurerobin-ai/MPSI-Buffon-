import SwiftUI
import WebKit
// Les choix à bulle de la page (réglages, matières, chapitres, langues, Scanner) et la roue des réglages, en Liquid Glass d'Apple.
// La page garde leur place et envoie leur position (message « verres », objet verres dans index.html) ; ici on pose le vrai verre dessus.
// iPhone et iPad : ici, avec la bulle de VerreMac.swift et un UIButton pour la roue. Mac : VerreMac.swift. Avant iOS 26 / macOS 26, la page dessine tout elle-même.
#if compiler(>=6.2)

struct Verre: Equatable {
    struct Choix: Equatable { var valeur: String; var nom: String; var image: Data?; var largeur: CGFloat = 0 }
    var id: String
    var cadre: CGRect          // dans le contenu qui défile
    var echelle: CGFloat       // taille du texte, grand écran
    var choisi: Int
    var choix: [Choix]
    var fixe: Bool             // ne défile pas avec la page (barre du haut, menu fermé)
    var gauche: Data?          // bouton de la barre du haut : menu de côté
    var estRoue: Bool { id == "roue" }

    init?(_ o: [String: Any]) {
        func n(_ k: String) -> CGFloat { CGFloat((o[k] as? NSNumber)?.doubleValue ?? 0) }
        guard let id = o["id"] as? String, let l = o["ops"] as? [[String: Any]], !l.isEmpty, n("w") > 0, n("h") > 0 else { return nil }
        self.id = id
        cadre = CGRect(x: n("x"), y: n("y"), width: n("w"), height: n("h"))
        echelle = n("z") > 0 ? n("z") : 1
        fixe = o["fixe"] as? Bool ?? false
        func dessin(_ k: String) -> Data? { (o[k] as? String).flatMap { $0.isEmpty ? nil : Data(base64Encoded: $0) } }
        gauche = dessin("gauche")
        choisi = (o["sel"] as? NSNumber)?.intValue ?? -1
        choix = l.map { Choix(valeur: $0["v"] as? String ?? "", nom: $0["l"] as? String ?? "", image: ($0["img"] as? String).flatMap { $0.isEmpty ? nil : Data(base64Encoded: $0) }, largeur: CGFloat(($0["b"] as? NSNumber)?.doubleValue ?? 0)) }
    }
}

#if os(iOS)
import UIKit

private let jaune = UIColor(red: 0.949, green: 0.757, blue: 0.306, alpha: 1)

@available(iOS 26.0, *)
@MainActor final class Verres: NSObject {
    /// Posé au-dessus de la page, à côté de ses vues (dedans, ses gestes voleraient le doigt). Son origine suit le défilement.
    final class Plateau: UIView {
        var hautCache: CGFloat = 0     // sous la barre d'état, rien ne se touche
        override func hitTest(_ p: CGPoint, with e: UIEvent?) -> UIView? {
            guard p.y - bounds.minY > hautCache else { return nil }
            for v in subviews.reversed() where (v is UIButton ? v.frame : v.frame.insetBy(dx: ChoixVerre.marge, dy: ChoixVerre.marge)).contains(p) { return v.hitTest(convert(p, to: v), with: e) }
            return nil
        }
    }
    final class Voile: UIView {
        // Même bleu que le fond de la page (--ciel dans index.html) : bleu nuit et lueur ovale de 900 × 520 en haut à droite
        private let lueur = CAGradientLayer(), fondu = CAGradientLayer()
        override init(frame: CGRect) {
            super.init(frame: frame)
            backgroundColor = UIColor(red: 10 / 255, green: 22 / 255, blue: 40 / 255, alpha: 1)
            clipsToBounds = true
            let bleu = UIColor(red: 40 / 255, green: 78 / 255, blue: 150 / 255, alpha: 1)
            lueur.type = .radial
            lueur.startPoint = CGPoint(x: 0.5, y: 0.5); lueur.endPoint = CGPoint(x: 1, y: 1)
            lueur.colors = [bleu.withAlphaComponent(0.28).cgColor, bleu.withAlphaComponent(0).cgColor]; lueur.locations = [0, 0.7]
            layer.addSublayer(lueur)
            fondu.colors = [UIColor.black.cgColor, UIColor.black.cgColor, UIColor.clear.cgColor]; fondu.locations = [0, 0.78, 1]
            layer.mask = fondu
        }
        required init?(coder: NSCoder) { fatalError("init(coder:) non utilisé") }
        override func layoutSubviews() {
            super.layoutSubviews()
            CATransaction.begin(); CATransaction.setDisableActions(true)
            lueur.frame = CGRect(x: bounds.width - 900, y: -0.08 * (superview?.bounds.height ?? bounds.height) - 520, width: 1800, height: 1040)
            fondu.frame = bounds
            CATransaction.commit()
        }
    }

    private weak var web: WKWebView?
    private let agir: (String, String) -> Void     // (id, valeur) vers la page
    private let prets: (Bool) -> Void
    private let plateau = Plateau()
    private let plateauFixe = Plateau()
    private let voile = Voile()
    private var vues: [String: UIView] = [:]
    private var poses: [String: Verre] = [:]
    private var bulles: [String: (etat: EtatChoix, vue: UIHostingController<ChoixVerre>)] = [:]
    private weak var zone: UIScrollView?
    private var suivi: NSKeyValueObservation?
    private var haut: CGFloat = 0
    private var controle: Task<Void, Never>?
    private var pose = false

    init(web: WKWebView, agir: @escaping (String, String) -> Void, prets: @escaping (Bool) -> Void) {
        self.web = web; self.agir = agir; self.prets = prets
        super.init()
        plateau.overrideUserInterfaceStyle = .dark
        plateau.clipsToBounds = true
        web.addSubview(plateau)
        plateauFixe.overrideUserInterfaceStyle = .dark
        web.addSubview(plateauFixe)
        // Le fondu sous la barre d'état passe au-dessus des boutons, comme il passe au-dessus de la page
        voile.isUserInteractionEnabled = false
        voile.isHidden = true
        voile.autoresizingMask = [.flexibleWidth]
        web.addSubview(voile)
    }

    func recevoir(_ m: [String: Any]) {
        guard let web else { return }
        let liste = (m["items"] as? [[String: Any]] ?? []).compactMap(Verre.init)
        let avecVoile = m["voile"] as? Bool ?? false
        let sousBarre = CGFloat((m["voileHaut"] as? NSNumber)?.doubleValue ?? 0)     // iPad, menu fermé, page défilée : fondu sous la barre du haut
        voile.isHidden = !avecVoile && sousBarre == 0
        voile.frame = CGRect(x: 0, y: 0, width: web.bounds.width, height: avecVoile ? max(web.safeAreaInsets.top, 59) + 6 : sousBarre)
        plateau.hautCache = avecVoile ? voile.frame.height : 0
        if let c = m["cadre"] as? [NSNumber], c.count == 3 {
            plateau.frame = CGRect(x: c[0].doubleValue, y: 0, width: c[1].doubleValue, height: c[2].doubleValue)
            plateauFixe.frame = plateau.frame
        }
        web.bringSubviewToFront(plateau)
        web.bringSubviewToFront(voile)
        web.bringSubviewToFront(plateauFixe)
        haut = CGFloat((m["haut"] as? NSNumber)?.doubleValue ?? 0)
        UIView.performWithoutAnimation {
            for id in vues.keys where !liste.contains(where: { $0.id == id }) { vues.removeValue(forKey: id)?.removeFromSuperview(); poses[id] = nil; bulles[id] = nil }
            for v in liste { poser(v) }
        }
        suivre()
        if !pose { pose = true; prets(true) }
    }

    // MARK: Les boutons
    private func poser(_ v: Verre) {
        let avant = poses[v.id]
        poses[v.id] = v
        if vues[v.id] == nil || (v.estRoue && (avant?.choix != v.choix || avant?.echelle != v.echelle)) {
            vues[v.id]?.removeFromSuperview()
            let n = v.estRoue ? roue(v) : bulle(v)
            vues[v.id] = n
            (v.fixe ? plateauFixe : plateau).addSubview(n)
        }
        bulles[v.id]?.etat.mettre(v)
        let cadre = v.estRoue ? v.cadre : v.cadre.insetBy(dx: -ChoixVerre.marge, dy: -ChoixVerre.marge)   // la bulle touchée dépasse de la capsule
        if let vue = vues[v.id], vue.frame != cadre { vue.frame = cadre }
    }
    private func image(_ d: Data?, _ cote: CGFloat) -> UIImage? {
        guard let d, let i = UIImage(data: d)?.cgImage else { return nil }
        return UIImage(cgImage: i, scale: CGFloat(i.width) / cote, orientation: .up).withRenderingMode(.alwaysTemplate)
    }
    /// La bulle dessinée (ChoixVerre, VerreMac.swift) : UISegmentedControl colore l'icône entière la plus proche, pas ce qui est sous la bulle
    private func bulle(_ v: Verre) -> UIView {
        let id = v.id
        let etat = EtatChoix(v) { [weak self] val in self?.agir(id, val) }
        let h = UIHostingController(rootView: ChoixVerre(etat: etat))
        h.safeAreaRegions = []
        h.view.backgroundColor = .clear
        bulles[id] = (etat, h)
        return h.view
    }
    private func roue(_ v: Verre) -> UIButton {
        var c = UIButton.Configuration.glass()
        c.image = image(v.choix[0].image, 22 * v.echelle)?.withTintColor(jaune, renderingMode: .alwaysOriginal)
        c.baseForegroundColor = jaune
        c.cornerStyle = .capsule
        c.contentInsets = .zero
        let b = UIButton(configuration: c, primaryAction: UIAction { [weak self] _ in self?.agir("roue", "") })
        b.accessibilityLabel = v.choix[0].nom
        return b
    }

    // MARK: Le défilement
    /// La zone de la page qui défile (#content) est une vraie UIScrollView : la suivre place les boutons sans aucun retard.
    /// Une page trop courte n'en a pas : la reconnaître à sa place (celle du plateau), sinon on suivrait la barre de côté, qui défile aussi.
    private func chercherZone() -> UIScrollView? {
        guard let web else { return nil }
        var pile: [UIView] = web.scrollView.subviews, best: UIScrollView?
        while let v = pile.popLast() {
            if let s = v as? UIScrollView, s.bounds.height > web.bounds.height * 0.6, surLaPage(s, web), s.bounds.width * s.bounds.height > (best.map { $0.bounds.width * $0.bounds.height } ?? 0) { best = s }
            pile.append(contentsOf: v.subviews)
        }
        return best
    }
    private func surLaPage(_ s: UIScrollView, _ web: WKWebView) -> Bool {
        let r = s.convert(s.bounds, to: web)
        return abs(r.minX - plateau.frame.minX) < 4 && abs(r.width - plateau.frame.width) < 4
    }
    private func suivre() {
        let z = chercherZone()
        if z !== zone || suivi == nil {
            zone = z
            suivi = z?.observe(\.contentOffset) { [weak self] s, _ in MainActor.assumeIsolated { self?.placer(s.contentOffset.y) } }
        }
        placer(z?.contentOffset.y ?? haut)
        controler()
    }
    /// Page longue défilée, puis page courte : sa vue qui défile disparaît juste après, sans rien signaler, et les boutons resteraient
    /// placés pour l'ancien défilement, hors de l'écran. On revérifie donc une fois la page posée ; la position dite par la page fait foi.
    private func controler() {
        controle?.cancel()
        controle = Task { @MainActor [weak self] in
            for attente in [60, 240, 700] {
                try? await Task.sleep(for: .milliseconds(attente))
                guard !Task.isCancelled, let self else { return }
                let z = self.chercherZone()
                if z !== self.zone {
                    self.zone = z
                    self.suivi = z?.observe(\.contentOffset) { [weak self] s, _ in MainActor.assumeIsolated { self?.placer(s.contentOffset.y) } }
                }
                if let z, z.isTracking || z.isDecelerating || attente < 240 { self.placer(z.contentOffset.y) } else { self.placer(self.haut) }
            }
        }
    }
    /// Défilement dit par la page : sert seulement tant que sa vue qui défile n'est pas trouvée
    func defiler(_ y: CGFloat) {
        haut = y
        if zone?.window == nil { suivre() } else { controler() }
    }
    private func placer(_ y: CGFloat) { if plateau.bounds.origin.y != y { plateau.bounds.origin.y = y } }
    /// Page rechargée : elle a oublié que les boutons sont là
    func recommencer() { pose = false }
}
#endif
#endif
