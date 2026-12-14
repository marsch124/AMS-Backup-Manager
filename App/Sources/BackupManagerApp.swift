import SwiftUI
import BackupCore

enum Screen: String, CaseIterable, Identifiable {
    case overview, session, disks, photos, rescue, settings
    var id: String { rawValue }
    var title: String {
        switch self {
        case .overview: return "Overview"
        case .session: return "Session"
        case .disks: return "Disks"
        case .photos: return "Photos"
        case .rescue: return "Rescue"
        case .settings: return "Settings"
        }
    }
    var symbol: String {
        switch self {
        case .overview: return "checkmark.shield.fill"
        case .session: return "checklist"
        case .disks: return "externaldrive.fill"
        case .photos: return "photo.fill.on.rectangle.fill"
        case .rescue: return "lifepreserver.fill"
        case .settings: return "gearshape.fill"
        }
    }
    var color: Color {
        switch self {
        case .overview: return Paint.overview
        case .session: return Paint.session
        case .disks: return Paint.disks
        case .photos: return Paint.photos
        case .rescue: return Paint.rescue
        case .settings: return Paint.settings
        }
    }
}

@MainActor
final class Nav: ObservableObject {
    @Published var screen: Screen = .overview
    @Published var showSettings = false

    init() {
        // "-screen disks" opens one screen directly (pictures and tests).
        let args = ProcessInfo.processInfo.arguments
        if let i = args.firstIndex(of: "-screen"), i + 1 < args.count, let s = Screen(rawValue: args[i + 1]) { screen = s }
    }
}

#if os(macOS) && DEBUG
import AppKit
/// Pictures of the Mac app's own window for the guide: "-shot" saves one into the app's own folder and quits.
enum SelfShot {
    @MainActor static func runIfAsked(screen: Screen) {
        let args = ProcessInfo.processInfo.arguments
        guard args.contains("-shot") else { return }
        let dark = args.contains("-dark")
        NSApp.appearance = NSAppearance(named: dark ? .darkAqua : .aqua)
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.5) {
            guard let window = NSApp.windows.first(where: { $0.isVisible }), let view = window.contentView?.superview ?? window.contentView,
                  let rep = view.bitmapImageRepForCachingDisplay(in: view.bounds) else { exit(2) }
            view.cacheDisplay(in: view.bounds, to: rep)
            let dir = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)[0].appendingPathComponent("shots")
            try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
            try? rep.representation(using: .png, properties: [:])?.write(to: dir.appendingPathComponent("\(screen.rawValue)-\(dark ? "dark" : "light").png"))
            exit(0)
        }
    }
}
#endif

@main
struct BackupManagerApp: App {
    @StateObject private var store = Store()
    @StateObject private var nav = Nav()
    @Environment(\.scenePhase) private var phase
    #if os(macOS)
    @StateObject private var probe = MacProbe()
    #endif

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(store)
                .environmentObject(nav)
                #if os(macOS)
                .environmentObject(probe)
                .frame(minWidth: 760, minHeight: 520)
                .task {
                    probe.start(store: store)
                    #if DEBUG
                    SelfShot.runIfAsked(screen: nav.screen)
                    #endif
                }
                #endif
                .onChange(of: phase) { _, new in
                    guard new == .active else { return }
                    store.reload()
                    Reminders.plan(store: store)
                    #if os(macOS)
                    probe.refresh()
                    #endif
                }
                .task { Reminders.plan(store: store) }
                .onChange(of: store.library.settings) { _, _ in Reminders.plan(store: store) }
                .onOpenURL { url in
                    if url.host == "session" { nav.screen = .session }
                }
        }
        #if os(macOS)
        .defaultSize(width: 900, height: 640)
        #endif
    }
}

/// A mark the screen tests look for. One invisible point, so it never names a whole container.
struct ScreenMark: ViewModifier {
    var id: String
    func body(content: Content) -> some View {
        content.overlay(alignment: .topLeading) {
            Text(" ").font(.system(size: 1)).frame(width: 1, height: 1).opacity(0.02)
                .accessibilityIdentifier(id)
        }
    }
}
extension View {
    func screenMark(_ id: String) -> some View { modifier(ScreenMark(id: id)) }
}

struct RootView: View {
    @EnvironmentObject var store: Store
    @EnvironmentObject var nav: Nav

    var body: some View {
        #if os(macOS)
        NavigationSplitView {
            List(selection: Binding(get: { nav.screen }, set: { if let s = $0 { nav.screen = s } })) {
                ForEach(Screen.allCases) { s in
                    HStack(spacing: 8) {
                        IconTile(s.symbol, color: s.color, size: 26)
                        Text(s.title)
                    }
                    .tag(s)
                    .accessibilityIdentifier("tab-\(s.rawValue)")
                }
            }
            .navigationSplitViewColumnWidth(min: 150, ideal: 170, max: 220)
        } detail: {
            page(nav.screen)
                .navigationTitle(nav.screen.title)
        }
        #else
        TabView(selection: $nav.screen) {
            ForEach([Screen.overview, .session, .disks, .photos, .rescue]) { s in
                Tab(s.title, systemImage: s.symbol, value: s) {
                    NavigationStack {
                        page(s)
                            .navigationTitle(s.title)
                            .navigationBarTitleDisplayMode(.inline)
                            .toolbar {
                                ToolbarItem(placement: .topBarTrailing) {
                                    Button { nav.showSettings = true } label: {
                                        Image(systemName: "gearshape.fill").font(.system(size: 20))
                                    }
                                    .tint(Paint.settings)
                                    .accessibilityLabel("Settings")
                                    .accessibilityIdentifier("tab-settings")
                                }
                            }
                    }
                }
                .accessibilityIdentifier("tab-\(s.rawValue)")
            }
        }
        .tint(nav.screen.color)
        .sheet(isPresented: $nav.showSettings) {
            NavigationStack {
                page(.settings)
                    .navigationTitle("Settings")
                    .navigationBarTitleDisplayMode(.inline)
                    .toolbar {
                        ToolbarItem(placement: .confirmationAction) {
                            Button("Done") { nav.showSettings = false }.accessibilityIdentifier("settings-done")
                        }
                    }
            }
        }
        #endif
    }

    @ViewBuilder private func page(_ s: Screen) -> some View {
        switch s {
        case .overview: OverviewView().screenMark("screen-overview")
        case .session: SessionView().screenMark("screen-session")
        case .disks: CopiesView().screenMark("screen-disks")
        case .photos: PhotosView().screenMark("screen-photos")
        case .rescue: RescueView().screenMark("screen-rescue")
        case .settings: SettingsView().screenMark("screen-settings")
        }
    }
}
