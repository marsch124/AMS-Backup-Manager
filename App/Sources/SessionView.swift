import SwiftUI
import BackupCore
import CryptoKit

struct SessionView: View {
    @EnvironmentObject var store: Store
    @EnvironmentObject var nav: Nav
    @Environment(\.openURL) private var openURL
    #if os(macOS)
    @EnvironmentObject var probe: MacProbe
    #endif
    @State private var sheet: SessionSheet?

    enum SessionSheet: String, Identifiable { case restore, photos, tell; var id: String { rawValue } }

    private var month: String { Rules.monthKey(store.now) }
    private var record: SessionRecord? { store.library.sessions.last { $0.month == month } }
    /// A running session keeps the list it started with.
    private var steps: [SessionStep] {
        if let r = record, r.finishedAt == nil, let kept = r.steps { return kept }
        return Rules.sessionSteps(store.library, now: store.now)
    }
    private func newRecord() -> SessionRecord {
        SessionRecord(month: month, startedAt: store.now, steps: Rules.sessionSteps(store.library, now: store.now))
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 6) {
                if let record, record.finishedAt == nil {
                    running(record)
                } else if let record, let finished = record.finishedAt {
                    finishedCard(record, finished)
                } else {
                    startCard
                }
            }
            .pagePadding()
            .frame(maxWidth: 720)
            .frame(maxWidth: .infinity)
        }
        .sheet(item: $sheet) { which in
            switch which {
            case .restore: RestoreSheet { mark("restore", done: true) }
            case .photos: PhotoExportSheet { mark("photos", done: true) }
            case .tell: TellSheet { mark("tell", done: true); store.update { lib in
                if let i = lib.sessions.lastIndex(where: { $0.month == month }) { lib.sessions[i].annaTold = true } } }
            }
        }
    }

    private var startCard: some View {
        Card("This month's session", symbol: "checklist", color: Paint.session) {
            Text("\(steps.count) small steps, about 20 minutes plus waiting for the disks.")
                .font(.subheadline)
            ForEach(steps) { step in
                HStack(spacing: 8) {
                    IconTile(step.symbol, color: Paint.session, size: 30)
                    Text(step.title).font(.subheadline)
                }
            }
            MainButton("Start session", symbol: "play.fill", color: Paint.session) {
                let r = newRecord(); store.update { $0.sessions.append(r) }
            }
            .accessibilityIdentifier("session-start")
        }
    }

    private func running(_ record: SessionRecord) -> some View {
        let handled = record.done.count + record.later.count
        let current = steps.first { !record.done.contains($0.id) && !record.later.contains($0.id) }
        return Group {
            Card("Step \(min(handled + 1, steps.count)) of \(steps.count)", symbol: "checklist", color: Paint.session) {
                ProgressView(value: Double(handled), total: Double(max(steps.count, 1)))
                    .tint(Paint.session)
                    .accessibilityIdentifier("session-progress")
                ForEach(steps) { step in
                    let done = record.done.contains(step.id)
                    let later = record.later.contains(step.id)
                    let isCurrent = step.id == current?.id
                    VStack(alignment: .leading, spacing: 4) {
                        HStack(spacing: 8) {
                            IconTile(step.symbol, color: done ? Paint.of(.good) : (later ? Paint.of(.soon) : Paint.session), size: isCurrent ? 44 : 32)
                            VStack(alignment: .leading, spacing: 1) {
                                Text(step.title).font(isCurrent ? .headline : .subheadline)
                                if isCurrent { Text(step.detail).font(.footnote).foregroundStyle(.secondary) }
                                if later { Text("Put off: it stays on the Overview").font(.footnote).foregroundStyle(Paint.of(.soon)) }
                            }
                            Spacer(minLength: 0)
                            if done { Image(systemName: "checkmark.circle.fill").font(.title2).foregroundStyle(Paint.of(.good)).accessibilityLabel("Done") }
                        }
                        if isCurrent {
                            HStack(spacing: 6) {
                                MainButton(doneWord(step), symbol: "checkmark", color: Paint.session) { act(step) }
                                    .accessibilityIdentifier("session-done")
                                MainButton("Later", symbol: "clock.arrow.circlepath", color: Paint.settings) { mark(step.id, done: false) }
                                    .accessibilityIdentifier("session-later")
                            }
                        }
                    }
                    .padding(.vertical, 2)
                }
            }
            if current == nil {
                MainButton("Finish session", symbol: "flag.checkered", color: Paint.of(.good)) {
                    store.update { lib in
                        if let i = lib.sessions.lastIndex(where: { $0.month == month }) { lib.sessions[i].finishedAt = store.now }
                    }
                    Reminders.plan(store: store)
                }
                .accessibilityIdentifier("session-finish")
            }
        }
    }

    private func finishedCard(_ record: SessionRecord, _ finished: Date) -> some View {
        let next = Rules.nextSession(after: store.now, day: store.library.settings.sessionDay, hour: store.library.settings.sessionHour)
        return Card("Session done", symbol: "flag.checkered", color: Paint.of(.good)) {
            FactRow(symbol: "checkmark", color: Paint.of(.good), name: "Finished", value: finished.formatted(date: .abbreviated, time: .shortened))
            FactRow(symbol: "checklist", color: Paint.session, name: "Steps done", value: "\(record.done.count) of \(record.done.count + record.later.count)")
            if !record.later.isEmpty {
                FactRow(symbol: "clock.arrow.circlepath", color: Paint.of(.soon), name: "Put off", value: "\(record.later.count)")
            }
            FactRow(symbol: "message.fill", color: Paint.partner, name: "\(store.library.settings.partnerName) told", value: record.annaTold ? "Yes" : "No")
            FactRow(symbol: "calendar", color: Paint.session, name: "Next session", value: next.formatted(date: .abbreviated, time: .shortened))
            HStack(spacing: 6) {
                MainButton("Put next in PARAGON", symbol: "tray.and.arrow.down.fill", color: Paint.paragon) {
                    if let url = Rules.paragonLink(text: Rules.paragonSessionText(next)) { openURL(url) }
                }
                .accessibilityIdentifier("session-paragon")
                MainButton("Do it again", symbol: "arrow.clockwise", color: Paint.session) {
                    let r = newRecord(); store.update { $0.sessions.append(r) }
                }
            }
        }
    }

    private func doneWord(_ step: SessionStep) -> String {
        switch step.id {
        case "restore": return "Bring a file back"
        case "photos": return "Note the export"
        case "tell": return "Write the message"
        default: return "Done, next step"
        }
    }

    private func act(_ step: SessionStep) {
        switch step.id {
        case "restore": sheet = .restore
        case "photos": sheet = .photos
        case "tell": sheet = .tell
        default:
            if step.id == "swap" {
                // The disk at home goes to work, the other one comes home.
                store.update { lib in
                    for i in lib.copies.indices where lib.copies[i].kind == .swapDisk && lib.copies[i].setUp {
                        lib.copies[i].place = lib.copies[i].place == .home ? .work : .home
                        lib.copies[i].updatedAt = store.now
                    }
                }
            } else if let id = step.copyID {
                #if os(macOS)
                probe.refresh()
                #endif
                store.update { lib in
                    guard let i = lib.copies.firstIndex(where: { $0.id == id }) else { return }
                    // A copy the Mac can check itself gets its date from the Mac only. For the others "Done" is your word.
                    let linked = lib.copies[i].tmDestinationID != nil || lib.copies[i].cccTaskName != nil
                    if !linked && lib.copies[i].evidence != .app {
                        lib.copies[i].lastBackup = store.now
                        lib.copies[i].evidence = .told
                        lib.copies[i].updatedAt = store.now
                    }
                }
            }
            mark(step.id, done: true)
        }
    }

    private func mark(_ id: String, done: Bool) {
        store.update { lib in
            guard let i = lib.sessions.lastIndex(where: { $0.month == month }) else { return }
            lib.sessions[i].done.removeAll { $0 == id }
            lib.sessions[i].later.removeAll { $0 == id }
            if done { lib.sessions[i].done.append(id) } else { lib.sessions[i].later.append(id) }
        }
    }
}

