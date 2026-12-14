import SwiftUI
import BackupCore

struct CopiesView: View {
    @EnvironmentObject var store: Store
    #if os(macOS)
    @EnvironmentObject var probe: MacProbe
    #endif
    @State private var editing: BackupCopy?
    @State private var adding: BackupCopy?

    static func size(_ bytes: Int64?) -> String {
        guard let bytes else { return "Not known" }
        return ByteCountFormatter.string(fromByteCount: bytes, countStyle: .file)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 6) {
                ForEach(store.library.copies) { copy in
                    Button { editing = copy } label: { card(copy) }
                        .buttonStyle(.plain)
                        .accessibilityIdentifier("disk-card-\(copy.kind.rawValue)")
                }
                MainButton("Add a copy", symbol: "plus", color: Paint.disks) {
                    adding = BackupCopy(name: "", kind: .swapDisk, tool: .timeMachine, place: .home, updatedAt: store.now)
                }
                .accessibilityIdentifier("disks-add")
                #if os(macOS)
                macCards
                #else
                Label("Only the Mac can look at the disks. This device shows what the Mac last found.", systemImage: "desktopcomputer")
                    .font(.footnote).foregroundStyle(.secondary)
                #endif
                Label("The app cannot read the health of a USB disk. No warning does not mean healthy: that is why there are several copies.", systemImage: "info.circle.fill")
                    .font(.footnote).foregroundStyle(.secondary)
            }
            .pagePadding()
            .frame(maxWidth: 720)
            .frame(maxWidth: .infinity)
        }
        .sheet(item: $editing) { CopyEditView(copy: $0, isNew: false) }
        .sheet(item: $adding) { CopyEditView(copy: $0, isNew: true) }
    }

    private func card(_ copy: BackupCopy) -> some View {
        let status = Rules.status(of: copy, now: store.now)
        let color = Paint.of(copy.kind)
        return Card(copy.name, symbol: Paint.symbol(copy), color: color) {
            HStack(alignment: .top, spacing: 8) {
                IconTile(Paint.symbol(copy), color: color, size: 44)
                VStack(alignment: .leading, spacing: 2) {
                    Text("\(copy.kind.word) · \(copy.tool.word)").font(.subheadline.weight(.medium))
                    Label(copy.place.word, systemImage: copy.place == .home ? "house.fill" : (copy.place == .work ? "building.2.fill" : "globe"))
                        .font(.footnote).foregroundStyle(.secondary)
                    if copy.setUp {
                        Label(copy.evidence.word, systemImage: copy.evidence == .app ? "eye.fill" : "hand.raised.fill")
                            .font(.footnote).foregroundStyle(.secondary)
                    }
                }
                Spacer(minLength: 4)
                StatusPill(status.health, text: status.text)
            }
            if copy.kind != .internet {
                HStack(spacing: 12) {
                    Label("Last plugged in: \(copy.lastSeen.map { Rules.ageText($0, now: store.now).lowercased() } ?? "not known")", systemImage: "cable.connector")
                    Label("Free: \(Self.size(copy.freeBytes))", systemImage: "chart.pie.fill")
                }
                .font(.footnote).foregroundStyle(.secondary).lineLimit(1).minimumScaleFactor(0.8)
            }
            if let action = status.action {
                Label(action, systemImage: "arrow.turn.down.right").font(.footnote).foregroundStyle(Paint.of(status.health))
            }
        }
    }

    #if os(macOS)
    @ViewBuilder private var macCards: some View {
        Card("What this Mac can see", symbol: "eye.fill", color: Paint.overview) {
            FactRow(symbol: probe.canReadTimeMachine ? "checkmark" : "lock.fill", color: Paint.of(probe.canReadTimeMachine ? .good : .late),
                    name: "Time Machine's own record", value: probe.canReadTimeMachine ? "Readable" : "Can't read")
            if !probe.canReadTimeMachine {
                Text("Switch on Full Disk Access for AMS Backup Manager, then open the app again.").font(.footnote).foregroundStyle(.secondary)
                MainButton("Open Privacy settings", symbol: "lock.open.fill", color: Paint.overview) { probe.openPrivacySettings() }
                    .accessibilityIdentifier("disks-open-privacy")
            }
            FactRow(symbol: probe.canReadCloner ? "checkmark" : "questionmark", color: Paint.of(probe.canReadCloner ? .good : .unknown),
                    name: "Carbon Copy Cloner's history", value: probe.canReadCloner ? "Readable" : "Can't read")
            if !probe.canReadCloner {
                Text("The clone's date is your word for now. The app still sees when the clone disk was plugged in.").font(.footnote).foregroundStyle(.secondary)
            }
        }
        if !probe.volumes.isEmpty {
            Card("Plugged in now", symbol: "cable.connector", color: Paint.disks) {
                ForEach(probe.volumes) { v in
                    FactRow(symbol: "externaldrive.fill", color: Paint.disks, name: v.name, value: "\(Self.size(v.free)) free of \(Self.size(v.total))")
                }
            }
        }
        if !probe.destinations.isEmpty {
            Card("Disks Time Machine knows", symbol: "clock.arrow.circlepath", color: Paint.overview) {
                ForEach(probe.destinations, id: \.id) { d in
                    FactRow(symbol: d.isNetwork ? "externaldrive.fill.badge.wifi" : "externaldrive.fill", color: Paint.overview, name: d.volumeName,
                            value: d.lastSnapshot.map { Rules.ageText($0, now: store.now) } ?? "No backup recorded")
                }
            }
        }
    }
    #endif
}

