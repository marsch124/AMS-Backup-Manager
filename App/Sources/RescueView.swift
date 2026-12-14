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
        "Last changed \(f.string(from: r.updatedAt)).",
    ].joined(separator: "\n\n")
}

struct RescueView: View {
    @EnvironmentObject var store: Store
    @State private var editing = false

    private var rescue: Rescue { store.library.rescue }
    private var checkAgain: Date { Rules.calendar.date(byAdding: .month, value: 6, to: rescue.updatedAt) ?? rescue.updatedAt }

    private func dateText(_ d: Date) -> String {
        let f = DateFormatter(); f.locale = Locale(identifier: "en_GB"); f.dateFormat = "d MMM yyyy"
        return f.string(from: d)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 6) {
                Text("If \(store.library.settings.ownerName) is not here")
                    .font(.title2.weight(.bold)).foregroundStyle(Paint.rescue)
                    .accessibilityIdentifier("rescue-title")

                section("Where the disks are", "mappin.and.ellipse", rescue.whereDisks, "Say where each disk lives, for example the hall cupboard.", id: "where")
                section("What to do", "list.bullet.clipboard.fill", rescue.whatToDo, "Say what to do first, in a few plain steps.", id: "what")
                section("Who to call", "phone.fill", rescue.whoToCall, "Add the name and number of someone who can help.", id: "who")
                Card("Accounts and recovery sheets", symbol: "key.fill", color: Paint.rescue) {
                    textOrPrompt(rescue.accounts, "Say where the recovery sheets are kept, not what is on them.")
                        .accessibilityIdentifier("rescue-accounts")
                    Label("Never write passwords or keys here.", systemImage: "exclamationmark.triangle.fill")
                        .font(.footnote.weight(.semibold)).foregroundStyle(Paint.of(Health.late))
                        .accessibilityIdentifier("rescue-warning")
                }

                Text("Last changed \(dateText(rescue.updatedAt)) · check again after \(dateText(checkAgain))")
                    .font(.footnote).foregroundStyle(.secondary)
                    .accessibilityIdentifier("rescue-dates")

                HStack(spacing: 8) {
                    Button { editing = true } label: {
                        Label("Edit", systemImage: "pencil")
                            .font(.body.weight(.semibold)).foregroundStyle(.white)
                            .frame(maxWidth: .infinity).padding(.vertical, 8)
                            .background(Paint.restore, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("rescue-edit")

                    ShareLink(item: rescueText(store.library), subject: Text("If \(store.library.settings.ownerName) is not here")) {
                        Label("Share or print", systemImage: "square.and.arrow.up")
                            .font(.body.weight(.semibold)).foregroundStyle(.white)
                            .padding(.horizontal, 14).padding(.vertical, 8)
                            .frame(maxWidth: .infinity)
                            .background(Paint.rescue, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("rescue-share")
                }
            }
            .pagePadding()
        }
        .sheet(isPresented: $editing) { RescueEditView() }
    }

    private func section(_ title: String, _ symbol: String, _ text: String, _ prompt: String, id: String) -> some View {
        Card(title, symbol: symbol, color: Paint.rescue) {
            textOrPrompt(text, prompt).accessibilityIdentifier("rescue-\(id)")
        }
    }

    @ViewBuilder private func textOrPrompt(_ text: String, _ prompt: String) -> some View {
        if text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            Text(prompt).font(.subheadline).foregroundStyle(.secondary).italic()
        } else {
            Text(text).font(.subheadline)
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

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 6) {
                    field("Where the disks are", "mappin.and.ellipse", $whereDisks, id: "where")
                    field("What to do", "list.bullet.clipboard.fill", $whatToDo, id: "what")
                    field("Who to call", "phone.fill", $whoToCall, id: "who")
                    field("Accounts and recovery sheets", "key.fill", $accounts, id: "accounts")
                    Label("Never write passwords or keys here.", systemImage: "exclamationmark.triangle.fill")
                        .font(.footnote.weight(.semibold)).foregroundStyle(Paint.of(Health.late))
                }
                .pagePadding()
            }
            .navigationTitle("Edit rescue page")
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                        .keyboardShortcut(.cancelAction)
                        .accessibilityIdentifier("rescue-edit-cancel")
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { save() }.accessibilityIdentifier("rescue-edit-save")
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

    private func field(_ title: String, _ symbol: String, _ text: Binding<String>, id: String) -> some View {
        Card(title, symbol: symbol, color: Paint.rescue) {
            // TextEditor: Enter makes a new line; only Save saves.
            TextEditor(text: text)
                .font(.body)
                .frame(minHeight: 70)
                .scrollContentBackground(.hidden)
                .background(Color.primary.opacity(0.06), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                .accessibilityIdentifier("rescue-edit-\(id)")
        }
    }

    private func save() {
        let now = store.now
        store.update {
            $0.rescue = Rescue(whereDisks: whereDisks, whatToDo: whatToDo, whoToCall: whoToCall, accounts: accounts, updatedAt: now)
        }
        dismiss()
    }
}
