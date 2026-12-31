import SwiftUI
import BackupCore
#if os(iOS)
import UIKit
#elseif os(macOS)
import AppKit
#endif

/// Maps the colour words used in GuideContent to the paint box.
func guideColor(_ name: String) -> Color {
    switch name {
    case "overview": return Paint.overview
    case "session": return Paint.session
    case "disks": return Paint.disks
    case "photos": return Paint.photos
    case "rescue": return Paint.rescue
    case "box": return Paint.box
    case "care": return Paint.care
    case "settings": return Paint.settings
    case "practice": return Paint.practice
    case "away": return Paint.away
    case "good": return Paint.of(Health.good)
    case "soon": return Paint.of(Health.soon)
    case "late": return Paint.of(Health.late)
    default: return Paint.of(Health.unknown)
    }
}

/// Finds a picture in the app's assets; nil when it is not there yet.
private enum PlatformImage {
    static func named(_ name: String) -> Image? {
        #if os(iOS)
        return UIImage(named: name) != nil ? Image(name) : nil
        #else
        return NSImage(named: name) != nil ? Image(name) : nil
        #endif
    }
}

/// A scroll page. In debug builds "-at <id>" (or "-bottom") opens it scrolled to that place, for pictures.
struct PageScroll<Content: View>: View {
    @ViewBuilder var content: Content
    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                VStack(spacing: 0) {
                    content
                    Color.clear.frame(height: 1).id("end")
                }
            }
            #if DEBUG
            .onAppear {
                let args = ProcessInfo.processInfo.arguments
                var target: String?
                if args.contains("-bottom") { target = "end" }
                if let i = args.firstIndex(of: "-at"), i + 1 < args.count { target = args[i + 1] }
                if let target { DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { proxy.scrollTo(target, anchor: target == "end" ? .bottom : .top) } }
            }
            #endif
        }
    }
}

private func hourText(_ h: Int) -> String { String(format: "%02d:00", h) }

// MARK: Settings

/// The three guide pages reached from Settings.
enum GuidePage: String, Identifiable, Hashable {
    case how, new, signs
    /// Plain letters: the Settings page has nothing to type into.
    var key: Key { switch self { case .how: return .plain("h"); case .new: return .plain("w"); case .signs: return .plain("s") } }
    var id: String { rawValue }
    var title: String {
        switch self {
        case .how: return "How it works"
        case .new: return "What's new"
        case .signs: return "Signs in this app"
        }
    }
}

struct SettingsView: View {
    @EnvironmentObject var store: Store
    @State private var remindersRefused = false
    @Environment(\.scenePhase) private var phase
    @State private var editing = false
    @State private var awaySheet = false
    @State private var open: GuidePage? = SettingsView.startPage

    /// "-guide how|new|signs" opens a guide page directly (pictures only).
    private static var startPage: GuidePage? {
        #if DEBUG
        let args = ProcessInfo.processInfo.arguments
        if let i = args.firstIndex(of: "-guide"), i + 1 < args.count { return GuidePage(rawValue: args[i + 1]) }
        #endif
        return nil
    }

    private var settings: AppSettings { store.library.settings }

    private var versionText: String {
        let info = Bundle.main.infoDictionary
        let v = info?["CFBundleShortVersionString"] as? String ?? "0.2"
        let b = info?["CFBundleVersion"] as? String ?? "1"
        return "AMS Backup Manager · Version \(v) (\(b))"
    }

    var body: some View {
        #if os(macOS)
        // The Mac page has no navigation bar: a guide page opens in place, with its own way back.
        VStack(spacing: 0) {
        if let open {
            VStack(alignment: .leading, spacing: 6) {
                Button { self.open = nil } label: {
                    HStack(spacing: 6) { Label("Settings", systemImage: "chevron.left"); KeyHint("esc") }
                        .font(.subheadline.weight(.semibold)).foregroundStyle(.white)
                        .padding(.horizontal, 12).padding(.vertical, 6)
                        .background(.white.opacity(0.18), in: Capsule())
                        .contentShape(Capsule())
                }
                .buttonStyle(.plain)
                .keyboardShortcut(.cancelAction)
                .accessibilityIdentifier("guide-back")
                Text(open.title).font(.title2.weight(.bold)).foregroundStyle(.white)
            }
            .padding(.horizontal, 14).padding(.top, 8).padding(.bottom, 4)
            .frame(maxWidth: 600, alignment: .leading).frame(maxWidth: .infinity)
            guidePage(open)
        } else {
            main
        }
        }
        #else
        main
            .navigationDestination(item: $open) { page in
                guidePage(page)
                    .backdrop()
                    .navigationTitle(page.title)
                    .navigationBarTitleDisplayMode(.inline)
                    .toolbarBackground(.hidden, for: .navigationBar)
                    .toolbarColorScheme(.dark, for: .navigationBar)
            }
        #endif
    }

