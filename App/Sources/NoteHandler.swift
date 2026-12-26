import SwiftUI
import UserNotifications

/// Answers taps on the monthly reminder: the notice and its one button, Open the session, open Session (0.7: the Practice button is gone).
/// Set as the notice centre's delegate at launch, so a tap that starts the app is not lost; the answer waits until the screens are ready.
final class NoteHandler: NSObject, UNUserNotificationCenterDelegate {
    static let shared = NoteHandler()
    static let category = "session"
    static let openAction = "open-session"

    enum Ask { case session }
    @MainActor private var pending: Ask?
    @MainActor private weak var store: Store?
    @MainActor private weak var nav: Nav?

    /// The reminder's button. Opens the app; works with the app closed.
    static var categories: Set<UNNotificationCategory> {
        let open = UNNotificationAction(identifier: openAction, title: "Open the session", options: [.foreground],
                                        icon: UNNotificationActionIcon(systemImageName: "checklist"))
        let session = UNNotificationCategory(identifier: category, actions: [open], intentIdentifiers: [])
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

    @MainActor func receive(_ ask: Ask) {
        pending = ask; run()
        #if os(macOS)
        if MainWindow.count == 0 { MainWindow.open?() }   // 0.7.2: the window was closed; the page needs one
        #endif
    }

    @MainActor private func run() {
        guard let ask = pending, let store, let nav else { return }
        pending = nil
        _ = store
        switch ask {
        case .session: nav.go(.session)
        }
    }

    /// 🚨 Keep the form WITH a completion handler: the `async` form tells iOS "handled" from a background thread, and
    /// UIKit stops the app for that (crash on a tap on a reminder, AMS Stop Complaining, 26 Dec 2026). Here: main thread.
    func userNotificationCenter(_ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse,
                                withCompletionHandler completionHandler: @escaping () -> Void) {
        Task { @MainActor in
            await self.take(response)
            completionHandler()
        }
    }
    private func take(_ response: UNNotificationResponse) async {
        #if os(macOS)
        // 0.6 Mac notices: the button opens Time Machine settings; a tap on the notice just opens the app.
        if response.actionIdentifier == MacNotices.openTimeMachine {
            await MainActor.run { _ = MacNotices.openTimeMachineSettings() }
            return
        }
        #endif
        guard response.notification.request.content.categoryIdentifier == Self.category else { return }
        let ask: Ask? = switch response.actionIdentifier {
        case Self.openAction, UNNotificationDefaultActionIdentifier: .session
        default: nil
        }
        if let ask { await MainActor.run { receive(ask) } }
    }

    /// A reminder that arrives while the app is open still shows.
    func userNotificationCenter(_ center: UNUserNotificationCenter, willPresent notification: UNNotification,
                                withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void) {
        DispatchQueue.main.async { completionHandler([.banner, .sound]) }
    }
}

/// Counts the open main windows, and can open one: on the Mac the app keeps running with its window closed.
@MainActor enum MainWindow {
    static var count = 0
    static var open: (() -> Void)?
}
struct MainWindowWatch: ViewModifier {
    var changed: @MainActor () -> Void = {}
    #if os(macOS)
    @Environment(\.openWindow) private var openWindow
    #endif
    func body(content: Content) -> some View {
        content
            .onAppear {
                MainWindow.count += 1
                #if os(macOS)
                let open = openWindow
                MainWindow.open = { open(id: "main") }
                #endif
                changed()
            }
            .onDisappear { MainWindow.count = max(0, MainWindow.count - 1); changed() }
    }
}
