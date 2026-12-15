import Foundation
import UserNotifications
import BackupCore

/// Hands the reminder plan (`Rules.plannedReminders`) to the system: three for the session (the day, 2 and 5 days later),
/// the evening before, the next working morning after a swap. A skipped month is closed. 0.7: while away they rest, and one
/// reminder comes the evening he is back.
enum Reminders {
    static let all = Rules.reminderIDs + [Rules.eveID, Rules.takeID, Rules.backID]

    @MainActor static func plan(store: Store) {
        guard !store.isSample else { return }
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: all)
        let planned = Rules.plannedReminders(store.library, now: store.now)
        guard !planned.isEmpty else { return }
        center.requestAuthorization(options: [.alert, .sound, .badge]) { granted, _ in
            guard granted else { return }
            for p in planned {
                let content = UNMutableNotificationContent()
                content.title = "AMS Backup Manager"
                content.body = p.text
                content.sound = .default
                if p.opensSession { content.categoryIdentifier = NoteHandler.category }   // one button: Open the session
                let parts = Rules.calendar.dateComponents([.year, .month, .day, .hour, .minute], from: p.date)
                center.add(UNNotificationRequest(identifier: p.id, content: content,
                                                 trigger: UNCalendarNotificationTrigger(dateMatching: parts, repeats: false)))
            }
        }
    }
}