/// The restore test: one file brought back and compared. The file's name is never kept.
struct RestoreSheet: View {
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) private var dismiss
    var onSaved: () -> Void
    @State private var copyID: UUID?
    @State private var original: URL?
    @State private var restored: URL?
    @State private var verdict: Bool?
    @State private var picking: Int?
    @State private var round = 0

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 6) {
                    Card("Which copy did the file come from?", symbol: "externaldrive.fill", color: Paint.disks) {
                        Picker("Copy", selection: $copyID) {
                            Text("Choose").tag(UUID?.none)
                            ForEach(store.library.copies.filter(\.setUp)) { Text($0.name).tag(UUID?.some($0.id)) }
                        }
                        .labelsHidden()
                        .accessibilityIdentifier("restore-copy")
                    }
                    #if os(macOS)
                    Card("Compare on this Mac", symbol: "equal.circle.fill", color: Paint.restore) {
                        Text("Bring a file back from the copy to the Desktop. Then choose both files: the one on the Mac and the one that came back.")
                            .font(.footnote).foregroundStyle(.secondary)
                        HStack(spacing: 6) {
                            MainButton(original == nil ? "File on the Mac" : "Mac file chosen", symbol: "doc.fill", color: Paint.restore) { picking = 0 }
                            MainButton(restored == nil ? "File that came back" : "Returned file chosen", symbol: "doc.badge.arrow.up.fill", color: Paint.restore) { picking = 1 }
                        }
                        if let verdict {
                            Label(verdict ? "The two files are the same. Proven." : "The two files differ. This copy needs a closer look.",
                                  systemImage: verdict ? "checkmark.circle.fill" : "xmark.circle.fill")
                                .font(.subheadline.weight(.semibold)).foregroundStyle(Paint.of(verdict ? .good : .late))
                                .accessibilityIdentifier("restore-verdict")
                        }
                    }
                    #endif
                    Card("Or say how it went", symbol: "hand.raised.fill", color: Paint.settings) {
                        HStack(spacing: 6) {
                            MainButton("It came back fine", symbol: "hand.thumbsup.fill", color: Paint.of(.good)) { save(passed: true, compared: false) }
                                .accessibilityIdentifier("restore-fine")
                            MainButton("It did not work", symbol: "hand.thumbsdown.fill", color: Paint.of(.late)) { save(passed: false, compared: false) }
                                .accessibilityIdentifier("restore-failed")
                        }
                        .disabled(copyID == nil).opacity(copyID == nil ? 0.45 : 1)
                        Text(copyID == nil ? "Choose the copy first." : "Your word counts as amber, not green. Only a comparison on the Mac is proof.")
                            .font(.footnote).foregroundStyle(.secondary)
                    }
                }
                .pagePadding()
            }
            .navigationTitle("Bring one file back")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() }.keyboardShortcut(.cancelAction) }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { if let verdict { save(passed: verdict, compared: true) } }
                        .disabled(verdict == nil || copyID == nil)
                }
            }
            .fileImporter(isPresented: Binding(get: { picking != nil }, set: { if !$0 { picking = nil } }), allowedContentTypes: [.item]) { result in
                if case .success(let url) = result {
                    if picking == 0 { original = url } else { restored = url }
                    compare()
                }
                picking = nil
            }
        }
        #if os(macOS)
        .frame(minWidth: 480, minHeight: 420)
        #endif
    }

    private func compare() {
        guard let a = original, let b = restored else { return }
        verdict = nil
        round += 1
        let mine = round
        Task.detached {
            let same = Self.reallyTwoEqualFiles(a, b)
            // Only the newest comparison may answer.
            await MainActor.run { if mine == round { verdict = same } }
        }
    }

    /// Same contents, but truly two files: not one file chosen twice, not a link to itself, not empty.
    nonisolated static func reallyTwoEqualFiles(_ a: URL, _ b: URL) -> Bool {
        let sa = a.startAccessingSecurityScopedResource(), sb = b.startAccessingSecurityScopedResource()
        defer { if sa { a.stopAccessingSecurityScopedResource() }; if sb { b.stopAccessingSecurityScopedResource() } }
        let ra = a.resolvingSymlinksInPath(), rb = b.resolvingSymlinksInPath()
        guard ra.path != rb.path else { return false }
        let keys: Set<URLResourceKey> = [.fileResourceIdentifierKey, .fileSizeKey]
        guard let va = try? ra.resourceValues(forKeys: keys), let vb = try? rb.resourceValues(forKeys: keys),
              let size = va.fileSize, size > 0, size == vb.fileSize else { return false }
        if let ia = va.fileResourceIdentifier, let ib = vb.fileResourceIdentifier, ia.isEqual(ib) { return false }
        guard let ha = hash(ra), let hb = hash(rb) else { return false }
        return ha == hb
    }

    /// SHA-256 of a file, read in pieces so a big file does not fill the memory.
    nonisolated static func hash(_ url: URL) -> String? {
        let scoped = url.startAccessingSecurityScopedResource()
        defer { if scoped { url.stopAccessingSecurityScopedResource() } }
        guard let handle = try? FileHandle(forReadingFrom: url) else { return nil }
        defer { try? handle.close() }
        var hasher = SHA256()
        while let chunk = try? handle.read(upToCount: 1 << 20), !chunk.isEmpty { hasher.update(data: chunk) }
        return hasher.finalize().map { String(format: "%02x", $0) }.joined()
    }

    private func save(passed: Bool, compared: Bool) {
        store.update { $0.restoreTests.append(RestoreTest(date: store.now, copyID: copyID, passed: passed, compared: compared)) }
        onSaved()
        dismiss()
    }
}

