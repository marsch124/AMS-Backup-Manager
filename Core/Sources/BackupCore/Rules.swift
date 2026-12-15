import Foundation

/// One meaning per word and colour in the whole app:
/// good = green tick, soon = amber clock, late = red cross, unknown = grey question mark.
public enum Health: String, Codable, Sendable, Comparable {
    case good, soon, late, unknown
    private var rank: Int { switch self { case .good: return 0; case .unknown: return 1; case .soon: return 2; case .late: return 3 } }
    public static func < (a: Health, b: Health) -> Bool { a.rank < b.rank }
    public var symbol: String {
        switch self {
        case .good: return "checkmark.circle.fill"
        case .soon: return "clock.fill"
        case .late: return "xmark.circle.fill"
        case .unknown: return "questionmark.circle.fill"
        }
    }
    public var word: String {
        switch self {
        case .good: return "Fresh"
        case .soon: return "Soon"
        case .late: return "Late"
        case .unknown: return "Not known"
        }
    }
}

/// Days: up to `good` is green, up to `soon` is amber, older is red.
public struct Limits: Equatable, Sendable {
    public var good: Int
    public var soon: Int
    public static func `for`(_ kind: CopyKind) -> Limits {
        switch kind {
        case .mirrorBox: return Limits(good: 3, soon: 7)
        case .swapDisk, .clone: return Limits(good: 35, soon: 60)
        case .internet: return Limits(good: 2, soon: 7)
        }
    }
    public static let photos = Limits(good: 100, soon: 130)
    public static let restore = Limits(good: 35, soon: 45)
    public func health(days: Int) -> Health { days <= good ? .good : (days <= soon ? .soon : .late) }
}

public struct CopyStatus: Equatable, Sendable {
    public var health: Health
    /// "2 hours ago", "71 days ago", "Not set up", "Can't check".
    public var text: String
    /// The one thing to do when it is not green.
    public var action: String?
}

public struct Headline: Equatable, Sendable {
    public var health: Health
    public var title: String
    public var subtitle: String
    public var focus: UUID?
}

public struct CareItem: Identifiable, Equatable, Sendable {
    public var id: String
    public var title: String
    public var detail: String
    public var symbol: String
}

public struct SessionStep: Identifiable, Equatable, Sendable, Codable {
    public var id: String
    public var title: String
    public var detail: String
    public var symbol: String
    public var copyID: UUID?
    public init(id: String, title: String, detail: String, symbol: String, copyID: UUID?) {
        self.id = id; self.title = title; self.detail = detail; self.symbol = symbol; self.copyID = copyID
    }
}

