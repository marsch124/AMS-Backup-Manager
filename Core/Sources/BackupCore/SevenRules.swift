import Foundation

// 0.7 rules: away until a date, "If the Mac died now", the catch-up session, the quick questions,
// "Also waiting" in urgency order, and the reminder plan (moved here from the app so it can be tested).

/// One notice the app plans for the session (0.7: the plan lives in the rules, the app only hands it to the system).
public struct PlannedReminder: Equatable, Sendable {
    public var id: String
    public var date: Date
    public var text: String
    /// true: a tap (or its button) opens the Session page.
    public var opensSession: Bool
}

extension Rules {
    // MARK: Which dates can be trusted

    /// A Time Machine date the Mac can no longer read: it counts as not known.
    public static func isBlind(_ copy: BackupCopy, in library: Library) -> Bool {
        copy.tool == .timeMachine && copy.evidence == .app && library.macReport?.canReadTimeMachine == false
    }

    // MARK: B2 Away until a date

    /// The end of the day he is back.
    public static func awayEnds(_ plan: AwayPlan) -> Date {
        let start = calendar.startOfDay(for: plan.until)
        return calendar.date(byAdding: .day, value: 1, to: start) ?? plan.until
    }

    /// true while the switch is on and the return day has not ended.
    public static func isAway(_ library: Library, now: Date) -> Bool {
        guard let plan = library.away, plan.on else { return false }
        return now < awayEnds(plan)
    }

    /// The evening he is back, at the session hour: the first session after the trip.
    public static func returnEvening(_ plan: AwayPlan, hour: Int) -> Date {
        calendar.date(bySettingHour: hour, minute: 0, second: 0, of: plan.until) ?? plan.until
    }

    /// Which copy counts while he is away: the internet copy keeps running anywhere; otherwise the newest copy he left behind.
    public static func awayCounts(_ library: Library, now: Date) -> String {
        if let net = library.copies.first(where: { $0.kind == .internet && $0.setUp && $0.evidence == .app && status(of: $0, now: now).health == .good }) {
            return "\(net.name) counts now: it keeps running while you travel."
        }
        if let newest = newestCopy(library) {
            return "Your newest copy is \(newest.name)."
        }
        return "No copy runs while you are away."
    }

    /// "Away until Saturday 3 January. The home copies wait until you are back." Nil when not away.
    public static func awaySentence(_ library: Library, now: Date) -> String? {
        guard isAway(library, now: now), let plan = library.away else { return nil }
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_GB"); f.dateFormat = "EEEE d MMMM"; f.calendar = calendar; f.timeZone = calendar.timeZone
        return "Away until \(f.string(from: plan.until)). The home copies wait until you are back. " + awayCounts(library, now: now)
    }

    // MARK: B3 If the Mac died now

    /// The copy with the newest date the app may show (set up, dated, not blind). Your word counts: it is still a copy.
    public static func newestCopy(_ library: Library) -> BackupCopy? {
        library.copies.filter { $0.setUp && $0.lastBackup != nil && !isBlind($0, in: library) }
            .max { ($0.lastBackup ?? .distantPast) < ($1.lastBackup ?? .distantPast) }
    }

    /// "Your newest copy is 64 days old; your limit is 7 days." `over`: older than the limit, or no date at all.
    public static func lossLine(_ library: Library, now: Date) -> (text: String, over: Bool) {
        lossWords(newest: newestCopy(library)?.lastBackup, limit: library.settings.lossLimitDays, now: now)
    }

    /// The same words from just a date and a limit (the widget has no library).
    public static func lossWords(newest: Date?, limit rawLimit: Int, now: Date) -> (text: String, over: Bool) {
        let limit = max(1, rawLimit)
        let limitWords = limit == 1 ? "1 day" : "\(limit) days"
        guard let date = newest else {
            return ("No copy has a date yet; your limit is \(limitWords).", true)
        }
        let d = days(from: date, to: now)
        let age = d == 0 ? "is from today" : (d == 1 ? "is 1 day old" : "is \(d) days old")
        return ("Your newest copy \(age); your limit is \(limitWords).", d > limit)
    }

    /// The verdict for Today, the widget and the menu bar: one rule for all (0.7).
    /// Away changes nothing here: it never makes the card say Safe. Newest copy older than his limit: never Safe.
    public static func todayVerdict(_ library: Library, now: Date) -> Verdict {
        let live = library.copies.filter { $0.setUp && !isBlind($0, in: library) }
        let fresh = live.filter { status(of: $0, now: now).health == .good }.count
        let anyLate = library.copies.contains { !isBlind($0, in: library) && status(of: $0, now: now).health == .late }
        return verdict(fresh: fresh, total: library.copies.count, anyLate: anyLate,
                       proven: headline(library, now: now).health == .good, withinLimit: !lossLine(library, now: now).over)
    }

    // MARK: B4 Catch-up session

    /// A copy older than this many days turns the session into a catch-up.
    public static let catchUpDays = 45

    public static func needsCatchUp(_ library: Library, now: Date) -> Bool {
        library.copies.contains { c in
            // Only copies this session can reach: not the internet copy, not the swap disk at work.
            guard c.setUp, c.kind != .internet, !(c.kind == .swapDisk && c.place == .work), let last = c.lastBackup else { return false }
            return days(from: last, to: now) > catchUpDays
        }
    }

