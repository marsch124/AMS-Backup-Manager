import XCTest
@testable import BackupCore

/// 0.6 Mac checks. Invented values only.
final class MacChecksTests: XCTestCase {
    let now = Date(timeIntervalSince1970: 1_800_000_000)
    private func ago(_ days: Double) -> Date { now.addingTimeInterval(-days * 86_400) }
    private func report(_ change: (inout MacReport) -> Void = { _ in }) -> MacReport {
        var r = MacReport(macName: "Invented Mac", reportedAt: ago(0.1), canReadTimeMachine: true, canReadCloner: true, systemVersion: "26.0")
        change(&r); return r
    }

    // Pick 3
    func testSilentStop() {
        let box = BackupCopy(name: "Mirror box", kind: .mirrorBox, tool: .timeMachine, place: .home, lastBackup: ago(4), evidence: .app)
        let swap = BackupCopy(name: "Swap disk A", kind: .swapDisk, tool: .timeMachine, place: .home, lastBackup: ago(20), evidence: .app)
        var lib = Library(copies: [box, swap], macReport: report())
        XCTAssertEqual(MacChecks.silentStops(lib, now: now).map(\.name), ["Mirror box"])
        XCTAssertEqual(MacChecks.silentStops(lib, now: now, pluggedSince: [swap.id: ago(5)]).count, 2)
        XCTAssertEqual(MacChecks.silentStops(lib, now: now, pluggedSince: [swap.id: ago(1)]).count, 1)   // just plugged in: give it time
        lib.macReport?.reportedAt = ago(2)                                                                 // the Mac was off
        XCTAssertTrue(MacChecks.silentStops(lib, now: now).isEmpty)
        lib.macReport?.reportedAt = ago(0.1); lib.copies[0].lastBackup = ago(2)
        XCTAssertTrue(MacChecks.silentStops(lib, now: now).isEmpty)
    }

    // Pick 4
    func testDiskFilling() {
        var c = BackupCopy(name: "Swap disk A", kind: .swapDisk, tool: .timeMachine, place: .home, freeBytes: 320_000_000_000, totalBytes: 4_000_000_000_000)
        XCTAssertEqual(MacChecks.fullness(c)?.percentFull, 92)
        XCTAssertEqual(MacChecks.fullTitle(c, MacChecks.fullness(c)!), "Swap disk A is 92 % full")
        c.freeBytes = 1_000_000_000_000
        XCTAssertNil(MacChecks.fullness(c))
        c.totalBytes = nil; c.freeBytes = 80_000_000_000
        XCTAssertNotNil(MacChecks.fullness(c))
        XCTAssertTrue(Rules.careItems(Library(copies: [c]), now: now).contains { $0.id == "full-\(c.id)" })
    }

    // Pick 5
    func testSSDWear() {
        XCTAssertFalse(MacChecks.ssdWorn(report { $0.ssdUsedPercent = 2; $0.ssdSparePercent = 100; $0.ssdWarning = false }))
        XCTAssertTrue(MacChecks.ssdWorn(report { $0.ssdUsedPercent = 80 }))
        XCTAssertTrue(MacChecks.ssdWorn(report { $0.ssdSparePercent = 9 }))
        XCTAssertTrue(MacChecks.ssdWorn(report { $0.ssdWarning = true }))
        XCTAssertFalse(MacChecks.ssdWorn(report()))   // not read: no claim either way
    }

    // Pick 6
    func testBackblazeRecord() {
        let xml = #"<?xml version="1.0" encoding="UTF-8"?><contents><lastbackupcompleted gmt_millis="1799990000000" local_datetime="invented" /></contents>"#
        XCTAssertEqual(BackblazeRecord.lastCompleted(Data(xml.utf8)), Date(timeIntervalSince1970: 1_799_990_000))
        XCTAssertNil(BackblazeRecord.lastCompleted(Data("<contents><other/></contents>".utf8)))
        XCTAssertNil(BackblazeRecord.lastCompleted(Data("rubbish".utf8)))
        var net = BackupCopy(name: "Internet copy", kind: .internet, tool: .backblaze, place: .internet, lastBackup: ago(1), evidence: .told)
        XCTAssertTrue(MacChecks.takeBackblaze(&net, last: ago(0.5)))
        XCTAssertEqual(net.evidence, .app)
        XCTAssertFalse(MacChecks.takeBackblaze(&net, last: ago(3)))   // only forwards
    }

