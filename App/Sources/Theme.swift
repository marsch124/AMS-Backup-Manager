import SwiftUI
import BackupCore

/// The paint box. Every part of the app has its own colour; no teal anywhere.
/// Green, amber, red and grey are kept for health only (Fresh, Soon, Late, Not known).
enum Paint {
    static let overview = Color(red: 0.16, green: 0.42, blue: 0.86)   // blue
    static let session = Color(red: 0.90, green: 0.36, blue: 0.16)    // coral
    static let disks = Color(red: 0.45, green: 0.36, blue: 0.84)      // violet
    static let photos = Color(red: 0.83, green: 0.26, blue: 0.52)     // pink
    static let rescue = Color(red: 0.55, green: 0.38, blue: 0.20)     // brown
    static let settings = Color(red: 0.33, green: 0.38, blue: 0.48)   // slate
    static let care = Color(red: 0.62, green: 0.25, blue: 0.70)       // purple
    static let restore = Color(red: 0.25, green: 0.33, blue: 0.75)    // indigo
    static let partner = Color(red: 0.78, green: 0.20, blue: 0.30)    // crimson
    static let paragon = Color(red: 0.95, green: 0.45, blue: 0.40)    // PARAGON's coral

    static func of(_ kind: CopyKind) -> Color {
        switch kind {
        case .mirrorBox: return Color(red: 0.16, green: 0.42, blue: 0.86)
        case .swapDisk: return Color(red: 0.45, green: 0.36, blue: 0.84)
        case .clone: return Color(red: 0.90, green: 0.36, blue: 0.16)
        case .internet: return Color(red: 0.10, green: 0.55, blue: 0.80)
        }
    }

    static func symbol(_ copy: BackupCopy) -> String {
        switch copy.kind {
        case .mirrorBox: return "externaldrive.fill.badge.wifi"
        case .swapDisk: return copy.place == .work ? "building.2.fill" : "externaldrive.fill"
        case .clone: return "doc.on.doc.fill"
        case .internet: return "cloud.fill"
        }
    }

    static func of(_ health: Health) -> Color {
        switch health {
        case .good: return Color(red: 0.16, green: 0.62, blue: 0.25)
        case .soon: return Color(red: 0.85, green: 0.55, blue: 0.05)
        case .late: return Color(red: 0.84, green: 0.18, blue: 0.18)
        case .unknown: return Color(red: 0.50, green: 0.52, blue: 0.56)
        }
    }
}

/// A large symbol in a full-colour square. Every row and every fact starts with one.
struct IconTile: View {
    var symbol: String
    var color: Color
    var size: CGFloat = 36
    init(_ symbol: String, color: Color, size: CGFloat = 36) { self.symbol = symbol; self.color = color; self.size = size }
    var body: some View {
        Image(systemName: symbol)
            .font(.system(size: size * 0.52, weight: .semibold))
            .foregroundStyle(.white)
            .frame(width: size, height: size)
            .background(color, in: RoundedRectangle(cornerRadius: size * 0.24, style: .continuous))
            .accessibilityHidden(true)
    }
}

/// A card washed in the colour of its heading.
struct Card<Content: View>: View {
    var title: String
    var symbol: String
    var color: Color
    @ViewBuilder var content: Content
    init(_ title: String, symbol: String, color: Color, @ViewBuilder content: () -> Content) {
        self.title = title; self.symbol = symbol; self.color = color; self.content = content()
    }
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Label(title, systemImage: symbol)
                .font(.headline)
                .foregroundStyle(color)
            content
        }
        .padding(8)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(color.opacity(0.12), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
    }
}

/// Health as a symbol, a word and a colour together — never colour alone.
struct StatusPill: View {
    var health: Health
    var text: String
    init(_ health: Health, text: String) { self.health = health; self.text = text }
    var body: some View {
        HStack(spacing: 4) {
            Image(systemName: health.symbol)
            Text(health == .late ? "Late · \(text)" : text)
        }
        .font(.footnote.weight(.semibold))
        .foregroundStyle(.white)
        .padding(.horizontal, 8).padding(.vertical, 4)
        .background(Paint.of(health), in: Capsule())
        .accessibilityElement(children: .combine)
    }
}

/// The main button: always full colour, a symbol and a word.
struct MainButton: View {
    var title: String
    var symbol: String
    var color: Color
    var action: () -> Void
    init(_ title: String, symbol: String, color: Color, action: @escaping () -> Void) {
        self.title = title; self.symbol = symbol; self.color = color; self.action = action
    }
    var body: some View {
        Button(action: action) {
            Label(title, systemImage: symbol)
                .font(.body.weight(.semibold))
                .foregroundStyle(.white)
                .padding(.horizontal, 14).padding(.vertical, 8)
                .frame(maxWidth: .infinity)
                .background(color, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
        }
        .buttonStyle(.plain)
    }
}

/// A fact line: big icon, a name and its value next to it.
struct FactRow: View {
    var symbol: String
    var color: Color
    var name: String
    var value: String
    var body: some View {
        HStack(spacing: 8) {
            IconTile(symbol, color: color, size: 30)
            Text(name)
            Spacer(minLength: 4)
            Text(value).foregroundStyle(.secondary).multilineTextAlignment(.trailing)
        }
        .font(.subheadline)
    }
}

extension View {
    /// The page edge used everywhere: 8 points.
    func pagePadding() -> some View { padding(8) }
}
