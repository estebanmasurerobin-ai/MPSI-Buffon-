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
    /// Le haut de la page, à côté de la barre : on y prend la fenêtre pour la déplacer (la page, elle, garderait le glissé)
    final class Bande: NSView {
        override var isFlipped: Bool { true }
        override func acceptsFirstMouse(for e: NSEvent?) -> Bool { true }
        override func mouseDown(with e: NSEvent) {
            window?.isMovable = true
            if e.clickCount == 2 { window?.performZoom(nil) } else { window?.performDrag(with: e) }
        }
    }
    private let bande = Bande()
    private weak var web: WKWebView?
    private let agir: (String, String) -> Void
    private let prets: (Bool) -> Void
    private let plateau = Plateau()
    private var vues: [String: (etat: EtatChoix, vue: Hote)] = [:]
    private var haut: CGFloat = 0
    private var pose = false

    init(web: WKWebView, agir: @escaping (String, String) -> Void, prets: @escaping (Bool) -> Void) {
        self.web = web; self.agir = agir; self.prets = prets
        web.addSubview(bande)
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
        bande.isHidden = !(m["bande"] as? Bool ?? false)
        bande.frame = CGRect(x: 0, y: 0, width: web.bounds.width, height: 44)
        if plateau.superview == nil { web.addSubview(plateau) }
        haut = CGFloat((m["haut"] as? NSNumber)?.doubleValue ?? 0)
        for id in vues.keys where !liste.contains(where: { $0.id == id }) { vues.removeValue(forKey: id)?.vue.removeFromSuperview() }
        for v in liste {
            if let e = vues[v.id] { e.etat.mettre(v) } else {
                let etat = EtatChoix(v) { [weak self] val in self?.agir(v.id, val) }
                let h = Hote(rootView: ChoixVerre(etat: etat))
                h.sizingOptions = []
                h.safeAreaRegions = []      // sinon la zone de titre pousse la barre du haut hors de sa vue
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
    @Published var defile = false     // iPhone, iPad : le doigt fait défiler la page, il ne choisit rien
    private(set) var images: [Dessin?]
    var gauche: Dessin? { verre.gauche.flatMap(Dessin.init(data:)) }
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

/// Tailles de la barre du haut, différentes sur Mac (fine, comme les barres d'outils) et sur iPad. Les mêmes dans index.html (--hb, --hc1, --hf).
private enum Fine {
    #if os(macOS)
    static let bouton: CGFloat = 46, bord: CGFloat = 3, gonfle: CGFloat = 7, mot: CGFloat = 13
    #else
    static let bouton: CGFloat = 50, bord: CGFloat = 4, gonfle: CGFloat = 8, mot: CGFloat = 18
    #endif
    static let dessin: CGFloat = 0.56     // logos, par rapport à la hauteur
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
    /// Barre du haut (menu de côté fermé), comme celle d'Apple sur iPad : bouton du menu, onglets en mots, loupe où la bulle glisse aussi
    private func barreDuHaut(_ w: CGFloat, _ h: CGFloat) -> some View {
        let c1 = Fine.bouton
        return HStack(spacing: 0) {
            bouton(etat.gauche, "Afficher le menu", "menu", c1, h).zIndex(2)
            barre(w - c1, h, avant: c1).zIndex(1)     // la pilule passe sous le bouton ; la loupe est le dernier choix, la bulle y va
        }
        #if os(macOS)
        .background(FenetreFixe())
        #endif
    }
    /// La pilule sous la bulle, en verre d'Apple elle aussi (une seule couche : une de plus la rendrait grise). Son bord suit la bulle qui appuie.
    @ViewBuilder private func pilule(_ f: Pilule) -> some View {
        if sansTransparence { f.fill(Color(red: 0.086, green: 0.149, blue: 0.259)) } else { Color.clear.glassEffect(.regular, in: f) }
    }
    private func bouton(_ d: Dessin?, _ nom: String, _ valeur: String, _ l: CGFloat, _ h: CGFloat) -> some View {
        Button { etat.agir(valeur) } label: {
            Group { if let d { image(d).renderingMode(.template).resizable().frame(width: Fine.dessin * h, height: Fine.dessin * h) } else { Color.clear } }
                .frame(width: l, height: h).contentShape(Rectangle())
        }
        .buttonStyle(Eclaire(h: h)).help(nom).accessibilityLabel(nom)
    }
    /// Verre d'Apple ; si « Réduire la transparence » est activé, il deviendrait un bloc noir : on dessine alors la bulle.
    @ViewBuilder private func goutte(_ creux: Creux, _ k: CGFloat) -> some View {
        if sansTransparence {
            creux.fill(Color.white.opacity(0.1 * k))
                .overlay(Capsule(style: .circular).strokeBorder(LinearGradient(colors: [.white.opacity(0.5 * k), .white.opacity(0.12 * k), .white.opacity(0.35 * k)],
                                                                               startPoint: .topLeading, endPoint: .bottomTrailing), lineWidth: 1))
        } else {
            // le verre s'arrête au bord enfoncé de la pilule : au-dessus, en dessous et aux bouts, on voit la page dans l'épaisseur de la bulle
            Color.clear.glassEffect(.clear, in: creux).opacity(0.7 * k)
                .overlay(Capsule(style: .circular).stroke(Color.black.opacity(0.35 * k), lineWidth: 1))
                .overlay(Capsule(style: .circular).strokeBorder(LinearGradient(colors: [.white.opacity(0.42 * k), .white.opacity(0.1 * k), .white.opacity(0.1 * k), .white.opacity(0.42 * k)],
                                                                               startPoint: .top, endPoint: .bottom), lineWidth: 0.8))
        }
    }
    private func image(_ d: Dessin) -> Image {
        #if os(macOS)
        Image(nsImage: d)
        #else
        Image(uiImage: d)
        #endif
    }
    private func elastique(_ d: CGFloat) -> CGFloat { 28 * (1 - exp(-d / 45)) }

    private func barre(_ w: CGFloat, _ h: CGFloat, avant: CGFloat = 0) -> some View {
        let n = etat.verre.choix.count, fixe = etat.verre.fixe, b: CGFloat = fixe ? Fine.bord : 3
        let cases = largeurs(w - 2 * b), debuts = cases.indices.map { cases[..<$0].reduce(0, +) }, milieux = zip(debuts, cases).map { $0 + $1 / 2 }
        let aucun = etat.choisi < 0 && glisse == nil
        let premier = milieux[0], dernier = milieux[n - 1]
        let brut = glisse ?? milieux[min(n - 1, max(0, etat.choisi))]
        let x = brut < premier ? premier - elastique(premier - brut) : (brut > dernier ? dernier + elastique(brut - dernier) : brut)   // milieu de la bulle
        let iw = largeur(x, milieux, cases)
        let actif = !etat.defile && (appuie || glisse != nil)
        let hRepos = h - 2 * b, hAppui = h + (fixe ? Fine.gonfle : 8)
        let bw = iw + (actif ? min(iw * 0.28, fixe ? 18 : 26) : 0)
        let l = b + x - bw / 2
        // aux deux bouts, la bulle s'arrête au bord de la barre (le bout de la pilule ne se voit pas en double) et le dépasse un peu si on tire
        let gauche = etat.verre.fixe ? l : max(l, 0.35 * min(0, x - premier) - 1), droite = min(l + bw, w + 1 + 0.35 * max(0, x - dernier))
        let cible = Goutte.Cible(l: gauche, r: droite, h: actif ? hAppui : hRepos, glisse: glisse != nil)
        let _ = tic
        return TimelineView(.animation(minimumInterval: nil, paused: sim.posee(cible))) { ctx in
            let d = sim.avancer(cible, ctx.date)
            let _ = sim.vientDeSePoser() ? DispatchQueue.main.async { tic &+= 1 } : ()
            let r = CGRect(x: d.l, y: h / 2 - d.h / 2, width: max(1, d.r - d.l), height: d.h)
            let k = min(1, max(0, (d.h - hRepos) / (hAppui - hRepos)))
            ZStack(alignment: .topLeading) {
                pilule(Pilule(bulle: r.offsetBy(dx: avant, dy: 0), force: aucun ? 0 : 1)).frame(width: w + avant, height: h).offset(x: -avant)
                if !aucun {
                    ZStack {
                        // jamais deux couches séparées : en mouvement, le verre a une image d'écart et la bulle se verrait en double
                        let creux = Creux(pilule: CGRect(x: -avant - r.minX, y: -r.minY, width: w + avant, height: h))
                        let repos = creux.fill(Color.white.opacity(0.24 * (1 - k)))
                        if k > 0.01 { goutte(creux, k).overlay(repos) } else { repos }
                    }
                    .frame(width: r.width, height: r.height).offset(x: r.minX, y: r.minY)
                }
                rangee(cases, h, b, colore: false)
                    .mask(alignment: .topLeading) { SaufBulle(rect: aucun ? .zero : r).fill(style: FillStyle(eoFill: true)) }
                if !aucun {
                    rangee(cases, h, b, colore: true, grossi: 1 + 0.05 * k)
                        .modifier(Lentille(rect: r, force: k, taille: CGSize(width: w, height: h)))
                        .mask(alignment: .topLeading) { Capsule(style: .circular).frame(width: r.width, height: r.height).offset(x: r.minX, y: r.minY) }
                        .allowsHitTesting(false).accessibilityHidden(true)
                }
            }
            .frame(width: w, height: h, alignment: .topLeading)
        }
        .contentShape(Capsule())
        .gesture(DragGesture(minimumDistance: 0, coordinateSpace: .local)
            .updating($appuie) { _, s, _ in if !s { s = true } }
            .onChanged { g in
                if etat.defile { glisse = nil; return }
                if glisse != nil || abs(g.translation.width) > 6 { glisse = g.location.x - b }
            }
            .onEnded { g in
                if etat.defile { glisse = nil; return }
                if glisse == nil && abs(g.translation.height) > 10 { return }   // geste vertical : c'est un défilement, pas un choix
                let p = glisse ?? g.location.x - b
                glisse = nil
                etat.prendre(debuts.lastIndex { p >= $0 } ?? 0)
            })
    }
    /// Largeur de chaque case : celle de son mot dans la barre du haut (mesurée par la page), sinon toutes égales
    private func largeurs(_ total: CGFloat) -> [CGFloat] {
        let l = etat.verre.choix.map(\.largeur), s = l.reduce(0, +)
        return l.allSatisfy { $0 > 0 } ? l.map { $0 * total / s } : l.map { _ in total / CGFloat(l.count) }
    }
    /// Largeur de la bulle quand son milieu est en x : elle passe d'une case à l'autre
    private func largeur(_ x: CGFloat, _ milieux: [CGFloat], _ cases: [CGFloat]) -> CGFloat {
        guard let i = milieux.lastIndex(where: { x >= $0 }) else { return cases[0] }
        guard i + 1 < cases.count else { return cases[i] }
        return cases[i] + (cases[i + 1] - cases[i]) * (x - milieux[i]) / (milieux[i + 1] - milieux[i])
    }
    private func rangee(_ cases: [CGFloat], _ h: CGFloat, _ b: CGFloat, colore: Bool, grossi: CGFloat = 1) -> some View {
        let z = etat.verre.echelle, fixe = etat.verre.fixe
        return HStack(spacing: 0) {
            ForEach(Array(etat.verre.choix.enumerated()), id: \.offset) { i, c in
                Group {
                    if etat.images.indices.contains(i), let im = etat.images[i] {
                        image(im).renderingMode(.template).resizable().frame(width: fixe ? Fine.dessin * h : 26 * z, height: fixe ? Fine.dessin * h : 26 * z)
                    } else {
                        Text(c.nom).font(.system(size: fixe ? Fine.mot : 16 * z, weight: colore && !fixe ? .semibold : .medium)).lineLimit(1).minimumScaleFactor(0.7)
                    }
                }
                .foregroundStyle(colore ? jaune : clair)
                .scaleEffect(grossi)
                .frame(width: cases[i], height: h)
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

#if os(macOS)
/// La barre du haut est dans la zone de titre, où un glissé déplace la fenêtre : la fenêtre ne bouge plus tant que la souris est sur la barre
private struct FenetreFixe: NSViewRepresentable {
    func makeNSView(context: Context) -> Zone { Zone() }
    func updateNSView(_ v: Zone, context: Context) {}
    final class Zone: NSView {
        override var mouseDownCanMoveWindow: Bool { false }
        override func hitTest(_ p: NSPoint) -> NSView? { nil }
        override func updateTrackingAreas() {
            super.updateTrackingAreas()
            trackingAreas.forEach(removeTrackingArea)
            addTrackingArea(NSTrackingArea(rect: .zero, options: [.mouseEnteredAndExited, .mouseMoved, .activeAlways, .inVisibleRect], owner: self))
        }
        override func mouseEntered(with e: NSEvent) { window?.isMovable = false }
        override func mouseMoved(with e: NSEvent) { if window?.isMovable == true { window?.isMovable = false } }
        override func mouseExited(with e: NSEvent) { window?.isMovable = true }
        override func viewWillMove(toWindow w: NSWindow?) { if w !== window { window?.isMovable = true }; super.viewWillMove(toWindow: w) }
    }
}
#endif

/// Bouton de la barre du haut : une bulle claire et l'icône en jaune au survol, plus forte à l'appui
private struct Eclaire: ButtonStyle {
    var h: CGFloat
    func makeBody(configuration: Configuration) -> some View { Fond(etiquette: configuration.label, appuye: configuration.isPressed, h: h) }
    private struct Fond<E: View>: View {
        let etiquette: E, appuye: Bool, h: CGFloat
        @State private var dessus = false
        var body: some View {
            etiquette
                .foregroundStyle(dessus || appuye ? jaune : clair)
                .background { Capsule(style: .circular).fill(Color.white.opacity(appuye ? 0.34 : dessus ? 0.18 : 0)).padding(Fine.bord) }
                .onHover { dessus = $0 }
                .animation(.easeOut(duration: 0.12), value: dessus)
                .animation(.easeOut(duration: 0.12), value: appuye)
        }
    }
}

/// La pilule : une capsule droite, dont le bord s'enfonce à l'intérieur de la bulle qui appuie, comme sur la barre d'Apple
private struct Pilule: Shape {
    var bulle: CGRect, force: CGFloat
    func path(in r: CGRect) -> Path { tracer(de: r.minX, a: r.maxX, milieu: r.midY, rayon: r.height / 2) { bordPilule($0, r, bulle, force) } }
}
/// Le verre de la bulle touchée : seulement là où la bulle couvre la pilule. Entre les deux bords, bouts compris, on voit la page.
private struct Creux: Shape {
    var pilule: CGRect      // dans le repère de la bulle
    func path(in r: CGRect) -> Path {
        let R = r.height / 2
        return tracer(de: max(r.minX, pilule.minX), a: min(r.maxX, pilule.maxX), milieu: r.midY, rayon: R) { min(rond($0, r.minX, r.maxX, R), bordPilule($0, pilule, r, 1)) }
    }
}
/// Demi-hauteur d'une capsule de rayon c à l'abscisse x
private func rond(_ x: CGFloat, _ g: CGFloat, _ d: CGFloat, _ c: CGFloat) -> CGFloat {
    let e = min(x - g, d - x)
    return e >= c ? c : sqrt(max(0, c * c - (c - e) * (c - e)))
}
/// Demi-hauteur de la pilule, enfoncée sous la bulle : rien tant que la bulle ne dépasse pas de la pilule (R <= c)
private func bordPilule(_ x: CGFloat, _ p: CGRect, _ b: CGRect, _ force: CGFloat) -> CGFloat {
    let c = p.height / 2, R = b.height / 2, y = rond(x, p.minX, p.maxX, c)
    guard R > c else { return y }
    // un bout de la pilule couvert par la bulle reste enfoncé jusqu'au bout ; sinon les deux bords se rejoignent
    func couvert(_ depasse: CGFloat) -> CGFloat { 40 * min(1, max(0, 1 + depasse / 6)) }
    let d = min(x - b.minX + couvert(p.minX - b.minX), b.maxX - x + couvert(b.maxX - p.maxX))
    guard x > b.minX, x < b.maxX else { return y }
    let t = min(1, max(0, (d - R + sqrt(R * R - c * c)) / 14))      // 0 là où les deux bords se croisent
    return y * (1 - force * 0.12 * min(1, (R - c) / 4) * sin(.pi / 2 * t))
}
/// Contour symétrique, points resserrés aux deux bouts ronds
private func tracer(de g: CGFloat, a d: CGFloat, milieu m: CGFloat, rayon: CGFloat, _ bord: (CGFloat) -> CGFloat) -> Path {
    var p = Path()
    guard d - g > 1 else { return p }
    let c = min(rayon, (d - g) / 2)
    var xs: [CGFloat] = (0...30).map { g + c * (1 - cos(.pi / 2 * CGFloat($0) / 30)) }
    xs += stride(from: g + c + 1.5, to: d - c, by: 1.5)
    xs += (0...30).map { d - c * (1 - sin(.pi / 2 * CGFloat($0) / 30)) }
    p.move(to: CGPoint(x: g, y: m))
    for x in xs { p.addLine(to: CGPoint(x: x, y: m - bord(x))) }
    for x in xs.reversed() { p.addLine(to: CGPoint(x: x, y: m + bord(x))) }
    p.closeSubpath()
    return p
}

/// Tout sauf la bulle : les icônes normales ne se voient pas dessous
private struct SaufBulle: Shape {
    var rect: CGRect
    func path(in r: CGRect) -> Path {
        var p = Path(r.insetBy(dx: -300, dy: -300))
        if rect.width > 0 { p.addPath(Path(roundedRect: rect, cornerRadius: rect.height / 2, style: .circular)) }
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