    @ViewBuilder private func guidePage(_ page: GuidePage) -> some View {
        switch page {
        case .how: GuideView()
        case .new: WhatsNewView()
        case .signs: SignsView()
        }
    }

    /// One switch in the Session panel, saved at once like Reminders.
    private func switchRow(_ symbol: String, _ title: String, id: String, _ path: WritableKeyPath<AppSettings, Bool>) -> some View {
        HStack(spacing: 10) {
            IconTile(symbol, color: Paint.session, size: 30)
            Text(title).font(.subheadline).fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 4)
            Toggle(title, isOn: Binding(
                get: { store.library.settings[keyPath: path] },
                set: { on in store.update { $0.settings[keyPath: path] = on; $0.settings.updatedAt = store.now } }))
                .labelsHidden()
                .toggleStyle(.switch)
                .tint(Paint.session)
                .accessibilityIdentifier(id)
        }
    }

    private var main: some View {
        PageScroll {
            VStack(spacing: 14) {
                VStack(spacing: 0) {
                    guideRow(.how, "book.fill", Paint.overview, "A picture guide, read in a minute")
                        .accessibilityIdentifier("settings-how-it-works")
                    Divider().padding(.leading, 64)
                    guideRow(.new, "sparkles", Paint.photos, "Every version, newest first")
                        .accessibilityIdentifier("settings-whats-new")
                    Divider().padding(.leading, 64)
                    guideRow(.signs, "signpost.right.fill", Paint.disks, "What every mark and colour means")
                        .accessibilityIdentifier("settings-signs")
                }
                .padding(.vertical, 4)
                .panel()

                Card("Session", symbol: "calendar", color: Paint.session) {
                    Button { editing = true } label: {
                        FactRow(symbol: "calendar", color: Paint.session, name: "Session day", value: "Day \(settings.sessionDay) of each month")
                            .contentShape(Rectangle())
                    }.buttonStyle(.plain).accessibilityIdentifier("settings-session-day")
                    Button { editing = true } label: {
                        FactRow(symbol: "clock.fill", color: Paint.session, name: "Session hour", value: hourText(settings.sessionHour))
                            .contentShape(Rectangle())
                    }.buttonStyle(.plain).accessibilityIdentifier("settings-session-hour")
                    HStack(spacing: 10) {
                        IconTile("bell.fill", color: Paint.care, size: 30)
                        Text("Reminders").font(.subheadline)
                        Spacer(minLength: 4)
                        Toggle("Reminders", isOn: Binding(
                            get: { store.library.settings.remindersOn },
                            set: { on in store.update { $0.settings.remindersOn = on; $0.settings.updatedAt = store.now } }))
                            .labelsHidden()
                            .toggleStyle(.switch)
                            .tint(Paint.care)
                            .accessibilityIdentifier("settings-reminders")
                    }
                    Text("Three reminders: on the day, 2 days later and 5 days later, then quiet.")
                        .font(.footnote).foregroundStyle(.subtle)
                        .fixedSize(horizontal: false, vertical: true)
                        .task(id: settings.remindersOn) { remindersRefused = await Reminders.refused() }
                        .onChange(of: phase) { _, _ in Task { remindersRefused = await Reminders.refused() } }   // back from the system's Settings
                    if remindersRefused && settings.remindersOn {   // 0.7.2
                        Text("Notifications are off for this app in the system's Settings, so no reminder can come on this device.")
                            .font(.footnote.weight(.semibold)).foregroundStyle(.orange)
                            .fixedSize(horizontal: false, vertical: true)
                            .accessibilityIdentifier("settings-reminders-refused")
                    }
                    // 0.7 (B3): the most work he can lose; Today compares the newest copy with it.
                    Button { editing = true } label: {
                        FactRow(symbol: "laptopcomputer.trianglebadge.exclamationmark", color: Paint.session, name: "Most work you can lose",
                                value: settings.lossLimitDays == 1 ? "1 day" : "\(settings.lossLimitDays) days")
                            .contentShape(Rectangle())
                    }.buttonStyle(.plain).accessibilityIdentifier("settings-loss-limit")
                    // 0.7 (B2): away until a date.
                    Button { awaySheet = true } label: {
                        HStack(spacing: 10) {
                            IconTile("airplane", color: Paint.away, size: 30)
                            Text("I'm away").font(.subheadline)
                            Spacer(minLength: 4)
                            Text(Rules.isAway(store.library, now: store.now) ? "Until \(store.library.away?.until.formatted(.dateTime.day().month(.abbreviated)) ?? "")" : "Off")
                                .foregroundStyle(.subtle)
                            Image(systemName: "chevron.right").font(.footnote.weight(.bold)).foregroundStyle(.faint)
                        }
                        .contentShape(Rectangle())
                    }.buttonStyle(.plain).accessibilityIdentifier("settings-away")
                    // 0.6 session switches.
                    switchRow("sunset.fill", "The evening before: find your disks", id: "settings-day-before", \.dayBeforeNudge)
                    switchRow("bag.fill", "Next workday: take the swap disk to work", id: "settings-take-disk", \.takeDiskReminder)
                    switchRow("speaker.wave.2.fill", "Read the steps aloud", id: "settings-read-aloud", \.readAloud)
                }

                #if os(macOS)
                MacSettingsCard()
                #endif

                Card("Names", symbol: "person.2.fill", color: Paint.partner) {
                    Button { editing = true } label: {
                        FactRow(symbol: "person.fill", color: Paint.overview, name: "Your name", value: settings.ownerName.isEmpty ? "Not set" : settings.ownerName)
                            .contentShape(Rectangle())
                    }.buttonStyle(.plain).accessibilityIdentifier("settings-owner-name")
                    Button { editing = true } label: {
                        FactRow(symbol: "heart.fill", color: Paint.partner, name: "Partner's name", value: settings.partnerName.isEmpty ? "Not set" : settings.partnerName)
                            .contentShape(Rectangle())
                    }.buttonStyle(.plain).accessibilityIdentifier("settings-partner-name")
                    Button { editing = true } label: {
                        FactRow(symbol: "message.fill", color: Paint.photos, name: "Phone or Apple address", value: settings.partnerAddress.isEmpty ? "Not set" : settings.partnerAddress)
                            .contentShape(Rectangle())
                    }.buttonStyle(.plain).accessibilityIdentifier("settings-partner-address")
                    Text("Used only to open a ready message; the app never sends anything by itself.")
                        .font(.footnote).foregroundStyle(.subtle)
                        .fixedSize(horizontal: false, vertical: true)
                }

                MainButton("Change session and names", symbol: "pencil", color: Paint.session, key: .cmd("e")) { editing = true }
                    .frame(maxWidth: 340)
                    .accessibilityIdentifier("settings-edit")

                // 0.7 (B11): the practice round lives only here, tucked away at the bottom.
                if !store.practice {
                    PracticeRow().panel()
                }

                Text(versionText)
                    .font(.footnote.weight(.medium)).foregroundStyle(.white.opacity(0.92))
                    .frame(maxWidth: .infinity)
                    .padding(.bottom, 8)
                    .accessibilityIdentifier("settings-version")
            }
            .pagePadding()
            .frame(maxWidth: 600).frame(maxWidth: .infinity)
        }
        .sheet(isPresented: $editing) { SettingsEditView() }
        .sheet(isPresented: $awaySheet) { AwaySheet() }
        #if DEBUG
        .onAppear { DebugSheet.open("settingsedit") { editing = true } }
        #endif
    }

    private func guideRow(_ page: GuidePage, _ symbol: String, _ color: Color, _ detail: String) -> some View {
        Button { open = page } label: {
            HStack(spacing: 12) {
                IconTile(symbol, color: color, size: 40)
                VStack(alignment: .leading, spacing: 1) {
                    Text(page.title).font(.headline)
                    Text(detail).font(.subheadline).foregroundStyle(.subtle)
                }
                Spacer(minLength: 4)
                KeyHint(page.key.label, onColour: false)
                Image(systemName: "chevron.right").font(.footnote.weight(.bold)).foregroundStyle(.faint)
            }
            .padding(.horizontal, 12).padding(.vertical, 9)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .key(page.key)
    }
}

