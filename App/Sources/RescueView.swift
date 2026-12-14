import SwiftUI
import BackupCore

/// The rescue page as plain text, for sharing or printing. Words only; never a password.
func rescueText(_ library: Library) -> String {
    let r = library.rescue
    let owner = library.settings.ownerName
    let f = DateFormatter()
    f.locale = Locale(identifier: "en_GB"); f.dateFormat = "d MMM yyyy"
    func part(_ title: String, _ body: String) -> String {
        "\(title)\n" + (body.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "(not filled in yet)" : body)
    }
    return [
        "If \(owner) is not here",
        part("Where the disks are", r.whereDisks),
        part("What to do", r.whatToDo),
        part("Who to call", r.whoToCall),
        part("Accounts and recovery sheets", r.accounts),
        part("Where the recovery keys are kept", library.keyPlaces.map { "\($0.what): \($0.place)" }.joined(separator: "\n")),
        "Last changed \(f.string(from: r.updatedAt)).",
    ].joined(separator: "\n\n")
}

/// The first phone number found in a piece of text, if any (for the Call button).
func firstPhoneNumber(in text: String) -> String? {
    guard let detector = try? NSDataDetector(types: NSTextCheckingResult.CheckingType.phoneNumber.rawValue) else { return nil }
    let range = NSRange(text.startIndex..., in: text)
    return detector.firstMatch(in: text, options: [], range: range)?.phoneNumber
}

/// The page someone opens in a bad moment: calm, large, obvious.
struct RescueView: View {
    @EnvironmentObject var store: Store
    @State private var editing = false

    private var rescue: Rescue { store.library.rescue }
    private var owner: String { store.library.settings.ownerName.isEmpty ? "the owner" : store.library.settings.ownerName }
    private var checkAgain: Date { Rules.calendar.date(byAdding: .month, value: 6, to: rescue.updatedAt) ?? rescue.updatedAt }

    private func dateText(_ d: Date) -> String {
        let f = DateFormatter(); f.locale = Locale(identifier: "en_GB"); f.dateFormat = "d MMM yyyy"
        return f.string(from: d)
    }

    var body: some View {
        content.onAppear { store.practiced("rescue") }
    }

    @State private var guide: RescueGuide?

