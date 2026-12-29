// Calendrier et Rappels d'Apple dans l'app (iPhone, iPad, Mac) avec EventKit.
// Info.plist : NSCalendarsFullAccessUsageDescription, NSRemindersFullAccessUsageDescription
// (« Pour afficher tes cours et tes révisions dans l'appli et en planifier de nouvelles. »)
import EventKit
import SwiftUI

// Lieu d'un événement : le champ Lieu, sinon le lieu de la carte, sinon une ligne « Salle… » ou « Lieu : … » des notes.
func lieuDe(_ e: EKEvent) -> String {
    for l in [e.location, e.structuredLocation?.title] {
        if let t = l?.trimmingCharacters(in: .whitespacesAndNewlines), !t.isEmpty { return t }
    }
    for ligne in (e.notes ?? "").components(separatedBy: .newlines) {
        let t = ligne.trimmingCharacters(in: .whitespaces), b = t.lowercased()
        if b.hasPrefix("salle") { return t }
        if b.hasPrefix("lieu"), let i = t.firstIndex(of: ":") {
            let v = t[t.index(after: i)...].trimmingCharacters(in: .whitespaces)
            if !v.isEmpty { return v }
        }
    }
    return ""
}

// EventKit ne donne pas les tags de Rappels : seuls les #mots écrits dans les notes du rappel sont lisibles.
func motsCles(_ notes: String?) -> String {
    (notes ?? "").components(separatedBy: .whitespacesAndNewlines)
        .filter { $0.count > 1 && $0.hasPrefix("#") && $0.dropFirst().first?.isLetter == true }
        .joined(separator: " ")
}

func dateDe(_ r: EKReminder) -> Date? {
    guard let c = r.dueDateComponents else { return nil }
    return (c.calendar ?? Calendar.current).date(from: c)
}

// Réglages (partagés avec les widgets par l'App Group)
enum CleOrga {
    static let calendrier = "orga.calendrier"        // où vont les révisions planifiées
    static let listeRappels = "orga.listeRappels"    // où vont les rappels ajoutés par l'appli
    static let listesAccueil = "orga.listesAccueil"  // listes de Rappels montrées sur l'Accueil
    static let encore = "orga.encore"              // calendrier où l'app Encore inscrit ses sessions de travail
    static let defaut = "Langue"                     // choix d'Estéban (24/12)
}
let reglagesOrga = UserDefaults(suiteName: "group.fr.prepa-mpsi") ?? .standard

@MainActor
final class Organisation: ObservableObject {
    let store = EKEventStore()
    @Published var evenements: [EKEvent] = []     // emploi du temps, colles, DS… (dès lundi)
    @Published var rappels: [EKReminder] = []     // rappels non terminés
    @Published var acces = false
    @Published var sessions: [EKEvent] = []      // sessions Encore des 35 derniers jours

    var accesRappels: Bool { EKEventStore.authorizationStatus(for: .reminder) == .fullAccess }

    // Demande l'accès complet (iOS 17 / macOS 14) aux deux apps.
    func demanderAcces() async {
        let cal = (try? await store.requestFullAccessToEvents()) ?? false
        _ = try? await store.requestFullAccessToReminders()   // refusé : le Calendrier marche quand même
        acces = cal
        if acces || accesRappels { await rafraichir() }
    }

    // Lundi de la semaine en cours : l'emploi du temps montre la semaine entière, jours passés compris.
    static var lundi: Date {
        var c = Calendar(identifier: .iso8601); c.timeZone = .current
        return c.dateInterval(of: .weekOfYear, for: .now)?.start ?? Calendar.current.startOfDay(for: .now)
    }

