import XCTest
@testable import BackupCore

/// Mac reading (0.2): Time Machine access reasons, the clone note, a failed clone run, the mirror box in the library.
final class MacReadingTests: XCTestCase {
    let now = Date(timeIntervalSince1970: 1_800_000_000)
    private func iso(_ d: Date) -> String { ISO8601DateFormatter().string(from: d) }
    private func ago(_ days: Double) -> Date { now.addingTimeInterval(-days * 86_400) }

    // MARK: Time Machine access

    func testTimeMachineAccessReasons() {
        let missing = NSError(domain: NSCocoaErrorDomain, code: NSFileReadNoSuchFileError,
                              userInfo: [NSUnderlyingErrorKey: NSError(domain: NSPOSIXErrorDomain, code: Int(ENOENT))])
        XCTAssertEqual(TimeMachineAccess.from(data: nil, error: missing), .notSetUp)
        let refused = NSError(domain: NSCocoaErrorDomain, code: NSFileReadUnknownError,
                              userInfo: [NSUnderlyingErrorKey: NSError(domain: NSPOSIXErrorDomain, code: Int(EPERM))])
        XCTAssertEqual(TimeMachineAccess.from(data: nil, error: refused), .notPermitted)
        XCTAssertEqual(TimeMachineAccess.from(data: nil, error: NSError(domain: NSCocoaErrorDomain, code: NSFileReadNoPermissionError)), .notPermitted)
        XCTAssertEqual(TimeMachineAccess.from(data: Data("rubbish".utf8), error: nil), .unreadable)
        let plist = try! PropertyListSerialization.data(fromPropertyList: ["Destinations": [["DestinationID": "D1", "LastKnownVolumeName": "Invented"]]], format: .xml, options: 0)
        XCTAssertTrue(TimeMachineAccess.from(data: plist, error: nil).isReadable)
        XCTAssertNotEqual(TimeMachineAccess.notSetUp.sentence, TimeMachineAccess.notPermitted.sentence)
    }

    // MARK: Clone note

    func testClonerNoteSuccess() {
        let text = "\(iso(ago(10)))|Clone Disk|0\n\(iso(ago(3)))|Clone Disk|0\n\(iso(ago(5)))|Other Disk|0\n"
        let runs = ClonerNote.runs(from: text)
        XCTAssertEqual(runs.count, 3)
        XCTAssertEqual(ClonerHistory.latestSuccess(runs)["Clone Disk"], ago(3))
        XCTAssertTrue(ClonerHistory.latestFailure(runs).isEmpty)
    }

    func testClonerNoteFailedLatestIsSurfaced() {
        let text = "\(iso(ago(6)))|Clone Disk|0\n\(iso(ago(1)))|Clone Disk|1\n\(iso(ago(9)))|Old Disk|1\n\(iso(ago(2)))|Old Disk|0"
        let runs = ClonerNote.runs(from: text)
        XCTAssertEqual(ClonerHistory.latestSuccess(runs)["Clone Disk"], ago(6))
        XCTAssertEqual(ClonerHistory.latestFailure(runs), ["Clone Disk": ago(1)])   // an old failure under a newer good run is not listed
    }

    func testClonerNoteEmptyAndRubbish() {
        XCTAssertTrue(ClonerNote.runs(from: "").isEmpty)
        let text = "# comment\n\nnonsense\n2027-13-45T99:00:00Z|Disk|0\n\(iso(ago(1)))||0\n\(iso(ago(1)))|Disk|x\n  \(iso(ago(2)))|A|B Disk| 0 \n"
        let runs = ClonerNote.runs(from: text)
        XCTAssertEqual(runs.count, 1)
        XCTAssertEqual(runs.first?.destination, "A|B Disk")
        XCTAssertEqual(runs.first?.success, true)
    }

    func testFailedLatestCloneIsNotQuiet() {
        var c = BackupCopy(name: "Clone", kind: .clone, tool: .carbonCopyCloner, place: .home, lastBackup: ago(2), evidence: .app)
        XCTAssertEqual(Rules.status(of: c, now: now).health, .good)
        c.lastFailure = ago(1)
        let s = Rules.status(of: c, now: now)
        XCTAssertNotEqual(s.health, .good)
        XCTAssertEqual(s.action, "The last clone run reported a problem. Open Carbon Copy Cloner.")
        c.lastFailure = ago(3)   // older than the good run: quiet again
        XCTAssertEqual(Rules.status(of: c, now: now).health, .good)
        c.lastBackup = nil; c.lastFailure = ago(1)
        XCTAssertEqual(Rules.status(of: c, now: now).text, "Last run failed")
    }