struct SettingsEditView: View {
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) private var dismiss
    @State private var draft = AppSettings()

    var body: some View {
        NavigationStack {
            Form {
                Section("Session") {
                    Picker(selection: $draft.sessionDay) {
                        ForEach(1...28, id: \.self) { Text("\($0)").tag($0) }
                    } label: { Label("Day of the month", systemImage: "calendar") }
                    .accessibilityIdentifier("edit-session-day")
                    Picker(selection: $draft.sessionHour) {
                        ForEach(0..<24, id: \.self) { Text(hourText($0)).tag($0) }
                    } label: { Label("Hour", systemImage: "clock.fill") }
                    .accessibilityIdentifier("edit-session-hour")
                    Picker(selection: $draft.lossLimitDays) {
                        ForEach(1...31, id: \.self) { Text($0 == 1 ? "1 day" : "\($0) days").tag($0) }
                    } label: { Label("Most work you can lose", systemImage: "laptopcomputer.trianglebadge.exclamationmark") }
                    .accessibilityIdentifier("edit-loss-limit")
                }
                Section {
                    named("Your name") {
                        TextField("Your name", text: $draft.ownerName).accessibilityIdentifier("edit-owner-name")
                    }
                    named("Partner's name") {
                        TextField("Partner's name", text: $draft.partnerName).accessibilityIdentifier("edit-partner-name")
                    }
                    named("Partner's phone or Apple address") {
                        TextField("Partner's phone number or Apple address", text: $draft.partnerAddress)
                            .accessibilityIdentifier("edit-partner-address")
                            #if os(iOS)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                            #endif
                    }
                } header: {
                    Text("Names")
                } footer: {
                    Text("The number or address is used only to open a ready message. Leave it empty to choose in the share sheet.")
                }
            }
            .formStyle(.grouped)
            .navigationTitle("Session and names")
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button { dismiss() } label: { KeyedWord("Cancel", "esc") }
                        .keyboardShortcut(.cancelAction)
                        .accessibilityIdentifier("edit-cancel")
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button { save() } label: { KeyedWord("Save", "⌘S") }.keyboardShortcut("s", modifiers: .command)
                        .accessibilityIdentifier("edit-save")
                }
            }
        }
        .onAppear { draft = store.library.settings }
        #if os(macOS)
        .frame(minWidth: 420, minHeight: 360)
        #endif
    }

    /// The name left of the box on the Mac; on the iPhone the name is the grey word inside the empty box.
    private func named<F: View>(_ name: String, @ViewBuilder field: () -> F) -> some View {
        #if os(macOS)
        LabeledContent(name) { field().labelsHidden().textFieldStyle(.seen).multilineTextAlignment(.leading).frame(width: 240) }
        #else
        field().textFieldStyle(.seen)
        #endif
    }

    private func save() {
        var s = draft
        s.partnerAddress = s.partnerAddress.trimmingCharacters(in: .whitespaces)
        store.update { $0.settings = s; $0.settings.updatedAt = store.now }
        dismiss()
    }
}

