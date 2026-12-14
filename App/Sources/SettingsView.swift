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
    case "care": return Paint.care
    case "settings": return Paint.settings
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

private func hourText(_ h: Int) -> String { String(format: "%02d:00", h) }

// MARK: Settings

struct SettingsView: View {
    @EnvironmentObject var store: Store
    @State private var editing = false

    private var settings: AppSettings { store.library.settings }

    private var versionText: String {
        let info = Bundle.main.infoDictionary
        let v = info?["CFBundleShortVersionString"] as? String ?? "0.1"
        let b = info?["CFBundleVersion"] as? String ?? "1"
        return "Version \(v) (\(b))"
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 6) {
                    NavigationLink { GuideView() } label: {
                        row("book.fill", Paint.overview, "How it works", "A picture guide to the whole app")
                    }
                    .buttonStyle(.plain).accessibilityIdentifier("settings-how-it-works")
                    NavigationLink { WhatsNewView() } label: {
                        row("sparkles", Paint.session, "What's new", "Every version, newest first")
                    }
                    .buttonStyle(.plain).accessibilityIdentifier("settings-whats-new")
                    NavigationLink { GuideView(startAtSigns: true) } label: {
                        row("signpost.right.fill", Paint.disks, "Signs in this app", "What every mark and colour means")
                    }
                    .buttonStyle(.plain).accessibilityIdentifier("settings-signs")

                    Card("Session", symbol: "calendar", color: Paint.session) {
                        Button { editing = true } label: {
                            row("calendar", Paint.session, "Session day", "Day \(settings.sessionDay) of each month", chevron: false)
                        }.buttonStyle(.plain).accessibilityIdentifier("settings-session-day")
                        Button { editing = true } label: {
                            row("clock.fill", Paint.session, "Session hour", hourText(settings.sessionHour), chevron: false)
                        }.buttonStyle(.plain).accessibilityIdentifier("settings-session-hour")
                        HStack(spacing: 8) {
                            IconTile("bell.fill", color: Paint.care, size: 30)
                            Toggle("Reminders", isOn: Binding(
                                get: { store.library.settings.remindersOn },
                                set: { on in store.update { $0.settings.remindersOn = on; $0.settings.updatedAt = store.now } }))
                                .font(.subheadline)
                                .accessibilityIdentifier("settings-reminders")
                        }
                        Text("Three reminders: on the day, 2 days later and 5 days later. Then quiet.")
                            .font(.footnote).foregroundStyle(.secondary)
                    }

                    Card("Names", symbol: "person.2.fill", color: Paint.partner) {
                        Button { editing = true } label: {
                            row("person.fill", Paint.overview, "Your name", settings.ownerName.isEmpty ? "Not set" : settings.ownerName, chevron: false)
                        }.buttonStyle(.plain).accessibilityIdentifier("settings-owner-name")
                        Button { editing = true } label: {
                            row("heart.fill", Paint.partner, "Partner's name", settings.partnerName.isEmpty ? "Not set" : settings.partnerName, chevron: false)
                        }.buttonStyle(.plain).accessibilityIdentifier("settings-partner-name")
                        Button { editing = true } label: {
                            row("phone.fill", Paint.photos, "Phone or Apple address", settings.partnerAddress.isEmpty ? "Not set" : settings.partnerAddress, chevron: false)
                        }.buttonStyle(.plain).accessibilityIdentifier("settings-partner-address")
                        Text("Used only to open a ready message. The app never sends anything by itself.")
                            .font(.footnote).foregroundStyle(.secondary)
                    }

                    MainButton("Change session and names", symbol: "pencil", color: Paint.settings) { editing = true }
                        .accessibilityIdentifier("settings-edit")

                    Text(versionText)
                        .font(.footnote).foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity)
                        .padding(.top, 4)
                        .accessibilityIdentifier("settings-version")
                }
                .pagePadding()
            }
            .navigationTitle("Settings")
        }
        .sheet(isPresented: $editing) { SettingsEditView() }
    }

    private func row(_ symbol: String, _ color: Color, _ title: String, _ detail: String, chevron: Bool = true) -> some View {
        HStack(spacing: 8) {
            IconTile(symbol, color: color, size: 30)
            VStack(alignment: .leading, spacing: 0) {
                Text(title).font(.body)
                Text(detail).font(.footnote).foregroundStyle(.secondary)
            }
            Spacer(minLength: 4)
            if chevron { Image(systemName: "chevron.right").font(.footnote).foregroundStyle(.tertiary) }
        }
        .contentShape(Rectangle())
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
                }
                Section {
                    TextField("Your name", text: $draft.ownerName).accessibilityIdentifier("edit-owner-name")
                    TextField("Partner's name", text: $draft.partnerName).accessibilityIdentifier("edit-partner-name")
                    TextField("Partner's phone number or Apple address", text: $draft.partnerAddress)
                        .accessibilityIdentifier("edit-partner-address")
                        #if os(iOS)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        #endif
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
                    Button("Cancel") { dismiss() }
                        .keyboardShortcut(.cancelAction)
                        .accessibilityIdentifier("edit-cancel")
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { save() }
                        .accessibilityIdentifier("edit-save")
                }
            }
        }
        .onAppear { draft = store.library.settings }
        #if os(macOS)
        .frame(minWidth: 420, minHeight: 360)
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
    var startAtSigns = false
    @State private var bigPicture: GuidePart?

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                VStack(alignment: .leading, spacing: 8) {
                    ForEach(Guide.parts) { part in
                        partView(part)
                    }
                    signsView.id("signs")
                }
                .pagePadding()
            }
            .onAppear { if startAtSigns { proxy.scrollTo("signs", anchor: .top) } }
        }
        .navigationTitle(startAtSigns ? "Signs in this app" : "How it works")
        .sheet(item: $bigPicture) { part in PictureSheet(part: part) }
    }

    private func partView(_ part: GuidePart) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Label(part.title, systemImage: part.symbol)
                .font(.headline).foregroundStyle(guideColor(part.colorName))
            if let image = PlatformImage.named(part.picture) {
                Button { bigPicture = part } label: {
                    image.resizable().scaledToFit()
                        .frame(maxHeight: 220)
                        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("\(part.title) picture, tap to enlarge")
                .accessibilityIdentifier("guide-picture-\(part.id)")
            }
            ForEach(Array(part.lines.enumerated()), id: \.offset) { index, line in
                HStack(alignment: .top, spacing: 6) {
                    Text("\(index + 1)")
                        .font(.caption2.weight(.bold)).foregroundStyle(.white)
                        .frame(width: 18, height: 18)
                        .background(guideColor(part.colorName), in: Circle())
                    Text(line).font(.subheadline)
                }
            }
        }
        .padding(8)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(guideColor(part.colorName).opacity(0.10), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        .accessibilityIdentifier("guide-part-\(part.id)")
    }

    private var signsView: some View {
        VStack(alignment: .leading, spacing: 6) {
            Label("Signs in this app", systemImage: "signpost.right.fill")
                .font(.headline).foregroundStyle(Paint.disks)
            ForEach(Array(Guide.signs.enumerated()), id: \.offset) { _, sign in
                HStack(spacing: 8) {
                    IconTile(sign.symbol, color: guideColor(sign.colorName), size: 28)
                    Text(sign.meaning).font(.subheadline)
                }
            }
        }
        .padding(8)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Paint.disks.opacity(0.10), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        .accessibilityIdentifier("guide-signs")
    }
}

private struct PictureSheet: View {
    let part: GuidePart
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                if let image = PlatformImage.named(part.picture) {
                    image.resizable().scaledToFit().pagePadding()
                }
            }
            .navigationTitle(part.title)
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                        .keyboardShortcut(.cancelAction)
                        .accessibilityIdentifier("guide-picture-done")
                }
            }
        }
        #if os(macOS)
        .frame(minWidth: 520, minHeight: 480)
        #endif
    }
}

// MARK: What's new

struct WhatsNewView: View {
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 8) {
                ForEach(Array(Guide.whatsNew.enumerated()), id: \.offset) { _, entry in
                    Card("Version \(entry.version) · \(entry.date)", symbol: "sparkles", color: Paint.session) {
                        ForEach(Array(entry.items.enumerated()), id: \.offset) { _, item in
                            HStack(alignment: .top, spacing: 6) {
                                Image(systemName: "plus.circle.fill").foregroundStyle(Paint.session)
                                Text(item).font(.subheadline)
                            }
                        }
                    }
                    .accessibilityIdentifier("whats-new-\(entry.version)")
                }
            }
            .pagePadding()
        }
        .navigationTitle("What's new")
    }
}