    // MARK: Mirror box in the shared library

    private func reading(_ health: DiskHealth = .healthy, at: Date) -> BoxHealth {
        BoxHealth(disks: [BoxDisk(name: "Drive 1", slot: "sata1", model: "Invented 8TB", temperatureC: 36, health: .healthy),
                          BoxDisk(name: "Drive 2", slot: "sata2", model: "Invented 8TB", temperatureC: 37, health: health)],
                  pool: .normal, readAt: at)
    }

    func testOldLibraryOpensAndBoxRoundTrips() throws {
        let d = JSONDecoder(); d.dateDecodingStrategy = .iso8601
        let e = JSONEncoder(); e.dateEncodingStrategy = .iso8601
        let old = try d.decode(Library.self, from: Data(#"{"formatVersion":1,"copies":[]}"#.utf8))
        XCTAssertNil(old.boxHealth); XCTAssertNil(old.box)
        // A box part this build cannot read is dropped, the rest still opens.
        let odd = try d.decode(Library.self, from: Data(#"{"formatVersion":1,"copies":[],"boxHealth":{"pool":"melted"},"box":42}"#.utf8))
        XCTAssertNil(odd.boxHealth); XCTAssertNil(odd.box)
        var lib = Library(rescue: Rescue(updatedAt: Date(timeIntervalSince1970: 1_700_000_000)))
        lib.boxHealth = reading(at: Date(timeIntervalSince1970: 1_700_000_000))
        lib.box = BoxSettings(config: SynologyConfig(host: "box.invalid", account: "reader"), updatedAt: Date(timeIntervalSince1970: 1_700_000_000))
        XCTAssertEqual(try d.decode(Library.self, from: e.encode(lib)), lib)
    }

    func testBoxMergeNewestWins() {
        var a = Library(), b = Library()
        a.boxHealth = reading(at: ago(2)); b.boxHealth = reading(.warning, at: ago(1))
        a.box = BoxSettings(config: SynologyConfig(host: "new.invalid", account: "reader"), updatedAt: ago(1))
        b.box = BoxSettings(config: SynologyConfig(host: "old.invalid", account: "reader"), updatedAt: ago(5))
        let m = Rules.merge(a, b)
        XCTAssertEqual(m.boxHealth?.readAt, ago(1))
        XCTAssertEqual(m.box?.config.host, "new.invalid")
        XCTAssertEqual(Rules.merge(b, a).box?.config.host, "new.invalid")
        XCTAssertEqual(Rules.merge(b, a).boxHealth?.readAt, ago(1))
    }

    func testBoxWaiting() {
        var lib = Library()
        lib.boxHealth = reading(.failing, at: ago(0.1))
        XCTAssertNil(Rules.boxWaiting(lib, now: now))                       // not connected: quiet
        lib.box = BoxSettings(config: SynologyConfig(host: "box.invalid", account: "reader"), updatedAt: ago(1))
        XCTAssertEqual(Rules.boxWaiting(lib, now: now)?.title, "The mirror box needs you")
        lib.boxHealth = reading(.warning, at: ago(0.1))
        XCTAssertEqual(Rules.boxWaiting(lib, now: now)?.title, "Keep an eye on the mirror box")
        lib.boxHealth = reading(at: ago(0.1))
        XCTAssertNil(Rules.boxWaiting(lib, now: now))
        lib.boxHealth = reading(.failing, at: ago(8))                        // too old: said plainly, never silent
        XCTAssertEqual(Rules.boxWaiting(lib, now: now)?.title, "Can't read the mirror box")
    }

    func testWidgetNeverShowsFailedCloneAsFresh() {
        let now = Date(timeIntervalSince1970: 1_800_000_000)
        var c = WidgetSnapshot.Copy(key: "clone", setUp: true, lastBackup: now.addingTimeInterval(-86_400), goodDays: 35, soonDays: 45)
        XCTAssertEqual(c.health(on: now), .good)
        c.failed = true
        XCTAssertEqual(c.health(on: now), .soon)
    }
}
