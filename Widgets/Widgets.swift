// Prépa MPSI, widgets pour iPhone, iPad et Mac (WidgetKit, iOS 17 / macOS 14).
import WidgetKit
import SwiftUI
import AppIntents

struct Entree: TimelineEntry { let date: Date; let d: Instantane }

struct Source: TimelineProvider {
    func placeholder(in c: Context) -> Entree { Entree(date: .now, d: .exemple) }
    func getSnapshot(in c: Context, completion: @escaping (Entree) -> Void) {
        completion(Entree(date: .now, d: c.isPreview ? .exemple : .lire()))
    }
    func getTimeline(in c: Context, completion: @escaping (Timeline<Entree>) -> Void) {
        // Rafraîchi par l'app à chaque changement, et à minuit pour la nouvelle journée.
        let minuit = Calendar.current.startOfDay(for: .now.addingTimeInterval(86_400))
        completion(Timeline(entries: [Entree(date: .now, d: .lire())], policy: .after(minuit)))
    }
}

// MARK: 1. Aujourd'hui
struct VueAujourdhui: View {
    @Environment(\.widgetFamily) var famille
    let d: Instantane
    var progres: Double { d.objectif == 0 ? 0 : min(1, Double(d.faitsAujourdhui) / Double(d.objectif)) }

    var body: some View {
        switch Forme(famille) {
        case .rond:
            if d.objectif > 0 { JaugeRonde(valeur: progres, texte: "\(d.faitsAujourdhui)") }
            else { FondRond { Text("\(d.faitsAujourdhui)").font(.title2.weight(.semibold)) } }
        case .ligne:
            Text("◆ \(d.compte) · \(d.serie) j")
        case .rect:
            VStack(alignment: .leading) {
                Text("Prépa MPSI").font(.headline)
                Text("\(d.compte) aujourd’hui")
                Text("\(d.aFaire) à faire · \(d.serie) j d’affilée").foregroundStyle(.secondary)
            }
        case .petit:
            VStack(alignment: .leading, spacing: 6) {
                Etiquette("AUJOURD’HUI")
                HStack(alignment: .firstTextBaseline, spacing: 2) {
                    Text("\(d.faitsAujourdhui)").font(Charte.titre(40)).foregroundStyle(Charte.or)
                    if d.objectif > 0 { Text("/\(d.objectif)").font(Charte.titre(18)).foregroundStyle(Charte.gris) }
                }
                if d.objectif > 0 { Barre(p: progres) }
                Spacer(minLength: 0)
                Text(d.jours).font(.caption).foregroundStyle(Charte.gris)
            }
        default: // medium, large, extraLarge (iPad, Mac)
            HStack(spacing: 18) {
                VStack(alignment: .leading, spacing: 6) {
                    Etiquette("AUJOURD’HUI")
                    HStack(alignment: .firstTextBaseline, spacing: 2) {
                        Text("\(d.faitsAujourdhui)").font(Charte.titre(44)).foregroundStyle(Charte.or)
                        if d.objectif > 0 { Text("/\(d.objectif)").font(Charte.titre(20)).foregroundStyle(Charte.gris) }
                    }
                    if d.objectif > 0 { Barre(p: progres) }
                    Spacer(minLength: 0)
                    Text(d.jours).font(.caption).foregroundStyle(Charte.gris)
                }
                VStack(alignment: .leading, spacing: 7) {
                    Etiquette("À FAIRE")
                    Ligne("Vocabulaire", d.motsDus.count, "prepa://langues")
                    Ligne("Citations", d.citationsDues, "prepa://francais")
                    Ligne("Erreurs", d.erreursOuvertes, "prepa://erreurs")
                    Ligne("Chapitres", d.chapitresARevoir, "prepa://matieres")
                }
            }
        }
    }
}

// MARK: 2. Vocabulaire (interactif)
struct VueVocab: View {
    @Environment(\.widgetFamily) var famille
    let d: Instantane
    var body: some View {
        if let m = d.motsDus.first {
            if Forme(famille) == .rect {
                VStack(alignment: .leading) {
                    Text(m.mot).font(.headline)
                    Text(m.fr).foregroundStyle(.secondary)
                }
            } else {
                VStack(alignment: .leading, spacing: 6) {
                    Etiquette(famille == .systemSmall ? m.langue.uppercased() : "\(m.langue.uppercased()) · \(d.motsDus.count) À RÉVISER")
                    Text(m.mot).font(Charte.titre(famille == .systemSmall ? 22 : 26)).foregroundStyle(Charte.encre)
                        .minimumScaleFactor(0.6).lineLimit(2)
                    Text(m.fr).font(.subheadline).foregroundStyle(Charte.gris).lineLimit(2)
                        .privacySensitive()
                    Spacer(minLength: 0)
                    HStack(spacing: 8) {
                        Button(intent: ReponseMot(id: m.id, su: false)) { Text("À revoir").frame(maxWidth: .infinity) }
                            .tint(Charte.gris)
                        Button(intent: ReponseMot(id: m.id, su: true)) { Text("Je savais").frame(maxWidth: .infinity) }
                            .tint(Charte.or)
                    }.font(.caption.weight(.semibold)).buttonStyle(.borderedProminent).foregroundStyle(Charte.nuit)
                }
            }
        } else {
            Vide(t: "Vocabulaire à jour", s: "Aucun mot à réviser aujourd’hui.")
        }
    }
}

