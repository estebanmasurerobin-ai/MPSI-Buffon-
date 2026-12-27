import SwiftUI
import WebKit
// La bulle Liquid Glass de Plume (partie B) : seul ce qui est sous la bulle prend la couleur. Dessinée ici pour l'iPhone, l'iPad et le Mac.
// En bas : EtatChoix et ChoixVerre, communs. En haut : VerresMac, qui les pose sur la page sur Mac (iPhone et iPad : Verres.swift).
#if compiler(>=6.2)
#if os(macOS)
import AppKit
typealias Dessin = NSImage
#else
import UIKit
typealias Dessin = UIImage
#endif

private let jaune = Color(red: 0.949, green: 0.757, blue: 0.306)
private let clair = Color(red: 0.953, green: 0.945, blue: 0.918)

#if os(macOS)
/// Les choix à bulle de la page, sur Mac : la bulle Liquid Glass de Plume (partie B), en verre d'Apple.
@available(macOS 26.0, *)
@MainActor final class VerresMac {
    /// Recouvre la zone qui défile et la découpe ; laisse passer la souris partout sauf sur les boutons.
    final class Plateau: NSView {
        override var isFlipped: Bool { true }
        override func hitTest(_ p: NSPoint) -> NSView? {
            let v = super.hitTest(p)
            return v === self ? nil : v
        }
    }
    final class Hote: NSHostingView<ChoixVerre> {
        override func acceptsFirstMouse(for e: NSEvent?) -> Bool { true }
        override var mouseDownCanMoveWindow: Bool { false }
    }
    private weak var web: WKWebView?
    private let agir: (String, String) -> Void
    private let prets: (Bool) -> Void
    private let plateau = Plateau()
    private var vues: [String: (etat: EtatChoix, vue: Hote)] = [:]
    private var haut: CGFloat = 0
    private var pose = false

    init(web: WKWebView, agir: @escaping (String, String) -> Void, prets: @escaping (Bool) -> Void) {
        self.web = web; self.agir = agir; self.prets = prets
        plateau.wantsLayer = true
        plateau.clipsToBounds = true
        plateau.appearance = NSAppearance(named: .darkAqua)
        web.addSubview(plateau)
    }
    func recommencer() { pose = false }
    func recevoir(_ m: [String: Any]) {
        guard let web else { return }
        let liste = (m["items"] as? [[String: Any]] ?? []).compactMap(Verre.init).filter { !$0.estRoue }
        if let c = m["cadre"] as? [NSNumber], c.count == 3 {
            plateau.frame = CGRect(x: c[0].doubleValue, y: 0, width: c[1].doubleValue, height: c[2].doubleValue)
        }
        if plateau.superview == nil { web.addSubview(plateau) }
        haut = CGFloat((m["haut"] as? NSNumber)?.doubleValue ?? 0)
        for id in vues.keys where !liste.contains(where: { $0.id == id }) { vues.removeValue(forKey: id)?.vue.removeFromSuperview() }
        for v in liste {
            if let e = vues[v.id] { e.etat.mettre(v) } else {
                let etat = EtatChoix(v) { [weak self] val in self?.agir(v.id, val) }
                let h = Hote(rootView: ChoixVerre(etat: etat))
                h.sizingOptions = []
                plateau.addSubview(h, positioned: v.fixe ? .above : .below, relativeTo: nil)   // la barre du haut passe devant
                vues[v.id] = (etat, h)
            }
        }
        placer()
        if !pose { pose = true; prets(true) }
    }
    func defiler(_ y: CGFloat) { haut = y; placer() }
    private func placer() {
        for (_, e) in vues {
            // la bulle dépasse un peu de la capsule quand on la touche
            let f = e.etat.verre.cadre.offsetBy(dx: 0, dy: e.etat.verre.fixe ? 0 : -haut).insetBy(dx: -ChoixVerre.marge, dy: -ChoixVerre.marge)
            if e.vue.frame != f { e.vue.frame = f }
        }
    }
}

#endif

