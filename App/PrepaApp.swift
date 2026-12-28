// App iPhone, iPad et Mac : l'interface (Web/index.html, la même que l'appli dans Claude)
// tourne dans une WKWebView, et Swift lui donne ce qu'une page web n'a pas :
// Calendrier et Rappels (EventKit), widgets, PDF téléchargés et gardés sur l'appareil.
import SwiftUI

@main
struct PrepaApp: App {
    @StateObject private var pont = Pont.partage
    #if os(macOS)
    @NSApplicationDelegateAdaptor(DelegueMac.self) private var delegue
    #endif

    private var contenu: some View {
        ZStack {
            VueWeb(pont: pont)
                .ignoresSafeArea()
            #if os(iOS) && compiler(>=6.2)
            if #available(iOS 26.0, *) { BarreAppleVue(etat: pont.barre) }
            #endif
        }
        .background(Color(red: 0.039, green: 0.086, blue: 0.157).ignoresSafeArea())
        .onOpenURL { url in pont.ouvrir(url) }   // liens prepa:// des widgets
    }

    var body: some Scene {
        #if os(iOS)
        WindowGroup { contenu }
        #else
        // `Window` et non `WindowGroup` : une seule fenêtre possible, même ouverte par un widget.
        Window("Prépa Buffon", id: "principale") {
            contenu.frame(minWidth: 760, minHeight: 560).background(BoutonsFenetre())
        }
        .windowStyle(.hiddenTitleBar)          // la barre latérale monte jusqu'en haut, sous les boutons de fenêtre
        .defaultSize(width: 1280, height: 820)
        .commands {
            CommandeFenetre()
            CommandGroup(replacing: .newItem) {}
            CommandMenu("Aller") {
                Button("Accueil") { pont.ouvrir(URL(string: "prepa://accueil")!) }.keyboardShortcut("1")
                Button("Matières") { pont.ouvrir(URL(string: "prepa://matieres")!) }.keyboardShortcut("2")
                Button("Importer une photo") { pont.ouvrir(URL(string: "prepa://scan")!) }.keyboardShortcut("3")
                Button("Erreurs") { pont.ouvrir(URL(string: "prepa://erreurs")!) }.keyboardShortcut("4")
                Divider()
                Button("DS blanc") { pont.ouvrir(URL(string: "prepa://dsblanc")!) }
                Button("Statistiques") { pont.ouvrir(URL(string: "prepa://stats")!) }
            }
            CommandGroup(replacing: .appSettings) {
                Button("Réglages…") { pont.ouvrir(URL(string: "prepa://reglages")!) }.keyboardShortcut(",")
            }
        }
        #endif
    }
}

#if os(macOS)
/// Donne au délégué de quoi ouvrir la fenêtre : lancée par un lien, l'appli démarre sans aucune fenêtre.
struct CommandeFenetre: Commands {
    @Environment(\.openWindow) private var openWindow
    var body: some Commands {
        let _ = DelegueMac.ouvrirFenetre = { openWindow(id: "principale") }
        CommandGroup(after: .windowList) {}
    }
}

/// Boutons rouge, orange et vert centrés sur une ligne de 52 points, la même que la barre du haut, comme dans les apps d'Apple.
/// AppKit les remet à leur place à chaque redimensionnement : on les replace. Seulement avec la barre en verre (macOS 26).
private struct BoutonsFenetre: NSViewRepresentable {
    func makeCoordinator() -> Placeur { Placeur() }
    func makeNSView(context: Context) -> Vue { Vue(context.coordinator) }
    func updateNSView(_ v: Vue, context: Context) {}