    // Picks 7, 8, 10
    func testWordDue() {
        XCTAssertTrue(MacChecks.wordDue(nil, everyMonths: 3, now: now))
        XCTAssertFalse(MacChecks.wordDue(WordCheck(id: "macMiniUnique", confirmedAt: ago(60), answer: true), everyMonths: 3, now: now))
        XCTAssertTrue(MacChecks.wordDue(WordCheck(id: "macMiniUnique", confirmedAt: ago(100), answer: true), everyMonths: 3, now: now))
        XCTAssertEqual(MacChecks.askEvery(.photosOriginals), 12)
        // One rule for every page: Rescue asks as often as This Mac.
        for key in WordCheck.Key.allCases { XCTAssertEqual(RescueRules.months(key), MacChecks.askEvery(key)) }
        XCTAssertEqual(MacChecks.askEvery(.oneUnplugged), 1)
    }

    // Pick 35
    func testMonthsUntilFull() {
        let samples = [SizeSample(date: ago(61), bytes: 400_000_000_000), SizeSample(date: ago(0.5), bytes: 420_000_000_000)]
        let m = MacChecks.monthsUntilFull(samples, freeBytes: 140_000_000_000)!   // ~10 GB a month
        XCTAssertEqual(m, 14, accuracy: 0.6)
        XCTAssertNil(MacChecks.monthsUntilFull([samples[1]], freeBytes: 1))
        XCTAssertNil(MacChecks.monthsUntilFull(samples.reversed().map { SizeSample(date: $0.date, bytes: 800_000_000_000 - $0.bytes) }, freeBytes: 1))
        let disk = BackupCopy(name: "Swap disk A", kind: .swapDisk, tool: .timeMachine, place: .home, freeBytes: 40_000_000_000)
        let lib = Library(copies: [disk], photoSizes: samples)
        XCTAssertTrue(Rules.careItems(lib, now: now).contains { $0.id == "photos-full" })
        XCTAssertEqual(MacChecks.photoGrowthSentence(disk, months: 14.2), "At this rate the photos fill Swap disk A in about 14 months")
    }

    // Picks 43, 46
    func testBoxExtras() {
        let shares = #"{"success":true,"data":{"shares":[{"name":"homes"},{"name":"Time Machine","quota_value":3145728,"share_quota_used":1048576}]}}"#
        let q = SynologyExtrasParser.timeMachineShare(Data(shares.utf8))
        XCTAssertEqual(q?.limitBytes, 3_298_534_883_328)
        XCTAssertEqual(q?.usedBytes, 1_099_511_627_776)
        XCTAssertNil(SynologyExtrasParser.timeMachineShare(Data(#"{"success":true,"data":{"shares":[{"name":"Time Machine"}]}}"#.utf8)))
        XCTAssertNil(SynologyExtrasParser.timeMachineShare(Data(#"{"success":false,"error":{"code":105}}"#.utf8)))
        XCTAssertEqual(SynologyExtrasParser.update(Data(#"{"success":true,"data":{"update":{"available":true,"version":"DSM 7.3-1"}}}"#.utf8))?.waiting, true)
        XCTAssertEqual(SynologyExtrasParser.update(Data(#"{"success":true,"data":{"allow_upgrade":false,"status":"none"}}"#.utf8))?.waiting, false)
        XCTAssertNil(SynologyExtrasParser.update(Data(#"{"success":true,"data":{"status":"odd"}}"#.utf8)))
    }
}
