import XCTest
@testable import BackupCore

/// 0.6 Rescue rules: drill, letter, key guard, your-word timing, retiring a disk, Siri's answer.
final class RescueRulesTests: XCTestCase {
    private let now = Date(timeIntervalSince1970: 1_800_000_000)
    private func ago(_ days: Double) -> Date { now.addingTimeInterval(-days * 86_400) }

    func testDrillDueAfterAYearAndKeptApartFromTheMonthlyTest() {
        var lib = Library()
        XCTAssertTrue(RescueRules.drillDue(lib, now: now))
        lib.restoreTests = [RestoreTest(date: ago(10), passed: true, compared: true),
                            RescueRules.drillResult(copyID: nil, passed: true, now: ago(100))]
        XCTAssertFalse(RescueRules.drillDue(lib, now: now))
        XCTAssertEqual(RescueRules.lastDrill(lib)?.compared, false)
        // The drill (your word, newer or not) never changes the monthly one-file proof.
        lib.restoreTests.append(RescueRules.drillResult(copyID: nil, passed: true, now: ago(1)))
        XCTAssertEqual(Rules.lastRestore(lib)?.compared, true)
        lib.restoreTests = [RescueRules.drillResult(copyID: nil, passed: true, now: ago(366))]
        XCTAssertTrue(RescueRules.drillDue(lib, now: now))
    }

    func testLetterDueAfterAYearAndCareLineOnlyInDecember() {
        var lib = Library()
        lib.letterMadeAt = ago(364)
        XCTAssertFalse(RescueRules.letterDue(lib, now: now))
        lib.letterMadeAt = ago(365)
        XCTAssertTrue(RescueRules.letterDue(lib, now: now))
        var dec = DateComponents(); dec.year = 2027; dec.month = 12; dec.day = 2
        var jun = dec; jun.month = 6
        let d = Rules.calendar.date(from: dec)!, j = Rules.calendar.date(from: jun)!
        XCTAssertTrue(RescueRules.careItems(Library(), now: d).contains { $0.id == "letter" })
        XCTAssertFalse(RescueRules.careItems(Library(), now: j).contains { $0.id == "letter" })
    }

    func testKeyGuardRefusesKeysButNotPlaces() {
        XCTAssertTrue(RescueRules.looksLikeSecret("ABCD-EFGH-1234-5678-WXYZ-9876"))
        XCTAssertTrue(RescueRules.looksLikeSecret("key is 7h3k-9pq2-xx81-mm04"))
        XCTAssertTrue(RescueRules.looksLikeSecret("a8F3kQ9zL2mN7pR4tV6wX1yB"))
        XCTAssertFalse(RescueRules.looksLikeSecret("Grey folder in the desk, second drawer"))
        XCTAssertFalse(RescueRules.looksLikeSecret("Safe at work - locker 12 - top shelf"))
        XCTAssertFalse(RescueRules.looksLikeSecret("Recovery contact: Sam Example"))
    }

    func testYourWordAskedAgainMonthlyOrYearly() {
        var lib = Library()
        XCTAssertTrue(RescueRules.word(.oneUnplugged, in: lib, now: now).due)
        RescueRules.say(.oneUnplugged, true, now: ago(20), in: &lib)
        RescueRules.say(.twoStep, true, now: ago(200), in: &lib)
        XCTAssertFalse(RescueRules.word(.oneUnplugged, in: lib, now: now).due)
        XCTAssertFalse(RescueRules.word(.twoStep, in: lib, now: now).due)
        XCTAssertTrue(RescueRules.word(.oneUnplugged, in: lib, now: now.addingTimeInterval(15 * 86_400)).due)
        RescueRules.say(.oneUnplugged, false, now: now, in: &lib)
        XCTAssertEqual(lib.wordChecks.filter { $0.id == "oneUnplugged" }.count, 1)
        XCTAssertEqual(RescueRules.word(.oneUnplugged, in: lib, now: now).answer, false)
    }

    func testRetireRemovesTheCopyAndKeepsARecord() {
        let disk = BackupCopy(name: "Old disk", kind: .swapDisk, tool: .timeMachine, place: .home)
        var lib = Library(copies: [disk])
        RescueRules.retire(disk.id, erased: true, now: now, in: &lib)
        XCTAssertTrue(lib.copies.isEmpty)
        XCTAssertEqual(lib.removed, [disk.id])
        XCTAssertEqual(lib.retired.map(\.name), ["Old disk"])
        XCTAssertEqual(lib.retired.first?.erased, true)
    }

    func testSiriAnswerNamesTheHeadlineAndTheWorstCopy() {
        XCTAssertEqual(RescueRules.siriAnswer(Library(), now: now), "No copies are set up yet. Open AMS Backup Manager to add them.")
        let box = BackupCopy(name: "Mirror box", kind: .mirrorBox, tool: .timeMachine, place: .home, lastBackup: ago(1), evidence: .app)
        let b = BackupCopy(name: "Swap disk B", kind: .swapDisk, tool: .timeMachine, place: .work, lastBackup: ago(71), evidence: .app)
        let lib = Library(copies: [box, b])
        XCTAssertEqual(RescueRules.siriAnswer(lib, now: now), "1 of 2 copies are fresh. Swap disk B needs you most: late, 71 days ago.")
    }
}