// MARK: 3. Citation du jour
struct VueCitation: View {
    @Environment(\.widgetFamily) var famille
    let d: Instantane
    var body: some View {
        if let c = d.citationDuJour {
            if Forme(famille) == .rect {
                VStack(alignment: .leading) {
                    Text("« \(c.texte) »").lineLimit(2)
                    Text(c.auteur).foregroundStyle(.secondary)
                }
            } else {
                VStack(alignment: .leading, spacing: 8) {
                    Etiquette("CITATION DU JOUR")
                    Text("« \(c.texte) »").font(Charte.titre(famille == .systemLarge ? 26 : 18))
                        .foregroundStyle(Charte.encre).minimumScaleFactor(0.7)
                    Spacer(minLength: 0)
                    Text("\(c.auteur), \(c.oeuvre)").font(.caption).foregroundStyle(Charte.or)
                }
            }
        } else { Vide(t: "Pas de citation", s: "Ajoute-en avec le Scanner.") }
    }
}

// MARK: 4. Reprendre
struct VueReprendre: View {
    let d: Instantane
    var body: some View {
        if let r = d.reprendre {
            VStack(alignment: .leading, spacing: 6) {
                Etiquette("REPRENDRE")
                Text(r.titre).font(Charte.titre(20)).foregroundStyle(Charte.encre).lineLimit(3)
                Text(r.sousTitre).font(.caption).foregroundStyle(Charte.gris)
                Spacer(minLength: 0)
                HStack { Spacer(); Image(systemName: "arrow.right.circle.fill").font(.title2).foregroundStyle(Charte.or) }
            }.widgetURL(URL(string: r.lien))
        } else { Vide(t: "Rien à reprendre", s: "Ouvre un chapitre pour commencer.") }
    }
}

// MARK: Petits éléments
struct Etiquette: View {
    let t: String; init(_ t: String) { self.t = t }
    var body: some View { Text(t).font(.caption2.weight(.semibold)).kerning(1.2).foregroundStyle(Charte.or) }
}
struct Barre: View {
    let p: Double
    var body: some View {
        GeometryReader { g in
            ZStack(alignment: .leading) {
                Capsule().fill(Charte.gris.opacity(0.25))
                Capsule().fill(Charte.or).frame(width: g.size.width * p)
            }
        }.frame(height: 4)
    }
}
struct Ligne: View {
    let t: String; let n: Int; let lien: String
    init(_ t: String, _ n: Int, _ lien: String) { self.t = t; self.n = n; self.lien = lien }
    var body: some View {
        Link(destination: URL(string: lien)!) {
            HStack {
                Text(t).font(.subheadline).foregroundStyle(Charte.encre)
                Spacer()
                Text("\(n)").font(Charte.titre(16)).foregroundStyle(n > 0 ? Charte.or : Charte.gris)
            }
        }
    }
}
struct Vide: View {
    let t: String; let s: String
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(t).font(Charte.titre(18)).foregroundStyle(Charte.encre)
            Text(s).font(.caption).foregroundStyle(Charte.gris)
        }.frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
    }
}
struct Fond: ViewModifier {
    func body(content: Content) -> some View {
        content.containerBackground(for: .widget) {
            #if os(macOS)
            Charte.nuit      // Mac : couleurs unies
            #else
            LinearGradient(colors: [Charte.carte, Charte.nuit], startPoint: .top, endPoint: .bottom)
            #endif
        }
    }
}

