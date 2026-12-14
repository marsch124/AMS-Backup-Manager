import SwiftUI
import BackupCore

/// Plain words for the mirror box: states, disk health, and every way a connection can go wrong.
enum BoxWords {
    static func sentence(_ error: Error) -> String {
        switch error as? SynologyError {
        case .notConfigured: return "Fill in the address and the account name first."
        case .noPassword: return "The password is missing on this Mac. Type it in and save again."
        case .unreachable: return "The box did not answer. Check the address and that the Mac is on the home network."
        case .certificateNotTrusted: return "The box uses its own certificate. Compare the fingerprint below, then trust it."
        case .certificateChanged: return "The box's certificate changed since you trusted it. Nothing was sent. Check the box before you trust a new one."
        case .loginFailed(let code): return "The box said no: wrong account name or password (code \(code))."
        case .twoStepRequired: return "This account has two-step sign-in on. Use a reading account without it."
        case .noPermission: return "This account may not read the storage. Give it the right on the box."
        case .badAnswer: return "The box answered in a way the app does not understand."
        case .none: return "Something went wrong: \(error.localizedDescription)"
        }
    }

    static func health(_ state: BoxState) -> Health {
        switch state { case .fine: return .good; case .watch: return .soon; case .needsYou: return .late; case .cantTell: return .unknown }
    }
    static func word(_ state: BoxState) -> String {
        switch state { case .fine: return "Fine"; case .watch: return "Watch"; case .needsYou: return "Needs you"; case .cantTell: return "Can't tell" }
    }
    static func title(_ state: BoxState) -> String {
        switch state {
        case .fine: return "The mirror box is fine"
        case .watch: return "Keep an eye on the box"
        case .needsYou: return "The mirror box needs you"
        case .cantTell: return "Can't tell right now"
        }
    }
    static func symbol(_ state: BoxState) -> String {
        switch state {
        case .fine: return "checkmark.circle.fill"
        case .watch: return "clock.fill"
        case .needsYou: return "xmark.circle.fill"
        case .cantTell: return "questionmark.circle.fill"
        }
    }
    static func disk(_ h: DiskHealth) -> (word: String, health: Health) {
        switch h {
        case .healthy: return ("Healthy", .good)
        case .warning: return ("Warning", .soon)
        case .failing: return ("Failing", .late)
        case .unknown: return ("Not known", .unknown)
        }
    }
    /// "/dev/sata1" → "Slot 1".
    static func slot(_ s: String?) -> String? {
        guard let s else { return nil }
        let digits = s.reversed().prefix { $0.isNumber }
        return digits.isEmpty ? nil : "Slot " + String(digits.reversed())
    }

    /// Invented, for pictures only: a healthy box with two disks.
    static func sample(now: Date) -> BoxHealth {
        BoxHealth(disks: [BoxDisk(name: "Drive 1", slot: "/dev/sata1", model: "Invented NAS 8TB", temperatureC: 34, health: .healthy),
                          BoxDisk(name: "Drive 2", slot: "/dev/sata2", model: "Invented NAS 8TB", temperatureC: 36, health: .healthy)],
                  pool: .normal, readAt: now.addingTimeInterval(-3 * 3_600),
                  timeMachineShare: BoxShareQuota(name: "Time Machine", limitBytes: 6_000_000_000_000, usedBytes: 2_300_000_000_000),
                  updateWaiting: false)
    }
}

/// The mirror box's own health: its two disks and its pool. The Mac reads it; iPhone and iPad show what the Mac last read.
struct BoxHealthView: View {
    @EnvironmentObject var store: Store
    #if os(macOS)
    @EnvironmentObject var probe: MacProbe
    #endif
    @State private var connecting = false

