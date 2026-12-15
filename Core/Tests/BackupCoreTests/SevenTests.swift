import XCTest
@testable import BackupCore

/// 0.7: one small test per new rule.
final class SevenTests: XCTestCase {
    let now: Date = { var c = DateComponents(); c.year = 2026; c.month = 12; c.day = 15; c.hour = 12; return Rules.calendar.date(from: c)! }()
    func day(_ n: Int) -> Date { now.addingTimeInterval(Double(n) * 86_400) }

    /// Fresh and proven: two swap disks (one at work), a clone, a compared restore test, no box, no internet copy.
    func safeLibrary() -> Library {
        var lib = Library(copies: [
            BackupCopy(name: "Swap disk A", kind: .swapDisk, tool: .timeMachine, place: .home, lastBackup: day(-2), evidence: .app),
            BackupCopy(name: "Swap disk B", kind: .swapDisk, tool: .timeMachine, place: .work, lastBackup: day(-3), evidence: .app),
            BackupCopy(name: "Clone", kind: .clone, tool: .carbonCopyCloner, place: .home, lastBackup: day(-4), evidence: .app),
        ])
        lib.restoreTests = [RestoreTest(date: day(-1), passed: true, compared: true)]
        return lib
    }

    func testAwayNeverMakesSafe() {
        var lib = safeLibrary()
        lib.copies[0].lastBackup = day(-70)            // late
        let before = Rules.todayVerdict(lib, now: now)
        lib.away = AwayPlan(on: true, until: day(20), updatedAt: now)
        XCTAssertTrue(Rules.isAway(lib, now: now))
        XCTAssertEqual(Rules.todayVerdict(lib, now: now), before)
        XCTAssertEqual(before.word, "Needs you")
        XCTAssertNotNil(Rules.awaySentence(lib, now: now))
        XCTAssertFalse(Rules.isAway(lib, now: day(22)))   // over after the return day
    }

    func testAwayRestsRemindersAndPlansReturnEvening() {
        var lib = safeLibrary()
        lib.away = AwayPlan(on: true, until: day(19), updatedAt: now)   // back 3 Jan, after the 27th
        let plan = Rules.plannedReminders(lib, now: now)
        let ends = Rules.awayEnds(lib.away!)
        XCTAssertTrue(plan.allSatisfy { $0.date >= ends || $0.id == Rules.backID })
        let back = plan.first { $0.id == Rules.backID }
        XCTAssertNotNil(back)
        XCTAssertEqual(Rules.calendar.component(.hour, from: back!.date), lib.settings.sessionHour)
        XCTAssertTrue(Rules.calendar.isDate(back!.date, inSameDayAs: day(19)))
        lib.away?.on = false
        XCTAssertTrue(Rules.plannedReminders(lib, now: now).contains { $0.id == "session-0" })
    }

    func testNewestCopyAgainstLimit() {
        var lib = safeLibrary()
        lib.copies = lib.copies.map { var c = $0; c.lastBackup = day(-64); return c }
        let line = Rules.lossLine(lib, now: now)
        XCTAssertEqual(line.text, "Your newest copy is 64 days old; your limit is 7 days.")
        XCTAssertTrue(line.over)
        lib.copies[1].lastBackup = day(-2)
        XCTAssertEqual(Rules.lossLine(lib, now: now).text, "Your newest copy is 2 days old; your limit is 7 days.")
        XCTAssertFalse(Rules.lossLine(lib, now: now).over)
        // Fresh and proven but the newest copy is older than the limit: never Safe.
        var old = safeLibrary()
        old.copies = old.copies.map { var c = $0; c.lastBackup = day(-20); return c }
        old.restoreTests = [RestoreTest(date: day(-1), passed: true, compared: true)]
        XCTAssertNotEqual(Rules.todayVerdict(old, now: now).word, "Safe")
        XCTAssertEqual(Rules.todayVerdict(safeLibrary(), now: now).word, "Safe")
    }

    /// B1: an internet copy counted on your word never makes the card Safe, and does not "count now" while away.
    func testInternetOnYourWordIsNotProof() {
        var lib = safeLibrary()
        lib.copies.append(BackupCopy(name: "Internet copy", kind: .internet, tool: .backblaze, place: .internet, lastBackup: now, evidence: .told))
        XCTAssertNotEqual(Rules.todayVerdict(lib, now: now).word, "Safe")
        lib.away = AwayPlan(on: true, until: day(5), updatedAt: now)
        XCTAssertFalse(Rules.awayCounts(lib, now: now).contains("keeps running"))
        lib.copies[3].evidence = .app
        XCTAssertEqual(Rules.todayVerdict(lib, now: now).word, "Safe")
        XCTAssertTrue(Rules.awayCounts(lib, now: now).contains("keeps running"))
    }

