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
        lib.photoExports = [PhotoExport(date: ago(days: 104), itemCount: 1_240, copyID: a.id)]
        lib.restoreTests = [RestoreTest(date: ago(days: 18), copyID: a.id, passed: true, compared: true)]
        lib.sessions = [SessionRecord(month: "2027-02", startedAt: ago(days: 18), finishedAt: ago(days: 18), done: ["restore"], later: [], annaTold: true)]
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
        return lib
    }()

    /// Practice round: the sample copies, with this month's session still to do.
    static var practiceLibrary: Library {
        var lib = library
        lib.sessions = lib.sessions.filter { $0.month != "2027-03" }
        return lib
    }
}