    private var debugArg: (String) -> Bool { { ProcessInfo.processInfo.arguments.contains($0) } }
    private var sampleEmpty: Bool { store.isSample && debugArg("-boxempty") }
    private var settings: SynologyConfig? {
        if let c = store.library.box?.config, c.isComplete { return c }
        if store.isSample && !sampleEmpty { return SynologyConfig(host: "box.example", account: "reader") }
        return nil
    }
    private var reading: BoxHealth? {
        store.library.boxHealth ?? (store.isSample && !sampleEmpty ? BoxWords.sample(now: store.now) : nil)
    }

    var body: some View {
        #if os(macOS) && DEBUG
        if debugArg("-boxform") {
            BoxConnectView(embedded: true).frame(maxWidth: 560).frame(maxWidth: .infinity).padding(.top, 10)
        } else { page }
        #else
        page
        #endif
    }

    private var page: some View {
        ScrollView {
            VStack(spacing: 14) {
                if let settings { connected(settings) } else { notConnected }
            }
            .pagePadding()
            .frame(maxWidth: 600)
            .frame(maxWidth: .infinity)
        }
        .defaultScrollAnchor(debugArg("-scrollend") ? .bottom : .top)
        #if os(macOS)
        .sheet(isPresented: $connecting) { BoxConnectView(embedded: false) }
        #endif
        #if DEBUG
        .onAppear { DebugSheet.open("boxconnect") { connecting = true } }
        #endif
    }

    // MARK: (1) Not connected

