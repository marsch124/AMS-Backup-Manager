import SwiftUI
import BackupCore

/// A fact the app cannot check: the person says Yes or No (0.6). Always "Your word" with the raised hand, never shown as checked.
/// Asked again after `MacChecks.askEvery` (one rule for every page). The one your-word row of the app: Copies › This Mac and Rescue.
struct WordCheckRow: View {
    @EnvironmentObject var store: Store
    var title: String
    var key: WordCheck.Key
    var everyMonths: Int
    /// Where to look, and that the app cannot read it: one short line each, under the question.
    var hints: [String]
    var yes: String
    var no: String
    var color: Color

    init(_ title: String, key: WordCheck.Key, hints: [String] = [], yes: String = "Yes", no: String = "No", color: Color = Paint.disks) {
        self.title = title; self.key = key; self.everyMonths = MacChecks.askEvery(key); self.hints = hints
        self.yes = yes; self.no = no; self.color = color
    }

    @Environment(\.colorScheme) private var scheme
    private var check: WordCheck? { MacChecks.word(store.library, key) }

    var body: some View {
        let check = check
        let due = MacChecks.wordDue(check, everyMonths: everyMonths, now: store.now)
        HStack(spacing: 10) {
            IconTile("hand.raised.fill", color: color, size: 30)
            VStack(alignment: .leading, spacing: 1) {
                Text(title).font(.subheadline).fixedSize(horizontal: false, vertical: true)
                ForEach(hints, id: \.self) { line in
                    Text(line).font(.footnote).foregroundStyle(.subtle).fixedSize(horizontal: false, vertical: true)
                }
                Text(status(check, due: due)).font(.footnote)
                    .accessibilityIdentifier("word-\(key.rawValue)-status")
                    .foregroundStyle(due && check != nil ? AnyShapeStyle(Readable.text(Paint.of(Health.soon), dark: scheme == .dark)) : AnyShapeStyle(.subtle))
            }
            Spacer(minLength: 6)
            HStack(spacing: 6) {
                answer(yes, value: true, check: check)
                answer(no, value: false, check: check)
            }
            .fixedSize()
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("word-\(key.rawValue)")
    }

    /// "Your word · said 3 Dec", "Not said yet", "Say it again · said 3 Dec 2026".
    private func status(_ check: WordCheck?, due: Bool) -> String {
        guard let check else { return "Your word · not said yet" }
        let sameYear = Rules.calendar.component(.year, from: check.confirmedAt) == Rules.calendar.component(.year, from: store.now)
        let date = check.confirmedAt.formatted(sameYear ? .dateTime.day().month(.abbreviated) : .dateTime.day().month(.abbreviated).year())
        if !check.sure { return "Not sure · said \(date) · asked again next session" }
        return due ? "Say it again · said \(date)" : "Your word · said \(date)"
    }

    private func answer(_ word: String, value: Bool, check: WordCheck?) -> some View {
        let chosen = check?.sure == true && check?.answer == value
        return Button {
            let now = store.now
            store.update { RescueRules.say(key, value, now: now, in: &$0) }
        } label: {
            Text(word).font(.footnote.weight(.semibold))
                .foregroundStyle(chosen ? .white : Readable.text(color, dark: scheme == .dark))
                .padding(.horizontal, 12).padding(.vertical, 6)
                .background(chosen ? AnyShapeStyle(Readable.fill(color)) : AnyShapeStyle(color.opacity(0.14)), in: Capsule())
                .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(title): \(word)")
        .accessibilityIdentifier("word-\(key.rawValue)-\(value ? "yes" : "no")")
    }
}