// MARK: Déclarations
struct WidgetAujourdhui: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "aujourdhui", provider: Source()) { e in
            VueAujourdhui(d: e.d).modifier(Fond()).widgetURL(URL(string: "prepa://accueil"))
        }
        .configurationDisplayName("Aujourd’hui")
        .description("Tes activités du jour, ta série et ce qu’il reste à faire.")
        .supportedFamilies(familles([.systemSmall, .systemMedium, .systemLarge, .systemExtraLarge],
                                    verrou: [.rond, .rect, .ligne]))
    }
}
struct WidgetVocab: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "vocab", provider: Source()) { e in
            VueVocab(d: e.d).modifier(Fond()).widgetURL(URL(string: "prepa://langues"))
        }
        .configurationDisplayName("Vocabulaire")
        .description("Révise un mot sans ouvrir l’appli.")
        .supportedFamilies(familles([.systemSmall, .systemMedium], verrou: [.rect]))
    }
}
struct WidgetCitation: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "citation", provider: Source()) { e in
            VueCitation(d: e.d).modifier(Fond()).widgetURL(URL(string: "prepa://francais"))
        }
        .configurationDisplayName("Citation du jour")
        .description("Une citation de ton thème de français-philo.")
        .supportedFamilies(familles([.systemMedium, .systemLarge], verrou: [.rect]))
    }
}
struct WidgetReprendre: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "reprendre", provider: Source()) { e in
            VueReprendre(d: e.d).modifier(Fond())
        }
        .configurationDisplayName("Reprendre")
        .description("Le dernier document ou chapitre ouvert.")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}


// MARK: 5. Matière (au choix) et raccourcis vers les matières
enum MatiereChoisie: String, AppEnum {
    case maths, physique, chimie, info, si, francais, anglais = "l-anglais", espagnol = "l-espagnol"
    static var typeDisplayRepresentation: TypeDisplayRepresentation = "Matière"
    static var caseDisplayRepresentations: [MatiereChoisie: DisplayRepresentation] = [
        .maths: "Mathématiques", .physique: "Physique", .chimie: "Chimie", .info: "Informatique",
        .si: "Sciences de l’ingénieur", .francais: "Français-philo", .anglais: "Anglais", .espagnol: "Espagnol"]
}
struct ChoixMatiere: WidgetConfigurationIntent {
    static var title: LocalizedStringResource = "Matière"
    @Parameter(title: "Matière", default: .maths) var matiere: MatiereChoisie
}
struct EntreeMatiere: TimelineEntry { let date: Date; let d: Instantane; let id: String }
struct SourceMatiere: AppIntentTimelineProvider {
    func placeholder(in c: Context) -> EntreeMatiere { EntreeMatiere(date: .now, d: .exemple, id: "maths") }
    func snapshot(for i: ChoixMatiere, in c: Context) async -> EntreeMatiere {
        EntreeMatiere(date: .now, d: c.isPreview ? .exemple : .lire(), id: i.matiere.rawValue)
    }
    func timeline(for i: ChoixMatiere, in c: Context) async -> Timeline<EntreeMatiere> {
        Timeline(entries: [EntreeMatiere(date: .now, d: .lire(), id: i.matiere.rawValue)], policy: .never)
    }
}
func lienMatiere(_ id: String) -> URL {
    URL(string: id == "francais" || id.hasPrefix("l-") ? "prepa://\(id)" : "prepa://s-\(id)")!
}
struct VueMatiere: View {
    @Environment(\.widgetFamily) var famille
    let d: Instantane; let id: String
    var body: some View {
        let m = d.matieres.first { $0.id == id } ?? Matiere(id: id, nom: id.capitalized, faits: 0, total: 0, symbole: "book")
        if Forme(famille) == .rond {
            FondRond { LogoMatiere(m.symbole, 22) }
        } else {
            VStack(alignment: .leading, spacing: 6) {
                LogoMatiere(m.symbole, 18).foregroundStyle(Charte.or).frame(width: 40, height: 40).overlay(Circle().stroke(Charte.or.opacity(0.45), lineWidth: 1))
                Spacer(minLength: 0)
                Text(m.nom).font(Charte.titre(22)).foregroundStyle(Charte.encre).minimumScaleFactor(0.6).lineLimit(2)
                if m.total > 0 {
                    Text("\(m.faits) / \(m.total) chapitres faits").font(.caption).foregroundStyle(Charte.gris)
                    Barre(p: Double(m.faits) / Double(m.total))
                }
            }
        }
    }
}
/// Les huit matières, chacune dans sa case qui ouvre sa page.
struct VueToutesMatieres: View {
    @Environment(\.widgetFamily) var famille
    let d: Instantane
    var body: some View { GrilleMatieres(matieres: d.matieres, large: famille != .systemMedium) }
}
struct GrilleMatieres: View {
    let matieres: [Matiere]; let large: Bool
    var body: some View {
        let colonnes = large ? 2 : 4
        let liste = Array(matieres.prefix(8))
        VStack(spacing: 8) {
            ForEach(Array(stride(from: 0, to: liste.count, by: colonnes)), id: \.self) { debut in
                HStack(spacing: 8) {
                    ForEach(liste[debut..<min(debut + colonnes, liste.count)], id: \.id) { m in
                        Link(destination: lienMatiere(m.id)) { large ? AnyView(grande(m)) : AnyView(petite(m)) }
                    }
                }
            }
        }
    }
    private func petite(_ m: Matiere) -> some View {
        VStack(spacing: 5) {
            LogoMatiere(m.symbole, 19).foregroundStyle(Charte.or).frame(height: 26)
            Text(court(m)).font(.system(size: 10, weight: .medium)).foregroundStyle(Charte.encre).lineLimit(1).minimumScaleFactor(0.55)
        }
        .padding(.horizontal, 2)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Charte.encre.opacity(0.07), in: RoundedRectangle(cornerRadius: 12))
        .contentShape(Rectangle())
    }
    private func grande(_ m: Matiere) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 8) {
                LogoMatiere(m.symbole, 18).foregroundStyle(Charte.or).frame(width: 28, height: 26)
                Spacer(minLength: 0)
                if m.total > 0 { Text("\(m.faits)/\(m.total)").font(.caption2).foregroundStyle(Charte.gris) }
            }
            Text(court(m)).font(Charte.titre(17)).foregroundStyle(Charte.encre).lineLimit(1).minimumScaleFactor(0.6)
        }
        .padding(.horizontal, 12)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .background(Charte.encre.opacity(0.07), in: RoundedRectangle(cornerRadius: 14))
        .contentShape(Rectangle())
    }
    private func court(_ m: Matiere) -> String {
        if m.id == "si" { return "SI" }
        return m.id == "francais" ? "Français" : m.nom
    }
}
struct WidgetMatiere: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: "matiere", intent: ChoixMatiere.self, provider: SourceMatiere()) { e in
            VueMatiere(d: e.d, id: e.id).modifier(Fond()).widgetURL(lienMatiere(e.id))
        }
        .configurationDisplayName("Une matière")
        .description("Ouvre directement la matière de ton choix.")
        .supportedFamilies(familles([.systemSmall], verrou: [.rond]))
    }
}
struct WidgetMatieres: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "matieres", provider: Source()) { e in
            VueToutesMatieres(d: e.d).modifier(Fond()).widgetURL(URL(string: "prepa://matieres"))
        }
        .configurationDisplayName("Matières")
        .description("Toutes tes matières à portée de doigt.")
        .supportedFamilies([.systemMedium, .systemLarge])
    }
}

