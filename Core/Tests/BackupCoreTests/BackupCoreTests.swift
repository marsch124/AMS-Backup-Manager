import XCTest
@testable import BackupCore

final class BackupCoreTests: XCTestCase {
    override func setUp() {
        super.setUp()
        Rules.calendar.timeZone = TimeZone(identifier: "Europe/Stockholm")!
    }

    // MARK: helpers
    private func date(_ y: Int, _ m: Int, _ d: Int, _ h: Int = 0, _ min: Int = 0) -> Date {
        var c = DateComponents(); c.year = y; c.month = m; c.day = d; c.hour = h; c.minute = min
        return Rules.calendar.date(from: c)!
    }
    private let now0: Date = {
        var c = DateComponents(); c.year = 2027; c.month = 3; c.day = 14; c.hour = 10
        var cal = Rules.calendar; cal.timeZone = TimeZone(identifier: "Europe/Stockholm")!
        return cal.date(from: c)!
    }()
    private func ago(_ days: Double) -> Date { now0.addingTimeInterval(-days * 86_400) }
    private func copy(_ name: String, _ kind: CopyKind, _ place: Place, days: Double? = 0.5, setUp: Bool = true, bought: Int? = nil, updated: Date? = nil) -> BackupCopy {
        BackupCopy(name: name, kind: kind, tool: .timeMachine, place: place, setUp: setUp,
                   lastBackup: days.map { ago($0) }, evidence: .app, boughtYear: bought, updatedAt: updated ?? now0)
    }
    private func goodLibrary(swapB: Place = .work) -> Library {
        var lib = Library(copies: [
            copy("Mirror box", .mirrorBox, .home, days: 1),
            copy("Swap disk A", .swapDisk, .home, days: 10),
            copy("Swap disk B", .swapDisk, swapB, days: 10),
            copy("Clone", .clone, .home, days: 10),
            copy("Internet copy", .internet, .internet, days: 1),
        ])
        lib.restoreTests = [RestoreTest(date: ago(10), passed: true, compared: true)]
        return lib
    }

    // MARK: limits
    func testLimitsMirrorBox() {
        let l = Limits.for(.mirrorBox)
        XCTAssertEqual(l.health(days: 3), .good); XCTAssertEqual(l.health(days: 4), .soon)
        XCTAssertEqual(l.health(days: 7), .soon); XCTAssertEqual(l.health(days: 8), .late)
    }
    func testLimitsSwapDisk() {
        let l = Limits.for(.swapDisk)
        XCTAssertEqual(l.health(days: 35), .good); XCTAssertEqual(l.health(days: 36), .soon)
        XCTAssertEqual(l.health(days: 60), .soon); XCTAssertEqual(l.health(days: 61), .late)
    }
    func testLimitsInternet() {
        let l = Limits.for(.internet)
        XCTAssertEqual(l.health(days: 2), .good); XCTAssertEqual(l.health(days: 3), .soon)
        XCTAssertEqual(l.health(days: 7), .soon); XCTAssertEqual(l.health(days: 8), .late)
    }

    // MARK: age and status
    func testAgeText() {
        XCTAssertEqual(Rules.ageText(now0.addingTimeInterval(-600), now: now0), "Just now")
        XCTAssertEqual(Rules.ageText(now0.addingTimeInterval(-3_600), now: now0), "1 hour ago")
        XCTAssertEqual(Rules.ageText(now0.addingTimeInterval(-5 * 3_600), now: now0), "5 hours ago")
        XCTAssertEqual(Rules.ageText(ago(1.2), now: now0), "Yesterday")
        XCTAssertEqual(Rules.ageText(ago(18.5), now: now0), "18 days ago")
    }
    func testStatusNotSetUpAndNoDate() {
        let off = Rules.status(of: copy("Box", .mirrorBox, .home, days: nil, setUp: false), now: now0)
        XCTAssertEqual(off.health, .unknown); XCTAssertEqual(off.text, "Not set up"); XCTAssertNotNil(off.action)
        let none = Rules.status(of: copy("Disk", .swapDisk, .home, days: nil), now: now0)
        XCTAssertEqual(none.health, .unknown); XCTAssertEqual(none.text, "No date yet")
    }

