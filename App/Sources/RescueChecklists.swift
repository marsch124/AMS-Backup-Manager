import SwiftUI
import BackupCore

/// The "When something happens" pages (picks 23, 24, 25, 27) and the yearly drill (21).
/// Ticks live only while a page is open; only the ransomware answer, a retired disk and the drill are stored.
enum RescueGuide: String, Identifiable, CaseIterable {
    case stolen, newMac, ransomware, retire, drill
    var id: String { rawValue }
    var title: String {
        switch self {
        case .stolen: return "The Mac is stolen or lost"
        case .newMac: return "Moving to a new Mac"
        case .ransomware: return "Ransomware: keep one copy unplugged"
        case .retire: return "Retire an old disk safely"
        case .drill: return "The yearly folder drill"
        }
    }
    var symbol: String {
        switch self {
        case .stolen: return "exclamationmark.lock.fill"
        case .newMac: return "macbook.and.iphone"
        case .ransomware: return "bolt.horizontal.circle.fill"
        case .retire: return "externaldrive.fill.badge.minus"
        case .drill: return "folder.fill.badge.questionmark"
        }
    }
    var color: Color {
        switch self {
        case .stolen: return Paint.partner
        case .newMac: return Paint.overview
        case .ransomware: return Paint.care
        case .retire: return Paint.disks
        case .drill: return Paint.restore
        }
    }
    var hint: String {
        switch self {
        case .stolen: return "Find My, passwords, bank, police"
        case .newMac: return "Migration Assistant from a Time Machine copy"
        case .ransomware: return "Why one copy stays away from the Mac"
        case .retire: return "Fresh copies first, erase, then remove it here"
        case .drill: return "Bring one folder back and count its files"
        }
    }
    var intro: String {
        switch self {
        case .stolen: return "Your files are safe on the copies at home. These steps protect your accounts."
        case .newMac: return "Your files come back from a Time Machine copy. Allow a few hours."
        case .ransomware: return "Ransomware locks every file it can reach, also plugged-in disks and the mirror box."
        case .retire: return "An old disk leaves only after the other copies are fresh."
        case .drill: return "Once a year, bring back a whole folder to prove a copy really holds your files."
        }
    }
    var steps: [String] {
        switch self {
        case .stolen: return [
            "On an iPhone, an iPad or at icloud.com/find, open Find My and choose the Mac.",
            "Choose Mark As Lost: it locks the Mac and shows your message and number.",
            "Only when it will not come back: choose Erase This Device. After that it can no longer be found.",
            "Do not remove the Mac from your account: Activation Lock keeps it useless to a thief.",
            "Change your Apple Account password: Settings › your name › Sign-In & Security.",
            "Change the passwords for email and the bank first; the Passwords app lists the rest.",
            "Tell the bank if the Mac was used for banking.",
            "Report it to the police and keep the case number for the insurance.",
            "Set up a new Mac from a copy: see Moving to a new Mac.",
        ]
        case .newMac: return [
            "Bring the newest copy: the swap disk at home, or the mirror box on the home Wi-Fi.",
            "Start the new Mac and connect it to power.",
            "At Transfer Your Data to This Mac, choose From a Mac, Time Machine backup or startup disk.",
            "Plug in the disk or pick the mirror box, then choose the newest backup.",
            "Tick your user, apps and settings, then Continue. Leave it until it says it is done.",
            "Already set up? Open Migration Assistant in Applications › Utilities instead.",
            "Sign in to your Apple Account, then look at Photos and Mail.",
            "In System Settings › General › Time Machine, add your disks again and keep the old backups when asked.",
            "Install Carbon Copy Cloner and Backblaze again; in Backblaze choose Inherit Backup State.",
            "Open AMS Backup Manager on the new Mac so it can check the copies again.",
        ]
        case .ransomware: return [
            "At least one copy must be unplugged and away from the Mac.",
            "The swap disk at work is that copy: keep it away from the Mac until the next swap.",
            "Strange file names, or a note asking for money? Unplug every disk and turn off Wi-Fi at once.",
            "Do not plug in a backup disk until the Mac is erased or replaced.",
            "Get help, then bring the files back from the copy that was unplugged.",
        ]
        case .retire: return [
            "Look at the other copies below: they should all be fresh.",
            "On the Mac, open Disk Utility and choose View › Show All Devices.",
            "Choose the disk's top line, click Erase, and erase it.",
            "In System Settings › General › Time Machine, remove the disk from the list if it is there.",
            "Then retire it here: the app forgets the copy and keeps a short note.",
        ]
        case .drill: return [
            "Plug in the disk, or have the Mac on the home Wi-Fi for the mirror box.",
            "Click Time Machine in the menu bar and choose Browse Time Machine Backups.",
            "Pick a date, right-click one folder, choose Restore To, and pick the Desktop.",
            "For the clone disk: open it in Finder and drag a folder to the Desktop.",
            "Select the original folder, press ⌘I and note the number of items. Do the same for the folder on the Desktop.",
            "Move the folder on the Desktop to the Trash when you are done.",
        ]
        }
    }
}