    func testCatchUpOrderAfter45Days() {
        var lib = safeLibrary()
        lib.copies.insert(BackupCopy(name: "Internet copy", kind: .internet, tool: .backblaze, place: .internet, lastBackup: day(-1), evidence: .app), at: 0)
        XCTAssertFalse(Rules.needsCatchUp(lib, now: now))
        XCTAssertEqual(Rules.sessionSteps(lib, now: now).first?.id.hasPrefix("check-"), true)   // normal order
        lib.copies[1].lastBackup = day(-46)
        XCTAssertTrue(Rules.needsCatchUp(lib, now: now))
        let steps = Rules.sessionSteps(lib, now: now)
        XCTAssertEqual(steps[0].id, "plug-\(lib.copies[1].id)")       // the Time Machine disk first
        XCTAssertEqual(steps[1].id, "plug-\(lib.copies[3].id)")       // then the clone
        XCTAssertEqual(steps[2].id, "restore")                          // then the one-file test
        XCTAssertTrue(steps[0].detail.contains("all night"))
        XCTAssertTrue(steps[1].detail.contains("hours"))
        lib.copies[1].lastBackup = day(-45)                              // 45 is not more than 45
        XCTAssertFalse(Rules.needsCatchUp(lib, now: now))
        lib.copies[2].lastBackup = day(-60)                              // the disk at work is out of reach: no catch-up
        XCTAssertFalse(Rules.needsCatchUp(lib, now: now))
    }

    func testThreeAtMostInUrgencyOrder() {
        let split = Rules.waitingSplit(["letter", "photos", "restore", "ssd", "full-x", "drill"])
        XCTAssertEqual(split.top, ["ssd", "full-x", "restore"])
        XCTAssertEqual(split.more, ["photos", "drill", "letter"])
        XCTAssertEqual(Rules.waitingSplit(["photos", "restore"]).more, [])
    }

    func testQuestionsDueSet() {
        var lib = safeLibrary()
        XCTAssertEqual(Rules.dueQuestions(lib, now: now), Rules.questionOrder)
        RescueRules.say(.twoStep, true, now: day(-10), in: &lib)           // yearly: not due
        RescueRules.say(.iPhoneBackup, true, now: day(-40), in: &lib)      // monthly: due again
        RescueRules.notSure(.macMiniUnique, now: day(-10), in: &lib)       // not sure: due at the next session
        lib.macReport = MacReport(macName: "Mac", reportedAt: now, canReadTimeMachine: true, canReadCloner: true, systemVersion: "26", fileVaultOn: true)
        let due = Rules.dueQuestions(lib, now: now)
        XCTAssertFalse(due.contains(.twoStep))
        XCTAssertFalse(due.contains(.fileVault))                          // the Mac read it
        XCTAssertTrue(due.contains(.iPhoneBackup))
        XCTAssertFalse(due.contains(.macMiniUnique))
        XCTAssertTrue(Rules.dueQuestions(lib, now: day(25)).contains(.macMiniUnique))
        XCTAssertNil(RescueRules.word(.macMiniUnique, in: lib, now: now).answer)   // not sure is never a yes or no
        XCTAssertEqual(Rules.sessionSteps(lib, now: now).first { $0.id == "questions" }?.title, "\(due.count) quick questions")
    }

    func testUnknownPartsAndFormatSurvive() throws {
        let json = #"{"formatVersion":2,"copies":[],"futurePart":{"a":[1,true,"x"]},"away":{"on":true,"until":"2027-01-03T00:00:00Z","updatedAt":"2026-12-15T00:00:00Z"}}"#
        let d = JSONDecoder(); d.dateDecodingStrategy = .iso8601
        let e = JSONEncoder(); e.dateEncodingStrategy = .iso8601
        let lib = try d.decode(Library.self, from: Data(json.utf8))
        XCTAssertEqual(lib.away?.on, true)
        let again = try d.decode(Library.self, from: e.encode(lib))
        XCTAssertEqual(again.extras["futurePart"], lib.extras["futurePart"])
        XCTAssertEqual(Library.currentFormat, 2)
        let merged = Rules.merge(Library(), again)
        XCTAssertNotNil(merged.extras["futurePart"])
        XCTAssertEqual(merged.away, again.away)
    }
}
