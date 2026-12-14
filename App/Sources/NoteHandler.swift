import SwiftUI
import UserNotifications

/// Answers taps on the monthly reminder: the notice itself opens Session, its "Practice" button starts a practice round (0.5).
/// Set as the notice centre's delegate at launch, so a tap that starts the app is not lost; the answer waits until the screens are ready.
final class NoteHandler: NSObject, UNUserNotificationCenterDelegate {
    static let shared = NoteHandler()
    static let category = "session"
    static let practiceAction = "practice"

    enum Ask { case session, practice }
    @MainActor private var pending: Ask?
    @MainActor private weak var store: Store?
    @MainActor private weak var nav: Nav?

    /// The reminder's button. Opens the app; works with the app closed.
    static var categories: Set<UNNotificationCategory> {
        let practice = UNNotificationAction(identifier: practiceAction, title: "Practice", options: [.foreground],
                                            icon: UNNotificationActionIcon(systemImageName: "graduationcap.fill"))
        let session = UNNotificationCategory(identifier: category, actions: [practice], intentIdentifiers: [])
        #if os(macOS)
        return MacNotices.categories.union([session])   // 0.6: plugged-in and silent-stop notices
        #else
        return [session]
        #endif
    }

    func start() {
        let center = UNUserNotificationCenter.current()
        center.delegate = self
        center.setNotificationCategories(Self.categories)
    }

    @MainActor func attach(store: Store, nav: Nav) {
        self.store = store; self.nav = nav
        run()
    }

    @MainActor func receive(_ ask: Ask) { pending = ask; run() }

    @MainActor private func run() {
        guard let ask = pending, let store, let nav else { return }
        pending = nil
        switch ask {
        case .session: nav.go(.session)
        case .practice:
            withAnimation(.snappy) { store.startPractice(); nav.go(.overview) }
        }
    }

    func userNotificationCenter(_ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse) async {
        #if os(macOS)
        // 0.6 Mac notices: the button opens Time Machine settings; a tap on the notice just opens the app.
        if response.actionIdentifier == MacNotices.openTimeMachine {
            await MainActor.run { _ = MacNotices.openTimeMachineSettings() }
            return
        }
        #endif
        guard response.notification.request.content.categoryIdentifier == Self.category else { return }
        let ask: Ask? = switch response.actionIdentifier {
        case Self.practiceAction: .practice
        case UNNotificationDefaultActionIdentifier: .session
        default: nil
        }
        if let ask { await MainActor.run { receive(ask) } }
    }

    /// A reminder that arrives while the app is open still shows.
    func userNotificationCenter(_ center: UNUserNotificationCenter, willPresent notification: UNNotification) async -> UNNotificationPresentationOptions {
        [.banner, .sound]
    }
}
