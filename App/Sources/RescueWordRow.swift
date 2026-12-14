import SwiftUI
import BackupCore

/// One your-word question on the Rescue page: the question, where to look, the last answer with its date, Yes and No.
/// Never shown as checked by the app: the raised hand is always there. (The lead may fold this into WordCheckRow.)
struct RescueWordRow: View {
    @EnvironmentObject var store: Store
    var key: WordCheck.Key
    var question: String
    /// Where to look, and that the app cannot read it.
    var lines: [String]
    var symbol: String
    var color: Color

    private func short(_ d: Date) -> String {
        let f = DateFormatter(); f.locale = Locale(identifier: "en_GB"); f.dateFormat = "d MMM"
        f.calendar = Rules.calendar; f.timeZone = Rules.calendar.timeZone
        return f.string(from: d)
    }

    var body: some View {
        let status = RescueRules.word(key, in: store.library, now: store.now)
        VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .top, spacing: 10) {
                IconTile(symbol, color: color, size: 30)
                VStack(alignment: .leading, spacing: 3) {
                    Text(question).font(.subheadline.weight(.semibold)).fixedSize(horizontal: false, vertical: true)
                    ForEach(lines, id: \.self) { line in
                        Text(line).font(.footnote).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
            HStack(spacing: 8) {
                Label {
                    if let said = status.saidAt, let answer = status.answer {
                        Text("Your word · \(answer ? "yes" : "no") · said \(short(said))")
                    } else {
                        Text("Your word · not said yet")
                    }
                } icon: { Image(systemName: "hand.raised.fill") }
                .font(.caption.weight(.medium)).foregroundStyle(.secondary)
                .accessibilityIdentifier("word-\(key.rawValue)-status")
                if status.due && status.saidAt != nil {
                    Text("Time to say it again").font(.caption.weight(.semibold)).partColor(color)
                }
                Spacer(minLength: 4)
                answerButton("Yes", true, status)
                answerButton("No", false, status)
            }
        }
        .padding(.vertical, 4)
        .accessibilityIdentifier("word-\(key.rawValue)")
    }

    private func answerButton(_ word: String, _ value: Bool, _ status: WordStatus) -> some View {
        let chosen = status.answer == value && !status.due
        return Button {
            let now = store.now
            store.update { RescueRules.say(key, value, now: now, in: &$0) }
        } label: {
            Text(word)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(chosen ? .white : color)
                .padding(.horizontal, 14).padding(.vertical, 6)
                .background(chosen ? AnyShapeStyle(color) : AnyShapeStyle(color.opacity(0.13)), in: Capsule())
                .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("word-\(key.rawValue)-\(word.lowercased())")
    }
}
