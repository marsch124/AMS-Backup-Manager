import SwiftUI
import BackupCore

// 0.7: away until a date, the before-a-trip checklist, the guided internet start, the quick questions, the Photos row on Copies.

// MARK: B2 Away until a date

/// One switch and the day he is back, picked in Apple's calendar (no day is guessed for him). Cancel and Save.
struct AwaySheet: View {
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) private var dismiss
    @State private var on = false
    @State private var until = Date()
    /// false until he really picks a day (or one was saved before).
    @State private var picked = false
    @State private var needDate = false
    @State private var trip = false
    @State private var started = false

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Toggle(isOn: $on) { Label("I'm away", systemImage: "airplane") }
                        .tint(Paint.away)
                        .accessibilityIdentifier("away-switch")
                } footer: {
                    Text("While you are away the monthly reminders rest and Today says which copy counts. The first session is the evening you are back. The card on Today never says Safe because of this.")
                }
                if on {
                    Section {
                        HStack {
                            Label("Back on", systemImage: "airplane.arrival")
                            Spacer()
                            Text(picked ? until.formatted(.dateTime.weekday(.wide).day().month(.wide).year()) : "Pick the day below")
                                .foregroundStyle(picked ? .primary : .secondary)
                                .accessibilityIdentifier("away-day")
                        }
                        DatePicker("Back on", selection: $until, in: Rules.calendar.startOfDay(for: store.now)..., displayedComponents: .date)
                            .datePickerStyle(.graphical)
                            .labelsHidden()
                            .tint(Paint.away)
                            .accentColor(Paint.away)
                            .onChange(of: until) { _, _ in picked = true; needDate = false }
                            .accessibilityIdentifier("away-date")
                        if needDate && !picked {
                            Label("Pick the day you are back first.", systemImage: "arrow.up.circle.fill")
                                .font(.footnote.weight(.semibold)).foregroundStyle(Paint.of(.late))
                                .accessibilityIdentifier("away-need-date")
                        }
                    }
                }
                Section {
                    Button { trip = true } label: { Label("Before a trip: the checklist", systemImage: "suitcase.fill") }
                        .accessibilityIdentifier("away-open-trip")
                }
            }
            .formStyle(.grouped)
            .navigationTitle("Away")
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button { dismiss() } label: { KeyedWord("Cancel", "esc") }.keyboardShortcut(.cancelAction).accessibilityIdentifier("away-cancel")
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button { save() } label: { KeyedWord("Save", "⌘S") }.keyboardShortcut("s", modifiers: .command).accessibilityIdentifier("away-save")
                }
            }
            .sheet(isPresented: $trip) { TripChecklistSheet(fromAway: true) }
        }
        .onAppear {
            guard !started else { return }
            started = true
            if let plan = store.library.away, plan.on, Rules.isAway(store.library, now: store.now) {
                on = true; until = plan.until; picked = true
            } else {
                until = Rules.calendar.startOfDay(for: store.now)
            }
        }
        #if os(macOS)
        .frame(minWidth: 420, minHeight: 520)
        #endif
    }

    private func save() {
        if on && !picked { needDate = true; return }
        // Noon of the picked day: read in another time zone it is still the same day.
        let day = Rules.calendar.date(bySettingHour: 12, minute: 0, second: 0, of: until) ?? until
        let now = store.now
        store.update { lib in
            lib.away = AwayPlan(on: on, until: on ? day : (lib.away?.until ?? day), updatedAt: now)
        }
        Reminders.plan(store: store)
        dismiss()
    }
}

// MARK: B10 Before a trip

