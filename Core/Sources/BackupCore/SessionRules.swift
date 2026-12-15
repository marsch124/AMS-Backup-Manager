import Foundation

/// 0.6 session rules: skips, the year strip, the two extra notices, the PARAGON summary and the yearly review.

/// One month in the "This year" strip.
public enum MonthState: Equatable, Sendable {
    case done
    case skipped(String)
    /// Past, neither done nor skipped.
    case missed
    /// This month, not done yet.
    case open
    case future
}

public struct MonthCell: Identifiable, Equatable, Sendable {
    /// "2027-03"
    public var id: String
    public var month: Int
    public var state: MonthState
}

/// A notice the app plans: when, and its words.
public struct PlannedNotice: Equatable, Sendable {
    public var date: Date
    public var text: String
}

/// "2026 in backups": the numbers of one year.
public struct YearReview: Equatable, Sendable {
    public var year: Int
    public var sessionsDone: Int
    public var restorePassed: Int
    /// Of those, compared by the Mac itself (proof). The rest are your word.
    public var restoreCompared: Int
    public var photoExports: Int
    public var monthsSkipped: Int
    public var disksRetired: Int
    /// The longest time between two finished sessions, in days (nil: fewer than two sessions).
    public var longestGapDays: Int?
}

extension Rules {
    // MARK: Skips

    /// The reasons offered when a month is skipped; "Other" lets you write your own.
    public static let skipReasons = ["Away", "Ill", "Disks elsewhere"]

    /// The newest skip of that month, if any.
    public static func skip(_ library: Library, month: String) -> SessionSkip? {
        library.skips.filter { $0.month == month }.max { $0.at < $1.at }
    }

    /// Done or skipped: the reminders for that month stop.
    public static func sessionClosed(_ library: Library, month: String) -> Bool {
        sessionDone(library, month: month) || skip(library, month: month) != nil
    }

    /// The month key `n` months before (negative) or after `month`.
    public static func monthKey(_ month: String, adding n: Int) -> String {
        let p = month.split(separator: "-").compactMap { Int($0) }
        guard p.count == 2 else { return month }
        let total = p[0] * 12 + (p[1] - 1) + n
        return String(format: "%04d-%02d", total / 12, total % 12 + 1)
    }

    /// Skipped months in a row, counted back from this month (or from last month while this month is still open).
    public static func skipsInARow(_ library: Library, now: Date) -> Int {
        var month = monthKey(now)
        if skip(library, month: month) == nil { month = monthKey(month, adding: -1) }
        var n = 0
        while skip(library, month: month) != nil, !sessionDone(library, month: month), n < 24 {
            n += 1
            month = monthKey(month, adding: -1)
        }
        return n
    }

    // MARK: The year strip

    public static func yearMonths(_ library: Library, year: Int, now: Date) -> [MonthCell] {
        let current = monthKey(now)
        return (1...12).map { m in
            let key = String(format: "%04d-%02d", year, m)
            let state: MonthState
            if sessionDone(library, month: key) { state = .done }
            else if let s = skip(library, month: key) { state = .skipped(s.reason) }
            else if key == current { state = .open }
            else if key < current { state = .missed }
            else { state = .future }
            return MonthCell(id: key, month: m, state: state)
        }
    }

    /// "9 of 12 months done"
    public static func yearCountText(_ cells: [MonthCell]) -> String {
        let done = cells.filter { $0.state == .done }.count
        return "\(done) of \(cells.count) months done"
    }

    // MARK: The two extra notices

    /// The disks the session needs: the swap disk at home and the clone disk.
    public static func sessionDisks(_ library: Library) -> [String] {
        library.copies.filter { $0.setUp && (($0.kind == .swapDisk && $0.place == .home) || $0.kind == .clone) }.map(\.name)
    }

    /// The day before the session at 18:00: "Tomorrow is backup day: find your disks". Nil when that month is done or skipped.
    public static func dayBeforeNotice(_ library: Library, session: Date) -> PlannedNotice? {
        guard !sessionClosed(library, month: monthKey(session)),
              let eve = calendar.date(byAdding: .day, value: -1, to: session),
              let at = calendar.date(bySettingHour: 18, minute: 0, second: 0, of: eve) else { return nil }
        let disks = sessionDisks(library)
        var text = "Tomorrow is backup day: find your disks."
        if !disks.isEmpty { text += " You need " + listWords(disks) + "." }
        return PlannedNotice(date: at, text: text)
    }

    /// The next working day (Monday to Friday) after `date`, at 07:30.
    public static func nextWorkdayMorning(after date: Date) -> Date {
        var day = calendar.startOfDay(for: date)
        repeat {
            day = calendar.date(byAdding: .day, value: 1, to: day) ?? day.addingTimeInterval(86_400)
        } while calendar.isDateInWeekend(day)
        return calendar.date(bySettingHour: 7, minute: 30, second: 0, of: day) ?? day
    }

    /// After a finished session whose swap step was done: next working day at 07:30,
    /// "Take <the disk that was at home> to work today and bring <the other> home."
    public static func takeDiskNotice(_ library: Library, session: SessionRecord) -> PlannedNotice? {
        guard let finished = session.finishedAt, session.done.contains("swap") else { return nil }
        let swaps = library.copies.filter { $0.kind == .swapDisk && $0.setUp }
        // The swap step names the disk that was at home when the session began.
        let takeID = session.steps?.first { $0.id == "swap" }?.copyID
        guard let take = swaps.first(where: { $0.id == takeID }) ?? swaps.first(where: { $0.place == .work }),
              let bring = swaps.first(where: { $0.id != take.id }) else { return nil }
        return PlannedNotice(date: nextWorkdayMorning(after: finished),
                             text: "Take \(take.name) to work today and bring \(bring.name) home.")
    }

