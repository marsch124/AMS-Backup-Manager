import SwiftUI
import BackupCore

/// Every copy as one tidy row, "Add a copy", and on the Mac what the Mac itself can see.
struct CopiesView: View {
    @EnvironmentObject var store: Store
    #if os(macOS)
    @EnvironmentObject var probe: MacProbe
    #endif
    @State private var showing: BackupCopy?
    @State private var adding: BackupCopy?

    static func size(_ bytes: Int64?) -> String {
        guard let bytes else { return "Not known" }
        return ByteCountFormatter.string(fromByteCount: bytes, countStyle: .file)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                copiesPanel
                MainButton("Add a copy", symbol: "plus", color: Paint.disks, key: .cmd("n")) {
                    adding = BackupCopy(name: "", kind: .swapDisk, tool: .timeMachine, place: .home, updatedAt: store.now)
                }
                .accessibilityIdentifier("disks-add")
                ThisMacPanel()
                #if os(macOS)
                MacSeesView()
                #else
                note("Only the Mac can look at the disks. This shows what the Mac last found.", symbol: "desktopcomputer")
                #endif
                note("The app cannot read the health of a USB disk. No warning does not mean healthy: that is why there are several copies.", symbol: "info.circle.fill")
            }
            .pagePadding()
            .frame(maxWidth: 600)
            .frame(maxWidth: .infinity)
        }
        .defaultScrollAnchor(ProcessInfo.processInfo.arguments.contains("-scrollend") ? .bottom : .top)
        .sheet(item: $showing) { CopyDetailView(copyID: $0.id) }
        .sheet(item: $adding) { CopyEditView(copy: $0, isNew: true) }
        #if DEBUG
        .onAppear { DebugSheet.open("add") { adding = BackupCopy(name: "", kind: .swapDisk, tool: .timeMachine, place: .home, updatedAt: store.now) } }
        #endif
    }

    private func note(_ text: String, symbol: String) -> some View {
        Label(text, systemImage: symbol).font(.footnote).foregroundStyle(.white.opacity(0.92))
            .fixedSize(horizontal: false, vertical: true)
            .padding(.horizontal, 4)
    }

    // MARK: The copies

    private var copiesPanel: some View {
        let copies = store.library.copies
        return VStack(spacing: 0) {
            ForEach(Array(copies.enumerated()), id: \.element.id) { i, copy in
                Button { showing = copy } label: {
                    row(copy).overlay(alignment: .bottomTrailing) { if i < 9 { KeyHint("\(i + 1)", onColour: false).padding(.trailing, 10).padding(.bottom, 5) } }
                }
                    .buttonStyle(.plain)
                    .key(i < 9 ? .plain(Character("\(i + 1)")) : nil)
                    .accessibilityIdentifier("disk-card-\(copy.kind.rawValue)")
                if i < copies.count - 1 { Divider().padding(.leading, 66) }
            }
            if copies.isEmpty {
                Text("No copies yet. Add the first one below.").font(.subheadline).foregroundStyle(.subtle).padding(16)
            }
            // B12: the quarterly photo export is a row here, with the same age pill; it opens the Photos page.
            Divider().padding(.leading, 66)
            PhotosCopyRow(key: copies.count + 1)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .panel()
    }

    private func blind(_ copy: BackupCopy) -> Bool {
        copy.tool == .timeMachine && copy.evidence == .app && store.library.macReport?.canReadTimeMachine == false
    }

    private func row(_ copy: BackupCopy) -> some View {
        let status = Rules.status(of: copy, now: store.now)
        let isBlind = blind(copy)
        let health: Health = isBlind ? .unknown : status.health
        return VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 12) {
                IconTile(Paint.symbol(copy), color: Paint.of(copy), size: 40)
                VStack(alignment: .leading, spacing: 2) {
                    Text(copy.name).font(.headline).lineLimit(2).fixedSize(horizontal: false, vertical: true)
                    let proof = Label(isBlind ? "Can't check now" : (copy.evidence == .app ? "Checked by the app" : "Your word"),
                                      systemImage: isBlind ? "questionmark" : (copy.evidence == .app ? "checkmark.seal.fill" : "hand.raised.fill"))
                        .labelStyle(CopyEvidenceLabel(color: isBlind ? Paint.of(.unknown) : Paint.of(copy)))
                    let dated = copy.setUp && copy.lastBackup != nil
                    // Wide: one line. Narrow (iPhone): the place, then who says so, each whole.
                    ViewThatFits(in: .horizontal) {
                        HStack(spacing: 6) {
                            Text(copy.place.word)
                            if dated { Text("·"); proof }
                        }
                        VStack(alignment: .leading, spacing: 1) {
                            Text(copy.place.word)
                            if dated { proof }
                        }
                    }
                    .font(.footnote).foregroundStyle(.subtle).lineLimit(2).fixedSize(horizontal: false, vertical: true)   // 0.6.2: wraps instead of "Checked by the…"
                }
                Spacer(minLength: 6)
                StatusPill(health, text: isBlind ? "Can't check" : status.text).fixedSize()
                Image(systemName: "chevron.right").font(.footnote.weight(.bold)).foregroundStyle(.faint)
            }
            if let action = status.action, health != .good {
                ActionLine(action, color: Paint.of(health)).font(.footnote).padding(.leading, 52)
            }
        }
        .padding(.horizontal, 14).padding(.vertical, 11)
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }
}