    @ViewBuilder private var content: some View {
        ScrollViewReader { proxy in
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                heading

                section("For \(partner)", "person.fill")
                part("Where the disks are", "mappin.and.ellipse", Paint.box, rescue.whereDisks,
                     "Say where each disk lives, for example the hall cupboard.", id: "where")
                part("What to do", "list.bullet.clipboard.fill", Paint.disks, rescue.whatToDo,
                     "Say what to do first, in a few plain steps.", id: "what")
                part("Who to call", "phone.fill", Paint.partner, rescue.whoToCall,
                     "Add the name and number of someone who can help.", id: "who") {
                    #if os(iOS)
                    if let number = firstPhoneNumber(in: rescue.whoToCall),
                       let url = URL(string: "tel:" + number.filter { $0.isNumber || $0 == "+" }) {
                        Link(destination: url) {
                            Label("Call \(number)", systemImage: "phone.fill")
                                .font(.body.weight(.semibold))
                                .partColor(Paint.partner)
                                .padding(.vertical, 11).frame(maxWidth: .infinity)
                                .background(Paint.partner.opacity(0.13), in: Capsule())
                                .contentShape(Capsule())
                        }
                        .buttonStyle(.plain)
                        .accessibilityIdentifier("rescue-call")
                    }
                    #endif
                }
                part("Accounts and recovery sheets", "key.fill", Paint.rescue, rescue.accounts,
                     "Say where the recovery sheets are kept, not what is on them.", id: "accounts") {
                    Label("Never write passwords or keys here.", systemImage: "exclamationmark.triangle.fill")
                        .font(.subheadline.weight(.semibold))
                        .partColor(Paint.of(Health.late))
                        .padding(.horizontal, 10).padding(.vertical, 7)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(Paint.of(Health.late).opacity(0.10), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                        .accessibilityIdentifier("rescue-warning")
                }

                Label("Last changed \(dateText(rescue.updatedAt)) · check again after \(dateText(checkAgain))", systemImage: "calendar")
                    .font(.footnote.weight(.medium)).foregroundStyle(.white.opacity(0.92))
                    .frame(maxWidth: .infinity)
                    .padding(.top, 2)
                    .accessibilityIdentifier("rescue-dates")

                HStack(spacing: 10) {
                    Button { editing = true } label: {
                        onBackdrop("Edit", "pencil", key: "⌘E")
                    }
                    .buttonStyle(.plain)
                    .keyboardShortcut("e", modifiers: .command)
                    .accessibilityIdentifier("rescue-edit")

                    ShareLink(item: rescueText(store.library), subject: Text("If \(owner) is not here")) {
                        onBackdrop("Send as text", "message.fill", key: "⌘T")
                    }
                    .buttonStyle(.plain)
                    .keyboardShortcut("t", modifiers: .command)
                    .accessibilityIdentifier("rescue-share")
                }

                // Pick 20: the printed sheet — the page's one main button.
                PaperButton(name: "If \(owner) is not here", make: { Paper.rescueSheet($0, now: $1) },
                            shortcut: "p", identifier: "rescue-sheet") {
                    Label("Print or save the rescue sheet", systemImage: "printer.fill")
                        .font(.body.weight(.semibold)).foregroundStyle(.white)
                        .frame(maxWidth: .infinity, minHeight: 48)
                        .overlay(alignment: .trailing) { KeyHint("⌘P").padding(.trailing, 12) }
                        .background(LinearGradient(colors: [Paint.session.opacity(0.85), Paint.session], startPoint: .top, endPoint: .bottom), in: Capsule())
                        .shadow(color: .black.opacity(0.20), radius: 8, y: 4)
                        .contentShape(Capsule())
                }
                letterPanel

                section("Your word", "hand.raised.fill")
                VStack(alignment: .leading, spacing: 6) {
                    WordCheckRow("At least one copy is unplugged right now", key: .oneUnplugged,
                                 hints: ["The swap disk at work is that copy.", "Asked every month. The app cannot see it."], color: Paint.care)
                    Divider()
                    WordCheckRow("Two-step sign-in is on for my Apple Account", key: .twoStep,
                                 hints: ["Look in Settings › your name › Sign-In & Security.", "Asked once a year. The app cannot read it."], color: Paint.overview)
                    Divider()
                    WordCheckRow("My iPhone backed up to iCloud in the last week", key: .iPhoneBackup,
                                 hints: ["Look in Settings › your name › iCloud › iCloud Backup.", "Asked every month. The app cannot read it."], color: Paint.photos)
                    Divider()
                    WordCheckRow("My iPad backed up to iCloud in the last week", key: .iPadBackup,
                                 hints: ["Look in Settings › your name › iCloud › iCloud Backup.", "Asked every month. The app cannot read it."], color: Paint.disks)
                }
                .padding(14).frame(maxWidth: .infinity, alignment: .leading).panel()
                .accessibilityIdentifier("rescue-yourword")

                section("When something happens", "exclamationmark.bubble.fill")
                VStack(alignment: .leading, spacing: 8) {
                    ForEach([RescueGuide.stolen, .ransomware, .newMac, .retire]) { g in
                        GuideRow(guide: g) { guide = $0 }
                        if g != .retire { Divider() }
                    }
                }
                .padding(14).frame(maxWidth: .infinity, alignment: .leading).panel()

                section("Keys", "key.fill")
                VStack(alignment: .leading, spacing: 8) {
                    Text("Write only WHERE it is, never the key itself.").font(.footnote.weight(.semibold)).foregroundStyle(.subtle)
                    KeyPlacesList()
                }
                .padding(14).frame(maxWidth: .infinity, alignment: .leading).panel()
                .accessibilityIdentifier("rescue-keys")

                section("Drill", "folder.fill.badge.questionmark")
                drillPanel
                    .padding(.bottom, 8)
                    .id("rescue-end")
            }
            .pagePadding()
            .frame(maxWidth: 600).frame(maxWidth: .infinity)
        }
        #if DEBUG
        // "-bottom" shows the end of the page (pictures only).
        .onAppear { if ProcessInfo.processInfo.arguments.contains("-bottom") { DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { proxy.scrollTo("rescue-end", anchor: .bottom) } } }
        #endif
        }
        .sheet(isPresented: $editing) { RescueEditView() }
        .sheet(item: $guide) { RescueGuidePage(guide: $0) }
        #if DEBUG
        .onAppear {
            DebugSheet.open("rescueedit") { editing = true }
            for g in RescueGuide.allCases { DebugSheet.open("guide-\(g.rawValue)") { guide = g } }
        }
        #endif
    }

    private var partner: String { store.library.settings.partnerName.isEmpty ? "your partner" : store.library.settings.partnerName }

    /// A white heading on the backdrop that starts a group of panels.
    private func section(_ title: String, _ symbol: String) -> some View {
        Label(title, systemImage: symbol)
            .font(.title3.weight(.bold)).foregroundStyle(.white)
            .padding(.top, 8)
            .accessibilityAddTraits(.isHeader)
    }

    private func onBackdrop(_ title: String, _ symbol: String, key: String) -> some View {
        Label(title, systemImage: symbol)
            .font(.body.weight(.semibold)).foregroundStyle(.white)
            .frame(maxWidth: .infinity, minHeight: 44)
            .overlay(alignment: .trailing) { KeyHint(key).padding(.trailing, 12) }
            .background(.white.opacity(0.24), in: Capsule())
            .contentShape(Capsule())
    }

    /// A quiet capsule in a part's colour, inside a white panel.
    private func quiet(_ title: String, _ symbol: String, _ color: Color, key: String) -> some View {
        Label(title, systemImage: symbol)
            .font(.subheadline.weight(.semibold)).partColor(color)
            .frame(maxWidth: .infinity, minHeight: 40)
            .overlay(alignment: .trailing) { KeyHint(key, onColour: false).padding(.trailing, 12) }
            .background(color.opacity(0.13), in: Capsule())
            .contentShape(Capsule())
    }

    // MARK: Pick 50: the yearly letter

    private var letterPanel: some View {
        let made = store.library.letterMadeAt
        let due = RescueRules.letterDue(store.library, now: store.now)
        return VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 10) {
                IconTile("envelope.fill", color: Paint.partner, size: 30)
                VStack(alignment: .leading, spacing: 1) {
                    Text("A yearly letter for \(partner)").font(.subheadline.weight(.semibold))
                    Text(made.map { "Made \(dateText($0))" + (due ? " · time for this year's" : " · next one in December") }
                         ?? "Not made yet · a short printed letter: what, where, who to call")
                        .font(.footnote).foregroundStyle(.subtle)
                        .accessibilityIdentifier("rescue-letter-status")
                }
            }
            PaperButton(name: "Letter for \(partner)", make: { Paper.letter($0, now: $1) },
                        made: { [store] in if !store.isSample { let now = store.now; store.update { $0.letterMadeAt = now } } },
                        shortcut: "l", identifier: "rescue-letter") {
                quiet("Make this year's letter", "envelope.open.fill", Paint.partner, key: "⌘L")
            }
        }
        .padding(14).frame(maxWidth: .infinity, alignment: .leading).panel()
    }

    // MARK: Pick 21: the yearly folder drill

    private var drillPanel: some View {
        let last = RescueRules.lastDrill(store.library)
        let due = RescueRules.drillDue(store.library, now: store.now)
        return VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .top, spacing: 10) {
                IconTile("folder.fill.badge.questionmark", color: Paint.restore, size: 30)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Bring a whole folder back, once a year").font(.subheadline.weight(.semibold))
                    if let last {
                        let copy = store.library.copies.first { $0.id == last.copyID }?.name
                        Text("Last: \(dateText(last.date))" + (copy.map { " from \($0)" } ?? "") + (last.passed ? " · it came back" : " · it did not come back"))
                            .font(.footnote).foregroundStyle(.subtle)
                            .accessibilityIdentifier("rescue-drill-last")
                        Label(last.compared ? "Checked by the app" : "Your word", systemImage: last.compared ? "checkmark.seal.fill" : "hand.raised.fill")
                            .font(.caption.weight(.medium)).foregroundStyle(.subtle)
                    } else {
                        Text("Not done yet.").font(.footnote).foregroundStyle(.subtle)
                    }
                    Text(due ? "Due now." : "Next one by \(dateText(RescueRules.nextDrill(store.library) ?? store.now)).")
                        .font(.footnote.weight(.semibold)).partColor(Paint.restore)
                        .accessibilityIdentifier("rescue-drill-due")
                }
            }
            Button { guide = .drill } label: {
                quiet("Start the yearly drill", "play.fill", Paint.restore, key: "⌘D")
            }
            .buttonStyle(.plain)
            .keyboardShortcut("d", modifiers: .command)
            .accessibilityIdentifier("rescue-drill")
        }
        .padding(14).frame(maxWidth: .infinity, alignment: .leading).panel()
    }

    private var heading: some View {
        HStack(alignment: .center, spacing: 14) {
            Image(systemName: "lifepreserver.fill")
                .font(.system(size: 28, weight: .semibold))
                .foregroundStyle(.white)
                .frame(width: 58, height: 58)
                .background(.white.opacity(0.16), in: Circle())
                .overlay(Circle().strokeBorder(.white.opacity(0.3), lineWidth: 1))
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 3) {
                Text("If \(owner) is not here")
                    .font(.title.weight(.bold)).foregroundStyle(.white)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier("rescue-title")
                Text("Everything you need is on this page. Take it one step at a time.")
                    .font(.callout.weight(.medium)).foregroundStyle(.white.opacity(0.88))
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(.top, 6).padding(.bottom, 4)
    }

    private func part<Extra: View>(_ title: String, _ symbol: String, _ color: Color, _ text: String, _ prompt: String, id: String,
                                   @ViewBuilder extra: () -> Extra = { EmptyView() }) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 10) {
                IconTile(symbol, color: color, size: 34)
                Text(title).font(.title3.weight(.semibold)).partColor(color)
            }
            textOrPrompt(text, prompt).accessibilityIdentifier("rescue-\(id)")
            extra()
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .panel()
    }

    @ViewBuilder private func textOrPrompt(_ text: String, _ prompt: String) -> some View {
        if text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            Text(prompt).font(.body).foregroundStyle(.subtle).italic()
                .fixedSize(horizontal: false, vertical: true)
        } else {
            Text(text).font(.body).lineSpacing(2)
                .fixedSize(horizontal: false, vertical: true)
                .textSelection(.enabled)
        }
    }
}

