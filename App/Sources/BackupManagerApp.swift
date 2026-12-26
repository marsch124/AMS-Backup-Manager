import SwiftUI
import BackupCore

enum Screen: String, CaseIterable, Identifiable, Hashable {
    case overview, session, rescue, more, disks, photos, box, settings
    var id: String { rawValue }
    var title: String {
        switch self {
        case .overview: return "Today"
        case .session: return "Session"
        case .disks: return "Copies"
        case .photos: return "Photos"
        case .box: return "Mirror box"
        case .rescue: return "Rescue"
        case .more: return "More"
        case .settings: return "Settings"
        }
    }
    var symbol: String {
        switch self {
        case .overview: return "gauge.with.needle.fill"
        case .session: return "checklist"
        case .disks: return "externaldrive.fill"
        case .photos: return "photo.fill.on.rectangle.fill"
        case .box: return "externaldrive.fill.badge.wifi"
        case .rescue: return "lifepreserver.fill"
        case .more: return "square.grid.2x2.fill"
        case .settings: return "gearshape.fill"
        }
    }
    var color: Color {
        switch self {
        case .overview: return Paint.overview
        case .session: return Paint.session
        case .disks: return Paint.disks
        case .photos: return Paint.photos
        case .box: return Paint.box
        case .rescue: return Paint.rescue
        case .more: return Paint.settings
        case .settings: return Paint.settings
        }
    }
    /// One line under the name on the More page.
    var hint: String {
        switch self {
        case .disks: return "Every copy and the photo export, what the Mac can see"
        case .photos: return "Export every 3 months"
        case .box: return "The health of the two disks in the box"
        case .settings: return "How it works, What's new, session day, names"
        default: return ""
        }
    }
    /// The iPhone's four tabs. Everything else lives under More.
    static let tabs: [Screen] = [.overview, .session, .rescue, .more]
    static let underMore: [Screen] = [.disks, .box, .settings]
    /// The Mac's side list. 0.7: Photos is a row on Copies, so it is no longer here (⌘1–⌘6).
    static let sidebar: [Screen] = [.overview, .session, .disks, .box, .rescue, .settings]
}

@MainActor
final class Nav: ObservableObject {
    @Published var screen: Screen = .overview
    /// What is open on top of the More page (iPhone and iPad).
    @Published var morePath: [Screen] = []
    /// Mac: Photos open in place on the Copies page (0.7).
    @Published var photosOpen = false

    init() {
        // "-screen disks" opens one screen directly (pictures and tests).
        let args = ProcessInfo.processInfo.arguments
        if let i = args.firstIndex(of: "-screen"), i + 1 < args.count, let s = Screen(rawValue: args[i + 1]) { go(s) }
    }

    /// Opens a screen wherever it lives on this device.
    /// 0.7: Photos lives under Copies (its row opens it), on every device.
    func go(_ s: Screen) {
        #if os(macOS)
        photosOpen = s == .photos
        screen = s == .more ? .settings : (s == .photos ? .disks : s)
        #else
        if Screen.tabs.contains(s) { screen = s; if s == .more { morePath = [] } }
        else { screen = .more; morePath = s == .photos ? [.disks, .photos] : [s] }
        #endif
    }
}

#if DEBUG
/// Pictures only: "-sheet copy|copyedit|add|restore|photos|tell|skip|review|rescueedit|guide-<name>|settingsedit|keyplace|photoexport|boxconnect|practice"
/// opens that sheet on its page, so every sheet can be photographed by day and by night (0.6.2 readability check).
enum DebugSheet {
    static var wanted: String? {
        let a = ProcessInfo.processInfo.arguments
        guard let i = a.firstIndex(of: "-sheet"), i + 1 < a.count else { return nil }
        return a[i + 1]
    }
    static func open(_ name: String, _ act: @escaping () -> Void) {
        if wanted == name { DispatchQueue.main.asyncAfter(deadline: .now() + 0.4, execute: act) }
    }
}
#endif

