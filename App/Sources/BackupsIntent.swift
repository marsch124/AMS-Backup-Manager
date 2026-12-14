import AppIntents
import Foundation
import BackupCore

/// Pick 32: "How are my backups?" for Siri and Shortcuts. Runs without opening the app:
/// it reads this device's own copy of the library (the same file the app keeps beside the iCloud one) and answers in one sentence.
struct HowAreMyBackupsIntent: AppIntent {
    static let title: LocalizedStringResource = "How are my backups"
    static let description = IntentDescription("Says how fresh your backup copies are, and which one needs you most.")
    static let openAppWhenRun = false

    func perform() async throws -> some IntentResult & ProvidesDialog & ReturnsValue<String> {
        let answer = Self.answer(now: Date())
        return .result(value: answer, dialog: IntentDialog(stringLiteral: answer))
    }

    /// Read only: never writes, never touches a disk.
    static func answer(now: Date) -> String {
        let dir = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        let url = dir.appendingPathComponent("library.json")
        let decoder = JSONDecoder(); decoder.dateDecodingStrategy = .iso8601
        guard let data = try? Data(contentsOf: url), let lib = try? decoder.decode(Library.self, from: data) else {
            return "I can't read your backups yet. Open AMS Backup Manager once on this device."
        }
        return RescueRules.siriAnswer(lib, now: now)
    }
}

struct BackupShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(intent: HowAreMyBackupsIntent(),
                    phrases: ["How are my backups in \(.applicationName)",
                              "Check my backups in \(.applicationName)"],
                    shortTitle: "How are my backups",
                    systemImageName: "externaldrive.fill.badge.checkmark")
    }
}
