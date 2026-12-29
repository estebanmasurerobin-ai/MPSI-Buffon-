import SwiftUI
import WebKit
// Les choix à bulle de la page (réglages, matières, chapitres, langues, Scanner) et la roue des réglages, en Liquid Glass d'Apple.
// La page garde leur place et envoie leur position (message « verres », objet verres dans index.html) ; ici on pose le vrai verre dessus.
// iPhone et iPad : UISegmentedControl et UIButton. Mac : VerreMac.swift. Avant iOS 26 / macOS 26, la page dessine tout elle-même.
#if compiler(>=6.2)

struct Verre: Equatable {
    struct Choix: Equatable { var valeur: String; var nom: String; var image: Data? }
    var id: String
    var cadre: CGRect          // dans le contenu qui défile
    var echelle: CGFloat       // taille du texte, grand écran
    var choisi: Int
    var choix: [Choix]
    var estRoue: Bool { id == "roue" }

    init?(_ o: [String: Any]) {
        func n(_ k: String) -> CGFloat { CGFloat((o[k] as? NSNumber)?.doubleValue ?? 0) }
        guard let id = o["id"] as? String, let l = o["ops"] as? [[String: Any]], !l.isEmpty, n("w") > 0, n("h") > 0 else { return nil }
        self.id = id
        cadre = CGRect(x: n("x"), y: n("y"), width: n("w"), height: n("h"))
        echelle = n("z") > 0 ? n("z") : 1
        choisi = (o["sel"] as? NSNumber)?.intValue ?? -1
        choix = l.map { Choix(valeur: $0["v"] as? String ?? "", nom: $0["l"] as? String ?? "", image: ($0["img"] as? String).flatMap { $0.isEmpty ? nil : Data(base64Encoded: $0) }) }
    }
}

#if os(iOS)
import UIKit

private let jaune = UIColor(red: 0.949, green: 0.757, blue: 0.306, alpha: 1)
private let clair = UIColor(red: 0.953, green: 0.945, blue: 0.918, alpha: 1)

@available(iOS 26.0, *)
@MainActor final class Verres: NSObject {
    /// Posé au-dessus de la page, à côté de ses vues (dedans, ses gestes voleraient le doigt). Son origine suit le défilement.
    final class Plateau: UIView {
        var hautCache: CGFloat = 0     // sous la barre d'état, rien ne se touche
        override func hitTest(_ p: CGPoint, with e: UIEvent?) -> UIView? {
            guard p.y - bounds.minY > hautCache else { return nil }
            for v in subviews.reversed() where v.frame.contains(p) { return v.hitTest(convert(p, to: v), with: e) }
            return nil
        }
    }
    final class Voile: UIView {
        override class var layerClass: AnyClass { CAGradientLayer.self }
    }

    private weak var web: WKWebView?
    private let agir: (String, String) -> Void     // (id, valeur) vers la page
    private let prets: (Bool) -> Void
    private let plateau = Plateau()
    private let voile = Voile()
    private var vues: [String: UIView] = [:]
    private var poses: [String: Verre] = [:]
    private weak var zone: UIScrollView?
    private var suivi: NSKeyValueObservation?
    private var haut: CGFloat = 0
    private var pose = false

    init(web: WKWebView, agir: @escaping (String, String) -> Void, prets: @escaping (Bool) -> Void) {
        self.web = web; self.agir = agir; self.prets = prets
        super.init()
        plateau.overrideUserInterfaceStyle = .dark
        plateau.clipsToBounds = true
        web.addSubview(plateau)
        // Le fondu sous la barre d'état passe au-dessus des boutons, comme il passe au-dessus de la page
        voile.isUserInteractionEnabled = false
        let nuit = UIColor(red: 0.039, green: 0.086, blue: 0.157, alpha: 1), g = voile.layer as? CAGradientLayer
        g?.colors = [nuit.cgColor, nuit.cgColor, nuit.withAlphaComponent(0).cgColor]; g?.locations = [0, 0.78, 1]
        voile.isHidden = true
        voile.autoresizingMask = [.flexibleWidth]
        web.addSubview(voile)
    }