#if os(macOS) && DEBUG
import AppKit
/// Pictures of the Mac app's own window for the guide: "-shot" saves one into the app's own folder and quits.
enum SelfShot {
    @MainActor static func runIfAsked(screen: Screen) {
        let args = ProcessInfo.processInfo.arguments
        guard args.contains("-shot") else { return }
        let dark = args.contains("-dark")
        NSApp.appearance = NSAppearance(named: dark ? .darkAqua : .aqua)
        // "-size 1728 1079": the window as it is when maximised on a 16-inch MacBook Pro.
        if let i = args.firstIndex(of: "-size"), i + 2 < args.count, let w = Double(args[i + 1]), let h = Double(args[i + 2]) {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) {
                NSApp.windows.first(where: { $0.isVisible })?.setFrame(NSRect(x: 0, y: 0, width: w, height: h), display: true)
            }
        }
        // "-sheet copy": the sheet attached to the window is photographed instead, named after it (0.6.2).
        let sheetName = DebugSheet.wanted
        DispatchQueue.main.asyncAfter(deadline: .now() + (sheetName == nil ? 2.5 : 3.5)) {
            guard let main = NSApp.windows.first(where: { $0.isVisible && $0.sheetParent == nil && $0.attachedSheet != nil })
                    ?? NSApp.windows.first(where: { $0.isVisible && $0.sheetParent == nil }) else { exit(2) }
            var window: NSWindow = main
            if sheetName != nil { while let inner = window.attachedSheet { window = inner } }
            guard let view = window.contentView?.superview ?? window.contentView,
                  let rep = view.bitmapImageRepForCachingDisplay(in: view.bounds) else { exit(2) }
            view.cacheDisplay(in: view.bounds, to: rep)
            let dir = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)[0].appendingPathComponent("shots")
            try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
            let name = sheetName.map { "sheet-\($0)" } ?? screen.rawValue
            try? rep.representation(using: .png, properties: [:])?.write(to: dir.appendingPathComponent("\(name)-\(dark ? "dark" : "light").png"))
            exit(window === main && sheetName != nil ? 3 : 0)
        }
    }
}
#endif

#if os(macOS)
/// A bigger window shows everything bigger, not the same small page in a sea of colour.
/// At the starting size (1040 x 700) nothing changes; maximised on a 16-inch MacBook Pro everything is about 1.4 times as large.
enum GrowWithWindow {
    static func scale(width: CGFloat, height: CGFloat) -> CGFloat {
        let raw = min(width / 1040, height / 700)
        return max(1, min(1.6, 1 + (raw - 1) * 0.8))
    }
    static let pretendSize: CGSize? = {
        #if DEBUG
        let a = ProcessInfo.processInfo.arguments
        if let i = a.firstIndex(of: "-as"), i + 2 < a.count, let w = Double(a[i + 1]), let h = Double(a[i + 2]) { return CGSize(width: w, height: h) }
        #endif
        return nil
    }()
}
#endif

@main
struct BackupManagerApp: App {
    @StateObject private var store = Store()
    @StateObject private var nav = Nav()
    @Environment(\.scenePhase) private var phase
    #if os(macOS)
    @StateObject private var probe = MacProbe()
    @AppStorage(MenuBarMark.shownKey) private var menuBarMark = true
    #endif

    init() {
        #if os(macOS) && DEBUG
        // "-readSelfTest": run the 0.6 Mac readers inside the sandbox, print what they found, and quit. Reads only; nothing is saved.
        if ProcessInfo.processInfo.arguments.contains("-readSelfTest") {
            let t = Date()
            print("SELFTEST ssd=\(String(describing: MacProbe.readSSD())) fileVault=\(String(describing: MacProbe.readFileVault())) backblaze=\(MacProbe.readBackblaze())")
            let bytes = MacProbe.measurePhotos()
            print("SELFTEST photosGB=\((bytes ?? 0) / 1_000_000_000) seconds=\(Int(Date().timeIntervalSince(t)))")
            exit(0)
        }
        #endif
        NoteHandler.shared.start()
    }

