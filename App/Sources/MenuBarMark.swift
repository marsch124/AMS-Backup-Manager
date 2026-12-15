#if os(macOS)
import SwiftUI
import AppKit
import BackupCore

/// The Mac menu bar mark (0.6): the headline's health sign in its colour (Fresh tick, Soon clock, Late cross, Not known question mark).
/// Its menu: the headline, each copy with its age, Open, and Quit with the app's name. Hidden by a switch in Settings.
enum MenuBarMark {
    static let shownKey = "menuBarMark"

    static func image(_ health: Health) -> NSImage {
        let config = NSImage.SymbolConfiguration(pointSize: 14, weight: .semibold)
            .applying(NSImage.SymbolConfiguration(paletteColors: [NSColor(Paint.of(health))]))
        let image = NSImage(systemSymbolName: health.symbol, accessibilityDescription: "Backups: \(health.word)")?
            .withSymbolConfiguration(config) ?? NSImage()
        image.isTemplate = false   // keep the health colour
        return image
    }
}

struct MenuBarLabel: View {
    @ObservedObject var store: Store
    var body: some View {
        // 0.7: the same verdict as Today (never green while the newest copy is older than the limit).
        let v = Rules.todayVerdict(store.library, now: store.now)
        Image(nsImage: MenuBarMark.image(v.health))
            .accessibilityLabel("AMS Backup Manager: \(v.word)")
    }
}

struct MenuBarMenu: View {
    @ObservedObject var store: Store
    @ObservedObject var nav: Nav
    @Environment(\.openWindow) private var openWindow

    var body: some View {
        let head = Rules.headline(store.library, now: store.now)
        Text(Rules.todayVerdict(store.library, now: store.now).word + " · " + head.title)
        Text(head.subtitle)
        Text("If the Mac died now: " + Rules.lossLine(store.library, now: store.now).text)
        Divider()
        ForEach(store.library.copies) { copy in
            let s = Rules.status(of: copy, now: store.now)
            Button { open(.disks) } label: { Label("\(copy.name) · \(s.text)", systemImage: s.health.symbol) }
        }
        Divider()
        Button("Open AMS Backup Manager") { open(nil) }
        Button("Quit AMS Backup Manager") { NSApp.terminate(nil) }
    }

    /// Brings the window forward (or opens it again when it was closed), on a page if one is given.
    private func open(_ screen: Screen?) {
        if let screen { nav.go(screen) }
        NSApp.activate()
        if let window = NSApp.windows.first(where: { $0.canBecomeMain }) {
            window.deminiaturize(nil)
            window.makeKeyAndOrderFront(nil)
        } else {
            openWindow(id: "main")
        }
    }
}

/// Settings › On this Mac: the menu bar mark and Mac notices.
struct MacSettingsCard: View {
    @EnvironmentObject var store: Store
    @AppStorage(MenuBarMark.shownKey) private var markShown = true

    var body: some View {
        Card("On this Mac", symbol: "desktopcomputer", color: Paint.settings) {
            toggle("Mark in the menu bar", symbol: "menubar.rectangle", isOn: $markShown, id: "settings-menubar")
            toggle("Mac notices", symbol: "bell.badge.fill", isOn: Binding(
                get: { store.library.settings.macNotices },
                set: { on in store.update { $0.settings.macNotices = on; $0.settings.updatedAt = store.now } }), id: "settings-mac-notices")
            Text("Notices: a backup disk is plugged in, or Time Machine has gone quiet for 3 days.")
                .font(.footnote).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
        }
    }

    private func toggle(_ title: String, symbol: String, isOn: Binding<Bool>, id: String) -> some View {
        HStack(spacing: 10) {
            IconTile(symbol, color: Paint.settings, size: 30)
            Text(title).font(.subheadline)
            Spacer(minLength: 4)
            Toggle(title, isOn: isOn).labelsHidden().toggleStyle(.switch).tint(Paint.settings).accessibilityIdentifier(id)
        }
    }
}
#endif