// MARK: How it works

struct GuideView: View {
    @State private var bigPicture: GuidePart?

    var body: some View {
        PageScroll {
            VStack(alignment: .leading, spacing: 14) {
                Text("One picture and a few lines per part; the numbers match the circles on the picture.")
                    .font(.callout.weight(.medium)).foregroundStyle(.white.opacity(0.88))
                    .fixedSize(horizontal: false, vertical: true)
                ForEach(Guide.parts) { part in partView(part).id(part.id) }
            }
            .pagePadding()
            .frame(maxWidth: 600).frame(maxWidth: .infinity)
        }
        .sheet(item: $bigPicture) { part in PictureSheet(part: part) }
    }

    private func partView(_ part: GuidePart) -> some View {
        let color = guideColor(part.colorName)
        return VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 10) {
                IconTile(part.symbol, color: color, size: 34)
                Text(part.title).font(.title3.weight(.semibold)).partColor(color)
            }
            if let image = PlatformImage.named(part.picture) {
                Button { bigPicture = part } label: {
                    image.resizable().scaledToFit()
                        .frame(maxHeight: 240)
                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(.primary.opacity(0.08), lineWidth: 1))
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("\(part.title) picture, tap to see it bigger")
                .accessibilityIdentifier("guide-picture-\(part.id)")
                #if os(macOS)
                Label("Click the picture to see it bigger", systemImage: "arrow.up.left.and.arrow.down.right")
                    .font(.caption).foregroundStyle(.subtle).frame(maxWidth: .infinity)
                #else
                Label("Tap the picture to see it bigger", systemImage: "arrow.up.left.and.arrow.down.right")
                    .font(.caption).foregroundStyle(.subtle).frame(maxWidth: .infinity)
                #endif
            }
            VStack(alignment: .leading, spacing: 6) {
                ForEach(Array(part.lines.enumerated()), id: \.offset) { index, line in
                    HStack(alignment: .firstTextBaseline, spacing: 8) {
                        Text("\(index + 1)")
                            .font(.caption.weight(.bold)).foregroundStyle(.white)
                            .frame(width: 20, height: 20)
                            .background(Readable.fill(color), in: Circle())
                            .alignmentGuide(.firstTextBaseline) { $0[VerticalAlignment.center] + 5 }
                        Text(line).font(.subheadline).fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .panel()
        .accessibilityIdentifier("guide-part-\(part.id)")
    }
}

private struct PictureSheet: View {
    let part: GuidePart
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                if let image = PlatformImage.named(part.picture) {
                    image.resizable().scaledToFit()
                        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                        .pagePadding()
                }
            }
            .backdrop()
            .navigationTitle(part.title)
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(.hidden, for: .navigationBar)
            .toolbarColorScheme(.dark, for: .navigationBar)
            #endif
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button { dismiss() } label: { KeyedWord("Done", "esc") }.sheetDoneTint()
                        .keyboardShortcut(.cancelAction)
                        .accessibilityIdentifier("guide-picture-done")
                }
            }
        }
        #if os(macOS)
        .frame(minWidth: 560, minHeight: 520)
        #endif
    }
}

