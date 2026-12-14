import XCTest
@testable import BackupCore

final class WidgetSnapshotTests: XCTestCase {
    func testSnapshotCountsAndAgesLikeTheTodayPage() throws {
        let now = Date(timeIntervalSince1970: 1_797_000_000)
        func day(_ n: Int) -> Date { now.addingTimeInterval(Double(-n) * 86_400) }
        let box = BackupCopy(name: "Box", kind: .mirrorBox, tool: .timeMachine, place: .home, lastBackup: day(1), evidence: .app)
        let swap = BackupCopy(name: "Swap", kind: .swapDisk, tool: .timeMachine, place: .work, lastBackup: day(20), evidence: .told)
        let planned = BackupCopy(name: "Cloud", kind: .internet, tool: .backblaze, place: .internet, setUp: false)
        let lib = Library(copies: [box, swap, planned])
        let snap = WidgetSnapshot.make(library: lib, now: now)
        XCTAssertEqual(snap.fresh, 2)
        XCTAssertEqual(snap.total, 3)
        XCTAssertEqual(snap.title, "Nearly there")
        XCTAssertEqual(snap.copies.map(\.key), ["mirrorBox", "swapDiskWork", "internet"])
        XCTAssertEqual(snap.copies[2].health(on: now), .unknown)

        // The box (3-day limit) turns amber 4 days after its backup; the widget works that out without the app.
        XCTAssertEqual(snap.copies[0].health(on: now), .good)
        let later = now.addingTimeInterval(4 * 86_400)
        XCTAssertEqual(snap.copies[0].health(on: later), .soon)
        XCTAssertEqual(snap.freshCount(on: later), 1)
        XCTAssertEqual(snap.words(on: later).title, "2 copies need you")
        XCTAssertEqual(snap.words(on: now).title, "Nearly there")
        XCTAssertTrue(snap.changeDates(after: now).contains { abs($0.timeIntervalSince(day(1).addingTimeInterval(4 * 86_400))) < 1 })
        XCTAssertFalse(snap.isOld(on: now.addingTimeInterval(2 * 86_400)))
        XCTAssertTrue(snap.isOld(on: now.addingTimeInterval(4 * 86_400)))

        // Round trip through JSON, as the Keychain holds it.
        let e = JSONEncoder(); e.dateEncodingStrategy = .iso8601
        let d = JSONDecoder(); d.dateDecodingStrategy = .iso8601
        XCTAssertEqual(try d.decode(WidgetSnapshot.self, from: e.encode(snap)).fresh, 2)
    }
}
