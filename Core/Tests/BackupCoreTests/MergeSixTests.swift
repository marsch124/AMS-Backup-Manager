import XCTest
@testable import BackupCore

/// 0.6 stored parts: an older file still opens, and two devices join without losing anything.
final class MergeSixTests: XCTestCase {
    func testOldFileOpensAndNewPartsJoin() throws {
        let old = try JSONDecoder().decode(Library.self, from: Data(#"{"copies":[]}"#.utf8))
        XCTAssertTrue(old.wordChecks.isEmpty && old.skips.isEmpty && old.keyPlaces.isEmpty)
        let t0 = Date(timeIntervalSince1970: 1_000), t1 = Date(timeIntervalSince1970: 2_000)
        var a = Library(), b = Library()
        a.wordChecks = [WordCheck(id: "twoStep", confirmedAt: t0, answer: false)]
        b.wordChecks = [WordCheck(id: "twoStep", confirmedAt: t1, answer: true)]
        let place = KeyPlace(what: "FileVault key", place: "Safe at home", updatedAt: t0)
        a.keyPlaces = [place]
        var newer = place; newer.place = "Safe at work"; newer.updatedAt = t1
        b.keyPlaces = [newer]
        b.skips = [SessionSkip(month: "2026-12", reason: "Away", at: t1)]
        let m = Rules.merge(a, b)
        XCTAssertEqual(m.wordChecks.first?.answer, true)
        XCTAssertEqual(m.keyPlaces.map(\.place), ["Safe at work"])
        XCTAssertEqual(m.skips.count, 1)
    }
}
