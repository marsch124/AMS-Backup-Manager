import Foundation

/// A your-word check as it stands today: what was said, when, and whether to ask again (0.6).
public struct WordStatus: Equatable, Sendable {
    /// nil: never said.
    public var answer: Bool?
    public var saidAt: Date?
    /// true: never said, or said too long ago: ask again.
    public var due: Bool
}

/// Rules for the Rescue page (0.6): your-word checks, the yearly drill, the yearly letter, key places, retiring a disk, Siri's answer.
public enum RescueRules {

    // MARK: Your word

    /// How many months a your-word answer holds before it is asked again.
    public static func months(_ key: WordCheck.Key) -> Int {
        MacChecks.askEvery(key)
    }

    public static func word(_ key: WordCheck.Key, in library: Library, now: Date) -> WordStatus {
        guard let w = library.wordChecks.first(where: { $0.id == key.rawValue }) else {
            return WordStatus(answer: nil, saidAt: nil, due: true)
        }
        return WordStatus(answer: w.sure ? w.answer : nil, saidAt: w.confirmedAt,
                          due: MacChecks.wordDue(w, everyMonths: months(key), now: now))
    }

    /// Stores a new answer for the key, replacing the old one.
    public static func say(_ key: WordCheck.Key, _ answer: Bool, now: Date, in library: inout Library) {
        library.wordChecks.removeAll { $0.id == key.rawValue }
        library.wordChecks.append(WordCheck(id: key.rawValue, confirmedAt: now, answer: answer))
        library.wordChecks.sort { $0.id < $1.id }
    }

    /// 0.7: "Not sure". Kept with its day, never as a Yes or a No; asked again at the next session.
    public static func notSure(_ key: WordCheck.Key, now: Date, in library: inout Library) {
        library.wordChecks.removeAll { $0.id == key.rawValue }
        library.wordChecks.append(WordCheck(id: key.rawValue, confirmedAt: now, answer: false, unsure: true))
        library.wordChecks.sort { $0.id < $1.id }
    }

    // MARK: Yearly folder drill

    public static func lastDrill(_ library: Library) -> RestoreTest? {
        library.restoreTests.filter { $0.folder == true }.max { $0.date < $1.date }
    }

    /// Due when no whole folder came back in the last 365 days.
    public static func drillDue(_ library: Library, now: Date) -> Bool {
        guard let last = lastDrill(library) else { return true }
        return Rules.days(from: last.date, to: now) >= 365
    }

    public static func nextDrill(_ library: Library) -> Date? {
        lastDrill(library).flatMap { Rules.calendar.date(byAdding: .day, value: 365, to: $0.date) }
    }

    /// The drill's result. Never "compared" unless the Mac compared the folders itself.
    public static func drillResult(copyID: UUID?, passed: Bool, now: Date) -> RestoreTest {
        RestoreTest(date: now, copyID: copyID, passed: passed, compared: false, folder: true)
    }

    // MARK: Yearly letter

    public static func letterDue(_ library: Library, now: Date) -> Bool {
        guard let made = library.letterMadeAt else { return true }
        return Rules.days(from: made, to: now) >= 365
    }

    // MARK: Where keys live

    public static let suggestedKeys = [
        "FileVault recovery key",
        "Apple Account recovery key or contact",
        "Backblaze private key",
        "Mirror box admin password",
        "Carbon Copy Cloner licence",
    ]

    public static let keyWarning = "Write only WHERE it is, never the key itself."
    public static let secretRefusal = "This looks like a key or a code, so it is not saved. Write only where it is kept, for example \"grey folder in the desk\"."

    /// true: the text looks like a key or a code itself (4 or more groups joined by dashes, or one long run of letters and digits).
    public static func looksLikeSecret(_ text: String) -> Bool {
        let groups = #"[A-Za-z0-9]{4,}(?:[-–][A-Za-z0-9]{4,}){3,}"#
        if text.range(of: groups, options: .regularExpression) != nil { return true }
        for word in text.split(whereSeparator: { $0.isWhitespace }) {
            let run = word.filter { $0.isLetter || $0.isNumber }
            if run.count >= 20, run.contains(where: \.isNumber), run.contains(where: \.isLetter), run.count == word.count { return true }
        }
        return false
    }

    // MARK: Retiring a disk

    /// The copy leaves the list (and stays gone on other devices); a short record of it is kept.
    public static func retire(_ copyID: UUID, erased: Bool, now: Date, in library: inout Library) {
        guard let copy = library.copies.first(where: { $0.id == copyID }) else { return }
        library.copies.removeAll { $0.id == copyID }
        if !library.removed.contains(copyID) { library.removed.append(copyID) }
        library.retired.append(RetiredDisk(name: copy.name, date: now, erased: erased))
    }

    // MARK: Care lines

    public static func careItems(_ library: Library, now: Date) -> [CareItem] {
        var items: [CareItem] = []
        if drillDue(library, now: now), library.copies.contains(where: { $0.setUp && $0.lastBackup != nil }) {
            items.append(CareItem(id: "drill", title: "Time for the yearly folder drill",
                                  detail: "Bring one whole folder back from a copy and count its files. It is on the Rescue page.",
                                  symbol: "folder.fill.badge.questionmark"))
        }
        if letterDue(library, now: now), Rules.calendar.component(.month, from: now) == 12 {
            items.append(CareItem(id: "letter", title: "Make this year's letter for \(library.settings.partnerName)",
                                  detail: "A short printed letter: what the backups are and where. It is on the Rescue page.",
                                  symbol: "envelope.fill"))
        }
        return items
    }

    // MARK: Words for paper and Siri

    /// "checked by the app" / "your word" / "no date known" — how sure a copy's date is.
    public static func evidenceWords(_ copy: BackupCopy) -> String {
        guard copy.lastBackup != nil else { return "no date known" }
        return copy.evidence == .app ? "checked by the app" : "your word"
    }

    /// The answer to "How are my backups?": the headline's sentence and the copy that needs you most.
    public static func siriAnswer(_ library: Library, now: Date) -> String {
        guard !library.copies.isEmpty else { return "No copies are set up yet. Open AMS Backup Manager to add them." }
        let head = Rules.headline(library, now: now)
        if head.health == .good { return "\(head.title). \(head.subtitle)." }
        let worst = library.copies.filter(\.setUp)
            .map { ($0, Rules.status(of: $0, now: now)) }
            .filter { $0.1.health != .good }
            .max { a, b in a.1.health != b.1.health ? a.1.health < b.1.health : (a.0.lastBackup ?? .distantPast) > (b.0.lastBackup ?? .distantPast) }
        if let (copy, status) = worst {
            return "\(head.title). \(copy.name) needs you most: \(status.health.word.lowercased()), \(status.text.lowercased())."
        }
        return "\(head.title). \(head.subtitle)."
    }
}