struct CopyEditView: View {
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) private var dismiss
    #if os(macOS)
    @EnvironmentObject var probe: MacProbe
    #endif
    @State var copy: BackupCopy
    var isNew: Bool
    @State private var knowsDate = false
    @State private var date = Date()
    @State private var askRemove = false
    @State private var linkAtStart: [String?] = []

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Name", text: $copy.name).accessibilityIdentifier("copy-name")
                    Picker("Kind", selection: $copy.kind) { ForEach(CopyKind.allCases, id: \.self) { Text($0.word).tag($0) } }
                    Picker("Made with", selection: $copy.tool) { ForEach(Tool.allCases, id: \.self) { Text($0.word).tag($0) } }
                    Picker("Where it is now", selection: $copy.place) { ForEach(Place.allCases, id: \.self) { Text($0.word).tag($0) } }
                    Toggle("Set up and in use", isOn: $copy.setUp).accessibilityIdentifier("copy-setup")
                }
                Section("Last backup") {
                    if copy.evidence == .app, let d = copy.lastBackup {
                        LabeledContent("Checked by the app", value: d.formatted(date: .abbreviated, time: .shortened))
                    }
                    Toggle("I know when the last backup was", isOn: $knowsDate)
                    if knowsDate { DatePicker("Date", selection: $date, in: ...store.now, displayedComponents: .date) }
                    if knowsDate, copy.evidence == .app, let d = copy.lastBackup, date <= d {
                        Text("The app's own finding is newer, so it stays.").font(.footnote).foregroundStyle(.secondary)
                    }
                }
                Section("The disk") {
                    Picker("Bought in", selection: Binding(get: { copy.boughtYear ?? 0 }, set: { copy.boughtYear = $0 == 0 ? nil : $0 })) {
                        Text("Not known").tag(0)
                        ForEach((2012...Rules.calendar.component(.year, from: store.now)).reversed(), id: \.self) { Text(String($0)).tag($0) }
                    }
                    #if os(macOS)
                    Picker("Time Machine disk", selection: Binding(get: { copy.tmDestinationID ?? "" }, set: { copy.tmDestinationID = $0.isEmpty ? nil : $0 })) {
                        Text("None").tag("")
                        ForEach(probe.destinations, id: \.id) { Text($0.volumeName).tag($0.id) }
                    }
                    Picker("Plugged-in disk", selection: Binding(get: { copy.volumeUUID ?? "" }, set: { new in
                        copy.volumeUUID = new.isEmpty ? nil : new
                        copy.volumeName = probe.volumes.first { $0.id == new }?.name ?? copy.volumeName
                    })) {
                        Text("None").tag("")
                        if let id = copy.volumeUUID, !probe.volumes.contains(where: { $0.id == id }) { Text(copy.volumeName ?? "Linked disk").tag(id) }
                        ForEach(probe.volumes) { Text($0.name).tag($0.id) }
                    }
                    Picker("Cloner's disk", selection: Binding(get: { copy.cccTaskName ?? "" }, set: { copy.cccTaskName = $0.isEmpty ? nil : $0 })) {
                        Text("None").tag("")
                        ForEach(probe.clonerDisks, id: \.self) { Text($0).tag($0) }
                    }
                    #endif
                }
                if !isNew {
                    Section {
                        Button("Remove this copy", role: .destructive) { askRemove = true }.accessibilityIdentifier("copy-remove")
                    }
                }
            }
            .formStyle(.grouped)
            .navigationTitle(isNew ? "New copy" : copy.name)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() }.keyboardShortcut(.cancelAction).accessibilityIdentifier("copy-cancel") }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { save() }.disabled(copy.name.trimmingCharacters(in: .whitespaces).isEmpty).accessibilityIdentifier("copy-save")
                }
            }
            .confirmationDialog("Remove \(copy.name)? Only the app forgets it; the disk itself is not touched.", isPresented: $askRemove, titleVisibility: .visible) {
                Button("Remove", role: .destructive) {
                    store.update { lib in lib.copies.removeAll { $0.id == copy.id }; lib.removed.append(copy.id) }
                    dismiss()
                }
            }
            .onAppear {
                if copy.evidence == .told, let d = copy.lastBackup { knowsDate = true; date = d } else { date = store.now }
                linkAtStart = [copy.tmDestinationID, copy.cccTaskName]
            }
        }
        #if os(macOS)
        .frame(minWidth: 460, minHeight: 520)
        #endif
    }

    private func save() {
        copy.name = copy.name.trimmingCharacters(in: .whitespaces)
        // Linked to another disk: the old disk's date must not stay as proof for the new one.
        if linkAtStart != [copy.tmDestinationID, copy.cccTaskName], copy.evidence == .app { copy.lastBackup = nil; copy.evidence = .none }
        if knowsDate {
            // The app's own finding stays unless your date is newer.
            if copy.evidence != .app || date > (copy.lastBackup ?? .distantPast) { copy.lastBackup = date; copy.evidence = .told }
        } else if copy.evidence == .told {
            copy.lastBackup = nil; copy.evidence = .none
        }
        copy.updatedAt = store.now
        store.update { lib in
            if let i = lib.copies.firstIndex(where: { $0.id == copy.id }) { lib.copies[i] = copy } else { lib.copies.append(copy) }
        }
        #if os(macOS)
        probe.refresh()
        #endif
        dismiss()
    }
}
