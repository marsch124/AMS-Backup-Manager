import Foundation
import UserNotifications
import BackupCore

/// Hands the reminder plan (`Rules.plannedReminders`) to the system: three for the session (the day, 2 and 5 days later),
/// the evening before, the next working morning after a swap. A skipped month is closed. 0.7: while away they rest, and one
/// reminder comes the evening he is back.
enum Reminders {
    static let all = Rules.reminderIDs + [Rules.eveID, Rules.takeID, Rules.backID]

    /// 🚨 Never on the screen's thread: taking a planned reminder away WAITS for the system's notification service, and the app
    /// stands still for as long as that is slow (seen in AMS Stop Complaining, 26 Dec 2026). One at a time, in order.
    private static let line = DispatchQueue(label: "com.schabbauer.AMSBackupManager.reminders", qos: .utility)
    @MainActor private static var round = 0

    /// Reminders are wanted, but notifications are switched off for the app on this device.
    static func refused() async -> Bool {
        await UNUserNotificationCenter.current().notificationSettings().authorizationStatus == .denied
    }

    @MainActor static func plan(store: Store) {
        guard !store.isSample else { return }
        let planned = Rules.plannedReminders(store.library, now: store.now)
        let stale = all.filter { id in !planned.contains { $0.id == id } }
        round += 1
        let mine = round
        line.async { UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: stale) }
        guard !planned.isEmpty else { return }
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge]) { granted, _ in
            guard granted else { return }
            Task { @MainActor in
                guard mine == round else { return }   // a newer plan is on its way: it holds
                line.async {
                    for p in planned {   // the same id: the system replaces the one planned before
                        let content = UNMutableNotificationContent()
                        content.title = "AMS Backup Manager"
                        content.body = p.text
                        content.sound = .default
                        if p.opensSession { content.categoryIdentifier = NoteHandler.category }   // one button: Open the session
                        let parts = Rules.calendar.dateComponents([.year, .month, .day, .hour, .minute], from: p.date)
                        UNUserNotificationCenter.current().add(UNNotificationRequest(identifier: p.id, content: content,
                                                         trigger: UNCalendarNotificationTrigger(dateMatching: parts, repeats: false)))
                    }
                }
            }
        }
    }
}