    private var notConnected: some View {
        VStack(spacing: 0) {
            ZStack {
                Circle().fill(.white.opacity(0.12)).frame(width: 168, height: 168)
                Circle().fill(RadialGradient(colors: [.white, Color(red: 0.90, green: 0.92, blue: 1.0)], center: UnitPoint(x: 0.35, y: 0.28), startRadius: 4, endRadius: 90))
                    .frame(width: 132, height: 132).shadow(color: .black.opacity(0.25), radius: 16, y: 10)
                Image(systemName: "externaldrive.fill.badge.wifi").font(.system(size: 50, weight: .semibold)).foregroundStyle(Paint.box)
            }
            .padding(.top, 14)
            Text("Ready for your mirror box").font(.title.weight(.bold)).foregroundStyle(.white).multilineTextAlignment(.center).padding(.top, 18)
            Text("Connect it once, and the Mac checks its two disks every 6 hours.")
                .font(.callout.weight(.medium)).foregroundStyle(.white.opacity(0.9)).multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true).padding(.top, 3)
            #if os(macOS)
            MainButton("Connect the box", symbol: "link", color: Paint.box, key: .cmd("k")) { connecting = true }
                .frame(maxWidth: 340).padding(.top, 20)
                .accessibilityIdentifier("box-connect")
            #else
            Label("Connect it on the Mac: open AMS Backup Manager there, then Mirror box.", systemImage: "desktopcomputer")
                .font(.subheadline.weight(.medium)).foregroundStyle(.white)
                .padding(12).frame(maxWidth: .infinity, alignment: .leading).glass()
                .padding(.top, 20)
                .accessibilityIdentifier("box-connect-on-mac")
            #endif
        }
    }

    // MARK: (3) Connected

    @ViewBuilder private func connected(_ settings: SynologyConfig) -> some View {
        let head = BoxRules.headline(reading, now: store.now)
        hero(head)
        if let reading {
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
                ForEach(reading.disks) { diskTile($0) }
            }
            .accessibilityIdentifier("box-disks")
            extras(reading)
        }
        boxPanel(settings)
    }

    private func hero(_ head: BoxHeadline) -> some View {
        let h = BoxWords.health(head.state)
        let size: CGFloat = 176
        return VStack(spacing: 0) {
            ZStack {
                Circle().fill(.white.opacity(0.10)).frame(width: size * 1.13, height: size * 1.13)
                Circle().stroke(.white.opacity(0.22), lineWidth: size * 0.065).frame(width: size, height: size)
                Circle().trim(from: 0, to: head.state == .cantTell ? 0.999 : 1)
                    .stroke(Paint.of(h), style: StrokeStyle(lineWidth: size * 0.065, lineCap: .round, dash: head.state == .cantTell ? [2, size * 0.1] : []))
                    .rotationEffect(.degrees(-90)).frame(width: size, height: size)
                Circle().fill(RadialGradient(colors: [.white, Color(red: 0.90, green: 0.90, blue: 1.0)], center: UnitPoint(x: 0.35, y: 0.28), startRadius: 4, endRadius: size * 0.6))
                    .frame(width: size * 0.75, height: size * 0.75).shadow(color: .black.opacity(0.25), radius: 16, y: 10)
                VStack(spacing: 2) {
                    Image(systemName: BoxWords.symbol(head.state)).font(.system(size: size * 0.2, weight: .semibold)).foregroundStyle(Paint.of(h))
                    Text(BoxWords.word(head.state)).font(.system(size: size * 0.11, weight: .bold, design: .rounded))
                    Text(poolWords).font(.caption.weight(.semibold)).opacity(0.85)
                }
                .foregroundStyle(Color(red: 0.22, green: 0.18, blue: 0.50))
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Mirror box: \(BoxWords.word(head.state)), \(poolWords)")
            .accessibilityIdentifier("box-dial")
            .padding(.top, 8)
            Text(BoxWords.title(head.state)).font(.title.weight(.bold)).foregroundStyle(.white).multilineTextAlignment(.center).padding(.top, 16)
            ForEach(head.reasons.prefix(3), id: \.self) { r in
                Text(r).font(.callout.weight(.medium)).foregroundStyle(.white.opacity(0.9)).multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true)
            }
            .padding(.top, 2)
            Label(reading.map { "Read \(Rules.ageText($0.readAt, now: store.now).lowercased()) by the Mac" } ?? "Not read yet", systemImage: "desktopcomputer")
                .font(.footnote.weight(.medium)).foregroundStyle(.white.opacity(0.92)).padding(.top, 8)
                .accessibilityIdentifier("box-read-age")
        }
        .frame(maxWidth: .infinity)
    }

    /// 0.6: the Time Machine folder's size limit and whether a box update waits. Read beside the health; not yet seen on a real box.
    private func extras(_ r: BoxHealth) -> some View {
        Card("Time Machine folder and updates", symbol: "slider.horizontal.3", color: Paint.box) {
            FactRow(symbol: "folder.fill", color: Paint.box, name: "Time Machine folder limit", value: limitText(r.timeMachineShare))
            FactRow(symbol: "arrow.down.circle.fill", color: Paint.box, name: "Box update", value: {
                switch r.updateWaiting {
                case .some(true): return r.updateVersion.map { "\($0) is waiting" } ?? "An update is waiting"
                case .some(false): return "Up to date"
                case .none: return "Not read yet"
                }
            }())
            Label("Unverified until the box is here: the app has not seen a real box answer these yet.", systemImage: "questionmark.circle.fill")
                .font(.footnote).foregroundStyle(.subtle).fixedSize(horizontal: false, vertical: true)
        }
        .accessibilityIdentifier("box-extras")
    }

    private func limitText(_ q: BoxShareQuota?) -> String {
        guard let q else { return "Not read yet" }
        guard let limit = q.limitBytes else { return "No limit: it may fill the box" }
        let used = q.usedBytes.map { "\(CopiesView.size($0)) used of " } ?? ""
        return used + CopiesView.size(limit)
    }

    private var poolWords: String {
        switch reading?.pool {
        case .normal: return "pool normal"
        case .degraded: return "pool degraded"
        case .crashed: return "pool crashed"
        case .unknown, .none: return "pool not known"
        }
    }

    private func diskTile(_ d: BoxDisk) -> some View {
        let w = BoxWords.disk(d.health)
        return VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 9) {
                IconTile("internaldrive.fill", color: Paint.box, size: 34)
                VStack(alignment: .leading, spacing: 0) {
                    Text(d.name).font(.headline)
                    if let s = BoxWords.slot(d.slot) { Text(s).font(.caption).foregroundStyle(.subtle) }
                }
                Spacer(minLength: 0)
            }
            if !d.model.isEmpty { Text(d.model).font(.footnote).foregroundStyle(.subtle).lineLimit(1).minimumScaleFactor(0.8) }
            BoxTemperatureMeter(celsius: d.temperatureC)
            BoxDiskHealthWord(health: w.health, word: w.word)
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .panel(radius: 18)
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("box-disk-\(d.id)")
    }

    private func boxPanel(_ settings: SynologyConfig) -> some View {
        Card("The box", symbol: "externaldrive.fill.badge.wifi", color: Paint.box) {
            FactRow(symbol: "network", color: Paint.box, name: "Address", value: settings.host)
            FactRow(symbol: "person.fill", color: Paint.box, name: "Reading account", value: settings.account)
            #if os(macOS)
            if let problem = probe.boxProblem {
                Label(problem, systemImage: "exclamationmark.triangle.fill").font(.footnote.weight(.medium))
                    .partColor(Paint.of(.late)).fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier("box-problem")
            }
            HStack(spacing: 10) {
                MainButton(probe.boxBusy ? "Reading…" : "Read again", symbol: "arrow.clockwise", color: Paint.box, key: .cmd("r")) {
                    if store.isSample { return }
                    Task { await probe.readBox() }
                }
                .disabled(probe.boxBusy)
                .accessibilityIdentifier("box-read-again")
                Button { connecting = true } label: {
                    Label("Change", systemImage: "pencil").font(.body.weight(.semibold))
                        .padding(.vertical, 12).frame(maxWidth: .infinity)
                        .background(Paint.box.opacity(0.14), in: Capsule())
                        .contentShape(Capsule())
                }
                .buttonStyle(.plain).partColor(Paint.box)
                .accessibilityIdentifier("box-change")
            }
            .padding(.top, 2)
            #else
            Label("The Mac reads the box every 6 hours; this shows its last reading.", systemImage: "desktopcomputer")
                .font(.footnote).foregroundStyle(.subtle)
            #endif
        }
    }
}