    /// Catch-up order: the Time Machine disk first (it may run all night), then the clone, then the one-file test, then the rest.
    /// Each of the three says how long it may take, so the session is started in the evening.
    static func catchUpOrder(_ steps: [SessionStep], library: Library) -> [SessionStep] {
        func kind(_ s: SessionStep) -> CopyKind? { s.copyID.flatMap { id in library.copies.first { $0.id == id }?.kind } }
        var tm = steps.filter { $0.id.hasPrefix("plug-") && kind($0) == .swapDisk }
        var clone = steps.filter { $0.id.hasPrefix("plug-") && kind($0) == .clone }
        var test = steps.filter { $0.id == "restore" }
        for i in tm.indices { tm[i].detail += " Catch-up: this may run all night, so start it in the evening." }
        for i in clone.indices { clone[i].detail += " Catch-up: this may take 1 to 3 hours." }
        for i in test.indices { test[i].detail += " About 10 minutes." }
        let first = tm + clone + test
        let ids = Set(first.map(\.id))
        return first + steps.filter { !ids.contains($0.id) }
    }

    // MARK: B8 The quick questions

    /// The your-word questions in the order they are asked.
    public static let questionOrder: [WordCheck.Key] = [.macMiniUnique, .fileVault, .iPhoneBackup, .iPadBackup, .twoStep, .oneUnplugged, .photosOriginals]

    /// The questions due now. FileVault is left out when the Mac read it itself.
    public static func dueQuestions(_ library: Library, now: Date) -> [WordCheck.Key] {
        questionOrder.filter { key in
            if key == .fileVault, library.macReport?.fileVaultOn != nil { return false }
            return MacChecks.wordDue(MacChecks.word(library, key), everyMonths: MacChecks.askEvery(key), now: now)
        }
    }

    public static func questionText(_ key: WordCheck.Key) -> String {
        switch key {
        case .macMiniUnique: return "Nothing is only on the Mac mini"
        case .fileVault: return "FileVault is on on this Mac"
        case .iPhoneBackup: return "My iPhone backed up to iCloud in the last week"
        case .iPadBackup: return "My iPad backed up to iCloud in the last week"
        case .twoStep: return "Two-step sign-in is on for my Apple Account"
        case .oneUnplugged: return "At least one copy is unplugged right now"
        case .photosOriginals: return "Photos keeps the originals on this Mac"
        case .backblaze: return "The internet backup is running"
        }
    }

    // MARK: B9 Also waiting, most urgent first

    /// Lower = more urgent. Losing data soon first, then what blocks checking, then proof, then upkeep.
    public static func waitingRank(_ id: String) -> Int {
        if id == "ssd" || id.hasPrefix("silent-") { return 0 }
        if id == "box" || id.hasPrefix("full-") || id == "filevault" || id == "access" { return 1 }
        if id == "restore" || id == "together" || id == "photos-full" || id == "internet" { return 2 }
        if id == "stale" || id == "update" || id == "photos" { return 3 }
        if id.hasPrefix("old-") || id == "drill" { return 4 }
        return 5
    }

    /// Sorted most urgent first (ties keep their order); the first `shown`, and the rest.
    public static func waitingSplit(_ ids: [String], shown: Int = 3) -> (top: [String], more: [String]) {
        let sorted = ids.enumerated().sorted { a, b in
            let ra = waitingRank(a.element), rb = waitingRank(b.element)
            return ra != rb ? ra < rb : a.offset < b.offset
        }.map(\.element)
        return (Array(sorted.prefix(shown)), Array(sorted.dropFirst(shown)))
    }

    // MARK: The reminder plan

    public static let reminderIDs = ["session-0", "session-1", "session-2"]
    public static let eveID = "session-eve"
    public static let takeID = "session-take"
    public static let backID = "session-back"

    /// Every notice the app wants for the coming weeks. While away they rest; one reminder comes the evening he is back.
    public static func plannedReminders(_ lib: Library, now: Date) -> [PlannedReminder] {
        let settings = lib.settings
        var session = nextSession(after: now, day: settings.sessionDay, hour: settings.sessionHour)
        if let earlier = calendar.date(byAdding: .month, value: -1, to: session),
           !sessionClosed(lib, month: monthKey(earlier)), now.timeIntervalSince(earlier) < 6 * 86_400, now > earlier {
            session = earlier
        }
        if sessionClosed(lib, month: monthKey(session)), let later = calendar.date(byAdding: .day, value: 1, to: session) {
            session = nextSession(after: later, day: settings.sessionDay, hour: settings.sessionHour)
        }
        let lines = ["Backup session today. About 20 minutes plus waiting for the disks.",
                     "The backup session is still open. A calm moment today?",
                     "Last reminder this month: the backup session is still open."]
        var out: [PlannedReminder] = []
        if settings.remindersOn {
            for (i, date) in nudges(for: session).enumerated() where date > now {
                out.append(PlannedReminder(id: reminderIDs[i], date: date, text: lines[i], opensSession: true))
            }
        }
        if settings.dayBeforeNudge, let eve = dayBeforeNotice(lib, session: session), eve.date > now {
            out.append(PlannedReminder(id: eveID, date: eve.date, text: eve.text, opensSession: true))
        }
        if settings.takeDiskReminder,
           let last = lib.sessions.filter({ $0.finishedAt != nil }).max(by: { ($0.finishedAt ?? .distantPast) < ($1.finishedAt ?? .distantPast) }),
           let take = takeDiskNotice(lib, session: last), take.date > now {
            out.append(PlannedReminder(id: takeID, date: take.date, text: take.text, opensSession: false))
        }
        // B2: while away the reminders rest until the return day is over; one reminder the evening he is back.
        if let plan = lib.away, plan.on, now < awayEnds(plan) {
            let ends = awayEnds(plan)
            out.removeAll { $0.date < ends }
            let back = returnEvening(plan, hour: settings.sessionHour)
            if back > now, !sessionClosed(lib, month: monthKey(back)) {
                out.append(PlannedReminder(id: backID, date: back, text: "Welcome back. Tonight is your first backup session since the trip.", opensSession: true))
            }
        }
        return out.sorted { $0.date < $1.date }
    }
}