/// A short checklist for leaving: the ticks are only for this moment and are not kept. Each copy shows its real age.
struct TripChecklistSheet: View {
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) private var dismiss
    #if os(macOS)
    @EnvironmentObject var probe: MacProbe
    #endif
    var fromAway = false
    @State private var ticked: Set<String> = []
    @State private var takeDisk = true
    @State private var away = false

    var body: some View {
        let lib = store.library
        let homeDisk = lib.copies.first { $0.kind == .swapDisk && $0.setUp && $0.place == .home }
        let box = lib.copies.first { $0.kind == .mirrorBox && $0.setUp }
        let clone = lib.copies.first { $0.kind == .clone && $0.setUp }
        let net = lib.copies.first { $0.kind == .internet }
        NavigationStack {
            Form {
                Section {
                    if let tm = homeDisk ?? box {
                        row("tm", "Run Time Machine to \(tm.name)", detail: "Plug it in and wait until it says it is finished.", copy: tm, symbol: "clock.arrow.circlepath")
                    }
                    if let clone {
                        row("clone", "Run the clone", detail: "Plug in \(clone.name); Carbon Copy Cloner starts by itself.", copy: clone, symbol: "doc.on.doc.fill")
                    }
                    row("net", "Check the internet copy is running", detail: internetDetail(net), copy: net?.setUp == true ? net : nil, symbol: "cloud.fill")
                } header: {
                    Text("Tick each one when it is done")
                } footer: {
                    Text("The ticks are only for now; the ages come from the copies themselves.")
                }
                Section("Swap disk") {
                    Picker(selection: $takeDisk) {
                        Text("Take it with me").tag(true)
                        Text("Leave it at home").tag(false)
                    } label: { Label("The swap disk at home", systemImage: "externaldrive.fill") }
                    .pickerStyle(.segmented)
                    .accessibilityIdentifier("trip-swap")
                    Text(takeDisk ? "Taken along it keeps a copy near you, but a lost bag takes it too: keep it apart from the Mac."
                                  : "Left at home it stays safe from the trip; the copy at work stays where it is.")
                        .font(.footnote).foregroundStyle(.secondary)
                }
                Section("While you are away") {
                    if let line = Rules.awaySentence(lib, now: store.now) {
                        Label(line, systemImage: "airplane").font(.subheadline).accessibilityIdentifier("trip-away-set")
                    }
                    if !fromAway {
                        Button { away = true } label: {
                            Label(Rules.isAway(lib, now: store.now) ? "Change Away until" : "Set Away until", systemImage: "airplane.departure")
                        }
                        .accessibilityIdentifier("trip-set-away")
                    } else if !Rules.isAway(lib, now: store.now) {
                        Text("Set the day you are back on the Away page, then Save.").font(.footnote).foregroundStyle(.secondary)
                    }
                }
            }
            .formStyle(.grouped)
            .navigationTitle("Before a trip")
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button { dismiss() } label: { KeyedWord("Done", "esc") }.keyboardShortcut(.cancelAction).accessibilityIdentifier("trip-done")
                }
            }
            .sheet(isPresented: $away) { AwaySheet() }
        }
        .screenMark("screen-trip")
        #if os(macOS)
        .frame(minWidth: 460, minHeight: 520)
        #endif
    }

    private func internetDetail(_ net: BackupCopy?) -> String {
        guard let net, net.setUp else { return "Not set up yet: its tile on Today has the guided start." }
        #if os(macOS)
        if !store.isSample, case .found = probe.backblaze { return "Look at the Backblaze flame: it should say backed up today." }
        #endif
        return "On the Mac, the Backblaze flame says when it last backed up."
    }

    private func row(_ id: String, _ title: String, detail: String, copy: BackupCopy?, symbol: String) -> some View {
        let done = ticked.contains(id)
        return Button { if done { ticked.remove(id) } else { ticked.insert(id) } } label: {
            HStack(spacing: 10) {
                Image(systemName: done ? "checkmark.circle.fill" : "circle")
                    .font(.title3).foregroundStyle(done ? Paint.away : .secondary)
                VStack(alignment: .leading, spacing: 2) {
                    Text(title).font(.subheadline.weight(.semibold)).foregroundStyle(.primary).fixedSize(horizontal: false, vertical: true)
                    Text(detail).font(.footnote).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 4)
                if let copy {
                    let s = Rules.status(of: copy, now: store.now)
                    StatusPill(Rules.isBlind(copy, in: store.library) ? .unknown : s.health,
                               text: Rules.isBlind(copy, in: store.library) ? "Can't check" : AgeWords.line(copy, now: store.now)).fixedSize()
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("trip-\(id)")
    }
}

// MARK: B1 The guided start of the internet copy

/// Four short steps. The app only guides and watches: it never signs up, pays or installs anything.
/// The copy is "Checked by the app" only when the Mac really read a finished backup; otherwise it is your word.
struct InternetStartSheet: View {
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    #if os(macOS)
    @EnvironmentObject var probe: MacProbe
    #endif
    @State private var counted: String?
    /// A first tap without a finished backup read only explains; the second counts it as your word.
    @State private var askedOnce = false
    private let color = Paint.of(CopyKind.internet)

    private var setup: InternetSetup? { store.library.internetSetup }

    /// The finished backup the Mac read, and words for what is known. Never a guess.
    private var finished: (date: Date?, words: String) {
        #if os(macOS)
        if !store.isSample {
            switch probe.backblaze {
            case .found(let d): return (d, "Checked by the app: the last backup finished \(Rules.ageText(d, now: store.now).lowercased()).")
            case .notFound: return (nil, "Not seen yet: Backblaze writes its record after the first finished backup.")
            case .unreadable: return (nil, "Can't check: Backblaze's record is there but the app cannot read it.")
            case .notChecked: return (nil, "Looking…")
            }
        }
        #endif
        if let d = store.library.macReport?.backblazeLast {
            return (d, "Checked by the app on the Mac: the last backup finished \(Rules.ageText(d, now: store.now).lowercased()).")
        }
        #if os(macOS)
        return (nil, "Can't check yet.")
        #else
        return (nil, "Can't check here: only the Mac can read Backblaze. Open the app on the Mac.")
        #endif
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    Text("The app only guides and watches. It never signs up, pays or installs anything for you.")
                        .font(.subheadline.weight(.medium)).foregroundStyle(.white.opacity(0.92))
                        .fixedSize(horizontal: false, vertical: true)
                    step(1, "Sign up at Backblaze", "Personal Backup, one Mac, about 99 dollars a year.", done: setup?.signedUpAt != nil) {
                        QuietButton("Open backblaze.com", symbol: "safari.fill", color: color) {
                            if let u = URL(string: "https://www.backblaze.com/cloud-backup/personal") { openURL(u) }
                        }
                        .accessibilityIdentifier("internet-open-site")
                        said("I have signed up", at: setup?.signedUpAt, id: "internet-signed-up") { s, d in s.signedUpAt = d }
                    }
                    step(2, "Install it on this Mac", "Download it from the same page and open the installer; it asks for your Mac password.", done: setup?.installedAt != nil) {
                        said("It is installed", at: setup?.installedAt, id: "internet-installed") { s, d in s.installedAt = d }
                    }
                    step(3, "Keep the Photos originals on this Mac", "Photos › Settings › iCloud: Download Originals to this Mac. Otherwise Backblaze cannot copy your photos.",
                         done: MacChecks.word(store.library, .photosOriginals).map { $0.sure && $0.answer } == true) {
                        WordCheckRow("Photos keeps the originals on this Mac", key: .photosOriginals, color: color)
                    }
                    step(4, "Let the first upload run", "A big photo library can take several days. Leave the Mac on and awake.", done: finished.date != nil) {
                        Label(finished.words, systemImage: finished.date != nil ? "checkmark.seal.fill" : "questionmark.circle.fill")
                            .font(.subheadline.weight(.semibold))
                            .partColor(finished.date != nil ? color : Paint.of(Health.unknown))
                            .fixedSize(horizontal: false, vertical: true)
                            .accessibilityIdentifier("internet-finished")
                    }
                    MainButton("Count the internet copy", symbol: "checkmark.circle.fill", color: color, key: .cmdReturn) { count() }
                        .accessibilityIdentifier("internet-count")
                    Text(counted ?? (finished.date != nil ? "Counted as Checked by the app: the Mac read a finished backup."
                                                          : "Counted now it is your word only; it turns Checked by the app once the Mac reads a finished backup."))
                        .font(.footnote).foregroundStyle(.white.opacity(0.92)).fixedSize(horizontal: false, vertical: true)
                        .accessibilityIdentifier("internet-count-note")
                }
                .pagePadding()
                .frame(maxWidth: 560).frame(maxWidth: .infinity)
            }
            .backdrop()
            .navigationTitle("Start the internet copy")
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(.hidden, for: .navigationBar)
            .toolbarColorScheme(.dark, for: .navigationBar)
            #endif
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button { dismiss() } label: { KeyedWord("Done", "esc") }.keyboardShortcut(.cancelAction).sheetDoneTint().fontWeight(.semibold)
                        .accessibilityIdentifier("internet-done")
                }
            }
        }
        .screenMark("screen-internet-start")
        #if os(macOS)
        .frame(minWidth: 480, minHeight: 620)
        #endif
    }

    private func step<C: View>(_ n: Int, _ title: String, _ detail: String, done: Bool, @ViewBuilder content: () -> C) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .top, spacing: 12) {
                Text("\(n)").font(.headline).foregroundStyle(.white)
                    .frame(width: 30, height: 30).background(Readable.fill(color), in: Circle())
                VStack(alignment: .leading, spacing: 2) {
                    Text(title).font(.headline).partColor(color)
                    Text(detail).font(.subheadline).foregroundStyle(.subtle).fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 0)
            }
            content()
        }
        .padding(14).frame(maxWidth: .infinity, alignment: .leading).panel()
        .accessibilityIdentifier("internet-step-\(n)")
    }

    /// A your-word tick: the raised hand, and the day it was said. A second tap takes it back.
    private func said(_ word: String, at: Date?, id: String, _ set: @escaping (inout InternetSetup, Date?) -> Void) -> some View {
        Button {
            let now = store.now
            store.update { lib in
                var s = lib.internetSetup ?? InternetSetup(updatedAt: now)
                set(&s, at == nil ? now : nil)
                s.updatedAt = now
                lib.internetSetup = s
            }
        } label: {
            HStack(spacing: 8) {
                Image(systemName: at == nil ? "circle" : "hand.raised.fill").partColor(color)
                Text(word).font(.subheadline.weight(.semibold))
                Spacer(minLength: 4)
                Text(at.map { "Your word · \($0.formatted(.dateTime.day().month(.abbreviated)))" } ?? "Tap when done")
                    .font(.footnote).foregroundStyle(.subtle)
            }
            .padding(.vertical, 4).contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier(id)
    }

    private func count() {
        let now = store.now
        let read = finished.date
        if read == nil && !askedOnce {
            askedOnce = true
            counted = "The app has not seen a finished backup yet. Tap again to count it anyway, as your word only."
            return
        }
        store.update { lib in
            if !lib.copies.contains(where: { $0.kind == .internet }) {
                lib.copies.append(BackupCopy(name: "Internet copy", kind: .internet, tool: .backblaze, place: .internet, updatedAt: now))
            }
            guard let i = lib.copies.firstIndex(where: { $0.kind == .internet }) else { return }
            lib.copies[i].setUp = true
            if let read {
                lib.copies[i].lastBackup = read; lib.copies[i].evidence = .app
            } else if lib.copies[i].evidence != .app || lib.copies[i].lastBackup == nil {
                lib.copies[i].lastBackup = now; lib.copies[i].evidence = .told
            }
            lib.copies[i].updatedAt = now
        }
        counted = read != nil ? "Counted: Checked by the app." : "Counted as your word. It turns Checked by the app once the Mac reads a finished backup."
    }
}