/// Health of one disk: its symbol and word in the health colour (never colour alone).
struct BoxDiskHealthWord: View {
    @Environment(\.colorScheme) private var scheme
    var health: Health
    var word: String
    var body: some View {
        Label(word, systemImage: health.symbol)
            .font(.footnote.weight(.semibold))
            .foregroundStyle(Readable.text(Paint.of(health), dark: scheme == .dark))
            .padding(.horizontal, 9).padding(.vertical, 4)
            .background(Paint.of(health).opacity(scheme == .dark ? 0.16 : 0.12), in: Capsule())
    }
}

/// A disk's temperature: the figure and a small bar up to 70 °C; amber from the hot limit on.
struct BoxTemperatureMeter: View {
    var celsius: Int?
    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: "thermometer.medium").foregroundStyle(.subtle)
            Text(celsius.map { "\($0) °C" } ?? "Not known").font(.subheadline.weight(.semibold).monospacedDigit())
            if let c = celsius {
                GeometryReader { g in
                    ZStack(alignment: .leading) {
                        Capsule().fill(.secondary.opacity(0.2))
                        Capsule().fill(Paint.of(c >= BoxRules.hotLimitC ? Health.soon : .good))
                            .frame(width: max(6, g.size.width * min(Double(c) / 70, 1)))
                        Rectangle().fill(.primary.opacity(0.55)).frame(width: 2)
                            .offset(x: g.size.width * Double(BoxRules.hotLimitC) / 70 - 1)
                    }
                }
                .frame(height: 6)
            }
        }
        .accessibilityElement(children: .combine)
    }
}