@MainActor final class EtatChoix: ObservableObject {
    @Published private(set) var verre: Verre
    @Published var choisi: Int
    private(set) var images: [Dessin?]
    var gauche: Dessin? { verre.gauche.flatMap(Dessin.init(data:)) }
    var droite: Dessin? { verre.droite.flatMap(Dessin.init(data:)) }
    let agir: (String) -> Void
    init(_ v: Verre, agir: @escaping (String) -> Void) { verre = v; choisi = v.choisi; self.agir = agir; images = Self.lire(v) }
    func mettre(_ v: Verre) {
        guard v != verre else { return }
        if v.choix != verre.choix { images = Self.lire(v) }
        verre = v
        if choisi != v.choisi { choisi = v.choisi }
    }
    private static func lire(_ v: Verre) -> [Dessin?] {
        v.choix.map { c in c.image.flatMap(Dessin.init(data:)) }
    }
    func prendre(_ i: Int) {
        guard i != choisi || verre.fixe, verre.choix.indices.contains(i) else { return }
        choisi = i; verre.choisi = i
        agir(verre.choix[i].valeur)
    }
}

@available(iOS 26.0, macOS 26.0, *)
struct ChoixVerre: View {
    @ObservedObject var etat: EtatChoix
    static let marge: CGFloat = 16
    @State private var sim = Goutte()
    @State private var tic = 0
    @State private var glisse: CGFloat?
    @Environment(\.accessibilityReduceTransparency) private var sansTransparence
    @GestureState private var appuie = false

    var body: some View {
        GeometryReader { g in
            let w = g.size.width - 2 * Self.marge, h = g.size.height - 2 * Self.marge
            if w > 20, h > 10 {
                if etat.verre.fixe { barreDuHaut(w, h).padding(Self.marge) } else { barre(w, h).padding(Self.marge) }
            }
        }
    }
    /// Barre du haut (menu de côté fermé), comme celle d'Apple sur iPad : bouton du menu, onglets en mots, loupe
    private func barreDuHaut(_ w: CGFloat, _ h: CGFloat) -> some View {
        let c: CGFloat = 50
        return HStack(spacing: 0) {
            bouton(etat.gauche, "Afficher le menu", "menu", c, h)
            barre(w - 2 * c, h, fond: false).zIndex(1)
            bouton(etat.droite, "Rechercher", "chercher", c, h)
        }
        .background { pilule }
    }
    /// La pilule sous la bulle, en verre d'Apple elle aussi (une seule couche : une de plus la rendrait grise)
    @ViewBuilder private var pilule: some View {
        if sansTransparence { Capsule().fill(Color(red: 0.086, green: 0.149, blue: 0.259)) } else { Color.clear.glassEffect(.regular, in: Capsule()) }
    }
    private func bouton(_ d: Dessin?, _ nom: String, _ valeur: String, _ l: CGFloat, _ h: CGFloat) -> some View {
        Button { etat.agir(valeur) } label: {
            Group { if let d { image(d).renderingMode(.template).resizable().frame(width: 22, height: 22) } else { Color.clear } }
                .foregroundStyle(clair).frame(width: l, height: h).contentShape(Rectangle())
        }
        .buttonStyle(.plain).help(nom).accessibilityLabel(nom)
    }
    /// Verre d'Apple ; si « Réduire la transparence » est activé, il deviendrait un bloc noir : on dessine alors la bulle.
    @ViewBuilder private var goutte: some View {
        if sansTransparence {
            Capsule().fill(Color.white.opacity(0.1))
                .overlay(Capsule().strokeBorder(LinearGradient(colors: [.white.opacity(0.5), .white.opacity(0.12), .white.opacity(0.35)],
                                                               startPoint: .topLeading, endPoint: .bottomTrailing), lineWidth: 1))
        } else { Color.clear.glassEffect(.clear, in: Capsule()) }
    }
    private func image(_ d: Dessin) -> Image {
        #if os(macOS)
        Image(nsImage: d)
        #else
        Image(uiImage: d)
        #endif
    }
    private func elastique(_ d: CGFloat) -> CGFloat { 28 * (1 - exp(-d / 45)) }

