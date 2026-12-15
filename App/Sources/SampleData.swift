import Foundation
import BackupCore

/// Invented values for pictures, the guide and the screen tests. Nothing here is real.
enum SampleData {
    static let now: Date = {
        var c = DateComponents(); c.year = 2027; c.month = 3; c.day = 14; c.hour = 10; c.minute = 30
        return Rules.calendar.date(from: c)!
    }()
    private static func ago(days: Double) -> Date { now.addingTimeInterval(-days * 86_400) }

    static let library: Library = {
        let box = BackupCopy(name: "Mirror box", kind: .mirrorBox, tool: .timeMachine, place: .home, volumeName: "Home Mirror",
                             lastBackup: ago(days: 0.09), evidence: .app, lastSeen: ago(days: 0.09), freeBytes: 5_200_000_000_000, boughtYear: 2027)
        let a = BackupCopy(name: "Swap disk A", kind: .swapDisk, tool: .timeMachine, place: .home, volumeName: "Swap A",
                           lastBackup: ago(days: 18), evidence: .app, lastSeen: ago(days: 18), freeBytes: 560_000_000_000, boughtYear: 2024,
                           totalBytes: 4_000_000_000_000)
        let b = BackupCopy(name: "Swap disk B", kind: .swapDisk, tool: .timeMachine, place: .work, volumeName: "Swap B",
                           lastBackup: ago(days: 71), evidence: .told, lastSeen: ago(days: 71), freeBytes: 2_100_000_000_000, boughtYear: 2021,
                           totalBytes: 4_000_000_000_000)
        let clone = BackupCopy(name: "Full clone of the Mac", kind: .clone, tool: .carbonCopyCloner, place: .home, volumeName: "Clone",
                               cccTaskName: "Clone task", lastBackup: ago(days: 18), evidence: .app, lastSeen: ago(days: 18), freeBytes: 2_400_000_000_000, boughtYear: 2023,
                               totalBytes: 4_000_000_000_000)
        // 0.6: Backblaze's own record read by the Mac, so the internet copy's date is checked by the app.
        let net = BackupCopy(name: "Internet copy", kind: .internet, tool: .backblaze, place: .internet,
                             lastBackup: ago(days: 0.15), evidence: .app)
        var lib = Library(copies: [box, a, b, clone, net])
        // 0.6: a year of sessions for the year strip and "2026 in backups", with one month skipped (January 2027, away).
        func day(_ y: Int, _ m: Int, _ d: Int) -> Date { Rules.calendar.date(from: DateComponents(year: y, month: m, day: d, hour: 17, minute: 40))! }
        let doneDays: [(Int, Int, Int)] = [(2026, 2, 27), (2026, 3, 28), (2026, 4, 27), (2026, 5, 27), (2026, 6, 29), (2026, 8, 3),
                                           (2026, 8, 27), (2026, 9, 27), (2026, 10, 27), (2026, 11, 27), (2026, 12, 28)]
        lib.sessions = doneDays.map { y, m, d in
            SessionRecord(month: String(format: "%04d-%02d", y, m), startedAt: day(y, m, d), finishedAt: day(y, m, d).addingTimeInterval(1_800),
                          done: ["restore", "swap", "tell"], later: [], annaTold: true)
        }
        lib.sessions.append(SessionRecord(month: "2027-02", startedAt: ago(days: 18), finishedAt: ago(days: 18), done: ["restore"], later: [], annaTold: true))
        lib.skips = [SessionSkip(month: "2027-01", reason: "Away", at: day(2027, 1, 20))]
        lib.restoreTests = doneDays.enumerated().map { i, d in
            RestoreTest(date: day(d.0, d.1, d.2), copyID: a.id, passed: true, compared: i % 4 != 1)
        } + [RestoreTest(date: ago(days: 18), copyID: a.id, passed: true, compared: true)]
        lib.photoExports = [PhotoExport(date: day(2026, 3, 28), itemCount: 610, copyID: a.id),
                            PhotoExport(date: day(2026, 6, 29), itemCount: 880, copyID: a.id),
                            PhotoExport(date: day(2026, 9, 27), itemCount: 1_020, copyID: a.id),
                            PhotoExport(date: ago(days: 104), itemCount: 1_240, copyID: a.id)]
        lib.retired = [RetiredDisk(name: "Old swap disk", date: day(2026, 5, 27), erased: true)]
        lib.rescue = Rescue(whereDisks: "Mirror box: hall cupboard. Swap disk at home: desk drawer, blue case. Swap disk at work: locker 12.",
                            whatToDo: "Do nothing in a hurry. The disks are safe as they are. Ask Sam to help set up a new Mac from the mirror box.",
                            whoToCall: "Sam Example, 070-000 00 00", accounts: "Apple account and internet backup: recovery sheets are in the grey folder.")
        lib.macReport = MacReport(macName: "MacBook Pro", reportedAt: ago(days: 0.05), canReadTimeMachine: true, canReadCloner: true, systemVersion: "26.7", updateWaiting: "macOS 26.8",
                                 ssdUsedPercent: 2, ssdSparePercent: 100, ssdWarning: false, fileVaultOn: true,
                                 backblazeLast: ago(days: 0.15), photosLibraryBytes: 412_000_000_000)
        // About 40 GB of new photos a month: Swap disk A (560 GB free) is full in about 14 months.
        lib.photoSizes = [SizeSample(date: ago(days: 91), bytes: 292_000_000_000), SizeSample(date: ago(days: 61), bytes: 332_000_000_000),
                          SizeSample(date: ago(days: 31), bytes: 372_000_000_000), SizeSample(date: ago(days: 1), bytes: 412_000_000_000)]
        lib.wordChecks = [WordCheck(id: WordCheck.Key.photosOriginals.rawValue, confirmedAt: ago(days: 101), answer: true),
                          WordCheck(id: WordCheck.Key.macMiniUnique.rawValue, confirmedAt: ago(days: 40), answer: true)]
        rescueSamples(&lib, swapA: a.id)   // 0.6 Rescue: key places, a drill, the letter, your-word answers
        return lib
    }()