    func recevoir(_ m: [String: Any]) {
        guard let web else { return }
        let liste = (m["items"] as? [[String: Any]] ?? []).compactMap(Verre.init)
        let avecVoile = m["voile"] as? Bool ?? false
        voile.isHidden = !avecVoile
        voile.frame = CGRect(x: 0, y: 0, width: web.bounds.width, height: max(web.safeAreaInsets.top, 59) + 6)
        plateau.hautCache = avecVoile ? voile.frame.height : 0
        if let c = m["cadre"] as? [NSNumber], c.count == 3 {
            plateau.frame = CGRect(x: c[0].doubleValue, y: 0, width: c[1].doubleValue, height: c[2].doubleValue)
        }
        web.bringSubviewToFront(plateau)
        web.bringSubviewToFront(voile)
        haut = CGFloat((m["haut"] as? NSNumber)?.doubleValue ?? 0)
        UIView.performWithoutAnimation {
            for id in vues.keys where !liste.contains(where: { $0.id == id }) { vues.removeValue(forKey: id)?.removeFromSuperview(); poses[id] = nil }
            for v in liste { poser(v) }
        }
        suivre()
        if !pose { pose = true; prets(true) }
    }

    // MARK: Les boutons
    private func poser(_ v: Verre) {
        let avant = poses[v.id]
        poses[v.id] = v
        if avant?.choix != v.choix || avant?.echelle != v.echelle || vues[v.id] == nil {
            vues[v.id]?.removeFromSuperview()
            let n = v.estRoue ? roue(v) : segments(v)
            vues[v.id] = n
            plateau.addSubview(n)
        }
        guard let vue = vues[v.id] else { return }
        if vue.frame != v.cadre { vue.frame = v.cadre }
        if let s = vue as? UISegmentedControl, !s.isTracking, s.selectedSegmentIndex != v.choisi {
            s.selectedSegmentIndex = v.choisi >= 0 ? v.choisi : UISegmentedControl.noSegment
        }
    }
    private func image(_ d: Data?, _ cote: CGFloat) -> UIImage? {
        guard let d, let i = UIImage(data: d)?.cgImage else { return nil }
        return UIImage(cgImage: i, scale: CGFloat(i.width) / cote, orientation: .up).withRenderingMode(.alwaysTemplate)
    }
    private func segments(_ v: Verre) -> UISegmentedControl {
        let s = UISegmentedControl()
        for (i, c) in v.choix.enumerated() {
            if let im = image(c.image, 24 * v.echelle) {
                im.accessibilityLabel = c.nom
                s.insertSegment(with: im, at: i, animated: false)
            } else {
                s.insertSegment(withTitle: c.nom, at: i, animated: false)
            }
        }
        s.apportionsSegmentWidthsByContent = false
        s.setTitleTextAttributes([.foregroundColor: clair, .font: UIFont.systemFont(ofSize: 16 * v.echelle, weight: .medium)], for: .normal)
        s.setTitleTextAttributes([.foregroundColor: jaune, .font: UIFont.systemFont(ofSize: 16 * v.echelle, weight: .semibold)], for: .selected)
        s.selectedSegmentIndex = v.choisi >= 0 ? v.choisi : UISegmentedControl.noSegment
        let id = v.id, valeurs = v.choix.map(\.valeur)
        s.addAction(UIAction { [weak self] a in
            guard let s = a.sender as? UISegmentedControl, valeurs.indices.contains(s.selectedSegmentIndex) else { return }
            self?.poses[id]?.choisi = s.selectedSegmentIndex
            self?.agir(id, valeurs[s.selectedSegmentIndex])
        }, for: .valueChanged)
        return s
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
    private func chercherZone() -> UIScrollView? {
        guard let web else { return nil }
        var pile: [UIView] = web.scrollView.subviews, best: UIScrollView?
        while let v = pile.popLast() {
            if let s = v as? UIScrollView, s.bounds.height > web.bounds.height * 0.6, s.bounds.width * s.bounds.height > (best.map { $0.bounds.width * $0.bounds.height } ?? 0) { best = s }
            pile.append(contentsOf: v.subviews)
        }
        return best
    }
    private func suivre() {
        let z = chercherZone()
        if z !== zone || suivi == nil {
            zone = z
            suivi = z?.observe(\.contentOffset) { [weak self] s, _ in MainActor.assumeIsolated { self?.placer(s.contentOffset.y) } }
        }
        placer(z?.contentOffset.y ?? haut)
    }
    /// Défilement dit par la page : sert seulement tant que sa vue qui défile n'est pas trouvée
    func defiler(_ y: CGFloat) {
        haut = y
        if zone?.window == nil { suivre() }
    }
    private func placer(_ y: CGFloat) { if plateau.bounds.origin.y != y { plateau.bounds.origin.y = y } }
    /// Page rechargée : elle a oublié que les boutons sont là
    func recommencer() { pose = false }
}
#endif
#endif