    // MARK: PARAGON summary

    /// A short summary of a finished session for PARAGON's Inbox: date, N of M fresh, the restore test, what was put off.
    public static func sessionSummary(_ library: Library, session: SessionRecord, now: Date) -> String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_GB"); f.dateFormat = "d MMM yyyy"; f.calendar = calendar; f.timeZone = calendar.timeZone
        let date = session.finishedAt ?? now
        let fresh = library.copies.filter { $0.setUp && status(of: $0, now: now).health == .good }.count
        var parts = ["Backup session done \(f.string(from: date)) (AMS Backup Manager)."]
        parts.append("\(fresh) of \(library.copies.count) copies fresh.")
        // The one-file test only: the yearly folder drill is never "compared" and has its own place (Rescue).
        let test = library.restoreTests.filter { $0.date >= session.startedAt && $0.folder != true }.max { $0.date < $1.date }
        if let test {
            parts.append(test.passed ? (test.compared ? "Restore test: passed, compared by the Mac." : "Restore test: passed, your word.")
                                     : "Restore test: failed.")
        } else {
            parts.append("Restore test: not done.")
        }
        let titles = session.steps ?? []
        let off = session.later.map { id in titles.first { $0.id == id }?.title ?? id }
        parts.append(off.isEmpty ? "Nothing put off." : "Put off: " + off.joined(separator: ", ") + ".")
        return parts.joined(separator: " ")
    }

    // MARK: The yearly review

    /// The review shows in December (this year) and in January (last year). Nil the rest of the year.
    public static func reviewYear(now: Date) -> Int? {
        let p = calendar.dateComponents([.year, .month], from: now)
        guard let y = p.year, let m = p.month else { return nil }
        if m == 12 { return y }
        if m == 1 { return y - 1 }
        return nil
    }

    public static func yearReview(_ library: Library, year: Int) -> YearReview {
        let prefix = String(format: "%04d-", year)
        func inYear(_ d: Date) -> Bool { calendar.component(.year, from: d) == year }
        let finished = library.sessions.filter { $0.month.hasPrefix(prefix) && $0.finishedAt != nil }
        let months = Set(finished.map(\.month))
        let ends = finished.compactMap(\.finishedAt).sorted()
        var gap: Int?
        if ends.count >= 2 { gap = zip(ends, ends.dropFirst()).map { days(from: $0, to: $1) }.max() }
        let passed = library.restoreTests.filter { inYear($0.date) && $0.passed }
        let skipped = Set(library.skips.filter { $0.month.hasPrefix(prefix) && !sessionDone(library, month: $0.month) }.map(\.month))
        return YearReview(year: year, sessionsDone: months.count, restorePassed: passed.count,
                          restoreCompared: passed.filter(\.compared).count,
                          photoExports: library.photoExports.filter { inYear($0.date) }.count,
                          monthsSkipped: skipped.count, disksRetired: library.retired.filter { inYear($0.date) }.count,
                          longestGapDays: gap)
    }

    /// The same numbers as plain text, for Share.
    public static func yearReviewText(_ r: YearReview) -> String {
        var lines = ["\(r.year) in backups (AMS Backup Manager)"]
        lines.append("Sessions done: \(r.sessionsDone) of 12")
        lines.append("Restore tests passed: \(r.restorePassed) (\(r.restoreCompared) compared by the Mac)")
        lines.append("Photo exports: \(r.photoExports)")
        lines.append("Months skipped: \(r.monthsSkipped)")
        lines.append("Disks retired: \(r.disksRetired)")
        lines.append("Longest time between sessions: " + (r.longestGapDays.map { "\($0) days" } ?? "not known yet"))
        return lines.joined(separator: "\n")
    }

    /// "A", "A and B", "A, B and C"
    static func listWords(_ items: [String]) -> String {
        guard items.count > 1 else { return items.first ?? "" }
        return items.dropLast().joined(separator: ", ") + " and " + items.last!
    }
}

// MARK: 0.6.1 – words instead of rings

/// Today's verdict in one word: Safe, Nearly safe or Needs you.
public struct Verdict: Equatable, Sendable {
    public var word: String
    public var health: Health
}

extension Rules {
    /// All fresh AND proven (the headline is green: restore test passed, swap disks apart, no date only on your word) = Safe (green).
    /// Any copy late, or none fresh = Needs you (red). Otherwise Nearly safe (amber).
    /// Copies the app cannot check count as not fresh, so "Safe" is never said without proof.
    /// 0.7: `withinLimit` false (the newest copy is older than his limit) never says Safe.
    public static func verdict(fresh: Int, total: Int, anyLate: Bool, proven: Bool, withinLimit: Bool = true) -> Verdict {
        if total > 0 && fresh == total && proven && !anyLate && withinLimit { return Verdict(word: "Safe", health: .good) }
        if anyLate || fresh == 0 { return Verdict(word: "Needs you", health: .late) }
        return Verdict(word: "Nearly safe", health: .soon)
    }

    /// Why the monthly session exists, in one line, from its own steps.
    public static func sessionWhy(_ steps: [SessionStep]) -> String {
        if steps.contains(where: { $0.id == "swap" }) {
            return "So a fire, a theft or a broken disk can't take every copy."
        }
        return "So a broken disk or a mistake can't take your files."
    }
}

extension Rules {
    /// Is the monthly event in the calendar, on any device, for today's day and hour? (0.6.4)
    public static func calendarState(_ mark: CalendarMark?, settings: AppSettings) -> CalendarState {
        guard let mark else { return .notAdded }
        return mark.day == settings.sessionDay && mark.hour == settings.sessionHour ? .upToDate : .changed
    }
}