    // MARK: headline
    func testHeadlineLateCopyIsNamed() {
        var lib = goodLibrary()
        lib.copies[2].lastBackup = ago(80)
        let h = Rules.headline(lib, now: now0)
        XCTAssertEqual(h.health, .late)
        XCTAssertTrue(h.subtitle.contains("Swap disk B"))
        XCTAssertEqual(h.focus, lib.copies[2].id)
    }
    func testHeadlineNotProvenWithoutRestore() {
        var lib = goodLibrary(); lib.restoreTests = []
        let h = Rules.headline(lib, now: now0)
        XCTAssertNotEqual(h.health, .good)
        XCTAssertTrue(h.subtitle.contains("Not proven yet"))
    }
    func testHeadlineGreen() {
        let h = Rules.headline(goodLibrary(), now: now0)
        XCTAssertEqual(h.health, .good)
    }
    func testHeadlineSwapDisksTogetherNotGreen() {
        XCTAssertNotEqual(Rules.headline(goodLibrary(swapB: .home), now: now0).health, .good)
    }
    func testHeadlineNotSetUpNotGreen() {
        var lib = goodLibrary(); lib.copies[0].setUp = false
        XCTAssertNotEqual(Rules.headline(lib, now: now0).health, .good)
    }

    // MARK: session dates
    func testNextSession() {
        XCTAssertEqual(Rules.nextSession(after: date(2027, 3, 10), day: 27, hour: 17), date(2027, 3, 27, 17))
        XCTAssertEqual(Rules.nextSession(after: date(2027, 3, 27, 17, 1), day: 27, hour: 17), date(2027, 4, 27, 17))
        XCTAssertEqual(Rules.nextSession(after: date(2026, 12, 28), day: 27, hour: 17), date(2027, 1, 27, 17))
        XCTAssertEqual(Rules.nextSession(after: date(2027, 2, 5), day: 31, hour: 17), date(2027, 2, 28, 17))
    }
    func testNudges() {
        let s = date(2027, 3, 27, 17)
        XCTAssertEqual(Rules.nudges(for: s), [s, date(2027, 3, 29, 17), date(2027, 4, 1, 17)])
    }
    func testMonthKeyAndQuarter() {
        XCTAssertEqual(Rules.monthKey(date(2026, 12, 3)), "2026-12")
        XCTAssertEqual(Rules.monthKey(date(2027, 1, 31, 23)), "2027-01")
        XCTAssertEqual(Rules.quarterName(date(2026, 12, 14)), "Oct–Dec 2026")
        XCTAssertEqual(Rules.quarterName(date(2027, 1, 1)), "Jan–Mar 2027")
        XCTAssertEqual(Rules.quarterName(date(2027, 7, 1)), "Jul–Sep 2027")
    }

    // MARK: photos, restore, swap
    func testPhotosStatusEdges() {
        func status(_ days: Double?) -> Health {
            var lib = Library()
            if let days { lib.photoExports = [PhotoExport(date: ago(days))] }
            return Rules.photosStatus(lib, now: now0).health
        }
        XCTAssertEqual(status(100.5), .good); XCTAssertEqual(status(101.5), .soon)
        XCTAssertEqual(status(130.5), .soon); XCTAssertEqual(status(131.5), .late)
        XCTAssertEqual(status(nil), .unknown)
        XCTAssertEqual(Rules.photosStatus(Library(), now: now0).text, "Never exported")
    }
    func testRestoreStatus() {
        func status(_ days: Double?, passed: Bool = true) -> Health {
            var lib = Library()
            if let days { lib.restoreTests = [RestoreTest(date: ago(days), passed: passed, compared: true)] }
            return Rules.restoreStatus(lib, now: now0).health
        }
        XCTAssertEqual(status(nil), .unknown)
        XCTAssertEqual(status(35.5), .good); XCTAssertEqual(status(36.5), .soon)
        XCTAssertEqual(status(46.5), .late)
        // A failed test is red, and a newer failed one wipes out an older good one.
        XCTAssertEqual(status(1, passed: false), .late)
        var lib = Library()
        lib.restoreTests = [RestoreTest(date: ago(10), passed: true, compared: true), RestoreTest(date: ago(2), passed: false, compared: true)]
        XCTAssertEqual(Rules.restoreStatus(lib, now: now0).health, .late)
        // Your word without a comparison is never green.
        lib.restoreTests = [RestoreTest(date: ago(1), passed: true, compared: false)]
        XCTAssertEqual(Rules.restoreStatus(lib, now: now0).health, .soon)
    }

    func testStarterCopiesAreTheSameOnEveryDevice() {
        let merged = Rules.merge(Library.starter(), Library.starter())
        XCTAssertEqual(merged.copies.count, 5)
    }