// MARK: B8 The quick questions

/// The due your-word questions on one page: Yes, No or Not sure. Cancel throws the answers away; Save keeps them.
struct QuestionsSheet: View {
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var scheme
    var keys: [WordCheck.Key]
    var onSaved: () -> Void
    /// nil: not answered; "yes", "no", "unsure".
    @State private var answers: [WordCheck.Key: String] = [:]

    static func hint(_ key: WordCheck.Key) -> String {
        switch key {
        case .macMiniUnique: return "Look at the Mac mini's Desktop, Documents and Downloads."
        case .fileVault: return "System Settings › Privacy & Security › FileVault."
        case .iPhoneBackup: return "iPhone: Settings › your name › iCloud › iCloud Backup."
        case .iPadBackup: return "iPad: Settings › your name › iCloud › iCloud Backup."
        case .twoStep: return "Settings › your name › Sign-In & Security."
        case .oneUnplugged: return "A disk in a drawer or at work counts."
        case .photosOriginals: return "Photos › Settings › iCloud: Download Originals to this Mac."
        case .backblaze: return "The Backblaze flame in the Mac's menu bar."
        }
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    ForEach(keys, id: \.self) { key in
                        VStack(alignment: .leading, spacing: 8) {
                            Label(Rules.questionText(key), systemImage: "hand.raised.fill").font(.subheadline.weight(.semibold))
                            Text(Self.hint(key)).font(.footnote).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                            HStack(spacing: 6) {
                                choice(key, "yes", "Yes")
                                choice(key, "no", "No")
                                choice(key, "unsure", "Not sure")
                                Spacer(minLength: 0)
                            }
                        }
                        .padding(.vertical, 4)
                        .accessibilityElement(children: .contain)
                        .accessibilityIdentifier("question-\(key.rawValue)")
                    }
                } footer: {
                    Text("The app cannot check these itself: your answers are your word. Not sure comes again next month; a question left open stays due.")
                }
            }
            .formStyle(.grouped)
            .navigationTitle(keys.count == 1 ? "1 quick question" : "\(keys.count) quick questions")
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button { dismiss() } label: { KeyedWord("Cancel", "esc") }.keyboardShortcut(.cancelAction).accessibilityIdentifier("questions-cancel")
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button { save() } label: { KeyedWord("Save", "⌘S") }.keyboardShortcut("s", modifiers: .command).accessibilityIdentifier("questions-save")
                }
            }
        }
        .screenMark("screen-questions")
        #if os(macOS)
        .frame(minWidth: 480, minHeight: 520)
        #endif
    }

    private func choice(_ key: WordCheck.Key, _ value: String, _ word: String) -> some View {
        let chosen = answers[key] == value
        let color = Paint.session
        return Button { answers[key] = chosen ? nil : value } label: {
            Text(word).font(.footnote.weight(.semibold))
                .foregroundStyle(chosen ? .white : Readable.text(color, dark: scheme == .dark))
                .padding(.horizontal, 12).padding(.vertical, 6)
                .background(chosen ? AnyShapeStyle(Readable.fill(color)) : AnyShapeStyle(color.opacity(0.14)), in: Capsule())
                .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(Rules.questionText(key)): \(word)")
        .accessibilityIdentifier("question-\(key.rawValue)-\(value)")
    }

    private func save() {
        let now = store.now
        let given = answers
        // Nothing answered: the step stays open (Later skips it), nothing is saved.
        guard !given.isEmpty else { dismiss(); return }
        store.update { lib in
            for (key, value) in given {
                switch value {
                case "yes": RescueRules.say(key, true, now: now, in: &lib)
                case "no": RescueRules.say(key, false, now: now, in: &lib)
                default: RescueRules.notSure(key, now: now, in: &lib)
                }
            }
        }
        onSaved()
        dismiss()
    }
}