    /// 0.7 pictures ("-gap"): a long gap — the box and the internet copy not set up yet, the disks 64 days old.
    static var gapLibrary: Library {
        var lib = library
        for i in lib.copies.indices {
            switch lib.copies[i].kind {
            case .mirrorBox, .internet: lib.copies[i].setUp = false; lib.copies[i].lastBackup = nil; lib.copies[i].evidence = .none
            case .swapDisk where lib.copies[i].place == .home, .clone: lib.copies[i].lastBackup = ago(days: 64); lib.copies[i].lastSeen = ago(days: 64)
            default: break
            }
        }
        lib.macReport?.backblazeLast = nil
        lib.sessions.removeAll { $0.month == "2027-02" || $0.month == "2027-03" }
        return lib
    }

    /// Practice round: the sample copies, with this month's session still to do.
    static var practiceLibrary: Library {
        var lib = library
        lib.sessions = lib.sessions.filter { $0.month != "2027-03" }
        return lib
    }

    /// 0.6 Rescue page: invented key places, one drill, last year's letter, a few your-word answers.
    static func rescueSamples(_ lib: inout Library, swapA: UUID) {
        lib.keyPlaces = [
            KeyPlace(what: "FileVault recovery key", place: "Grey folder, desk drawer at home", updatedAt: ago(days: 40)),
            KeyPlace(what: "Backblaze private key", place: "Sealed envelope with Sam Example", updatedAt: ago(days: 40)),
        ]
        lib.restoreTests.append(RestoreTest(date: ago(days: 95), copyID: swapA, passed: true, compared: false, folder: true))
        lib.letterMadeAt = ago(days: 101)
        lib.wordChecks += [
            WordCheck(id: WordCheck.Key.iPhoneBackup.rawValue, confirmedAt: ago(days: 6), answer: true),
            WordCheck(id: WordCheck.Key.oneUnplugged.rawValue, confirmedAt: ago(days: 12), answer: true),
            WordCheck(id: WordCheck.Key.twoStep.rawValue, confirmedAt: ago(days: 150), answer: true),
        ]
    }
}
