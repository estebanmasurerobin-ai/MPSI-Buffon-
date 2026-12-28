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
            contenu.frame(minWidth: 760, minHeight: 560)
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