public enum Rules {
    public static var calendar: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.firstWeekday = 2
        return c
    }()

    public static func days(from date: Date, to now: Date) -> Int {
        max(0, Int(now.timeIntervalSince(date) / 86_400))
    }

    /// "Just now", "3 hours ago", "Yesterday", "18 days ago".
    public static func ageText(_ date: Date, now: Date) -> String {
        let seconds = max(0, now.timeIntervalSince(date))
        if seconds < 3_600 { return "Just now" }
        if seconds < 86_400 { let h = Int(seconds / 3_600); return h == 1 ? "1 hour ago" : "\(h) hours ago" }
        let d = Int(seconds / 86_400)
        return d == 1 ? "Yesterday" : "\(d) days ago"
    }

    public static func status(of copy: BackupCopy, now: Date) -> CopyStatus {
        guard copy.setUp else {
            return CopyStatus(health: .unknown, text: "Not set up", action: setUpAction(copy))
        }
        // A newer run that reported a problem is never quiet: at best amber, with what to do.
        if let failed = copy.lastFailure, failed > (copy.lastBackup ?? .distantPast) {
            let age = copy.lastBackup.map { Limits.for(copy.kind).health(days: days(from: $0, to: now)) } ?? .soon
            return CopyStatus(health: max(age, .soon), text: "Last run failed", action: failureAction(copy))
        }
        guard let date = copy.lastBackup else {
            return CopyStatus(health: .unknown, text: "No date yet", action: "Run a backup to \(copy.name), or tell the app when the last one was.")
        }
        let d = days(from: date, to: now)
        let health = Limits.for(copy.kind).health(days: d)
        var action: String?
        if health != .good {
            switch copy.kind {
            case .mirrorBox: action = "Bring the Mac home onto the Wi-Fi and let Time Machine run."
            case .swapDisk: action = copy.place == .work ? "Bring \(copy.name) home from work and plug it in." : "Plug in \(copy.name) and let the backup finish."
            case .clone: action = "Plug in the clone disk and let Carbon Copy Cloner finish."
            case .internet: action = "Open the internet backup on the Mac and check it is running."
            }
        }
        return CopyStatus(health: health, text: ageText(date, now: now), action: action)
    }

    public static func failureAction(_ copy: BackupCopy) -> String {
        copy.tool == .carbonCopyCloner ? "The last clone run reported a problem. Open Carbon Copy Cloner."
                                       : "The last backup run reported a problem. Open \(copy.tool.word) and look."
    }

    private static func setUpAction(_ copy: BackupCopy) -> String {
        switch copy.kind {
        case .mirrorBox: return "Buy the box, put in the two disks, then choose it in Time Machine."
        case .internet: return "Open it for the guided start: four short steps."
        default: return "Set this copy up, then switch it on in Disks."
        }
    }

    /// The newest one-file test. Proof needs: it passed AND the Mac compared the two files itself.
    /// The yearly folder drill (0.6, `folder == true`) has its own status: see `RescueRules.drillDue`.
    public static func lastRestore(_ library: Library) -> RestoreTest? {
        library.restoreTests.filter { $0.folder != true }.max { $0.date < $1.date }
    }

    public static func restoreStatus(_ library: Library, now: Date) -> CopyStatus {
        guard let last = lastRestore(library) else {
            return CopyStatus(health: .unknown, text: "Never tested", action: "Bring one file back in the next session. Until then nothing is proven.")
        }
        let age = ageText(last.date, now: now)
        // A newer failed test wipes out an older good one.
        guard last.passed else {
            return CopyStatus(health: .late, text: "Failed \(age.lowercased())", action: "The last file did not come back right. Test that copy again.")
        }
        let h = Limits.restore.health(days: days(from: last.date, to: now))
        if !last.compared {
            // Your word only: never green.
            return CopyStatus(health: h == .late ? .late : .soon, text: age, action: "Your word only. Compare the two files on the Mac to prove it.")
        }
        return CopyStatus(health: h, text: age, action: h == .good ? nil : "Bring one file back in the next session.")
    }

    public static func photosStatus(_ library: Library, now: Date) -> CopyStatus {
        guard let last = library.photoExports.max(by: { $0.date < $1.date }) else {
            return CopyStatus(health: .unknown, text: "Never exported", action: "Export this quarter's photos to a disk in the next session.")
        }
        let h = Limits.photos.health(days: days(from: last.date, to: now))
        return CopyStatus(health: h, text: ageText(last.date, now: now), action: h == .good ? nil : "Export the photos of \(quarterName(now)) to a disk.")
    }

    /// "Oct–Dec 2026"
    public static func quarterName(_ date: Date) -> String {
        let parts = calendar.dateComponents([.year, .month], from: date)
        let q = ((parts.month ?? 1) - 1) / 3
        return ["Jan–Mar", "Apr–Jun", "Jul–Sep", "Oct–Dec"][q] + " \(parts.year ?? 0)"
    }

    /// Both swap disks in one place means one fire or theft takes both.
    public static func swapDisksTogether(_ library: Library) -> Bool {
        let swaps = library.copies.filter { $0.kind == .swapDisk && $0.setUp }
        guard swaps.count >= 2 else { return false }
        return Set(swaps.map(\.place)).count == 1
    }

    public static func headline(_ library: Library, now: Date) -> Headline {
        let live = library.copies.filter(\.setUp)
        let statuses = live.map { ($0, status(of: $0, now: now)) }
        let fresh = statuses.filter { $0.1.health == .good }.count
        let total = library.copies.count
        let worst = statuses.filter { $0.1.health != .good }.max { $0.1.health < $1.1.health }
        let waiting = library.copies.filter { !$0.setUp }.count
        let title = "\(fresh) of \(total) copies are fresh"
        if let worst {
            let h: Health = worst.1.health == .late ? .late : .soon
            return Headline(health: h, title: title, subtitle: "Needs you: \(worst.0.name)", focus: worst.0.id)
        }
        if waiting > 0 {
            return Headline(health: .soon, title: title, subtitle: waiting == 1 ? "1 copy is not set up yet" : "\(waiting) copies are not set up yet",
                            focus: library.copies.first { !$0.setUp }?.id)
        }
        // Fresh is not the same as proven: green only after a file really came back.
        let restore = restoreStatus(library, now: now)
        if restore.health != .good {
            return Headline(health: .soon, title: title, subtitle: "Not proven yet: do a restore test", focus: nil)
        }
        if swapDisksTogether(library) {
            return Headline(health: .soon, title: title, subtitle: "Both swap disks are in one place", focus: nil)
        }
        // A date the app did not check itself is your word. 0.7: the internet copy too — the Mac can read Backblaze now.
        if let word = live.first(where: { $0.evidence != .app }) {
            return Headline(health: .soon, title: title, subtitle: "Your word only: \(word.name)", focus: word.id)
        }
        return Headline(health: .good, title: "All \(total) copies are fresh and proven", subtitle: "Nothing to do", focus: nil)
    }

    // MARK: Session dates

    /// The next session time strictly after `now`: day `day` of a month at `hour`:00.
    public static func nextSession(after now: Date, day: Int, hour: Int) -> Date {
        var parts = calendar.dateComponents([.year, .month], from: now)
        for _ in 0..<3 {
            let range = calendar.range(of: .day, in: .month, for: calendar.date(from: parts) ?? now) ?? 1..<29
            var c = parts
            c.day = min(day, range.upperBound - 1)
            c.hour = hour
            if let date = calendar.date(from: c), date > now { return date }
            parts.month = (parts.month ?? 1) + 1
        }
        return now
    }

    /// What the end of a practice round says about the real session (0.5.1).
    public enum AfterPractice: Equatable, Sendable { case openNow, next(Date) }

    /// This month's session day has come and it is not finished → open now; otherwise the next session not yet done.
    public static func afterPractice(_ library: Library, now: Date) -> AfterPractice {
        let day = library.settings.sessionDay, hour = library.settings.sessionHour
        let next = nextSession(after: now, day: day, hour: hour)
        let thisMonth = monthKey(now)
        if monthKey(next) != thisMonth, !sessionDone(library, month: thisMonth) { return .openNow }
        if sessionDone(library, month: monthKey(next)), let later = calendar.date(byAdding: .day, value: 1, to: next) {
            return .next(nextSession(after: later, day: day, hour: hour))
        }
        return .next(next)
    }

    /// Three reminders and then quiet: the day itself, 2 days later, 5 days later.
    public static func nudges(for session: Date) -> [Date] {
        [0, 2, 5].compactMap { calendar.date(byAdding: .day, value: $0, to: session) }
    }

    public static func monthKey(_ date: Date) -> String {
        let p = calendar.dateComponents([.year, .month], from: date)
        return String(format: "%04d-%02d", p.year ?? 0, p.month ?? 0)
    }

    public static func sessionDone(_ library: Library, month: String) -> Bool {
        library.sessions.contains { $0.month == month && $0.finishedAt != nil }
    }

    /// Steps left over from the last finished session.
    public static func leftoverSteps(_ library: Library) -> [String] {
        library.sessions.filter { $0.finishedAt != nil }.max { $0.startedAt < $1.startedAt }?.later ?? []
    }

    // MARK: The session

    public static func sessionSteps(_ library: Library, now: Date) -> [SessionStep] {
        var steps: [SessionStep] = []
        for copy in library.copies where copy.setUp {
            switch copy.kind {
            case .mirrorBox:
                steps.append(SessionStep(id: "check-\(copy.id)", title: "Look at the mirror box", detail: "Its lights are steady and Time Machine ran this week.", symbol: "externaldrive.fill.badge.checkmark", copyID: copy.id))
            case .swapDisk where copy.place == .home:
                steps.append(SessionStep(id: "plug-\(copy.id)", title: "Plug in \(copy.name)", detail: "Wait until Time Machine says it is finished.", symbol: "cable.connector", copyID: copy.id))
            case .clone:
                steps.append(SessionStep(id: "plug-\(copy.id)", title: "Plug in the clone disk", detail: "Carbon Copy Cloner starts by itself. Wait for its tick.", symbol: "doc.on.doc.fill", copyID: copy.id))
            case .internet:
                steps.append(SessionStep(id: "check-\(copy.id)", title: "Look at the internet copy", detail: "Its menu says the backup is up to date.", symbol: "cloud.fill", copyID: copy.id))
            default: break
            }
        }
        steps.append(SessionStep(id: "restore", title: "Bring one file back", detail: "Pick any file from today's disk, bring it back and compare.", symbol: "arrow.uturn.backward.circle.fill", copyID: nil))
        if photosStatus(library, now: now).health != .good {
            steps.append(SessionStep(id: "photos", title: "Export the photos of \(quarterName(now))", detail: "In Photos: choose the quarter, File, Export, Unmodified Originals, to a disk.", symbol: "photo.fill.on.rectangle.fill", copyID: nil))
        }
        if let home = library.copies.first(where: { $0.kind == .swapDisk && $0.setUp && $0.place == .home }),
           library.copies.contains(where: { $0.kind == .swapDisk && $0.setUp && $0.id != home.id }) {
            steps.append(SessionStep(id: "swap", title: "Pack \(home.name) for work", detail: "Take it to work and bring the other one home.", symbol: "bag.fill", copyID: home.id))
        }
        // 0.7 (B8): the your-word questions that are due, together as one optional step.
        let questions = dueQuestions(library, now: now)
        if !questions.isEmpty {
            steps.append(SessionStep(id: "questions", title: questions.count == 1 ? "1 quick question" : "\(questions.count) quick questions",
                                     detail: "Yes, No or Not sure. Optional: Later skips them.", symbol: "hand.raised.fill", copyID: nil))
        }
        steps.append(SessionStep(id: "tell", title: "Message to \(library.settings.partnerName)", detail: "One tap. It says what is safe and what was not checked.", symbol: "message.fill", copyID: nil))
        // 0.7 (B4): after a long gap the slow disks go first.
        return needsCatchUp(library, now: now) ? catchUpOrder(steps, library: library) : steps
    }

    // MARK: Only for your devices

    public static func careItems(_ library: Library, now: Date) -> [CareItem] {
        var items: [CareItem] = []
        if let report = library.macReport {
            if !report.canReadTimeMachine {
                items.append(CareItem(id: "access", title: "The Mac needs one switch, once", detail: "Open Copies on the Mac and flip the switch. Then the app checks Time Machine's dates itself.", symbol: "lock.fill"))
            }
            if let update = report.updateWaiting {
                items.append(CareItem(id: "update", title: "An Apple update is waiting", detail: "\(update) is out. Updates close security holes: install it this week.", symbol: "arrow.down.circle.fill"))
            }
            if days(from: report.reportedAt, to: now) > 14 {
                items.append(CareItem(id: "stale", title: "The Mac has not reported for \(days(from: report.reportedAt, to: now)) days", detail: "Open AMS Backup Manager on the Mac so it can check again.", symbol: "desktopcomputer.trianglebadge.exclamationmark"))
            }
        }
        if swapDisksTogether(library) {
            items.append(CareItem(id: "together", title: "Both swap disks are in one place", detail: "A fire or a break-in would take both. Take one to work.", symbol: "flame.fill"))
        }
        let year = calendar.component(.year, from: now)
        for copy in library.copies {
            if let bought = copy.boughtYear, year - bought >= 5 {
                items.append(CareItem(id: "old-\(copy.id)", title: "\(copy.name) is \(year - bought) years old", detail: "Disks wear out without warning. Plan a new one.", symbol: "hourglass"))
            }
        }
        items += RescueRules.careItems(library, now: now)   // 0.6: yearly drill, December letter
        // 0.6 Mac checks: silent stop, disks filling up, the Mac's own disk, FileVault, photos growth.
        items += MacChecks.careItems(library, now: now)
        return items
    }

    /// The mirror box on Today: only when it is connected and its last reading says "needs you" or "watch".
    /// Quiet when all is fine or nothing can be told (the stale-Mac item covers a Mac that stopped reading).
    public static func boxWaiting(_ library: Library, now: Date) -> CareItem? {
        guard library.box?.config.isComplete == true else { return nil }
        let head = BoxRules.headline(library.boxHealth, now: now)
        let reason = head.reasons.first ?? ""
        switch head.state {
        case .needsYou:
            return CareItem(id: "box", title: "The mirror box needs you", detail: reason + " Open the Mirror box page.", symbol: "externaldrive.fill.badge.exclamationmark")
        case .watch:
            return CareItem(id: "box", title: "Keep an eye on the mirror box", detail: reason, symbol: "externaldrive.fill.badge.questionmark")
        case .cantTell:
            return CareItem(id: "box", title: "Can't read the mirror box", detail: reason + " Open the Mirror box page on the Mac.", symbol: "externaldrive.fill.badge.questionmark")
        case .fine:
            return nil
        }
    }

    // MARK: Words for other people and apps

    /// The message after a session. Never a bare "all safe": it names what was not checked.
    public static func partnerMessage(_ library: Library, now: Date) -> String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_GB"); f.dateFormat = "d MMM"; f.calendar = calendar; f.timeZone = calendar.timeZone
        let live = library.copies.filter(\.setUp)
        let good = live.filter { status(of: $0, now: now).health == .good }
        let rest = library.copies.filter { c in !good.contains { $0.id == c.id } }
        var lines = ["Hi \(library.settings.partnerName), backup session done on \(f.string(from: now))."]
        lines.append("\(good.count) of \(library.copies.count) copies are fresh.")
        if rest.isEmpty {
            lines.append(restoreStatus(library, now: now).health == .good ? "A file was brought back and compared, so it is proven." : "No compared restore test yet, so not proven.")
        } else {
            lines.append("Not fresh: " + rest.map { "\($0.name) (\(status(of: $0, now: now).text.lowercased()))" }.joined(separator: ", ") + ".")
        }
        // 0.6: where the disks are, from the rescue page, when it is filled in.
        let whereDisks = library.rescue.whereDisks.trimmingCharacters(in: .whitespacesAndNewlines)
        if !whereDisks.isEmpty, !RescueRules.looksLikeSecret(whereDisks) {
            lines.append("The disks: " + whereDisks + (whereDisks.hasSuffix(".") ? "" : "."))
        }
        lines.append("The rescue page says what to do if I am not there.")
        return lines.joined(separator: " ")
    }

    /// The message after a PRACTICE round (0.6.1): says plainly it was practice, never the invented copies.
    public static func practiceMessage(partner: String, now: Date) -> String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_GB"); f.dateFormat = "d MMM"; f.calendar = calendar; f.timeZone = calendar.timeZone
        return "Hi \(partner), on \(f.string(from: now)) I did a practice round of my backup session in AMS Backup Manager. It was only practice: nothing was checked and no real copies were touched. The real session comes on the usual day."
    }

    /// The handled step just before the step at hand, to go back to (0.6.1). Nil: nothing to go back to.
    public static func previousStep(_ steps: [SessionStep], record: SessionRecord) -> SessionStep? {
        let handled = Set(record.done + record.later)
        let current = steps.firstIndex { !handled.contains($0.id) } ?? steps.count
        return steps[..<current].last { handled.contains($0.id) }
    }

    /// `amspara://capture?text=…&target=inbox` — a task in PARAGON's Inbox.
    public static func paragonLink(text: String) -> URL? {
        var c = URLComponents()
        c.scheme = "amspara"; c.host = "capture"
        c.queryItems = [URLQueryItem(name: "text", value: text), URLQueryItem(name: "target", value: "inbox")]
        return c.url
    }

    public static func paragonSessionText(_ session: Date) -> String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_GB"); f.dateFormat = "yyyy-MM-dd"; f.calendar = calendar; f.timeZone = calendar.timeZone
        let t = DateFormatter()
        t.locale = Locale(identifier: "en_GB"); t.dateFormat = "HH:mm"; t.calendar = calendar; t.timeZone = calendar.timeZone
        // PARAGON's own date mark on a task line: >2026-12-27T17:00 (its TaskParser).
        return "Backup session (AMS Backup Manager) >\(f.string(from: session))T\(t.string(from: session))"
    }

    // MARK: Merging two devices

    /// Per record: the newer `updatedAt` wins for copies; lists are joined by id; removed ids stay removed.
    public static func merge(_ a: Library, _ b: Library) -> Library {
        var out = a
        // Stable order, so two reads of the same files always give the same result.
        out.removed = a.removed + b.removed.filter { !a.removed.contains($0) }
        var copies = Dictionary(a.copies.map { ($0.id, $0) }, uniquingKeysWith: { x, y in x.updatedAt >= y.updatedAt ? x : y })
        for c in b.copies { if let mine = copies[c.id] { if c.updatedAt > mine.updatedAt { copies[c.id] = c } } else { copies[c.id] = c } }
        var seen = Set<UUID>()
        let order = (a.copies.map(\.id) + b.copies.map(\.id)).filter { seen.insert($0).inserted }
        out.copies = order.compactMap { copies[$0] }.filter { !out.removed.contains($0.id) }
        func join<T: Identifiable>(_ x: [T], _ y: [T]) -> [T] where T.ID == UUID {
            x + y.filter { item in !x.contains { $0.id == item.id } }
        }
        out.photoExports = join(a.photoExports, b.photoExports).filter { !out.removed.contains($0.id) }
        out.restoreTests = join(a.restoreTests, b.restoreTests).filter { !out.removed.contains($0.id) }
        var sessions = Dictionary(a.sessions.map { ($0.id, $0) }, uniquingKeysWith: { x, _ in x })
        for s in b.sessions {
            if let mine = sessions[s.id] {
                if (s.finishedAt != nil && mine.finishedAt == nil) || s.done.count + s.later.count > mine.done.count + mine.later.count { sessions[s.id] = s }
            } else { sessions[s.id] = s }
        }
        out.sessions = sessions.values.filter { !out.removed.contains($0.id) }.sorted { ($0.startedAt, $0.id.uuidString) < ($1.startedAt, $1.id.uuidString) }
        if b.settings.updatedAt > a.settings.updatedAt { out.settings = b.settings }
        if b.rescue.updatedAt > a.rescue.updatedAt { out.rescue = b.rescue }
        if let rb = b.macReport, rb.reportedAt > (a.macReport?.reportedAt ?? .distantPast) { out.macReport = rb }
        // The mirror box: the newest reading wins, and the newest settings win.
        if let hb = b.boxHealth, hb.readAt > (a.boxHealth?.readAt ?? .distantPast) { out.boxHealth = hb }
        if let sb = b.box, sb.updatedAt > (a.box?.updatedAt ?? .distantPast) { out.box = sb }
        // 0.6: your-word checks by key, the newest answer wins; place notes the newest edit; the rest join by id.
        var words = Dictionary(a.wordChecks.map { ($0.id, $0) }, uniquingKeysWith: { x, y in x.confirmedAt >= y.confirmedAt ? x : y })
        for w in b.wordChecks where w.confirmedAt > (words[w.id]?.confirmedAt ?? .distantPast) { words[w.id] = w }
        out.wordChecks = words.values.sorted { $0.id < $1.id }
        out.skips = join(a.skips, b.skips).filter { !out.removed.contains($0.id) }
        var places = Dictionary(a.keyPlaces.map { ($0.id, $0) }, uniquingKeysWith: { x, y in x.updatedAt >= y.updatedAt ? x : y })
        for p in b.keyPlaces where p.updatedAt > (places[p.id]?.updatedAt ?? .distantPast) { places[p.id] = p }
        var seenP = Set<UUID>()
        out.keyPlaces = (a.keyPlaces.map(\.id) + b.keyPlaces.map(\.id)).filter { seenP.insert($0).inserted }.compactMap { places[$0] }.filter { !out.removed.contains($0.id) }
        out.retired = join(a.retired, b.retired).filter { !out.removed.contains($0.id) }
        out.photoSizes = join(a.photoSizes, b.photoSizes).sorted { ($0.date, $0.id.uuidString) < ($1.date, $1.id.uuidString) }
        out.letterMadeAt = [a.letterMadeAt, b.letterMadeAt].compactMap { $0 }.max()
        // 0.6.4: the newest calendar mark wins, so every device knows the event is already there.
        out.calendar = [a.calendar, b.calendar].compactMap { $0 }.max { $0.at < $1.at }
        // 0.7: away and the internet start, newest change wins; unknown parts kept from both; the newer format stays.
        out.away = [a.away, b.away].compactMap { $0 }.max { $0.updatedAt < $1.updatedAt }
        out.internetSetup = [a.internetSetup, b.internetSetup].compactMap { $0 }.max { $0.updatedAt < $1.updatedAt }
        out.extras = b.extras.merging(a.extras) { mine, _ in mine }
        out.formatVersion = max(a.formatVersion, b.formatVersion)
        return out
    }
}