    var body: some Scene {
        WindowGroup(id: "main") {
            RootView()
                .modifier(MainWindowWatch())
                .environmentObject(store)
                .environmentObject(nav)
                #if os(macOS)
                .environmentObject(probe)
                .frame(minWidth: 860, minHeight: 600)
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
                .task {
                    Reminders.plan(store: store)
                    NoteHandler.shared.attach(store: store, nav: nav)
                    #if DEBUG
                    // Screen test: "-noteAction open" acts as if the reminder's button was pressed.
                    let a = ProcessInfo.processInfo.arguments
                    if let i = a.firstIndex(of: "-noteAction"), i + 1 < a.count { NoteHandler.shared.receive(.session) }
                    #endif
                }
                .onChange(of: store.library.settings) { _, _ in Reminders.plan(store: store) }
                // 0.7: Away set on another device quiets this one's reminders as soon as it syncs.
                .onChange(of: store.library.away) { _, _ in Reminders.plan(store: store) }
                .onOpenURL { url in
                    if url.host == "session" { nav.go(.session) }
                }
        }
        #if os(macOS)
        .defaultSize(width: 1040, height: 700)
        .windowStyle(.hiddenTitleBar)
        #endif

        #if os(macOS)
        // 0.6: the menu bar mark; Settings › On this Mac can hide it.
        MenuBarExtra(isInserted: $menuBarMark) {
            MenuBarMenu(store: store, nav: nav)
        } label: {
            MenuBarLabel(store: store)
        }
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
        content
            .sheet(isPresented: $store.practiceEnded) { PracticeReady() }
    }

    @ViewBuilder private var content: some View {
        #if os(macOS)
        GeometryReader { geo in
            // Pictures only ("-as 1728 1079"): draw the page as that bigger window would show it, shrunk to this screen.
            let pretend = GrowWithWindow.pretendSize
            let grow = GrowWithWindow.scale(width: pretend?.width ?? geo.size.width, height: pretend?.height ?? geo.size.height)
                * (pretend.map { geo.size.width / $0.width } ?? 1)
            frame
                .frame(width: geo.size.width / grow, height: geo.size.height / grow)
                .scaleEffect(grow, anchor: .topLeading)
                .frame(width: geo.size.width, height: geo.size.height, alignment: .topLeading)
        }
        .backdrop()
        #else
        phone
        #endif
    }