// MARK: Signs in this app

struct SignsView: View {
    var body: some View {
        PageScroll {
            VStack(alignment: .leading, spacing: 14) {
                Text("Each mark means one thing, everywhere in the app.")
                    .font(.callout.weight(.medium)).foregroundStyle(.white.opacity(0.88))
                ForEach(Guide.signGroups) { group in
                    Card(group.title, symbol: group.symbol, color: guideColor(group.colorName)) {
                        ForEach(group.signs) { sign in
                            HStack(spacing: 12) {
                                SignSwatch(kind: sign.kind)
                                VStack(alignment: .leading, spacing: 1) {
                                    Text(sign.name).font(.subheadline.weight(.semibold))
                                    Text(sign.meaning).font(.subheadline).foregroundStyle(.subtle)
                                        .fixedSize(horizontal: false, vertical: true)
                                }
                                Spacer(minLength: 0)
                            }
                            .accessibilityElement(children: .combine)
                            .accessibilityIdentifier("sign-\(sign.id)")
                        }
                    }
                }
            }
            .pagePadding()
            .frame(maxWidth: 600).frame(maxWidth: .infinity)
        }
        .accessibilityIdentifier("guide-signs")
    }
}

/// One sign, drawn small on a piece of the backdrop, the way it looks in the app.
struct SignSwatch: View {
    var kind: GuideSign.Kind
    private let side: CGFloat = 52

    var body: some View {
        ZStack {
            Backdrop()
            drawing
        }
        .frame(width: side, height: side)
        .clipShape(RoundedRectangle(cornerRadius: 13, style: .continuous))
        .accessibilityHidden(true)
    }