#if os(macOS)
/// (2) Connect the box: a real form with Cancel and Save. The password goes to this Mac's Keychain only.
struct BoxConnectView: View {
    @EnvironmentObject var store: Store
    @EnvironmentObject var probe: MacProbe
    @Environment(\.dismiss) private var dismiss
    var embedded: Bool

    @State private var host = ""
    @State private var port = 5001
    @State private var account = ""
    @State private var password = ""
    @State private var pin: String?
    @State private var hasSaved = false
    @State private var testing = false
    @State private var result: (ok: Bool, text: String)?
    @State private var offerPin: String?
    @State private var problem: String?
    @State private var askRemove = false
    @State private var loaded = false

    private var isNew: Bool { !(store.library.box?.config.isComplete ?? false) }
    private var filled: Bool { !host.trimmingCharacters(in: .whitespaces).isEmpty && !account.trimmingCharacters(in: .whitespaces).isEmpty }
    private var config: SynologyConfig {
        SynologyConfig(host: host.trimmingCharacters(in: .whitespaces), port: port, account: account.trimmingCharacters(in: .whitespaces), pinnedCertificateSHA256: pin)
    }

    var body: some View {
        if embedded { form } else { NavigationStack { form }.frame(minWidth: 480, minHeight: 560) }
    }