// MARK: B12 Photos on the Copies page

/// The quarterly photo export as one row among the copies, with the same age pill. Opens the Photos page.
struct PhotosCopyRow: View {
    @EnvironmentObject var store: Store
    @EnvironmentObject var nav: Nav
    var key: Int

    var body: some View {
        let status = Rules.photosStatus(store.library, now: store.now)
        Button { open() } label: {
            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 12) {
                    IconTile("photo.fill.on.rectangle.fill", color: Paint.photos, size: 40)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Photo export").font(.headline)
                        Text("Every 3 months · \(Rules.quarterName(store.now))").font(.footnote).foregroundStyle(.subtle)
                    }
                    Spacer(minLength: 6)
                    StatusPill(status.health, text: status.text).fixedSize()
                    Image(systemName: "chevron.right").font(.footnote.weight(.bold)).foregroundStyle(.faint)
                }
                if let action = status.action, status.health != .good {
                    ActionLine(action, color: Paint.of(status.health)).font(.footnote).padding(.leading, 52)
                }
            }
            .padding(.horizontal, 14).padding(.vertical, 11)
            .overlay(alignment: .bottomTrailing) { if key <= 9 { KeyHint("\(key)", onColour: false).padding(.trailing, 10).padding(.bottom, 5) } }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .key(key <= 9 ? .plain(Character("\(key)")) : nil)
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("disk-card-photos")
    }

    private func open() {
        #if os(macOS)
        nav.photosOpen = true
        #else
        nav.morePath.append(.photos)
        #endif
    }
}

// MARK: Today: away and the trip

/// Two equal buttons under Today's copies: I'm away… and Before a trip (0.7, where the practice line was).
struct TripButtons: View {
    @EnvironmentObject var store: Store
    @State private var away = false
    @State private var trip = false

    var body: some View {
        HStack(spacing: 8) {
            QuietButton(Rules.isAway(store.library, now: store.now) ? "Away" : "I'm away…", symbol: "airplane", color: Paint.away, onGlass: true) { away = true }
                .accessibilityIdentifier("today-away")
            QuietButton("Before a trip", symbol: "suitcase.fill", color: Paint.away, onGlass: true) { trip = true }
                .accessibilityIdentifier("today-trip")
        }
        .sheet(isPresented: $away) { AwaySheet() }
        .sheet(isPresented: $trip) { TripChecklistSheet() }
        #if DEBUG
        .onAppear {
            DebugSheet.open("away") { away = true }
            DebugSheet.open("trip") { trip = true }
        }
        #endif
    }
}
