import XCTest
@testable import BackupCore

/// 0.6.1: back a step, the practice message, PARAGON's date mark, the export note.
final class SixOneTests: XCTestCase {
    func testPreviousStep() {
        let steps = ["a", "b", "c"].map { SessionStep(id: $0, title: $0, detail: "", symbol: "x", copyID: nil) }
        var r = SessionRecord(month: "2026-12", startedAt: Date())
        XCTAssertNil(Rules.previousStep(steps, record: r))
        r.done = ["a"]; r.later = ["b"]
        XCTAssertEqual(Rules.previousStep(steps, record: r)?.id, "b")
        r.done = ["a", "c"]
        XCTAssertEqual(Rules.previousStep(steps, record: r)?.id, "c")   // all handled: back to the last
    }

    func testPracticeMessageSaysPractice() {
        let m = Rules.practiceMessage(partner: "Anna", now: Date())
        XCTAssertTrue(m.hasPrefix("Hi Anna"))
        XCTAssertTrue(m.contains("practice round"))
        XCTAssertFalse(m.contains("copies are fresh"))
    }

    func testParagonDateMark() {
        var c = DateComponents(); c.year = 2026; c.month = 12; c.day = 27; c.hour = 17
        let d = Rules.calendar.date(from: c)!
        XCTAssertTrue(Rules.paragonSessionText(d).hasSuffix(">2026-12-27T17:00"))
    }

    func testExportNoteIsOptional() throws {
        let old = try JSONDecoder().decode(PhotoExport.self, from: Data(#"{"id":"A0000000-0000-4000-8000-000000000009","date":0}"#.utf8))
        XCTAssertNil(old.note)
    }
}

/// 0.6.1: words instead of rings.
final class VerdictTests: XCTestCase {
    func testVerdict() {
        XCTAssertEqual(Rules.verdict(fresh: 5, total: 5, anyLate: false, proven: true).word, "Safe")
        // All fresh but not proven (no restore test, or dates only on your word): never Safe.
        XCTAssertEqual(Rules.verdict(fresh: 5, total: 5, anyLate: false, proven: false).word, "Nearly safe")
        XCTAssertEqual(Rules.verdict(fresh: 4, total: 5, anyLate: false, proven: true).word, "Nearly safe")
        XCTAssertEqual(Rules.verdict(fresh: 4, total: 5, anyLate: true, proven: true).health, .late)
        XCTAssertEqual(Rules.verdict(fresh: 0, total: 5, anyLate: false, proven: false).word, "Needs you")
    }

    func testSessionWhy() {
        let swap = SessionStep(id: "swap", title: "", detail: "", symbol: "x", copyID: nil)
        XCTAssertTrue(Rules.sessionWhy([swap]).contains("fire"))
        XCTAssertFalse(Rules.sessionWhy([]).contains("fire"))
    }
}