    func testHeadlineNeedsTheAppsOwnEvidence() {
        var lib = Library(copies: [BackupCopy(name: "A", kind: .clone, tool: .other, place: .home, lastBackup: ago(1), evidence: .told)])
        lib.restoreTests = [RestoreTest(date: ago(1), passed: true, compared: true)]
        XCTAssertEqual(Rules.headline(lib, now: now0).health, .soon)
        lib.copies[0].evidence = .app
        XCTAssertEqual(Rules.headline(lib, now: now0).health, .good)
    }

    func testNewerSettingsWin() {
        var a = Library(), b = Library()
        b.settings.sessionDay = 12; b.settings.updatedAt = now0
        XCTAssertEqual(Rules.merge(a, b).settings.sessionDay, 12)
        a.settings.sessionDay = 3; a.settings.updatedAt = now0.addingTimeInterval(60)
        XCTAssertEqual(Rules.merge(a, b).settings.sessionDay, 3)
    }
    func testSwapDisksTogether() {
        XCTAssertFalse(Rules.swapDisksTogether(goodLibrary()))
        XCTAssertTrue(Rules.swapDisksTogether(goodLibrary(swapB: .home)))
        var one = goodLibrary(); one.copies.remove(at: 2)
        XCTAssertFalse(Rules.swapDisksTogether(one))
    }

    // MARK: session steps
    func testSessionSteps() {
        var lib = goodLibrary()
        lib.photoExports = [PhotoExport(date: ago(10))]
        let steps = Rules.sessionSteps(lib, now: now0)
        let ids = steps.map(\.id)
        XCTAssertTrue(ids.contains("plug-\(lib.copies[1].id)"))
        XCTAssertFalse(ids.contains("plug-\(lib.copies[2].id)"))
        XCTAssertTrue(ids.contains("restore")); XCTAssertTrue(ids.contains("tell"))
        XCTAssertFalse(ids.contains("photos"))
        XCTAssertTrue(ids.contains("swap"))
        lib.photoExports = []
        XCTAssertTrue(Rules.sessionSteps(lib, now: now0).map(\.id).contains("photos"))
    }

    // MARK: care items
    func testCareItems() {
        XCTAssertTrue(Rules.careItems(goodLibrary(), now: now0).filter { !["drill", "letter"].contains($0.id) }.isEmpty)   // 0.6 Rescue lines: RescueRulesTests
        var lib = goodLibrary(swapB: .home)
        lib.copies[3].boughtYear = 2022
        lib.macReport = MacReport(macName: "Mac", reportedAt: ago(1), canReadTimeMachine: false, canReadCloner: true, systemVersion: "26", updateWaiting: "macOS 26.8")
        let ids = Rules.careItems(lib, now: now0).map(\.id)
        XCTAssertTrue(ids.contains("access")); XCTAssertTrue(ids.contains("update")); XCTAssertTrue(ids.contains("together"))
        XCTAssertTrue(ids.contains("old-\(lib.copies[3].id)"))
    }

    // MARK: words for others
    func testPartnerMessage() {
        var lib = goodLibrary(); lib.copies[1].lastBackup = ago(80)
        let m = Rules.partnerMessage(lib, now: now0)
        XCTAssertTrue(m.contains("Swap disk A"))
        XCTAssertFalse(m.lowercased().contains("all safe"))
        XCTAssertFalse(Rules.partnerMessage(goodLibrary(), now: now0).lowercased().contains("all safe"))
    }
    func testParagonLink() throws {
        let url = try XCTUnwrap(Rules.paragonLink(text: "Backup session & more: 27 Mar"))
        XCTAssertEqual(url.scheme, "amspara"); XCTAssertEqual(url.host, "capture")
        let items = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems ?? []
        XCTAssertEqual(items.first { $0.name == "text" }?.value, "Backup session & more: 27 Mar")
        XCTAssertEqual(items.first { $0.name == "target" }?.value, "inbox")
    }

    // MARK: merge
    func testMerge() {
        let id = UUID()
        var a = Library(); var b = Library()
        a.copies = [BackupCopy(id: id, name: "Old", kind: .clone, tool: .other, place: .home, updatedAt: ago(5))]
        b.copies = [BackupCopy(id: id, name: "New", kind: .clone, tool: .other, place: .home, updatedAt: ago(1))]
        XCTAssertEqual(Rules.merge(a, b).copies.first?.name, "New")
        XCTAssertEqual(Rules.merge(b, a).copies.first?.name, "New")

        let t = RestoreTest(date: ago(3), passed: true, compared: true)
        a.restoreTests = [t]; b.restoreTests = [t, RestoreTest(date: ago(2), passed: false, compared: false)]
        XCTAssertEqual(Rules.merge(a, b).restoreTests.count, 2)

        b.removed = [id]
        XCTAssertTrue(Rules.merge(a, b).copies.isEmpty)
        XCTAssertTrue(Rules.merge(b, a).copies.isEmpty)

        a.rescue = Rescue(whereDisks: "old", updatedAt: ago(5))
        b.rescue = Rescue(whereDisks: "new", updatedAt: ago(1))
        XCTAssertEqual(Rules.merge(a, b).rescue.whereDisks, "new")
        XCTAssertEqual(Rules.merge(b, a).rescue.whereDisks, "new")
    }