/// The evidence mark (seal = checked by the app, hand = your word) in the copy's colour, the words in grey.
struct CopyEvidenceLabel: LabelStyle {
    var color: Color
    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: 3) { configuration.icon.partColor(color); configuration.title }
    }
}

#if os(macOS)
/// "What this Mac can see": Time Machine's record (with the one-switch setup), the clone note, plugged-in disks.
struct MacSeesView: View {
    @EnvironmentObject var store: Store
    @EnvironmentObject var probe: MacProbe
    @State private var settingsFailed = false
    @State private var clonerMissing = false
    @State private var installerMissing = false

    private var needsLook: Bool {
        if case .notPermitted = probe.timeMachine { return true }
        switch probe.clonerNote { case .missing, .empty: return true; default: return false }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("What this Mac can see").font(.title3.weight(.bold)).foregroundStyle(.white).padding(.top, 8).padding(.horizontal, 4)
            timeMachine
            clonerNote
            if !probe.volumes.isEmpty {
                Card("Plugged in now", symbol: "cable.connector", color: Paint.disks) {
                    ForEach(probe.volumes) { v in
                        FactRow(symbol: "externaldrive.fill", color: Paint.disks, name: v.name, value: "\(CopiesView.size(v.free)) free of \(CopiesView.size(v.total))")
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
        // While a setup step is open, look again every few seconds; coming back to the app also looks again.
        .task(id: needsLook) {
            guard needsLook else { return }
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(4))
                probe.recheckAccess()
            }
        }
    }

    // MARK: Time Machine

    @ViewBuilder private var timeMachine: some View {
        switch probe.timeMachine {
        case .readable(let d):
            quietFact(symbol: "checkmark.seal.fill", color: Paint.of(.good), title: "Time Machine: checked by the app",
                      detail: d.count == 1 ? "1 disk in its record" : "\(d.count) disks in its record", id: "tm-readable")
        case .notChecked:
            quietFact(symbol: "clock.arrow.circlepath", color: Paint.of(.unknown), title: "Looking at Time Machine's record…", detail: nil, id: "tm-checking")
        case .notSetUp:
            quietFact(symbol: "clock.arrow.circlepath", color: Paint.of(.unknown), title: "Time Machine is not set up", detail: probe.timeMachine.sentence, id: "tm-not-set-up")
        case .unreadable:
            quietFact(symbol: "questionmark.circle.fill", color: Paint.of(.unknown), title: "Time Machine's record: can't read", detail: probe.timeMachine.sentence, id: "tm-unreadable")
        case .notPermitted:
            setupPanel
        }
    }

    private var setupPanel: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 12) {
                IconTile("lock.open.fill", color: Paint.disks, size: 40)
                VStack(alignment: .leading, spacing: 1) {
                    Text("One switch, once").font(.title3.weight(.bold)).partColor(Paint.disks)
                    Text("Then the app reads Time Machine's own record and its dates become proof.").font(.subheadline).foregroundStyle(.subtle)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            VStack(alignment: .leading, spacing: 8) {
                SetupStep(n: 1, text: "Press the button below.")
                SetupStep(n: 2, text: "In the Full Disk Access list, switch on AMS Backup Manager.")
                SetupStep(n: 3, text: "Come back: the app checks by itself.")
            }
            MainButton("Open the switch", symbol: "lock.open.fill", color: Paint.disks, key: .cmd("o")) {
                settingsFailed = !probe.openPrivacySettings()
            }
            .accessibilityIdentifier("disks-open-privacy")
            VStack(alignment: .leading, spacing: 4) {
                if settingsFailed {
                    Label("System Settings did not open. Open it yourself: Privacy & Security, then Full Disk Access.", systemImage: "exclamationmark.triangle.fill")
                        .partColor(Paint.of(.late))
                } else {
                    Label { Text("Waiting for the switch: the app looks every few seconds.") } icon: { ProgressView().controlSize(.mini) }
                        .foregroundStyle(.subtle)
                        .accessibilityIdentifier("tm-waiting")
                }
                Text("If Settings opens on Privacy & Security, click Full Disk Access there.").foregroundStyle(.subtle)
                Text("If macOS asks to Quit & Reopen, choose it: the app opens again by itself.").foregroundStyle(.subtle)
            }
            .font(.footnote)
            .fixedSize(horizontal: false, vertical: true)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .panel()
        .accessibilityIdentifier("tm-setup")
    }

    // MARK: Carbon Copy Cloner

    @ViewBuilder private var clonerNote: some View {
        switch probe.clonerNote {
        case .found(let last, let failed) where !failed:
            quietFact(symbol: "doc.text.fill", color: Paint.of(.clone), title: "Clone note: found",
                      detail: "Last run \(Rules.ageText(last, now: store.now).lowercased())", id: "ccc-found")
        case .found(let last, _):
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 12) {
                    IconTile("doc.text.fill", color: Paint.of(.clone), size: 36)
                    VStack(alignment: .leading, spacing: 1) {
                        Text("Clone note: last run failed").font(.headline)
                        Text("Reported \(Rules.ageText(last, now: store.now).lowercased())").font(.footnote).foregroundStyle(.subtle)
                    }
                    Spacer(minLength: 0)
                    StatusPill(.soon, text: "Problem")
                }
                ActionLine("The last clone run reported a problem. Open Carbon Copy Cloner.", color: Paint.of(.soon))
                clonerButton
            }
            .padding(14).frame(maxWidth: .infinity, alignment: .leading).panel()
            .accessibilityIdentifier("ccc-failed")
        case .notChecked:
            EmptyView()
        case .missing, .empty:
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 12) {
                    IconTile("doc.text.fill", color: Paint.of(.clone), size: 40)
                    VStack(alignment: .leading, spacing: 1) {
                        Text("The clone note, once").font(.title3.weight(.bold)).partColor(Paint.of(.clone))
                        Text("Carbon Copy Cloner then leaves a note after each clone, and the clone's date becomes proof.").font(.subheadline).foregroundStyle(.subtle)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                VStack(alignment: .leading, spacing: 8) {
                    SetupStep(n: 1, text: "Press Show the installer and open Install Clone Note: macOS asks for your password once.", color: Paint.of(.clone))
                    SetupStep(n: 2, text: "In Carbon Copy Cloner, select the clone task, click Advanced Settings and, on the Postflight tab, choose ccc-after-run.sh from Library › Application Support › AMS Backup Manager.", color: Paint.of(.clone))
                    SetupStep(n: 3, text: "Run the clone once: the app finds the note by itself.", color: Paint.of(.clone))
                }
                clonerButton
                Label { Text(probe.clonerNote == .empty ? "The note is there but holds no run yet." : "No note yet: the app looks every few seconds.") }
                    icon: { ProgressView().controlSize(.mini) }
                    .font(.footnote).foregroundStyle(.subtle)
            }
            .padding(16).frame(maxWidth: .infinity, alignment: .leading).panel()
            .accessibilityIdentifier("ccc-setup")
        }
    }

    private var clonerButton: some View {
        VStack(alignment: .leading, spacing: 6) {
            if probe.clonerNote == .missing || probe.clonerNote == .empty {
                MainButton("Show the installer", symbol: "shippingbox.fill", color: Paint.of(.clone), key: .cmd("i")) {
                    if let url = Bundle.main.url(forResource: "Install Clone Note", withExtension: "command") {
                        installerMissing = false
                        NSWorkspace.shared.activateFileViewerSelecting([url])
                    } else { installerMissing = true }
                }
                .accessibilityIdentifier("disks-show-installer")
                if installerMissing {
                    Label("The installer is not inside this copy of the app.", systemImage: "exclamationmark.triangle.fill")
                        .font(.footnote).partColor(Paint.of(.late))
                }
            }
            MainButton("Open Carbon Copy Cloner", symbol: "doc.on.doc.fill", color: Paint.of(.clone), key: .cmd("k")) { clonerMissing = !probe.openCloner() }
                .accessibilityIdentifier("disks-open-cloner")
            if clonerMissing {
                Label("Carbon Copy Cloner is not in Applications on this Mac.", systemImage: "exclamationmark.triangle.fill")
                    .font(.footnote).partColor(Paint.of(.late))
            }
        }
    }

    private func quietFact(symbol: String, color: Color, title: String, detail: String?, id: String) -> some View {
        HStack(spacing: 12) {
            IconTile(symbol, color: color, size: 36)
            VStack(alignment: .leading, spacing: 1) {
                Text(title).font(.subheadline.weight(.semibold))
                if let detail { Text(detail).font(.footnote).foregroundStyle(.subtle).fixedSize(horizontal: false, vertical: true) }
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 14).padding(.vertical, 11)
        .frame(maxWidth: .infinity, alignment: .leading)
        .panel(radius: 18)
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier(id)
    }
}
#endif