    @ViewBuilder private var drawing: some View {
        switch kind {
        case .healthGood: badge(.good)
        case .healthSoon: badge(.soon)
        case .healthLate: badge(.late)
        case .healthUnknown: badge(.unknown)
        case .notch:
            AgeDial(days: 20, limit: 35, health: .good, big: "", unit: "", size: 46)
        case .seal: mark("checkmark.seal.fill")
        case .hand: mark("hand.raised.fill")
        case .home: mark("house.fill")
        case .work: mark("building.2.fill")
        case .internet: mark("cloud.fill")
        case .mainButton:
            Image(systemName: "play.fill").font(.system(size: 9, weight: .bold)).foregroundStyle(.white)
                .frame(width: 38, height: 18)
                .background(LinearGradient(colors: [Readable.fill(Paint.session).opacity(0.9), Readable.fill(Paint.session)], startPoint: .top, endPoint: .bottom), in: Capsule())
        case .keyHint:
            KeyHint("⌘N", onColour: false)
        case .practiceBar:
            Image(systemName: "graduationcap.fill").font(.system(size: 11, weight: .bold)).foregroundStyle(.white)
                .frame(width: 38, height: 22)
                .background(Paint.practice, in: RoundedRectangle(cornerRadius: 6, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 6, style: .continuous).strokeBorder(.white.opacity(0.4), style: StrokeStyle(lineWidth: 1, dash: [3, 2])))
        case .monthDone: mark("checkmark.circle.fill")
        case .monthSkipped: mark("forward.end.circle.fill")
        case .monthOpen: Circle().strokeBorder(.white, style: StrokeStyle(lineWidth: 2, dash: [4, 3])).frame(width: 24, height: 24)
        case .monthMissed: Circle().strokeBorder(.white.opacity(0.8), lineWidth: 2).frame(width: 24, height: 24)
        case .readAloud: mark("speaker.wave.2.fill")
        case .howToNumber:
            Text("1").font(.footnote.weight(.bold)).foregroundStyle(.white).frame(width: 24, height: 24).background(Readable.fill(Paint.session), in: Circle())
        case .ifStuck: mark("wrench.adjustable.fill")
        case .barDone: bar(.done)
        case .barNow: bar(.now)
        case .barTodo: bar(.todo)
        case .away: mark("airplane")
        }
    }

    private func mark(_ symbol: String) -> some View {
        Image(systemName: symbol).font(.system(size: 22, weight: .semibold)).foregroundStyle(.white)
    }

    /// One piece of the session's step bar, drawn like StepBarCard draws it.
    private func bar(_ m: StepMark) -> some View {
        let shape = Capsule()
        return Group {
            switch m {
            case .done: shape.fill(.white)
            case .now: shape.fill(.white.opacity(0.5)).overlay(shape.strokeBorder(.white, lineWidth: 1.5))
            case .todo: shape.fill(.white.opacity(0.22))
            }
        }
        .frame(width: 30, height: 10)
    }

    /// A copy's age capsule, drawn like the Today tiles (0.6.1).
    private func badge(_ health: Health) -> some View {
        Image(systemName: health.symbol).font(.caption.weight(.bold)).foregroundStyle(.white)
            .padding(.horizontal, 9).padding(.vertical, 4)
            .background(Capsule().fill(health == .good ? Color.black.opacity(0.16) : Readable.fill(Paint.of(health))))
    }
}

// MARK: What's new

struct WhatsNewView: View {
    var body: some View {
        PageScroll {
            VStack(alignment: .leading, spacing: 14) {
                ForEach(Guide.whatsNew) { entry in
                    VStack(alignment: .leading, spacing: 12) {
                        HStack(alignment: .firstTextBaseline) {
                            Text("Version \(entry.version)").font(.title3.weight(.bold)).partColor(Paint.photos)
                            Spacer()
                            Text(entry.date).font(.subheadline).foregroundStyle(.subtle)
                        }
                        Text(entry.summary).font(.subheadline.weight(.medium)).fixedSize(horizontal: false, vertical: true)
                        section("New", "sparkles", Paint.overview, entry.new)
                        section("Changed", "arrow.triangle.2.circlepath", Paint.disks, entry.changed)
                        section("Fixed", "wrench.and.screwdriver.fill", Paint.session, entry.fixed)
                    }
                    .padding(14)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .panel()
                    .accessibilityIdentifier("whats-new-\(entry.version)")
                }
            }
            .pagePadding()
            .frame(maxWidth: 600).frame(maxWidth: .infinity)
        }
    }

    @ViewBuilder private func section(_ title: String, _ symbol: String, _ color: Color, _ items: [String]) -> some View {
        if !items.isEmpty {
            VStack(alignment: .leading, spacing: 6) {
                Label(title, systemImage: symbol).font(.subheadline.weight(.bold)).partColor(color)
                ForEach(Array(items.enumerated()), id: \.offset) { _, item in
                    HStack(alignment: .firstTextBaseline, spacing: 8) {
                        Circle().fill(color).frame(width: 6, height: 6).alignmentGuide(.firstTextBaseline) { $0[VerticalAlignment.center] + 4 }
                        Text(item).font(.subheadline).fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
        }
    }
}
