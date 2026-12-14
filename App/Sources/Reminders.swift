import Foundation
import UserNotifications
import BackupCore

/// Three reminders for the next session (the day, 2 days later, 5 days later), then quiet until next month.
enum Reminders {
    static let ids = ["session-0", "session-1", "session-2"]

    @MainActor static func plan(store: Store) {
        guard !store.isSample else { return }
        let settings = store.library.settings
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: ids)
        guard settings.remindersOn else { return }
        let now = store.now
        // This month's session still open and its day already passed? Keep nudging for this month.
        var session = Rules.nextSession(after: now, day: settings.sessionDay, hour: settings.sessionHour)
        if let earlier = Rules.calendar.date(byAdding: .month, value: -1, to: session),
           !Rules.sessionDone(store.library, month: Rules.monthKey(earlier)),
           now.timeIntervalSince(earlier) < 6 * 86_400, now > earlier {
            session = earlier
        }
        // Done already this month (an early session)? Then the next reminders are next month's.
        if Rules.sessionDone(store.library, month: Rules.monthKey(session)),
           let later = Rules.calendar.date(byAdding: .day, value: 1, to: session) {
            session = Rules.nextSession(after: later, day: settings.sessionDay, hour: settings.sessionHour)
        }
        let lines = ["Backup session today. About 20 minutes plus waiting for the disks.",
                     "The backup session is still open. A calm moment today?",
                     "Last reminder this month: the backup session is still open."]
        center.requestAuthorization(options: [.alert, .sound, .badge]) { granted, _ in
            guard granted else { return }
            for (i, date) in Rules.nudges(for: session).enumerated() where date > now {
                let content = UNMutableNotificationContent()
                content.title = "AMS Backup Manager"
                content.body = lines[i]
                content.sound = .default
                content.categoryIdentifier = NoteHandler.category   // carries the "Practice" button
                let parts = Rules.calendar.dateComponents([.year, .month, .day, .hour, .minute], from: date)
                center.add(UNNotificationRequest(identifier: ids[i], content: content,
                                                 trigger: UNCalendarNotificationTrigger(dateMatching: parts, repeats: false)))
            }
        }
    }
}
