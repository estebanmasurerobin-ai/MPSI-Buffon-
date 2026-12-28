// Données partagées entre l'app et les widgets (App Group).
// L'app écrit un instantané à chaque changement, puis appelle
// WidgetCenter.shared.reloadAllTimelines().
import Foundation
import SwiftUI

let groupeApp = "group.fr.prepa-mpsi"

struct Mot: Codable, Hashable { var id: String; var langue: String; var mot: String; var fr: String }
struct Citation: Codable, Hashable { var texte: String; var auteur: String; var oeuvre: String }
struct Matiere: Codable, Hashable { var id: String; var nom: String; var faits: Int; var total: Int; var symbole: String }
struct Reprise: Codable, Hashable { var titre: String; var sousTitre: String; var lien: String }

struct Instantane: Codable {
    var date = Date()
    var faitsAujourdhui = 0
    var objectif = 5
    var serie = 0
    var motsDus: [Mot] = []
    var citationsDues = 0
    var erreursOuvertes = 0
    var chapitresARevoir = 0
    var citationDuJour: Citation? = nil
    var reprendre: Reprise? = nil
    var matieres: [Matiere] = []

    static let fichier = FileManager.default
        .containerURL(forSecurityApplicationGroupIdentifier: groupeApp)?
        .appendingPathComponent("widgets.json")

    static func lire() -> Instantane {
        guard let u = fichier, let d = try? Data(contentsOf: u),
              var i = try? JSONDecoder().decode(Instantane.self, from: d) else { return .vierge }
        if !Calendar.current.isDateInToday(i.date) { i.faitsAujourdhui = 0 }   // nouvelle journée
        return i
    }
    func ecrire() {
        guard let u = Instantane.fichier, let d = try? JSONEncoder().encode(self) else { return }
        try? d.write(to: u, options: .atomic)
    }
    var compte: String { objectif > 0 ? "\(faitsAujourdhui)/\(objectif)" : "\(faitsAujourdhui)" }
    var jours: String { serie > 1 ? "\(serie) jours d’affilée" : "\(serie) jour d’affilée" }
    var aFaire: Int { motsDus.count + citationsDues + erreursOuvertes + chapitresARevoir }

    // Appli jamais ouverte : les matières restent touchables, sans faux chiffres.
    static var vierge: Instantane {
        Instantane(matieres: exemple.matieres.map { Matiere(id: $0.id, nom: $0.nom, faits: 0, total: 0, symbole: $0.symbole) })
    }

    static let exemple = Instantane(
        faitsAujourdhui: 3, objectif: 5, serie: 12,
        motsDus: [Mot(id: "1", langue: "Anglais", mot: "to foster", fr: "favoriser, encourager"),
                  Mot(id: "2", langue: "Espagnol", mot: "el desarrollo", fr: "le développement")],
        citationsDues: 2, erreursOuvertes: 4, chapitresARevoir: 1,
        citationDuJour: Citation(texte: "Un chef-d’œuvre, c’est une victoire sur l’impossible.",
                                 auteur: "Zola", oeuvre: "L’Œuvre"),
        reprendre: Reprise(titre: "Réactions acido-basiques", sousTitre: "Chimie", lien: "prepa://c-p-C3"),
        matieres: [Matiere(id: "maths", nom: "Mathématiques", faits: 8, total: 30, symbole: "sum"),
                   Matiere(id: "physique", nom: "Physique", faits: 6, total: 26, symbole: "atom"),
                   Matiere(id: "chimie", nom: "Chimie", faits: 2, total: 9, symbole: "flask"),
                   Matiere(id: "info", nom: "Informatique", faits: 4, total: 14, symbole: "chevron.left.forwardslash.chevron.right"),
                   Matiere(id: "si", nom: "Sciences de l’ingénieur", faits: 3, total: 11, symbole: "gearshape.2"),
                   Matiere(id: "francais", nom: "Français-philo", faits: 0, total: 0, symbole: "text.quote"),
                   Matiere(id: "l-anglais", nom: "Anglais", faits: 0, total: 0, symbole: "globe.europe.africa"),
                   Matiere(id: "l-espagnol", nom: "Espagnol", faits: 0, total: 0, symbole: "globe.americas")])
}

// Charte « Bleu nuit »
enum Charte {
    static let nuit = Color(red: 0.039, green: 0.086, blue: 0.157)   // #0a1628
    static let carte = Color(red: 0.059, green: 0.122, blue: 0.220)  // #0f1f38
    static let or = Color(red: 0.949, green: 0.757, blue: 0.306)     // #f2c14e
    static let encre = Color(red: 0.953, green: 0.945, blue: 0.918)  // #f3f1ea
    static let gris = Color(red: 0.557, green: 0.608, blue: 0.706)   // #8e9bb4
    static func titre(_ t: CGFloat) -> Font { .custom("Fraunces", size: t).weight(.medium) }
}