    private var form: some View {
        Form {
            Section {
                typingRow("Address") { TextField("Address", text: $host, prompt: Text("box.local or 192.168.1.20")) }
                    .accessibilityIdentifier("box-host")
                typingRow("Port") { TextField("Port", value: $port, format: .number.grouping(.never)).frame(width: 90) }
                    .accessibilityIdentifier("box-port")
            } header: { Text("The box") } footer: { Text("The box's DSM address on the home network. 5001 is its safe (HTTPS) port.") }
            Section {
                typingRow("Account name") { TextField("Account name", text: $account, prompt: Text("reader")) }
                    .accessibilityIdentifier("box-account")
                typingRow("Password") { SecureField("Password", text: $password, prompt: Text(hasSaved ? "Saved on this Mac" : "Required")) }
                    .accessibilityIdentifier("box-password")
            } header: { Text("Reading account") } footer: { Text("Use an account made only for reading. The password stays in this Mac's Keychain: never in iCloud.") }
            Section {
                Button { Task { await test() } } label: {
                    HStack {
                        Label("Test connection", systemImage: "bolt.horizontal.fill")
                        Spacer()
                        if testing { ProgressView().controlSize(.small) }
                    }
                }
                .disabled(!filled || testing)
                .accessibilityIdentifier("box-test")
                if let result {
                    Label(result.text, systemImage: result.ok ? Health.good.symbol : "exclamationmark.triangle.fill")
                        .partColor(Paint.of(result.ok ? .good : .late)).font(.callout)
                        .fixedSize(horizontal: false, vertical: true)
                        .accessibilityIdentifier("box-test-result")
                }
                if let fp = offerPin {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Certificate fingerprint (SHA-256)").font(.footnote.weight(.semibold))
                        Text(Self.grouped(fp)).font(.system(.footnote, design: .monospaced)).textSelection(.enabled)
                        Text("On the box: Control Panel, Security, Certificate. Trust it only if the two match.").font(.footnote).foregroundStyle(.subtle)
                        Button("Trust this certificate") { pin = fp; offerPin = nil; Task { await test() } }
                            .accessibilityIdentifier("box-trust")
                    }
                    .padding(.vertical, 4)
                }
            }
            if let problem {
                Section { Label(problem, systemImage: "exclamationmark.triangle.fill").partColor(Paint.of(.late)) }
            }
            if !isNew {
                Section {
                    Button("Remove connection", role: .destructive) { askRemove = true }.accessibilityIdentifier("box-remove")
                }
            }
        }
        .formStyle(.grouped)
        .scrollContentBackground(embedded ? .hidden : .automatic)
        .navigationTitle(isNew ? "Connect the box" : "The box")
        .toolbar {
            ToolbarItem(placement: .cancellationAction) { Button { dismiss() } label: { KeyedWord("Cancel", "esc") }.keyboardShortcut(.cancelAction).accessibilityIdentifier("box-cancel") }
            ToolbarItem(placement: .confirmationAction) { Button { save() } label: { KeyedWord("Save", "⌘S") }.keyboardShortcut("s", modifiers: .command).disabled(!filled).accessibilityIdentifier("box-save") }
        }
        .confirmationDialog("Remove the connection? The app forgets the box and its password on this Mac; the box itself is not touched.",
                            isPresented: $askRemove, titleVisibility: .visible) {
            Button("Remove", role: .destructive) { remove() }
        }
        .onAppear(perform: load)
        .onChange(of: host) { _, _ in if loaded { pin = nil; offerPin = nil; result = nil } }
        .onChange(of: port) { _, _ in if loaded { pin = nil; offerPin = nil; result = nil } }
    }

    /// Mac forms type from the right edge unless the field is boxed and left-aligned like this.
    private func typingRow<F: View>(_ label: String, @ViewBuilder field: () -> F) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 12) {
            Text(label).frame(width: 118, alignment: .leading)
            field().labelsHidden().textFieldStyle(.roundedBorder).multilineTextAlignment(.leading)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    static func grouped(_ hex: String) -> String {
        stride(from: 0, to: hex.count, by: 4).map { i -> String in
            let s = hex.index(hex.startIndex, offsetBy: i), e = hex.index(s, offsetBy: min(4, hex.count - i))
            return String(hex[s..<e])
        }.joined(separator: " ")
    }

    private func load() {
        guard !loaded else { return }
        if let c = store.library.box?.config, c.isComplete {
            host = c.host; port = c.port; account = c.account; pin = c.pinnedCertificateSHA256
            hasSaved = !store.isSample && SynologyKeychain.password(account: c.keychainKey) != nil
        }
        DispatchQueue.main.async { loaded = true }
    }

    private func test() async {
        problem = nil; result = nil
        guard !store.isSample else { problem = "Not in the practice round: the box is not contacted."; return }
        let typed = password
        let acc = config.keychainKey
        let saved = typed.isEmpty ? SynologyKeychain.password(account: acc) : nil
        guard !typed.isEmpty || saved != nil else { result = (false, "Type the password first."); return }
        testing = true
        defer { testing = false }
        do {
            try await SynologyClient(config: config, password: { _ in typed.isEmpty ? saved : typed }).testConnection()
            result = (true, "Connected: the box let this account in. Save to start reading.")
        } catch SynologyError.certificateNotTrusted(let fp) {
            offerPin = fp
            result = (false, BoxWords.sentence(SynologyError.certificateNotTrusted(fingerprint: fp)))
        } catch {
            result = (false, BoxWords.sentence(error))
        }
    }

    private func save() {
        problem = nil
        guard !store.isSample else { dismiss(); return }   // practice: nothing saved, the real Keychain untouched
        let c = config
        if !password.isEmpty {
            guard SynologyKeychain.savePassword(password, account: c.keychainKey) else {
                problem = "The password could not be put in this Mac's Keychain, so nothing was saved."
                return
            }
        } else if SynologyKeychain.password(account: c.keychainKey) == nil {
            problem = "Type the password: this Mac has none saved for \(c.account)."
            return
        }
        store.update { $0.box = BoxSettings(config: c, updatedAt: store.now) }
        if !embedded { dismiss() }
        Task { await probe.readBox() }
    }

    private func remove() {
        guard !store.isSample else { return }
        if let old = store.library.box?.config, !old.account.isEmpty { SynologyKeychain.deletePassword(account: old.keychainKey) }
        store.update { $0.box = BoxSettings(config: SynologyConfig(), updatedAt: store.now) }
        probe.boxProblem = nil
        dismiss()
    }
}
#endif