struct RescueEditView: View {
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) private var dismiss
    @State private var whereDisks = ""
    @State private var whatToDo = ""
    @State private var whoToCall = ""
    @State private var accounts = ""
    @State private var refused: String?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    field("Where the disks are", "mappin.and.ellipse", Paint.box, $whereDisks, id: "where")
                    field("What to do", "list.bullet.clipboard.fill", Paint.disks, $whatToDo, id: "what")
                    field("Who to call", "phone.fill", Paint.partner, $whoToCall, id: "who")
                    field("Accounts and recovery sheets", "key.fill", Paint.rescue, $accounts, id: "accounts")
                    Label("Never write passwords or keys here.", systemImage: "exclamationmark.triangle.fill")
                        .font(.subheadline.weight(.semibold)).foregroundStyle(.white)
                        .padding(.horizontal, 12).padding(.vertical, 9)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(Paint.of(Health.late), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    if let refused {
                        Label(refused, systemImage: "xmark.circle.fill")
                            .font(.footnote.weight(.semibold)).foregroundStyle(.white)
                            .fixedSize(horizontal: false, vertical: true)
                            .accessibilityIdentifier("rescue-edit-refused")
                    }
                }
                .pagePadding()
                .frame(maxWidth: 600).frame(maxWidth: .infinity)
            }
            .backdrop()
            .navigationTitle("Edit rescue page")
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(.hidden, for: .navigationBar)
            .toolbarColorScheme(.dark, for: .navigationBar)
            #endif
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button { dismiss() } label: { KeyedWord("Cancel", "esc") }.sheetDoneTint()
                        .keyboardShortcut(.cancelAction)
                        .accessibilityIdentifier("rescue-edit-cancel")
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button { save() } label: { KeyedWord("Save", "⌘S") }.sheetDoneTint().keyboardShortcut("s", modifiers: .command).accessibilityIdentifier("rescue-edit-save")
                }
            }
        }
        .onAppear {
            let r = store.library.rescue
            whereDisks = r.whereDisks; whatToDo = r.whatToDo; whoToCall = r.whoToCall; accounts = r.accounts
        }
        #if os(macOS)
        .frame(minWidth: 460, minHeight: 520)
        #endif
    }

    private func field(_ title: String, _ symbol: String, _ color: Color, _ text: Binding<String>, id: String) -> some View {
        Card(title, symbol: symbol, color: color) {
            // TextEditor: Enter makes a new line; only Save saves.
            TextEditor(text: text)
                .font(.body)
                .frame(minHeight: 80)
                .scrollContentBackground(.hidden)
                .background(Color.primary.opacity(0.06), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                .accessibilityIdentifier("rescue-edit-\(id)")
        }
    }

    private func save() {
        // The same key guard as the key places: this text goes on paper and into the message to the partner.
        if [whereDisks, whatToDo, whoToCall, accounts].contains(where: RescueRules.looksLikeSecret) {
            refused = RescueRules.secretRefusal
            return
        }
        let now = store.now
        store.update {
            $0.rescue = Rescue(whereDisks: whereDisks, whatToDo: whatToDo, whoToCall: whoToCall, accounts: accounts, updatedAt: now)
        }
        dismiss()
    }
}
