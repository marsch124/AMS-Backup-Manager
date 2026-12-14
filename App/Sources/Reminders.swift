import Foundation
import UserNotifications
import BackupCore

/// Three reminders for the next session (the day, 2 days later, 5 days later), then quiet until next month.
/// 0.6: plus the evening before ("find your disks") and, after a session with the swap, the next working morning ("take the disk to work").
/// A skipped month counts as closed: its reminders stop.
enum Reminders {
    static let ids = ["session-0", "session-1", "session-2"]
    static let eveID = "session-eve"
    static let takeID = "session-take"

    @MainActor static func plan(store: Store) {
        guard !store.isSample else { return }
        let settings = store.library.settings
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: ids + [eveID, takeID])
        let now = store.now
        let lib = store.library
        // This month's session still open and its day already passed? Keep nudging for this month.
        var session = Rules.nextSession(after: now, day: settings.sessionDay, hour: settings.sessionHour)
        if let earlier = Rules.calendar.date(byAdding: .month, value: -1, to: session),
           !Rules.sessionClosed(lib, month: Rules.monthKey(earlier)),
           now.timeIntervalSince(earlier) < 6 * 86_400, now > earlier {
            session = earlier
        }
        // Done or skipped already this month? Then the next reminders are next month's.
        if Rules.sessionClosed(lib, month: Rules.monthKey(session)),
           let later = Rules.calendar.date(byAdding: .day, value: 1, to: session) {
            session = Rules.nextSession(after: later, day: settings.sessionDay, hour: settings.sessionHour)
        }
        let lines = ["Backup session today. About 20 minutes plus waiting for the disks.",
                     "The backup session is still open. A calm moment today?",
                     "Last reminder this month: the backup session is still open."]
        var planned: [(id: String, date: Date, text: String, category: String?)] = []
        if settings.remindersOn {
            for (i, date) in Rules.nudges(for: session).enumerated() where date > now {
                planned.append((ids[i], date, lines[i], NoteHandler.category))   // carries the "Practice" button
            }
        }
        if settings.dayBeforeNudge, let eve = Rules.dayBeforeNotice(lib, session: session), eve.date > now {
            planned.append((eveID, eve.date, eve.text, NoteHandler.category))
        }
        if settings.takeDiskReminder,
           let last = lib.sessions.filter({ $0.finishedAt != nil }).max(by: { ($0.finishedAt ?? .distantPast) < ($1.finishedAt ?? .distantPast) }),
           let take = Rules.takeDiskNotice(lib, session: last), take.date > now {
            planned.append((takeID, take.date, take.text, nil))
        }
        guard !planned.isEmpty else { return }
        let toAdd = planned
        center.requestAuthorization(options: [.alert, .sound, .badge]) { granted, _ in
            guard granted else { return }
            for p in toAdd {
                let content = UNMutableNotificationContent()
                content.title = "AMS Backup Manager"
                content.body = p.text
                content.sound = .default
                if let c = p.category { content.categoryIdentifier = c }
                let parts = Rules.calendar.dateComponents([.year, .month, .day, .hour, .minute], from: p.date)
                center.add(UNNotificationRequest(identifier: p.id, content: content,
                                                 trigger: UNCalendarNotificationTrigger(dateMatching: parts, repeats: false)))
            }
        }
    }
}