    private func barre(_ w: CGFloat, _ h: CGFloat, fond: Bool = true) -> some View {
        let n = etat.verre.choix.count, b: CGFloat = 3
        let iw = (w - 2 * b) / CGFloat(n), maxX = iw * CGFloat(n - 1)
        let aucun = etat.choisi < 0 && glisse == nil
        let brut = glisse ?? CGFloat(max(0, etat.choisi)) * iw
        let x = brut < 0 ? -elastique(-brut) : (brut > maxX ? maxX + elastique(brut - maxX) : brut)
        let actif = appuie || glisse != nil
        let hRepos = h - 2 * b, hAppui = h + 9
        let bw = iw + (actif ? min(iw * 0.28, 26) : 0)
        let l = b + x + iw / 2 - bw / 2
        let cible = Goutte.Cible(l: l, r: l + bw, h: actif ? hAppui : hRepos, glisse: glisse != nil)
        let _ = tic
        return TimelineView(.animation(minimumInterval: nil, paused: sim.posee(cible))) { ctx in
            let d = sim.avancer(cible, ctx.date)
            let _ = sim.vientDeSePoser() ? DispatchQueue.main.async { tic &+= 1 } : ()
            let r = CGRect(x: d.l, y: h / 2 - d.h / 2, width: max(1, d.r - d.l), height: d.h)
            let k = min(1, max(0, (d.h - hRepos) / (hAppui - hRepos)))
            ZStack(alignment: .topLeading) {
                if !aucun {
                    ZStack {
                        Capsule().fill(Color.white.opacity(0.24 * (1 - k)))
                        if k > 0.01 { goutte.opacity(k) }
                    }
                    .frame(width: r.width, height: r.height).offset(x: r.minX, y: r.minY)
                }
                rangee(iw, h, b, colore: false)
                    .mask(alignment: .topLeading) { SaufBulle(rect: aucun ? .zero : r).fill(style: FillStyle(eoFill: true)) }
                if !aucun {
                    rangee(iw, h, b, colore: true, grossi: 1 + 0.05 * k)
                        .modifier(Lentille(rect: r, force: k, taille: CGSize(width: w, height: h)))
                        .mask(alignment: .topLeading) { Capsule().frame(width: r.width, height: r.height).offset(x: r.minX, y: r.minY) }
                        .allowsHitTesting(false).accessibilityHidden(true)
                }
            }
            .frame(width: w, height: h, alignment: .topLeading)
        }
        .background { if fond { pilule } }     // hors de l'animation : le verre n'est pas refait à chaque image
        .contentShape(Capsule())
        .gesture(DragGesture(minimumDistance: 0, coordinateSpace: .local)
            .updating($appuie) { _, s, _ in if !s { s = true } }
            .onChanged { g in if glisse != nil || abs(g.translation.width) > 6 { glisse = g.location.x - b - iw / 2 } }
            .onEnded { g in
                let p = glisse.map { $0 + iw / 2 } ?? g.location.x - b
                glisse = nil
                etat.prendre(min(n - 1, max(0, Int((p / iw).rounded(.down)))))
            })
    }
    private func rangee(_ iw: CGFloat, _ h: CGFloat, _ b: CGFloat, colore: Bool, grossi: CGFloat = 1) -> some View {
        let z = etat.verre.echelle
        return HStack(spacing: 0) {
            ForEach(Array(etat.verre.choix.enumerated()), id: \.offset) { i, c in
                Group {
                    if etat.images.indices.contains(i), let im = etat.images[i] {
                        image(im).renderingMode(.template).resizable().frame(width: 26 * z, height: 26 * z)
                    } else {
                        Text(c.nom).font(.system(size: 16 * z, weight: colore ? .semibold : .medium)).lineLimit(1).minimumScaleFactor(0.7)
                    }
                }
                .foregroundStyle(colore ? jaune : clair)
                .scaleEffect(grossi)
                .frame(width: iw, height: h)
                .contentShape(Rectangle())
                .help(c.nom)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(c.nom)
                .accessibilityAddTraits(etat.choisi == i ? [.isButton, .isSelected] : .isButton)
                .accessibilityAction { etat.prendre(i) }
            }
        }
        .padding(.horizontal, b)
    }
}

