import SwiftUI
import BackupCore

/// Pick 22: where each recovery key is kept. Places only — the sheet refuses text that looks like a key.
struct KeyPlacesList: View {
    @EnvironmentObject var store: Store
    @State private var editing: KeyPlace?

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            if store.library.keyPlaces.isEmpty {
                Text("Nothing written down yet. Add where each recovery key is kept.")
                    .font(.subheadline).foregroundStyle(.subtle).fixedSize(horizontal: false, vertical: true)
            }
            ForEach(store.library.keyPlaces) { place in
                Button { editing = place } label: {
                    HStack(alignment: .top, spacing: 10) {
                        IconTile("key.fill", color: Paint.rescue, size: 28)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(place.what).font(.subheadline.weight(.semibold)).foregroundStyle(.primary)
                            Text(place.place).font(.subheadline).foregroundStyle(.subtle)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        Spacer(minLength: 4)
                        Text("Change").font(.footnote.weight(.semibold)).partColor(Paint.rescue)
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("keyplace-row")
            }
            Button { editing = KeyPlace(what: "", place: "", updatedAt: store.now) } label: {
                HStack(spacing: 6) {
                    Label("Add a key place", systemImage: "plus.circle.fill")
                    KeyHint("⌘K", onColour: false)
                }
                .font(.subheadline.weight(.semibold)).partColor(Paint.rescue)
            }
            .buttonStyle(.plain)
            .keyboardShortcut("k", modifiers: .command)
            .accessibilityIdentifier("keyplace-add")
        }
        .sheet(item: $editing) { KeyPlaceEditView(place: $0) }
        #if DEBUG
        .onAppear { DebugSheet.open("keyplace") { editing = store.library.keyPlaces.first ?? KeyPlace(what: "", place: "", updatedAt: store.now) } }
        #endif
    }
}

struct KeyPlaceEditView: View {
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) private var dismiss
    @State var place: KeyPlace
    @State private var refused: String?
    @State private var askRemove = false

    private var isNew: Bool { !store.library.keyPlaces.contains { $0.id == place.id } }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Label(RescueRules.keyWarning, systemImage: "exclamationmark.triangle.fill")
                        .font(.subheadline.weight(.semibold))
                        .partColor(Paint.of(Health.late))
                        .accessibilityIdentifier("keyplace-warning")
                }
                Section("What it is") {
                    TextField("What it is", text: $place.what, prompt: Text("For example FileVault recovery key"))
                        .labelsHidden().multilineTextAlignment(.leading).textFieldStyle(.seen)
                        .accessibilityIdentifier("keyplace-what")
                    if isNew {
                        Menu {
                            ForEach(RescueRules.suggestedKeys.filter { s in !store.library.keyPlaces.contains { $0.what == s } }, id: \.self) { s in
                                Button(s) { place.what = s }
                            }
                        } label: {
                            Label("Pick a suggestion", systemImage: "list.bullet").partColor(Paint.rescue)
                        }
                        .accessibilityIdentifier("keyplace-suggestions")
                    }
                }
                Section("Where it is kept") {
                    TextField("Where it is kept", text: $place.place, prompt: Text("For example grey folder, desk drawer"), axis: .vertical)
                        .labelsHidden().multilineTextAlignment(.leading).textFieldStyle(.seen)
                        .lineLimit(1...4)
                        .accessibilityIdentifier("keyplace-place")
                    if let refused {
                        Label(refused, systemImage: "xmark.circle.fill")
                            .font(.footnote.weight(.semibold)).partColor(Paint.of(Health.late))
                            .accessibilityIdentifier("keyplace-refused")
                    }
                }
                if !isNew {
                    Section {
                        Button("Remove this key place", role: .destructive) { askRemove = true }
                            .accessibilityIdentifier("keyplace-remove")
                    }
                }
            }
            .formStyle(.grouped)
            .navigationTitle(isNew ? "New key place" : "Key place")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button { dismiss() } label: { KeyedWord("Cancel", "esc") }
                        .keyboardShortcut(.cancelAction).accessibilityIdentifier("keyplace-cancel")
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button { save() } label: { KeyedWord("Save", "⌘S") }
                        .keyboardShortcut("s", modifiers: .command)
                        .disabled(place.what.trimmingCharacters(in: .whitespaces).isEmpty || place.place.trimmingCharacters(in: .whitespaces).isEmpty)
                        .accessibilityIdentifier("keyplace-save")
                }
            }
            .confirmationDialog("Remove \(place.what)? Only this note goes; the key itself is not touched.", isPresented: $askRemove, titleVisibility: .visible) {
                Button("Remove", role: .destructive) {
                    let id = place.id
                    store.update { lib in lib.keyPlaces.removeAll { $0.id == id }; lib.removed.append(id) }
                    dismiss()
                }
            }
        }
        #if os(macOS)
        .frame(minWidth: 440, minHeight: 380)
        #endif
    }

    private func save() {
        if RescueRules.looksLikeSecret(place.place) || RescueRules.looksLikeSecret(place.what) {
            refused = RescueRules.secretRefusal
            return
        }
        var p = place
        p.what = p.what.trimmingCharacters(in: .whitespacesAndNewlines)
        p.place = p.place.trimmingCharacters(in: .whitespacesAndNewlines)
        p.updatedAt = store.now
        store.update { lib in
            if let i = lib.keyPlaces.firstIndex(where: { $0.id == p.id }) { lib.keyPlaces[i] = p } else { lib.keyPlaces.append(p) }
        }
        dismiss()
    }
}