    final class Vue: NSView {
        private let placeur: Placeur
        init(_ p: Placeur) { placeur = p; super.init(frame: .zero) }
        required init?(coder: NSCoder) { fatalError("init(coder:) non utilisé") }
        override func hitTest(_ p: NSPoint) -> NSView? { nil }
        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            #if compiler(>=6.2)
            if #available(macOS 26.0, *) { placeur.suivre(window) }
            #endif
        }
    }

    @MainActor final class Placeur: NSObject {
        private static let ligne: CGFloat = 52, gauche: CGFloat = 18
        private weak var fenetre: NSWindow?
        private var enCours = false

        func suivre(_ f: NSWindow?) {
            guard let f, f !== fenetre else { return }
            fenetre = f
            let c = NotificationCenter.default
            c.removeObserver(self)
            for n in [NSWindow.didResizeNotification, NSWindow.didExitFullScreenNotification, NSWindow.didBecomeKeyNotification, NSWindow.didResignKeyNotification] {
                c.addObserver(self, selector: #selector(placer), name: n, object: f)
            }
            if let bande = f.standardWindowButton(.closeButton)?.superview?.superview {
                bande.postsFrameChangedNotifications = true
                c.addObserver(self, selector: #selector(placer), name: NSView.frameDidChangeNotification, object: bande)
            }
            placer()
        }
        @objc private func placer() {
            guard !enCours, let f = fenetre, !f.styleMask.contains(.fullScreen) else { return }
            let boutons = [NSWindow.ButtonType.closeButton, .miniaturizeButton, .zoomButton].compactMap { f.standardWindowButton($0) }
            guard boutons.count == 3, let titre = boutons[0].superview, let bande = titre.superview, let fond = bande.superview else { return }
            enCours = true
            defer { enCours = false }
            let pas = boutons[1].frame.minX - boutons[0].frame.minX
            let cadre = NSRect(x: 0, y: fond.bounds.height - Self.ligne, width: fond.bounds.width, height: Self.ligne)
            if bande.frame != cadre { bande.frame = cadre }
            for (i, b) in boutons.enumerated() {
                let o = NSPoint(x: Self.gauche + CGFloat(i) * pas, y: ((titre.bounds.height - b.frame.height) / 2).rounded())
                if b.frame.origin != o { b.setFrameOrigin(o) }
            }
        }
    }
}

/// Liens des widgets et exemplaire unique de l'appli sur Mac.
@MainActor
final class DelegueMac: NSObject, NSApplicationDelegate {
    static var ouvrirFenetre: (() -> Void)?
    private var lancee = false
    private let nouvelle = Notification.Name("fr.prepa-mpsi.app.nouvelle")

    func applicationWillFinishLaunching(_ n: Notification) {
        // Reçu ici, le lien n'est pas perdu quand c'est lui qui lance l'appli, et il n'ouvre pas de fenêtre en plus.
        NSAppleEventManager.shared().setEventHandler(self, andSelector: #selector(lien(_:reponse:)),
                                                     forEventClass: AEEventClass(kInternetEventClass), andEventID: AEEventID(kAEGetURL))
        // Deux copies de l'appli (Xcode et Applications) : la dernière lancée reste, l'autre se ferme.
        let moi = "\(ProcessInfo.processInfo.processIdentifier)"
        let centre = DistributedNotificationCenter.default()
        centre.addObserver(forName: nouvelle, object: nil, queue: .main) { m in
            guard let autre = m.object as? String, autre != moi else { return }
            Task { @MainActor in NSApp.terminate(nil) }
        }
        centre.postNotificationName(nouvelle, object: moi, userInfo: nil, deliverImmediately: true)
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ app: NSApplication) -> Bool { true }

    @objc private func lien(_ e: NSAppleEventDescriptor, reponse: NSAppleEventDescriptor) {
        guard let t = e.paramDescriptor(forKeyword: keyDirectObject)?.stringValue, let u = URL(string: t) else { return }
        Pont.partage.ouvrir(u)
        if lancee { montrer() }
    }

    func applicationDidFinishLaunching(_ n: Notification) {
        lancee = true
        DispatchQueue.main.async { self.montrer() }
    }

    // `openWindow` ramène la fenêtre si elle existe déjà : jamais deux.
    private func montrer() {
        NSApp.activate(ignoringOtherApps: true)
        NSApp.windows.first { $0.isMiniaturized }?.deminiaturize(nil)
        DelegueMac.ouvrirFenetre?()
    }
}
#endif