/// One numbered step: a number in a coloured circle and one sentence.
struct SetupStep: View {
    var n: Int
    var text: String
    var color: Color = Paint.disks
    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 10) {
            Text("\(n)").font(.footnote.weight(.bold)).foregroundStyle(.white)
                .frame(width: 22, height: 22).background(Readable.fill(color), in: Circle())
                .alignmentGuide(.firstTextBaseline) { $0[VerticalAlignment.center] + 4 }
            Text(text).font(.subheadline).fixedSize(horizontal: false, vertical: true)
        }
    }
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
                    #if os(macOS)
                    LabeledContent("Name") {
                        TextField("Name", text: $copy.name, prompt: Text("For example Desk disk")).labelsHidden()
                            .textFieldStyle(.seen).multilineTextAlignment(.leading).accessibilityIdentifier("copy-name")
                    }
                    #else
                    TextField("Name", text: $copy.name, prompt: Text("Name, for example Desk disk"))
                        .textFieldStyle(.seen).accessibilityIdentifier("copy-name")
                    #endif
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
                        Text("The app's own finding is newer, so it stays.").font(.footnote).foregroundStyle(.subtle)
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
                ToolbarItem(placement: .cancellationAction) { Button { dismiss() } label: { KeyedWord("Cancel", "esc") }.keyboardShortcut(.cancelAction).accessibilityIdentifier("copy-cancel") }
                ToolbarItem(placement: .confirmationAction) {
                    Button { save() } label: { KeyedWord("Save", "⌘S") }.keyboardShortcut("s", modifiers: .command).disabled(copy.name.trimmingCharacters(in: .whitespaces).isEmpty).accessibilityIdentifier("copy-save")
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
