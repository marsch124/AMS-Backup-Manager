import XCTest
@testable import BackupCore

/// 0.6 session lane: one small test per new rule.
final class SessionSixTests: XCTestCase {
    private func date(_ y: Int, _ m: Int, _ d: Int, _ h: Int = 12, _ min: Int = 0) -> Date {
        Rules.calendar.date(from: DateComponents(year: y, month: m, day: d, hour: h, minute: min))!
    }
    private func finished(_ month: String, _ at: Date, done: [String] = [], steps: [SessionStep]? = nil) -> SessionRecord {
        SessionRecord(month: month, startedAt: at, finishedAt: at, done: done, steps: steps)
    }

    // 13
    func testTakeDiskNoticeNextWorkday() throws {
        var lib = Library.starter()
        let a = lib.copies[1], b = lib.copies[2]          // A at home, B at work
        let swap = SessionStep(id: "swap", title: "Pack Swap disk A for work", detail: "", symbol: "bag.fill", copyID: a.id)
        // The swap step flips the places; the notice still names A as the disk to take.
        lib.copies[1].place = .work; lib.copies[2].place = .home
        let friday = date(2027, 3, 26, 19)                 // a Friday evening
        let n = try XCTUnwrap(Rules.takeDiskNotice(lib, session: finished("2027-03", friday, done: ["swap"], steps: [swap])))
        XCTAssertEqual(n.text, "Take \(a.name) to work today and bring \(b.name) home.")
        XCTAssertEqual(Rules.calendar.dateComponents([.weekday, .hour, .minute, .day], from: n.date),
                       DateComponents(day: 29, hour: 7, minute: 30, weekday: 2))   // Monday 07:30
        XCTAssertNil(Rules.takeDiskNotice(lib, session: finished("2027-03", friday, done: [], steps: [swap])))
    }

    // 12
    func testDayBeforeNoticeNamesDisks() throws {
        var lib = Library.starter()
        let session = date(2027, 3, 27, 17)
        let n = try XCTUnwrap(Rules.dayBeforeNotice(lib, session: session))
        XCTAssertEqual(Rules.calendar.dateComponents([.day, .hour], from: n.date), DateComponents(day: 26, hour: 18))
        XCTAssertTrue(n.text.hasPrefix("Tomorrow is backup day: find your disks."))
        XCTAssertTrue(n.text.contains("Swap disk A") && n.text.contains("Full clone of the Mac"))
        lib.skips = [SessionSkip(month: "2027-03", reason: "Away", at: session)]
        XCTAssertNil(Rules.dayBeforeNotice(lib, session: session))
    }

    // 15
    func testYearStrip() {
        var lib = Library()
        lib.sessions = [finished("2027-01", date(2027, 1, 27)), finished("2027-03", date(2027, 3, 27))]
        lib.skips = [SessionSkip(month: "2027-02", reason: "Ill", at: date(2027, 2, 20))]
        let cells = Rules.yearMonths(lib, year: 2027, now: date(2027, 5, 3))
        XCTAssertEqual(cells.map(\.state)[0...5], [.done, .skipped("Ill"), .done, .missed, .open, .future])
        XCTAssertEqual(Rules.yearCountText(cells), "2 of 12 months done")
    }

    // 17
    func testSkipsStopRemindersAndCountInARow() {
        var lib = Library()
        let now = date(2027, 3, 10)
        XCTAssertFalse(Rules.sessionClosed(lib, month: "2027-03"))
        lib.skips = [SessionSkip(month: "2027-02", reason: "Away", at: date(2027, 2, 2))]
        XCTAssertEqual(Rules.skipsInARow(lib, now: now), 1)
        lib.skips.append(SessionSkip(month: "2027-03", reason: "Disks elsewhere", at: now))
        XCTAssertTrue(Rules.sessionClosed(lib, month: "2027-03"))
        XCTAssertEqual(Rules.skipsInARow(lib, now: now), 2)
        XCTAssertEqual(Rules.monthKey("2027-01", adding: -1), "2026-12")
    }

    // 16
    func testSessionSummaryForParagon() {
        var lib = Library.starter()
        let start = date(2027, 3, 27, 17)
        let steps = [SessionStep(id: "photos", title: "Export the photos", detail: "", symbol: "", copyID: nil)]
        var s = finished("2027-03", start, steps: steps); s.later = ["photos"]
        lib.restoreTests = [RestoreTest(date: start.addingTimeInterval(600), passed: true, compared: true),
                            RestoreTest(date: start.addingTimeInterval(900), passed: true, compared: false, folder: true)]   // the drill does not count
        let text = Rules.sessionSummary(lib, session: s, now: start)
        XCTAssertTrue(text.contains("27 Mar 2027"))
        XCTAssertTrue(text.contains("of 5 copies fresh"))
        XCTAssertTrue(text.contains("Restore test: passed, compared by the Mac."))
        XCTAssertTrue(text.contains("Put off: Export the photos."))
        XCTAssertNotNil(Rules.paragonLink(text: text))
    }

    // 48
    func testYearReview() {
        var lib = Library()
        lib.sessions = [finished("2026-01", date(2026, 1, 27)), finished("2026-03", date(2026, 3, 27)), finished("2027-01", date(2027, 1, 27))]
        lib.skips = [SessionSkip(month: "2026-02", reason: "Away", at: date(2026, 2, 1))]
        lib.restoreTests = [RestoreTest(date: date(2026, 1, 27), passed: true, compared: true),
                            RestoreTest(date: date(2026, 3, 27), passed: true, compared: false),
                            RestoreTest(date: date(2026, 4, 2), passed: false, compared: true)]
        lib.photoExports = [PhotoExport(date: date(2026, 4, 1))]
        lib.retired = [RetiredDisk(name: "Old disk", date: date(2026, 6, 1), erased: true)]
        let r = Rules.yearReview(lib, year: 2026)
        XCTAssertEqual(r, YearReview(year: 2026, sessionsDone: 2, restorePassed: 2, restoreCompared: 1, photoExports: 1,
                                     monthsSkipped: 1, disksRetired: 1, longestGapDays: 59))
        XCTAssertEqual(Rules.reviewYear(now: date(2027, 1, 5)), 2026)
        XCTAssertEqual(Rules.reviewYear(now: date(2026, 12, 5)), 2026)
        XCTAssertNil(Rules.reviewYear(now: date(2026, 6, 5)))
        XCTAssertTrue(Rules.yearReviewText(r).hasPrefix("2026 in backups"))
    }

    // 49
    func testPartnerMessageSaysWhereTheDisksAre() {
        var lib = Library.starter()
        let now = date(2027, 3, 27)
        XCTAssertFalse(Rules.partnerMessage(lib, now: now).contains("The disks:"))
        lib.rescue.whereDisks = "Hall cupboard and locker 12"
        XCTAssertTrue(Rules.partnerMessage(lib, now: now).contains("The disks: Hall cupboard and locker 12."))
        lib.rescue.whereDisks = "Hall ABCD-EFGH-1234-5678-WXYZ"   // looks like a key: never in the message
        XCTAssertFalse(Rules.partnerMessage(lib, now: now).contains("The disks:"))
    }
}
