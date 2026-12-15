import Foundation
#if canImport(Security)
import Security
#endif

/// A few hundred bytes the app leaves for the home-screen widget. Only counts, words and dates: never a name or a path.
/// The widget works out each copy's health for the day it draws (`Copy.health(on:)`), so the count stays honest as time passes.
public struct WidgetSnapshot: Codable, Equatable, Sendable {
    public struct Copy: Codable, Equatable, Sendable {
        /// Colour key: "mirrorBox", "swapDisk", "swapDiskWork", "clone", "internet".
        public var key: String
        public var setUp: Bool
        /// A date the app cannot rely on (the Mac cannot read Time Machine) is sent as nil: it counts as not fresh.
        public var lastBackup: Date?
        public var goodDays: Int
        public var soonDays: Int
        /// true: the newest run of this copy reported a problem. It can then never count as fresh.
        public var failed: Bool?
        public init(key: String, setUp: Bool, lastBackup: Date?, goodDays: Int, soonDays: Int, failed: Bool = false) {
            self.key = key; self.setUp = setUp; self.lastBackup = lastBackup; self.goodDays = goodDays; self.soonDays = soonDays; self.failed = failed
        }

        /// Not set up or no date: not known. Otherwise the same day count and limits as the Today page.
        public func health(on date: Date) -> Health {
            guard setUp, let lastBackup else { return .unknown }
            let h = Limits(good: goodDays, soon: soonDays).health(days: Rules.days(from: lastBackup, to: date))
            return failed == true && h == .good ? .soon : h
        }

        /// The moments after `date` when this copy turns amber and then red.
        public func changes(after date: Date) -> [Date] {
            guard setUp, let lastBackup else { return [] }
            return [goodDays, soonDays].compactMap { Rules.calendar.date(byAdding: .day, value: $0 + 1, to: lastBackup) }.filter { $0 > date }
        }
    }

    public var writtenAt: Date
    public var fresh: Int
    public var total: Int
    public var title: String
    public var sentence: String
    public var nextSession: Date?
    public var copies: [Copy]
    /// 0.7: the newest copy's date and his limit, for "If the Mac died now" (worked out for the day the widget draws).
    public var newest: Date?
    public var limitDays: Int?

    public init(writtenAt: Date, fresh: Int, total: Int, title: String, sentence: String, nextSession: Date?, copies: [Copy],
                newest: Date? = nil, limitDays: Int? = nil) {
        self.writtenAt = writtenAt; self.fresh = fresh; self.total = total; self.title = title; self.sentence = sentence
        self.nextSession = nextSession; self.copies = copies; self.newest = newest; self.limitDays = limitDays
    }

    /// "Your newest copy is 9 days old; your limit is 7 days." for `date`. Nil from an older app that did not send it.
    public func lossText(on date: Date) -> String? {
        guard let limitDays else { return nil }
        return Rules.lossWords(newest: newest, limit: limitDays, now: date).text
    }

    /// Same rules and words as the Today page: Rules.headline / Rules.status, a copy not set up or without a date is not fresh.
    public static func make(library lib: Library, now: Date) -> WidgetSnapshot {
        func blind(_ c: BackupCopy) -> Bool { c.tool == .timeMachine && c.evidence == .app && lib.macReport?.canReadTimeMachine == false }
        let head = Rules.headline(lib, now: now)
        let total = lib.copies.count
        let fresh = lib.copies.filter { $0.setUp && !blind($0) && Rules.status(of: $0, now: now).health == .good }.count
        let copies = lib.copies.map { c -> Copy in
            let key = c.kind == .swapDisk && c.place == .work ? "swapDiskWork" : c.kind.rawValue
            let limits = Limits.for(c.kind)
            return Copy(key: key, setUp: c.setUp && !blind(c), lastBackup: c.lastBackup, goodDays: limits.good, soonDays: limits.soon,
                        failed: c.lastFailure.map { $0 > (c.lastBackup ?? .distantPast) } ?? false)
        }
        let next = Rules.nextSession(after: now, day: lib.settings.sessionDay, hour: lib.settings.sessionHour)
        var title: String, sentence: String
        if total == 0 {
            title = "Welcome"; sentence = "Add your first copy to begin."
        } else if !lib.copies.contains(where: { $0.setUp && $0.lastBackup != nil }) {
            title = "Let's set things up"; sentence = "Tap a copy in the app and tell it about it."
        } else if head.health == .good && fresh == total && !Rules.lossLine(lib, now: now).over {
            title = "All fresh and proven"; sentence = "Nothing to do today."
        } else if head.health == .good && fresh == total {
            title = "Older than your limit"; sentence = Rules.lossLine(lib, now: now).text
        } else {
            let missing = total - fresh
            title = missing == 0 ? "All copies are fresh" : (missing == 1 ? "Nearly there" : "\(missing) copies need you")
            if let id = head.focus, let focus = lib.copies.first(where: { $0.id == id }) {
                sentence = Rules.status(of: focus, now: now).action ?? head.subtitle
            } else {
                sentence = head.subtitle + "."
            }
        }
        return WidgetSnapshot(writtenAt: now, fresh: fresh, total: total, title: title, sentence: sentence, nextSession: next, copies: copies,
                              newest: Rules.newestCopy(lib)?.lastBackup, limitDays: lib.settings.lossLimitDays)
    }

