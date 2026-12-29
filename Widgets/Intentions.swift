// Boutons interactifs (iOS 17, iPadOS 17, macOS 14) : réviser un mot sans ouvrir l'app.
import AppIntents
import WidgetKit

struct ReponseMot: AppIntent {
    static var title: LocalizedStringResource = "Réviser un mot"
    @Parameter(title: "Mot") var id: String
    @Parameter(title: "Je savais") var su: Bool
    init() {}
    init(id: String, su: Bool) { self.id = id; self.su = su }

    func perform() async throws -> some IntentResult {
        var i = Instantane.lire()
        i.motsDus.removeAll { $0.id == id }
        i.faitsAujourdhui += 1
        i.date = .now
        i.ecrire()
        // L'app relit la file « reponses.json » au lancement pour mettre à jour
        // la boîte de Leitner (box, due, err) puis synchroniser.
        Reponses.ajouter(id: id, su: su)
        return .result()
    }
}

enum Reponses {
    static func ajouter(id: String, su: Bool) {
        guard let u = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: groupeApp)?
            .appendingPathComponent("reponses.json") else { return }
        var l = (try? JSONDecoder().decode([[String: String]].self, from: Data(contentsOf: u))) ?? []
        l.append(["id": id, "su": su ? "1" : "0", "at": ISO8601DateFormatter().string(from: Date())])
        try? JSONEncoder().encode(l).write(to: u, options: .atomic)
    }
}