    // Quatre semaines à partir de lundi (pour retrouver le prochain jour de cours pendant les vacances), plus les rappels à faire.
    func rafraichir() async {
        let debut = Self.lundi
        let fin = Calendar.current.date(byAdding: .day, value: 28, to: debut)!
        evenements = store.events(matching: store.predicateForEvents(withStart: debut, end: fin, calendars: nil))
            .sorted { $0.startDate < $1.startDate }
        // Sessions de travail d'Encore (minuteur) : calendrier choisi dans Réglages, « Encore » par défaut.
        let nomEncore = reglagesOrga.string(forKey: CleOrga.encore) ?? "Encore"
        let calsEncore = store.calendars(for: .event).filter { $0.title == nomEncore }
        if calsEncore.isEmpty { sessions = [] } else {
            let d35 = Calendar.current.date(byAdding: .day, value: -35, to: debut)!
            sessions = store.events(matching: store.predicateForEvents(withStart: d35, end: .now, calendars: calsEncore))
        }
        guard accesRappels else { rappels = []; return }
        let p = store.predicateForIncompleteReminders(withDueDateStarting: nil, ending: nil, calendars: nil)
        rappels = await withCheckedContinuation { c in store.fetchReminders(matching: p) { c.resume(returning: $0 ?? []) } }
    }

    // Créneau libre : premier trou d'au moins `minutes` entre 8 h et 22 h ce jour-là.
    func creneauLibre(le jour: Date, minutes: Int) -> Date? {
        let cal = Calendar.current
        var t = cal.date(bySettingHour: 8, minute: 0, second: 0, of: jour)!
        let fin = cal.date(bySettingHour: 22, minute: 0, second: 0, of: jour)!
        let occupes = store.events(matching: store.predicateForEvents(withStart: t, end: fin, calendars: nil))
            .filter { !$0.isAllDay }.sorted { $0.startDate < $1.startDate }
        for e in occupes {
            if e.startDate.timeIntervalSince(t) >= Double(minutes * 60) { return t }
            t = max(t, e.endDate)
        }
        return fin.timeIntervalSince(t) >= Double(minutes * 60) ? t : nil
    }

    // Planifie une séance de révision d'un chapitre dans le calendrier « Révisions ».
    func planifier(titre: String, notes: String?, debut: Date, minutes: Int, lien: URL?) throws {
        let e = EKEvent(eventStore: store)
        e.title = titre
        e.notes = notes
        e.url = lien                                   // prepa://c-<id> rouvre le chapitre
        e.startDate = debut
        e.endDate = debut.addingTimeInterval(Double(minutes * 60))
        e.calendar = try calendrier(nom: reglagesOrga.string(forKey: CleOrga.calendrier) ?? CleOrga.defaut)
        // Pas d'alerte (demande d'Estéban).
        try store.save(e, span: .thisEvent)
    }