/// Tout sauf la bulle : les icônes normales ne se voient pas dessous
private struct SaufBulle: Shape {
    var rect: CGRect
    func path(in r: CGRect) -> Path {
        var p = Path(r.insetBy(dx: -300, dy: -300))
        if rect.width > 0 { p.addPath(Path(roundedRect: rect, cornerRadius: rect.height / 2, style: .continuous)) }
        return p
    }
}

/// Lentille invisible de Plume : déforme icônes et lettres près du bord de la bulle touchée.
/// Shader déjà compilé (Lentille.metallib, source Outils/Lentille.metal) : rien à installer dans Xcode.
private struct Lentille: ViewModifier {
    var rect: CGRect, force: CGFloat, taille: CGSize
    static let marge: CGFloat = 16
    // Un shader compilé ne vaut que pour son système
    #if os(macOS)
    private static let fichier = "Lentille"
    #elseif targetEnvironment(simulator)
    private static let fichier = "LentilleSim"
    #else
    private static let fichier = "LentilleIOS"
    #endif
    static let bibliotheque = Bundle.main.url(forResource: fichier, withExtension: "metallib").map { ShaderLibrary(url: $0) }
    func body(content: Content) -> some View {
        if let b = Self.bibliotheque {
            let v = [rect.minX + Self.marge, rect.minY + Self.marge, rect.width, rect.height, min(1, max(0, force))].map { Float($0) }
            content.padding(Self.marge)
                .layerEffect(Shader(function: ShaderFunction(library: b, name: "bulle"), arguments: [.floatArray(v)]),
                             maxSampleOffset: CGSize(width: 20, height: 20), isEnabled: force > 0.01)
                .padding(-Self.marge)
        } else { content }
    }
}

/// Goutte : deux bords à ressort (le bord de devant est le plus rapide) et une hauteur qui gonfle. Mêmes ressorts que Plume.
final class Goutte {
    struct Cible: Equatable { var l: CGFloat, r: CGFloat, h: CGFloat, glisse: Bool }
    private var l: CGFloat = .nan, r: CGFloat = .nan, h: CGFloat = .nan
    private var vl: CGFloat = 0, vr: CGFloat = 0, vh: CGFloat = 0
    private var avant: Date?
    private var finie = false
    func vientDeSePoser() -> Bool { defer { finie = false }; return finie }
    func posee(_ t: Cible) -> Bool {
        guard !l.isNaN else { return false }
        return abs(l - t.l) < 0.3 && abs(r - t.r) < 0.3 && abs(h - t.h) < 0.3 && abs(vl) + abs(vr) + abs(vh) < 2
    }
    func avancer(_ t: Cible, _ a: Date) -> (l: CGFloat, r: CGFloat, h: CGFloat) {
        if l.isNaN { l = t.l; r = t.r; h = t.h; avant = a; return (l, r, h) }
        var dt = CGFloat(a.timeIntervalSince(avant ?? a)); avant = a
        if dt <= 0 { return (l, r, h) }
        dt = min(dt, 1 / 30)
        let sens = (t.l + t.r) / 2 - (l + r) / 2
        let devant: (CGFloat, CGFloat) = t.glisse ? (320, 30) : (360, 32), derriere: (CGFloat, CGFloat) = t.glisse ? (170, 23) : (200, 25)
        let kl = sens > 0.5 ? derriere : devant, kr = sens < -0.5 ? derriere : devant
        let n = Int(ceil(dt * 240)), p = dt / CGFloat(n)
        for _ in 0..<n {
            vl += (kl.0 * (t.l - l) - kl.1 * vl) * p; l += vl * p
            vr += (kr.0 * (t.r - r) - kr.1 * vr) * p; r += vr * p
            vh += (300 * (t.h - h) - 20 * vh) * p; h += vh * p
        }
        if r - l < 8 { let m = (l + r) / 2; l = m - 4; r = m + 4 }
        if posee(t) { l = t.l; r = t.r; h = t.h; vl = 0; vr = 0; vh = 0; finie = true }
        return (l, r, h)
    }
}
#endif