/// A row on the Rescue page that opens one guide.
struct GuideRow: View {
    var guide: RescueGuide
    var open: (RescueGuide) -> Void
    var body: some View {
        Button { open(guide) } label: {
            HStack(spacing: 10) {
                IconTile(guide.symbol, color: guide.color, size: 30)
                VStack(alignment: .leading, spacing: 1) {
                    Text(guide.title).font(.subheadline.weight(.semibold)).foregroundStyle(.primary)
                    Text(guide.hint).font(.footnote).foregroundStyle(.subtle)
                }
                Spacer(minLength: 4)
                Image(systemName: "chevron.right").font(.footnote.weight(.semibold)).foregroundStyle(.faint)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("guide-\(guide.rawValue)")
    }
}

/// One guide page: steps with tick boxes, and for some an answer or an action that is stored.
struct RescueGuidePage: View {
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var scheme
    var guide: RescueGuide
    @State private var ticked: Set<Int> = []
    // Ransomware
    @State private var unplugged: Bool?
    // Retire and drill
    @State private var copyID: UUID?
    @State private var erased = false
    @State private var askRetire = false
    @State private var countOriginal = ""
    @State private var countBack = ""
    @State private var cameBack: Bool?

    init(guide: RescueGuide) { self.guide = guide }

    private var stores: Bool { guide == .ransomware || guide == .drill }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    HStack(spacing: 10) {
                        IconTile(guide.symbol, color: guide.color, size: 36)
                        Text(guide.intro).font(.subheadline.weight(.medium)).fixedSize(horizontal: false, vertical: true)
                    }
                    if guide == .stolen { fileVaultLine }
                    if guide == .retire || guide == .drill { copyPicker }
                    if guide == .retire { otherCopies }
                    steps
                    extra
                }
                .pagePadding()
                .frame(maxWidth: 600).frame(maxWidth: .infinity)
            }
            .backdrop()
            .navigationTitle(guide.title)
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(.hidden, for: .navigationBar)
            .toolbarColorScheme(.dark, for: .navigationBar)
            #endif
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button { dismiss() } label: { KeyedWord(stores || guide == .retire ? "Cancel" : "Done", "esc") }.sheetDoneTint()
                        .keyboardShortcut(.cancelAction)
                        .accessibilityIdentifier("guide-close")
                }
                if stores {
                    ToolbarItem(placement: .confirmationAction) {
                        Button { save() } label: { KeyedWord("Save", "⌘S") }.sheetDoneTint()
                            .keyboardShortcut("s", modifiers: .command)
                            .disabled(guide == .ransomware ? unplugged == nil : cameBack == nil)
                            .accessibilityIdentifier("guide-save")
                    }
                }
            }
            .confirmationDialog(retireQuestion, isPresented: $askRetire, titleVisibility: .visible) {
                Button("Retire", role: .destructive) { retire() }
            }
        }
        .onAppear {
            let live = store.library.copies
            if copyID == nil { copyID = guide == .retire ? live.last?.id : live.first { $0.setUp && $0.tool == .timeMachine }?.id ?? live.first?.id }
            if guide == .ransomware { unplugged = RescueRules.word(.oneUnplugged, in: store.library, now: store.now).answer }
        }
        #if os(macOS)
        .frame(minWidth: 500, minHeight: 560)
        #endif
    }

    private var steps: some View {
        VStack(alignment: .leading, spacing: 0) {
            ForEach(Array(guide.steps.enumerated()), id: \.offset) { i, text in
                Button {
                    if ticked.contains(i) { ticked.remove(i) } else { ticked.insert(i) }
                } label: {
                    HStack(alignment: .firstTextBaseline, spacing: 10) {
                        Image(systemName: ticked.contains(i) ? "checkmark.square.fill" : "square")
                            .imageScale(.large).partColor(guide.color)
                        Text(text).font(.subheadline)
                            .foregroundStyle(ticked.contains(i) ? Color.subtle : Color.primary)
                            .fixedSize(horizontal: false, vertical: true)
                        Spacer(minLength: 0)
                    }
                    .padding(.vertical, 6)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("guide-step-\(i)")
                if i < guide.steps.count - 1 { Divider() }
            }
            Text("Ticks are only for while this page is open.").font(.caption).foregroundStyle(.subtle).padding(.top, 6)
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .panel()
    }

    // MARK: Stolen: what the Mac last said about FileVault

    @ViewBuilder private var fileVaultLine: some View {
        if let on = store.library.macReport?.fileVaultOn {
            Label(on ? "FileVault was on when the Mac last reported: no one can read its files without your password."
                     : "FileVault was off when the Mac last reported: change every password saved on it.",
                  systemImage: "checkmark.seal.fill")
                .font(.footnote.weight(.medium)).foregroundStyle(.white)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityIdentifier("guide-filevault")
            Text("Checked by the app").font(.caption).foregroundStyle(.white.opacity(0.92))
        }
    }

    // MARK: Retire and drill: which copy

    private var copyPicker: some View {
        Card(guide == .retire ? "Which disk" : "Which copy", symbol: "externaldrive.fill", color: Paint.disks) {
            Picker("Copy", selection: $copyID) {
                ForEach(store.library.copies.filter { guide == .retire || $0.setUp }) { c in Text(c.name).tag(Optional(c.id)) }
            }
            .labelsHidden()
            .accessibilityIdentifier("guide-copy")
        }
    }

    private var otherCopies: some View {
        let others = store.library.copies.filter { $0.id != copyID && $0.setUp }
        let allFresh = others.allSatisfy { Rules.status(of: $0, now: store.now).health == .good }
        return Card("The other copies", symbol: "square.stack.3d.up.fill", color: Paint.disks) {
            ForEach(others) { c in
                let s = Rules.status(of: c, now: store.now)
                HStack(spacing: 8) {
                    Image(systemName: c.evidence == .app ? "checkmark.seal.fill" : "hand.raised.fill").foregroundStyle(.subtle)
                    Text(c.name).font(.subheadline)
                    Spacer(minLength: 4)
                    StatusPill(s.health, text: s.text)
                }
            }
            if others.isEmpty || !allFresh {
                Text(others.isEmpty ? "There is no other copy. Keep this disk until there is one."
                                    : "Not every other copy is fresh. Make them fresh before this disk leaves.")
                    .font(.footnote.weight(.semibold)).partColor(Paint.of(Health.soon))
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier("guide-retire-warning")
            }
        }
    }

    // MARK: The stored part of each page

    @ViewBuilder private var extra: some View {
        switch guide {
        case .ransomware:
            Card("Right now", symbol: "hand.raised.fill", color: guide.color) {
                Text("At least one copy is unplugged right now.").font(.subheadline.weight(.semibold))
                if let work = store.library.copies.first(where: { $0.kind == .swapDisk && $0.place == .work && $0.setUp }) {
                    Text("\(work.name) is noted as at work: that is the unplugged one.").font(.footnote).foregroundStyle(.subtle)
                }
                Text("Your word: the app cannot see whether a disk is unplugged.").font(.footnote).foregroundStyle(.subtle)
                choice($unplugged, id: "unplugged")
            }
        case .retire:
            Card("Retire", symbol: "externaldrive.fill.badge.minus", color: guide.color) {
                Toggle("I erased the disk", isOn: $erased).accessibilityIdentifier("guide-erased")
                Text("Your word: the app does not erase or look at the disk.").font(.footnote).foregroundStyle(.subtle)
            }
            MainButton("Retire this disk", symbol: "externaldrive.fill.badge.minus", color: guide.color, key: .cmdReturn) { askRetire = true }
                .disabled(copyID == nil)
                .accessibilityIdentifier("guide-retire")
        case .drill:
            Card("The result", symbol: "number", color: guide.color) {
                HStack {
                    Text("Items in the original").font(.subheadline)
                    Spacer()
                    TextField("0", text: $countOriginal).textFieldStyle(.seen).frame(width: 90).multilineTextAlignment(.trailing)
                        .accessibilityIdentifier("drill-original")
                        #if os(iOS)
                        .keyboardType(.numberPad)
                        #endif
                }
                HStack {
                    Text("Items brought back").font(.subheadline)
                    Spacer()
                    TextField("0", text: $countBack).textFieldStyle(.seen).frame(width: 90).multilineTextAlignment(.trailing)
                        .accessibilityIdentifier("drill-back")
                        #if os(iOS)
                        .keyboardType(.numberPad)
                        #endif
                }
                if let a = Int(countOriginal), let b = Int(countBack) {
                    Text(a == b ? "Same number of items." : "The numbers differ by \(abs(a - b)).")
                        .font(.footnote.weight(.semibold)).partColor(guide.color)
                }
                Text("Did the whole folder come back?").font(.subheadline.weight(.semibold)).padding(.top, 4)
                choice($cameBack, id: "cameback")
                Label("Your word: the app does not count the files itself.", systemImage: "hand.raised.fill")
                    .font(.footnote).foregroundStyle(.subtle)
            }
        default:
            EmptyView()
        }
    }

    private func choice(_ value: Binding<Bool?>, id: String) -> some View {
        HStack(spacing: 8) {
            ForEach([true, false], id: \.self) { v in
                Button { value.wrappedValue = v } label: {
                    Text(v ? "Yes" : "No")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(value.wrappedValue == v ? .white : Readable.text(guide.color, dark: scheme == .dark))
                        .frame(maxWidth: .infinity).padding(.vertical, 8)
                        .background(value.wrappedValue == v ? AnyShapeStyle(Readable.fill(guide.color)) : AnyShapeStyle(guide.color.opacity(0.13)), in: Capsule())
                        .contentShape(Capsule())
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("guide-\(id)-\(v ? "yes" : "no")")
            }
        }
    }

    private var retireQuestion: String {
        let name = store.library.copies.first { $0.id == copyID }?.name ?? "this disk"
        return "Retire \(name)? The app forgets this copy and keeps a short note. The disk itself is not touched."
    }

    private func retire() {
        guard let id = copyID else { return }
        let now = store.now, erased = erased
        store.update { RescueRules.retire(id, erased: erased, now: now, in: &$0) }
        dismiss()
    }

    private func save() {
        let now = store.now
        switch guide {
        case .ransomware:
            guard let u = unplugged else { return }
            store.update { RescueRules.say(.oneUnplugged, u, now: now, in: &$0) }
        case .drill:
            guard let passed = cameBack else { return }
            let test = RescueRules.drillResult(copyID: copyID, passed: passed, now: now)
            store.update { $0.restoreTests.append(test) }
        default: break
        }
        dismiss()
    }
}
