#if os(macOS)
import AppKit
import UserNotifications
import BackupCore

/// Mac notices (0.6): "back up now?" when a backup disk is plugged in, and the silent-stop alarm (at most one a day).
/// The app cannot start a backup itself: the button only opens Time Machine settings. Respects Settings › Mac notices.
enum MacNotices {
    static let pluggedCategory = "plugged"
    static let silentCategory = "silent"
    static let openTimeMachine = "openTimeMachine"
    private static let silentDayKey = "silentNoticeDay"

    static var categories: Set<UNNotificationCategory> {
        let open = UNNotificationAction(identifier: openTimeMachine, title: "Open Time Machine settings", options: [.foreground],
                                        icon: UNNotificationActionIcon(systemImageName: "clock.arrow.circlepath"))
        return [UNNotificationCategory(identifier: pluggedCategory, actions: [open], intentIdentifiers: []),
                UNNotificationCategory(identifier: silentCategory, actions: [open], intentIdentifiers: [])]
    }

    /// A backup disk was just plugged in.
    @MainActor static func plugged(_ copy: BackupCopy, store: Store) {
        guard !store.isSample, store.library.settings.macNotices else { return }
        post(id: "plugged-\(copy.id)", category: pluggedCategory, title: "\(copy.name) is plugged in",
             body: "Back up now? The app cannot start Time Machine itself: the button opens its settings.")
    }

    /// Time Machine has gone quiet. At most one notice a day.
    @MainActor static func silent(_ copies: [BackupCopy], store: Store) {
        guard !store.isSample, store.library.settings.macNotices, let first = copies.first else { return }
        let today = Rules.calendar.startOfDay(for: store.now)
        let last = UserDefaults.standard.object(forKey: silentDayKey) as? Date
        guard last.map({ $0 < today }) ?? true else { return }
        UserDefaults.standard.set(today, forKey: silentDayKey)
        let days = Rules.days(from: first.lastBackup ?? store.now, to: store.now)
        let names = copies.map(\.name).joined(separator: ", ")
        post(id: "silent", category: silentCategory, title: "Time Machine has gone quiet",
             body: "No backup to \(names) for \(days) days while the Mac was on. Open Time Machine settings and look.")
    }

    private static func post(id: String, category: String, title: String, body: String) {
        let center = UNUserNotificationCenter.current()
        center.requestAuthorization(options: [.alert, .sound]) { granted, _ in
            guard granted else { return }
            let content = UNMutableNotificationContent()
            content.title = title
            content.body = body
            content.sound = .default
            content.categoryIdentifier = category
            center.add(UNNotificationRequest(identifier: id, content: content, trigger: nil))
        }
    }

    /// Opens Time Machine in System Settings (newer address first). false: neither opened.
    @discardableResult
    static func openTimeMachineSettings() -> Bool {
        for a in ["x-apple.systempreferences:com.apple.Time-Machine-Settings.extension", "x-apple.systempreferences:com.apple.prefs.backup"] {
            if let url = URL(string: a), NSWorkspace.shared.open(url) { return true }
        }
        return false
    }
}
#endif