    #if os(macOS)
    private var frame: some View {
        HStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 4) {
                ForEach(Array(Screen.sidebar.enumerated()), id: \.element) { index, s in
                    Button { nav.go(s) } label: {
                        HStack(spacing: 9) {
                            IconTile(s.symbol, color: s.color, size: 28)
                            Text(s.title).font(.body.weight(nav.screen == s ? .semibold : .regular)).foregroundStyle(.white)
                            Spacer(minLength: 0)
                            KeyHint("⌘\(index + 1)")
                        }
                        .padding(.horizontal, 8).padding(.vertical, 6)
                        .background(.white.opacity(nav.screen == s ? 0.22 : 0), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .focusEffectDisabled()
                    .keyboardShortcut(KeyEquivalent(Character("\(index + 1)")), modifiers: .command)
                    .accessibilityIdentifier("tab-\(s.rawValue)")
                }
                Spacer()
                Text("Version \(Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "")")
                    .font(.caption).foregroundStyle(.white.opacity(0.9)).padding(.leading, 8)
            }
            // The window bar is hidden: keep everything clear of the top 44 points, where clicks do not land.
            .padding(.top, 50).padding(.horizontal, 10).padding(.bottom, 12)
            .frame(width: 190)
            .background(.black.opacity(0.16))
            VStack(alignment: .leading, spacing: 0) {
                if nav.screen != .overview {
                    Text(nav.screen == .disks && nav.photosOpen ? "Photos" : nav.screen.title).font(.largeTitle.weight(.bold)).foregroundStyle(.white)
                        .padding(.horizontal, 22).padding(.top, 44).padding(.bottom, 2)
                } else {
                    Spacer().frame(height: 44)
                }
                if store.practice {
                    PracticeBar().padding(.horizontal, 22).padding(.top, 6).padding(.bottom, 4)
                        .frame(maxWidth: 760).frame(maxWidth: .infinity)
                }
                page(nav.screen)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
    }
    #else
    private var phone: some View {
        TabView(selection: Binding(get: { nav.screen }, set: { nav.go($0) })) {
            ForEach(Screen.tabs) { s in
                Tab(s.title, systemImage: s.symbol, value: s) {
                    if s == .more {
                        NavigationStack(path: $nav.morePath) {
                            framed(.more)
                                .navigationDestination(for: Screen.self) { framed($0) }
                        }
                    } else {
                        NavigationStack { framed(s) }
                    }
                }
                .accessibilityIdentifier("tab-\(s.rawValue)")
            }
        }
        .tint(Paint.accent)
        .safeAreaInset(edge: .top, spacing: 0) {
            if store.practice { PracticeBar().padding(.horizontal, 10).padding(.top, 2) }
        }
    }
    #endif

    #if os(iOS)
    private func framed(_ s: Screen) -> some View {
        page(s)
            .backdrop()
            .navigationTitle(s == .overview ? "" : s.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(.hidden, for: .navigationBar)
            .toolbarColorScheme(.dark, for: .navigationBar)
    }
    #endif

    @ViewBuilder private func page(_ s: Screen) -> some View {
        switch s {
        case .overview: OverviewView().screenMark("screen-overview")
        case .session: SessionView().screenMark("screen-session")
        case .disks:
            #if os(macOS)
            if nav.photosOpen {
                VStack(alignment: .leading, spacing: 6) {
                    Button { nav.photosOpen = false } label: {
                        HStack(spacing: 6) { Label("Copies", systemImage: "chevron.left"); KeyHint("esc") }
                            .font(.subheadline.weight(.semibold)).foregroundStyle(.white)
                            .padding(.horizontal, 12).padding(.vertical, 6)
                            .background(.white.opacity(0.18), in: Capsule())
                            .contentShape(Capsule())
                    }
                    .buttonStyle(.plain)
                    .keyboardShortcut(.cancelAction)
                    .accessibilityIdentifier("photos-back")
                    .padding(.horizontal, 22)
                    PhotosView().screenMark("screen-photos")
                }
            } else {
                CopiesView().screenMark("screen-disks")
            }
            #else
            CopiesView().screenMark("screen-disks")
            #endif
        case .photos: PhotosView().screenMark("screen-photos")
        case .box: BoxHealthView().screenMark("screen-box")
        case .rescue: RescueView().screenMark("screen-rescue")
        case .more: MoreView().screenMark("screen-more")
        case .settings: SettingsView().screenMark("screen-settings")
        }
    }
}

/// The More page: the quieter parts of the app, one big row each.
struct MoreView: View {
    @EnvironmentObject var nav: Nav
    var body: some View {
        ScrollView {
            VStack(spacing: 10) {
                ForEach(Screen.underMore) { s in
                    Button { nav.go(s) } label: {
                        HStack(spacing: 12) {
                            IconTile(s.symbol, color: s.color, size: 44)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(s.title).font(.headline)
                                Text(s.hint).font(.footnote).foregroundStyle(.subtle).multilineTextAlignment(.leading)
                            }
                            Spacer(minLength: 0)
                            Image(systemName: "chevron.right").font(.footnote.weight(.bold)).foregroundStyle(.faint)
                        }
                        .padding(12).frame(maxWidth: .infinity, alignment: .leading).panel()
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("tab-\(s.rawValue)")
                }
            }
            .pagePadding()
            .frame(maxWidth: 560).frame(maxWidth: .infinity)
        }
    }
}