    /// How many copies are fresh on `date`.
    public func freshCount(on date: Date) -> Int { copies.filter { $0.health(on: date) == .good }.count }

    /// Title and sentence for `date`. Unchanged while the count is the one written; after a copy has aged, a plain line that is still true.
    public func words(on date: Date) -> (title: String, sentence: String) {
        let now = freshCount(on: date)
        if now == fresh { return (title, sentence) }
        let missing = total - now
        let t = missing <= 0 ? "All copies are fresh" : (missing == 1 ? "Nearly there" : "\(missing) copies need you")
        return (t, "Open the app to see what to do.")
    }

    /// The dates after `now` when a copy's health changes, soonest first, at most `limit`.
    public func changeDates(after now: Date, limit: Int = 8) -> [Date] {
        Array(Set(copies.flatMap { $0.changes(after: now) }).sorted().prefix(limit))
    }

    /// Older than 3 days: the widget says "as of 11 Dec".
    public func isOld(on date: Date) -> Bool { date.timeIntervalSince(writtenAt) > 3 * 86_400 }
}

/// The hand-over: the app writes, the widget reads. The Keychain's own access group `<team>.<bundle id>` is shared by
/// the app and the widget because both carry it in their entitlements (no App Group needed).
public enum WidgetSnapshotStore {
    public static let group = "D24ENP83QQ.com.schabbauer.AMSBackupManager"
    static let service = "widget-snapshot"

    #if canImport(Security)
    private static func query() -> [String: Any] {
        [kSecClass as String: kSecClassGenericPassword,
         kSecAttrService as String: service,
         kSecAttrAccount as String: "snapshot",
         kSecAttrAccessGroup as String: group,
         kSecAttrSynchronizable as String: false]
    }

    private static let encoder: JSONEncoder = { let e = JSONEncoder(); e.dateEncodingStrategy = .iso8601; e.outputFormatting = [.sortedKeys]; return e }()
    private static let decoder: JSONDecoder = { let d = JSONDecoder(); d.dateDecodingStrategy = .iso8601; return d }()

    public static func read() -> WidgetSnapshot? {
        var q = query()
        q[kSecReturnData as String] = true
        q[kSecMatchLimit as String] = kSecMatchLimitOne
        var out: CFTypeRef?
        guard SecItemCopyMatching(q as CFDictionary, &out) == errSecSuccess, let data = out as? Data else { return nil }
        return try? decoder.decode(WidgetSnapshot.self, from: data)
    }

    /// The Keychain's answer to the last write (0 = fine), for the app's own check.
    public nonisolated(unsafe) static var lastStatus: Int32 = 0

    /// true: written. false: the Keychain refused.
    @discardableResult
    public static func write(_ snapshot: WidgetSnapshot) -> Bool {
        guard let data = try? encoder.encode(snapshot) else { return false }
        let update = SecItemUpdate(query() as CFDictionary, [kSecValueData as String: data] as CFDictionary)
        if update == errSecSuccess { lastStatus = 0; return true }
        var add = query()
        add[kSecValueData as String] = data
        add[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlock
        lastStatus = SecItemAdd(add as CFDictionary, nil)
        return lastStatus == errSecSuccess
    }
    #else
    public static func read() -> WidgetSnapshot? { nil }
    @discardableResult public static func write(_ snapshot: WidgetSnapshot) -> Bool { false }
    #endif
}