// Éléments de l'écran verrouillé, seulement sur iPhone et iPad.
struct JaugeRonde: View {
    let valeur: Double; let texte: String
    var body: some View {
        #if os(iOS)
        Gauge(value: valeur) { Text("◆") } currentValueLabel: { Text(texte) }
            .gaugeStyle(.accessoryCircularCapacity)
        #else
        Text(texte)
        #endif
    }
}
struct FondRond<C: View>: View {
    @ViewBuilder let contenu: () -> C
    var body: some View {
        #if os(iOS)
        ZStack { AccessoryWidgetBackground(); contenu() }
        #else
        contenu()
        #endif
    }
}

// L'écran verrouillé n'existe pas sur Mac : les tailles « accessory » n'y sont pas déclarées du tout.
enum Forme: Equatable {
    case rond, rect, ligne, petit, autre
    init(_ f: WidgetFamily) {
        #if os(iOS)
        switch f {
        case .accessoryCircular: self = .rond
        case .accessoryRectangular: self = .rect
        case .accessoryInline: self = .ligne
        case .systemSmall: self = .petit
        default: self = .autre
        }
        #else
        self = f == .systemSmall ? .petit : .autre
        #endif
    }
}

func familles(_ base: [WidgetFamily], verrou: [Forme]) -> [WidgetFamily] {
    #if os(iOS)
    return base + verrou.compactMap { f -> WidgetFamily? in
        switch f {
        case .rond: return .accessoryCircular
        case .rect: return .accessoryRectangular
        case .ligne: return .accessoryInline
        default: return nil
        }
    }
    #else
    return base
    #endif
}

@main
struct PrepaWidgets: WidgetBundle {
    var body: some Widget {
        WidgetAujourdhui()
        WidgetVocab()
        WidgetCitation()
        WidgetReprendre()
        WidgetMatiere()
        WidgetMatieres()
    }
}

/// Logo d'une matière : le Σ de l'appli pour les maths, un symbole d'Apple pour les autres
private struct LogoMatiere: View {
    let symbole: String, taille: CGFloat
    init(_ s: String, _ t: CGFloat) { symbole = s; taille = t }
    var body: some View {
        if symbole == "sum" { Image("Sigma").renderingMode(.template).resizable().scaledToFit().frame(width: 1.25 * taille, height: 1.25 * taille) }
        else { Image(systemName: symbole).font(.system(size: taille, weight: .light)) }
    }
}