    // MARK: library coding
    func testLibraryDecodesTolerantly() throws {
        let lib = try JSONDecoder().decode(Library.self, from: Data("{}".utf8))
        XCTAssertTrue(lib.copies.isEmpty); XCTAssertEqual(lib.settings.sessionDay, 27); XCTAssertEqual(lib.formatVersion, 1)
        let part = try JSONDecoder().decode(Library.self, from: Data(#"{"settings":{"ownerName":"X","partnerName":"Y","partnerAddress":"","sessionDay":1,"sessionHour":9,"remindersOn":false}}"#.utf8))
        XCTAssertEqual(part.settings.partnerName, "Y")
    }
    func testLibraryRoundTrip() throws {
        var lib = Library.starter(now: date(2026, 12, 14, 10))
        lib.restoreTests = [RestoreTest(date: date(2026, 12, 1), passed: true, compared: true)]
        lib.removed = [UUID()]; lib.rescue.updatedAt = date(2026, 12, 2)
        let enc = JSONEncoder(); enc.dateEncodingStrategy = .iso8601
        let dec = JSONDecoder(); dec.dateDecodingStrategy = .iso8601
        let back = try dec.decode(Library.self, from: try enc.encode(lib))
        XCTAssertEqual(back, lib)
    }

    // MARK: readers
    func testTimeMachineDestinations() throws {
        let d1 = date(2027, 3, 1), d2 = date(2027, 3, 10)
        let plist: [String: Any] = ["Destinations": [
            ["DestinationID": "AAA", "LastKnownVolumeName": "  Swap A ", "SnapshotDates": [d1, d2], "AttemptDates": [d1], "BytesAvailable": 1_000],
            ["DestinationID": "BBB", "LastKnownVolumeName": "Box", "NetworkURL": "smb://x"],
            ["LastKnownVolumeName": "no id"],
        ]]
        let data = try PropertyListSerialization.data(fromPropertyList: plist, format: .xml, options: 0)
        let dests = try XCTUnwrap(TimeMachineRecord.destinations(from: data))
        XCTAssertEqual(dests.count, 2)
        XCTAssertEqual(dests[0].volumeName, "Swap A")
        XCTAssertEqual(dests[0].lastSnapshot, d2)
        XCTAssertEqual(dests[0].bytesAvailable, 1_000)
        XCTAssertFalse(dests[0].isNetwork); XCTAssertTrue(dests[1].isNetwork)
        XCTAssertNil(TimeMachineRecord.destinations(from: Data("junk".utf8)))
    }
    func testClonerHistory() {
        let tz = TimeZone(identifier: "Europe/Stockholm")!
        let text = """
        CCC Backup Task|Macintosh HD|MS CCC|2026-10-12, 22:20|7:20:54|1,01 TB|Success|1525504
        CCC Backup Task|Macintosh HD|MS CCC|2026-11-12, 22:20|0:00:10|0 B|Failed|1525505
        """
        let runs = ClonerHistory.runs(from: text, timeZone: tz)
        XCTAssertEqual(runs.count, 2)
        XCTAssertTrue(runs[0].success); XCTAssertFalse(runs[1].success)
        XCTAssertEqual(runs[0].destination, "MS CCC")
        let latest = ClonerHistory.latestSuccess(runs)
        XCTAssertEqual(latest["MS CCC"], runs[0].date)
    }
    // 0.5.1: the line at the end of a practice round
    func testAfterPractice() {
        var lib = Library.starter(now: date(2026, 12, 1))
        lib.settings.sessionDay = 27; lib.settings.sessionHour = 17
        XCTAssertEqual(Rules.afterPractice(lib, now: date(2026, 12, 14, 13)), .next(date(2026, 12, 27, 17)))
        XCTAssertEqual(Rules.afterPractice(lib, now: date(2026, 12, 28, 9)), .openNow)
        lib.sessions.append(SessionRecord(month: "2026-12", startedAt: date(2026, 12, 20), finishedAt: date(2026, 12, 20, 1)))
        XCTAssertEqual(Rules.afterPractice(lib, now: date(2026, 12, 21)), .next(date(2027, 1, 27, 17)))
        XCTAssertEqual(Rules.afterPractice(lib, now: date(2026, 12, 28)), .next(date(2027, 1, 27, 17)))
    }
}

final class BoxHealthTests: XCTestCase {
    let now = Date(timeIntervalSince1970: 1_800_000_000)
    func json(poolStatus: String = "normal", disk2: String = "normal", temp2: Int = 38, extra: String = "") -> Data {
        Data("""
        {"success":true,"data":{"disks":[
         {"name":"Drive 1","device":"/dev/sata1","model":"Invented HDD 8TB ","temp":36,"smart_status":"normal","status":"normal","exceed_bad_sector_thr":false,"below_remain_life_thr":false},
         {"name":"Drive 2","device":"/dev/sata2","model":"Invented HDD 8TB","temp":\(temp2),"smart_status":"\(disk2)","status":"normal"\(extra)}],
         "storagePools":[{"id":"reuse_1","status":"\(poolStatus)"}],"volumes":[{"id":"volume_1","status":"normal"}]}}
        """.utf8)
    }
    func read(_ d: Data) throws -> BoxHealth { try SynologyStorageParser.parse(d, readAt: now) }

    func testHealthy() throws {
        let h = try read(json())
        XCTAssertEqual(h.disks.count, 2); XCTAssertEqual(h.disks[0].model, "Invented HDD 8TB"); XCTAssertEqual(h.disks[0].temperatureC, 36)
        XCTAssertEqual(h.pool, .normal)
        XCTAssertEqual(BoxRules.headline(h, now: now).state, .fine)
    }
    func testDegradedNeedsYou() throws {
        XCTAssertEqual(BoxRules.headline(try read(json(poolStatus: "degraded")), now: now).state, .needsYou)
        XCTAssertEqual(BoxRules.headline(try read(json(poolStatus: "crashed")), now: now).state, .needsYou)
    }
    func testFailingDiskNeedsYou() throws {
        let h = try read(json(disk2: "critical"))
        XCTAssertEqual(h.disks[1].health, .failing)
        XCTAssertEqual(BoxRules.headline(h, now: now).state, .needsYou)
    }
    func testWarningAndHeatWatch() throws {
        XCTAssertEqual(BoxRules.headline(try read(json(disk2: "warning")), now: now).state, .watch)
        XCTAssertEqual(BoxRules.headline(try read(json(temp2: 50)), now: now).state, .watch)
        XCTAssertEqual(BoxRules.headline(try read(json(temp2: 49)), now: now).state, .fine)
        XCTAssertEqual(BoxRules.headline(try read(json(extra: ",\"below_remain_life_thr\":true")), now: now).state, .watch)
    }
    func testStaleAndNone() throws {
        let h = try read(json())
        XCTAssertEqual(BoxRules.headline(h, now: now.addingTimeInterval(8 * 86_400)).state, .cantTell)
        XCTAssertEqual(BoxRules.headline(h, now: now.addingTimeInterval(6 * 86_400)).state, .fine)
        XCTAssertEqual(BoxRules.headline(nil, now: now).state, .cantTell)
    }
    func testTolerantAndErrors() throws {
        let odd = Data(#"{"success":true,"data":{"disks":[{"name":"Drive 1","temp":"41"}]}}"#.utf8)
        let h = try read(odd)
        XCTAssertEqual(h.disks[0].health, .unknown); XCTAssertEqual(h.disks[0].temperatureC, 41); XCTAssertEqual(h.pool, .unknown)
        XCTAssertEqual(BoxRules.headline(h, now: now).state, .watch)
        XCTAssertThrowsError(try read(Data(#"{"success":false,"error":{"code":105}}"#.utf8))) { XCTAssertEqual($0 as? BoxParseError, .apiError(105)) }
        XCTAssertThrowsError(try read(Data("nonsense".utf8))) { XCTAssertEqual($0 as? BoxParseError, .notStorageAnswer) }
        XCTAssertThrowsError(try read(Data(#"{"success":true,"data":{}}"#.utf8)))
    }
    func testClientNeedsSettingsAndPassword() async {
        do { _ = try await SynologyClient(config: SynologyConfig()).readHealth(); XCTFail() } catch { XCTAssertEqual(error as? SynologyError, .notConfigured) }
        let c = SynologyClient(config: SynologyConfig(host: "box.invalid", account: "reader"), password: { _ in nil })
        do { _ = try await c.readHealth(); XCTFail() } catch { XCTAssertEqual(error as? SynologyError, .noPassword) }
    }

}