struct PhotoExportSheet: View {
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) private var dismiss
    var onSaved: () -> Void
    @State private var date = Date()
    @State private var count = ""
    @State private var copyID: UUID?

    var body: some View {
        NavigationStack {
            Form {
                DatePicker("Exported on", selection: $date, displayedComponents: .date)
                TextField("How many photos and videos", text: $count)
                    #if os(iOS)
                    .keyboardType(.numberPad)
                    #endif
                    .accessibilityIdentifier("photos-count")
                Picker("To which disk", selection: $copyID) {
                    Text("Another disk").tag(UUID?.none)
                    ForEach(store.library.copies.filter { $0.kind != .internet }) { Text($0.name).tag(UUID?.some($0.id)) }
                }
            }
            .navigationTitle("Photo export")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() }.keyboardShortcut(.cancelAction) }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        store.update { $0.photoExports.append(PhotoExport(date: date, itemCount: Int(count), copyID: copyID)) }
                        onSaved(); dismiss()
                    }
                    .accessibilityIdentifier("photos-save")
                }
            }
            .onAppear { date = store.now }
        }
        #if os(macOS)
        .frame(minWidth: 420, minHeight: 260)
        #endif
    }
}

/// The message after a session. You send it yourself: the app only writes it.
struct TellSheet: View {
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    var onSent: () -> Void

