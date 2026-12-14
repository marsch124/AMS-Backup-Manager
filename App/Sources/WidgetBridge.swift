import Foundation
import BackupCore
#if os(iOS)
import WidgetKit
#endif

/// Leaves the widget's few facts in the Keychain (see WidgetSnapshotStore) and asks the widget to redraw.
/// The Mac app has no widget: there this does nothing.
enum WidgetBridge {
    private static var last: WidgetSnapshot?

    static func publish(_ library: Library, now: Date = Date()) {
        #if os(iOS)
        if ProcessInfo.processInfo.arguments.contains("-sample") { return }
        let snap = WidgetSnapshot.make(library: library, now: now)
        // Same facts as the last time: nothing to write, nothing to redraw.
        if var a = last { a.writtenAt = snap.writtenAt; if a == snap { return } }
        last = snap
        let ok = WidgetSnapshotStore.write(snap)
        #if DEBUG
        NSLog("WIDGETBRIDGE write ok=%d status=%d", ok ? 1 : 0, WidgetSnapshotStore.lastStatus)
        #endif
        WidgetCenter.shared.reloadAllTimelines()
        #endif
    }
}