    // Ajoute un rappel dans la liste « Prépa » (erreur à revoir, DM à rendre…).
    func rappel(_ titre: String, pour date: Date?, note: String? = nil) throws {
        let r = EKReminder(eventStore: store)
        r.title = titre
        r.notes = note
        r.calendar = try liste(nom: reglagesOrga.string(forKey: CleOrga.listeRappels) ?? CleOrga.defaut)
        if let date {
            r.dueDateComponents = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: date)
            r.addAlarm(EKAlarm(absoluteDate: date))
        }
        try store.save(r, commit: true)
    }

    // Rappel quotidien (Réglages > Rappel quotidien), répété chaque jour.
    func rappelQuotidien(heure: Int, minute: Int) throws {
        let r = EKReminder(eventStore: store)
        r.title = "Réviser"
        r.calendar = try liste(nom: reglagesOrga.string(forKey: CleOrga.listeRappels) ?? CleOrga.defaut)
        var c = DateComponents(); c.hour = heure; c.minute = minute
        let jour = Calendar.current.nextDate(after: .now, matching: c, matchingPolicy: .nextTime)!
        r.dueDateComponents = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: jour)
        r.addAlarm(EKAlarm(absoluteDate: jour))
        r.addRecurrenceRule(EKRecurrenceRule(recurrenceWith: .daily, interval: 1, end: nil))
        try store.save(r, commit: true)
    }

    // Prochains événements (aperçu de l'Accueil) et rappels des listes choisies, groupés par liste.
    var prochains: [EKEvent] { Array(evenements.filter { $0.endDate > .now }.prefix(4)) }
    var rappelsParListe: [(String, [EKReminder])] {
        let choisies = reglagesOrga.stringArray(forKey: CleOrga.listesAccueil) ?? ["Devoirs", "À faire", "Programmer"]
        return choisies.compactMap { nom in
            let l = rappels.filter { $0.calendar.title == nom }
            return l.isEmpty ? nil : (nom, l.sorted { (dateDe($0) ?? .distantFuture) < (dateDe($1) ?? .distantFuture) })
        }
    }
    var nomsCalendriers: [String] { store.calendars(for: .event).filter { $0.allowsContentModifications }.map(\.title).sorted() }
    var nomsListes: [String] { store.calendars(for: .reminder).map(\.title).sorted() }

    func cocher(_ r: EKReminder) throws { r.isCompleted = true; try store.save(r, commit: true) }
    func cocher(id: String) throws {
        if let r = store.calendarItem(withIdentifier: id) as? EKReminder { try cocher(r) }
    }

    // Ce que l'interface (index.html) affiche : prochains événements, rappels des listes choisies, noms.
    func pourInterface() -> [String: Any] {
        func hex(_ c: CGColor?) -> String {
            guard let c, let comps = c.converted(to: CGColorSpace(name: CGColorSpace.sRGB)!, intent: .defaultIntent, options: nil)?.components, comps.count >= 3 else { return "#f2c14e" }
            return String(format: "#%02x%02x%02x", Int(comps[0] * 255), Int(comps[1] * 255), Int(comps[2] * 255))
        }
        let ms: (Date) -> Double = { $0.timeIntervalSince1970 * 1000 }
        let nomEncore = reglagesOrga.string(forKey: CleOrga.encore) ?? "Encore"
        let travail = sessions.filter { !$0.isAllDay }.map { e -> [String: Any] in ["d": ms(e.startDate), "f": ms(min(e.endDate, .now))] }
        let forme: (EKEvent) -> [String: Any] = { e in
            ["t": e.title ?? "", "d": ms(e.startDate), "f": ms(e.endDate), "j": e.isAllDay, "lieu": lieuDe(e), "c": hex(e.calendar.cgColor), "cal": e.calendar.title]
        }
        let montres = evenements.filter { $0.calendar.title != nomEncore }
        let ev = montres.filter { $0.endDate > .now }.prefix(60).map(forme)
        let semaines = montres.prefix(400).map(forme)
        var listes: [String: Any] = [:]
        for (nom, l) in rappelsParListe {
            listes[nom] = l.map { r -> [String: Any] in
                var o: [String: Any] = ["id": r.calendarItemIdentifier, "t": r.title ?? ""]
                if let d = dateDe(r) { o["d"] = ms(d) }
                let mots = motsCles(r.notes)
                if !mots.isEmpty { o["g"] = mots }
                return o
            }
        }
        let tous = store.calendars(for: .event).map(\.title).sorted()
        return ["evenements": ev, "semaines": semaines, "listes": listes, "calendriers": nomsCalendriers, "listesRappels": nomsListes, "tousCalendriers": tous, "travail": travail, "encore": nomEncore]
    }

    // Crée au besoin le calendrier « Révisions » et la liste « Prépa » (iCloud de préférence).
    private func calendrier(nom: String) throws -> EKCalendar { try trouverOuCreer(nom, type: .event) }
    private func liste(nom: String) throws -> EKCalendar { try trouverOuCreer(nom, type: .reminder) }
    private func trouverOuCreer(_ nom: String, type: EKEntityType) throws -> EKCalendar {
        if let c = store.calendars(for: type).first(where: { $0.title == nom && $0.allowsContentModifications }) { return c }
        let c = EKCalendar(for: type, eventStore: store)
        c.title = nom
        c.cgColor = CGColor(red: 0.949, green: 0.757, blue: 0.306, alpha: 1)   // or de la charte
        let defaut = type == .event ? store.defaultCalendarForNewEvents?.source : store.defaultCalendarForNewReminders()?.source
        c.source = store.sources.first { $0.sourceType == .calDAV && $0.title == "iCloud" } ?? defaut
        try store.saveCalendar(c, commit: true)
        return c
    }
}