    var body: some View {
        let text = Rules.partnerMessage(store.library, now: store.now)
        let partner = store.library.settings.partnerName
        let address = store.library.settings.partnerAddress.trimmingCharacters(in: .whitespaces)
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 6) {
                    Card("Message to \(partner)", symbol: "message.fill", color: Paint.partner) {
                        Text(text).font(.body).textSelection(.enabled)
                            .accessibilityIdentifier("tell-text")
                    }
                    if !address.isEmpty, let url = Self.messageURL(to: address, body: text) {
                        MainButton("Open in Messages", symbol: "message.fill", color: Paint.partner) { openURL(url); onSent(); dismiss() }
                            .accessibilityIdentifier("tell-open")
                    }
                    ShareLink(item: text) {
                        Label("Send another way", systemImage: "square.and.arrow.up")
                            .font(.body.weight(.semibold)).foregroundStyle(.white)
                            .padding(.horizontal, 14).padding(.vertical, 8).frame(maxWidth: .infinity)
                            .background(Paint.settings, in: RoundedRectangle(cornerRadius: 10))
                    }
                    .buttonStyle(.plain)
                    if address.isEmpty {
                        Text("Add \(partner)'s number in Settings and one tap opens the ready message.")
                            .font(.footnote).foregroundStyle(.secondary)
                    }
                }
                .pagePadding()
            }
            .navigationTitle("Tell \(partner)")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() }.keyboardShortcut(.cancelAction) }
                ToolbarItem(placement: .confirmationAction) { Button("Done") { onSent(); dismiss() }.accessibilityIdentifier("tell-done") }
            }
        }
        #if os(macOS)
        .frame(minWidth: 440, minHeight: 320)
        #endif
    }

    static func messageURL(to address: String, body: String) -> URL? {
        var allowed = CharacterSet.urlQueryAllowed
        allowed.remove(charactersIn: "&=+?")
        guard let b = body.addingPercentEncoding(withAllowedCharacters: allowed),
              let a = address.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) else { return nil }
        return URL(string: "sms:\(a)&body=\(b)")
    }
}
