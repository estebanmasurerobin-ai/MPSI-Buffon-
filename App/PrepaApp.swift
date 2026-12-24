// App iPhone, iPad et Mac : l'interface (Web/index.html, la même que l'appli dans Claude)
// tourne dans une WKWebView, et Swift lui donne ce qu'une page web n'a pas :
// Calendrier et Rappels (EventKit), widgets, PDF téléchargés et gardés sur l'appareil.
import SwiftUI

@main
struct PrepaApp: App {
    @StateObject private var pont = Pont()

    var body: some Scene {
        WindowGroup {
            VueWeb(pont: pont)
                .ignoresSafeArea()
                .background(Color(red: 0.039, green: 0.086, blue: 0.157))
                .onOpenURL { url in pont.ouvrir(url) }   // liens prepa:// des widgets
                #if os(macOS)
                .frame(minWidth: 420, minHeight: 640)
                #endif
        }
        #if os(macOS)
        .defaultSize(width: 520, height: 860)
        #endif
    }
}
