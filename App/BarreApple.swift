import SwiftUI
// La barre d'onglets d'Apple demande Xcode 26 (compilateur 6.2) et iOS 26 ; sinon la page garde sa barre dessinée (#dock).
#if os(iOS) && compiler(>=6.2)
import UIKit
import CoreText

/// Ce que la page dit de la barre (message « barre »), et ce que la barre demande à la page.
@MainActor final class EtatBarre: ObservableObject {
    @Published private(set) var visible = false
    @Published private(set) var section = "accueil"
    var allerA: ((String) -> Void)?        // branché par Pont
    private var choisie: (id: String, jusqua: Date)?

    /// Choix dans la barre : pendant 1 s, un message en retard de la page ne ramène pas la bulle en arrière.
    func choisir(_ id: String) {
        choisie = (id, Date().addingTimeInterval(1))
        if section != id { section = id }
        allerA?(id)
    }
    func pageDit(section id: String, visible v: Bool) {
        if visible != v { visible = v }
        if let c = choisie {
            if id != c.id && Date() < c.jusqua { return }
            choisie = nil
        }
        if section != id { section = id }
    }
}

/// La vraie barre d'onglets d'Apple (UITabBar) posée sur la page : verre, bulle et déformation du système.
@available(iOS 26.0, *)
struct BarreAppleVue: View {
    @ObservedObject var etat: EtatBarre
    var body: some View {
        GeometryReader { g in
            BarreApple(etat: etat, section: etat.section)
                .frame(width: min(440 + 2 * BarreApple.marge, g.size.width), height: BarreApple.hauteur)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
                .offset(y: g.safeAreaInsets.bottom - 34)   // 34 points au-dessus du bas de l'écran, comme #dock
        }
        .ignoresSafeArea(.keyboard)
        .opacity(etat.visible ? 1 : 0)
        .allowsHitTesting(etat.visible)
        .accessibilityHidden(!etat.visible)
        .animation(.easeOut(duration: 0.22), value: etat.visible)
    }
}

@available(iOS 26.0, *)
private struct BarreApple: UIViewRepresentable {
    let etat: EtatBarre
    let section: String
    static let marge: CGFloat = 21, hauteur: CGFloat = 62
    // Images : les dessins de la page (#dock), dans Assets.xcassets
    static let onglets: [(id: String, nom: String, image: String)] = [
        ("accueil", "Accueil", "OngletAccueil"),
        ("matieres", "Matières", "OngletMatieres"),
        ("scan", "Scanner", "OngletScanner"),
    ]
    // Fraunces, graisse 500 : la police des noms d'onglets de la page
    static var police: UIFont {
        let axes: [Int: Any] = [0x77676874: 500, 0x6F70737A: 14]   // wght, opsz
        let d = UIFontDescriptor(fontAttributes: [.family: "Fraunces", UIFontDescriptor.AttributeName(rawValue: kCTFontVariationAttribute as String): axes])
        return UIFont(descriptor: d, size: 11)
    }

    func makeCoordinator() -> Coord { Coord(etat) }
    func makeUIView(context: Context) -> Hote {
        let h = Hote()
        h.overrideUserInterfaceStyle = .dark
        h.bar.tintColor = UIColor(red: 0.949, green: 0.757, blue: 0.306, alpha: 1)   // jaune de l'appli, #f2c14e
        h.bar.items = Self.onglets.enumerated().map { i, o in
            let item = UITabBarItem(title: o.nom, image: UIImage(named: o.image), tag: i)
            item.setTitleTextAttributes([.font: Self.police], for: .normal)
            item.setTitleTextAttributes([.font: Self.police], for: .selected)
            return item
        }
        h.bar.delegate = context.coordinator
        return h
    }
    func updateUIView(_ h: Hote, context: Context) {
        let i = Self.onglets.firstIndex { $0.id == section }
        if h.bar.selectedItem?.tag != i { h.bar.selectedItem = i.flatMap { h.bar.items?[$0] } }
    }

    @MainActor final class Coord: NSObject, UITabBarDelegate {
        let etat: EtatBarre
        init(_ e: EtatBarre) { etat = e }
        // Même sur l'onglet déjà choisi : depuis un chapitre, toucher « Matières » revient à la liste.
        func tabBar(_ b: UITabBar, didSelect item: UITabBarItem) { etat.choisir(BarreApple.onglets[item.tag].id) }
    }

    final class Hote: UIView {
        let bar = UITabBar()
        private var verre = CGRect.zero
        private var hBarre: CGFloat = 83     // Apple ajoute une marge autour du verre (21 pt sur iPhone, 10 sur iPad)
        init() {
            super.init(frame: .zero)
            bar.traitOverrides.horizontalSizeClass = .compact
            bar.traitOverrides.verticalSizeClass = .regular     // iPhone couché : même barre que debout
            addSubview(bar)
        }
        required init?(coder: NSCoder) { fatalError() }
        private var plaque: UIView? {
            bar.subviews.filter { $0.bounds.height > 40 && $0.bounds.height < hBarre - 4 && $0.bounds.width > 150 }.max { $0.bounds.width < $1.bounds.width }
        }
        private func placer() {
            guard bar.bounds.size != CGSize(width: bounds.width, height: hBarre) else { return }
            bar.frame = CGRect(x: 0, y: bounds.height - hBarre, width: bounds.width, height: hBarre)
            bar.layoutIfNeeded()
        }
        override func layoutSubviews() {
            super.layoutSubviews()
            placer()
            // verre de 62 pt exactement ; `bounds` et pas `frame`, car le verre grossit pendant l'appui
            if let p = plaque, abs(p.bounds.height - BarreApple.hauteur) > 0.5 {
                hBarre = min(max(hBarre + BarreApple.hauteur - p.bounds.height, 62), 100); placer()
            }
            verre = plaque?.frame ?? .zero
            if verre.height > 0 { bar.frame.origin.y = bounds.height - verre.maxY }
        }
        // Les bords vides laissent passer les touches vers la page
        override func point(inside p: CGPoint, with e: UIEvent?) -> Bool {
            (verre.height > 0 ? verre.offsetBy(dx: 0, dy: bar.frame.minY) : bounds.insetBy(dx: BarreApple.marge, dy: 0)).contains(p)
        }
    }
}
#endif
