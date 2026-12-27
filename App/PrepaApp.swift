// App iPhone, iPad et Mac : l'interface (Web/index.html, la même que l'appli dans Claude)
// tourne dans une WKWebView, et Swift lui donne ce qu'une page web n'a pas :
// Calendrier et Rappels (EventKit), widgets, PDF téléchargés et gardés sur l'appareil.
import SwiftUI

@main
struct PrepaApp: App {
    @StateObject private var pont = Pont()

    var body: some Scene {
        WindowGroup {
            ZStack {
                VueWeb(pont: pont)
                    .ignoresSafeArea()
                #if os(iOS) && compiler(>=6.2)
                if #available(iOS 26.0, *) { BarreAppleVue(etat: pont.barre) }
                #endif
            }
                .background(Color(red: 0.039, green: 0.086, blue: 0.157).ignoresSafeArea())
                .onOpenURL { url in pont.ouvrir(url) }   // liens prepa:// des widgets
                #if os(macOS)
                .handlesExternalEvents(preferring: ["*"], allowing: ["*"])   // un widget réutilise la fenêtre ouverte
                .frame(minWidth: 760, minHeight: 560)
                #endif
        }
        #if os(macOS)
        .windowStyle(.hiddenTitleBar)          // la barre latérale monte jusqu'en haut, sous les boutons de fenêtre
        .defaultSize(width: 1280, height: 820)
        .commands {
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
