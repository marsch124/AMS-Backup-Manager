import SwiftUI
import BackupCore
#if os(iOS)
import UIKit
#else
import AppKit
#endif

/// The paint box. Every part of the app has its own colour; no teal anywhere.
/// Green, amber, red and grey are kept for health only (Fresh, Soon, Late, Not known).
enum Paint {
    static let overview = Color(red: 0.16, green: 0.42, blue: 0.86)   // blue
    static let session = Color(red: 0.90, green: 0.36, blue: 0.16)    // coral
    static let disks = Color(red: 0.45, green: 0.36, blue: 0.84)      // violet
    static let photos = Color(red: 0.83, green: 0.26, blue: 0.52)     // pink
    static let rescue = Color(red: 0.14, green: 0.28, blue: 0.50)     // navy ink (0.6.3; was brown, too close to amber "Soon")
    static let settings = Color(red: 0.33, green: 0.38, blue: 0.48)   // slate
    static let box = Color(red: 0.20, green: 0.47, blue: 0.95)        // the mirror box's blue
    static let care = Color(red: 0.62, green: 0.25, blue: 0.70)       // purple
    static let restore = Color(red: 0.25, green: 0.33, blue: 0.75)    // indigo
    static let partner = Color(red: 0.78, green: 0.20, blue: 0.30)    // crimson
    static let paragon = Color(red: 0.95, green: 0.45, blue: 0.40)    // PARAGON's coral
    static let practice = Color(red: 0.14, green: 0.13, blue: 0.30)   // ink: the practice bar, used for nothing else
    static let away = Color(red: 0.52, green: 0.20, blue: 0.48)       // plum: away and the trip checklist (0.7)
    /// The iPhone's accent (tab bar, pickers, Cancel / Save on white sheets): violet, deep by day and light by night,
    /// so its words read at 4.5 : 1 or better on white and on the night sheet (0.6.2; was one violet, 4.1 by day and 3.3 by night).
    static let accent: Color = {
        #if os(iOS)
        Color(UIColor { $0.userInterfaceStyle == .dark ? UIColor(red: 0.70, green: 0.60, blue: 1.0, alpha: 1) : UIColor(red: 0.42, green: 0.30, blue: 0.84, alpha: 1) })
        #else
        Color(NSColor(name: nil) { $0.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua ? NSColor(red: 0.70, green: 0.60, blue: 1.0, alpha: 1) : NSColor(red: 0.42, green: 0.30, blue: 0.84, alpha: 1) })
        #endif
    }()

    static func of(_ kind: CopyKind) -> Color {
        switch kind {
        case .mirrorBox: return Color(red: 0.20, green: 0.47, blue: 0.95)
        case .swapDisk: return Color(red: 0.52, green: 0.40, blue: 0.92)
        case .clone: return Color(red: 0.95, green: 0.42, blue: 0.24)
        case .internet: return Color(red: 0.25, green: 0.62, blue: 0.96)
        }
    }

    /// A swap disk kept at work is drawn a shade deeper, so the two swap disks can be told apart.
    static func of(_ copy: BackupCopy) -> Color {
        copy.kind == .swapDisk && copy.place == .work ? Color(red: 0.33, green: 0.36, blue: 0.86) : of(copy.kind)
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

/// The page behind everything: one calm sweep of colour with two soft lights for depth.
struct Backdrop: View {
    @Environment(\.colorScheme) private var scheme
    var body: some View {
        let dark = scheme == .dark
        // 0.6.2: the day colours are deeper and the two lights softer, so white words on them read at 4.5 : 1 or better
        // (before: pale lilac and pink, 2.4–3.0 : 1).
        let cols: [Color] = dark
            ? [Color(red: 0.10, green: 0.09, blue: 0.30), Color(red: 0.30, green: 0.13, blue: 0.45), Color(red: 0.55, green: 0.17, blue: 0.42)]
            : [Color(red: 0.20, green: 0.26, blue: 0.78), Color(red: 0.40, green: 0.20, blue: 0.72), Color(red: 0.62, green: 0.16, blue: 0.42)]
        GeometryReader { geo in
            ZStack {
                LinearGradient(colors: cols, startPoint: .topLeading, endPoint: .bottomTrailing)
                Circle().fill(RadialGradient(colors: [.white.opacity(dark ? 0.16 : 0.06), .clear], center: .center, startRadius: 0, endRadius: 190))
                    .frame(width: 380, height: 380).position(x: geo.size.width * 0.2, y: geo.size.height * 0.18)
                Circle().fill(RadialGradient(colors: [Color(red: 1, green: 0.7, blue: 0.4).opacity(dark ? 0.16 : 0.10), .clear], center: .center, startRadius: 0, endRadius: 210))
                    .frame(width: 420, height: 420).position(x: geo.size.width * 0.88, y: geo.size.height * 0.85)
            }
            .frame(width: geo.size.width, height: geo.size.height).clipped()
        }
        .ignoresSafeArea()
        .accessibilityHidden(true)
    }
}

extension View {
    /// Puts the page on the colour backdrop.
    func backdrop() -> some View { background(Backdrop()) }
    /// The page edge used everywhere.
    func pagePadding() -> some View { padding(.horizontal, 14).padding(.vertical, 10) }
}

/// The surface of a panel: near white by day, deep violet by night. Text on it uses the normal text colours.
struct PanelSurface: ViewModifier {
    @Environment(\.colorScheme) private var scheme
    var radius: CGFloat = 22
    func body(content: Content) -> some View {
        let dark = scheme == .dark
        content
            .background(dark ? Color(red: 0.15, green: 0.12, blue: 0.29).opacity(0.90) : Color.white.opacity(0.95),
                        in: RoundedRectangle(cornerRadius: radius, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: radius, style: .continuous).strokeBorder(.white.opacity(dark ? 0.12 : 0.6), lineWidth: 1))
            .shadow(color: .black.opacity(dark ? 0.30 : 0.14), radius: 14, y: 7)
    }
}
extension View {
    func panel(radius: CGFloat = 22) -> some View { modifier(PanelSurface(radius: radius)) }
    /// A see-through tile that sits straight on the backdrop (white text on it).
    func glass(radius: CGFloat = 16, lit: Bool = false) -> some View { modifier(GlassSurface(radius: radius, lit: lit)) }
}

/// The see-through tile. Kept thin enough by day that white words on it stay at 4.5 : 1 or better (0.6.2).
struct GlassSurface: ViewModifier {
    @Environment(\.colorScheme) private var scheme
    var radius: CGFloat
    var lit: Bool
    func body(content: Content) -> some View {
        let dark = scheme == .dark
        content
            .background(.white.opacity(lit ? (dark ? 0.20 : 0.18) : 0.12), in: RoundedRectangle(cornerRadius: radius, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: radius, style: .continuous).strokeBorder(.white.opacity(lit ? 0.75 : 0.22), lineWidth: 1))
    }
}

/// Colours made readable (0.6.2). Every part colour is lovely as a fill but some are too light as words on a white panel
/// (coral 3.5 : 1, sky blue 2.8 : 1, amber 2.7 : 1), and some too light as a fill under white words.
/// These keep the colour's own hue and only darken or lighten it until the words reach 4.5 : 1.
enum Readable {
    private static func parts(_ c: Color) -> (r: Double, g: Double, b: Double) {
        let x = c.resolve(in: EnvironmentValues())
        return (Double(x.red), Double(x.green), Double(x.blue))
    }
    private static func lin(_ v: Double) -> Double { v <= 0.04045 ? v / 12.92 : pow((v + 0.055) / 1.055, 2.4) }
    static func luminance(_ r: Double, _ g: Double, _ b: Double) -> Double { 0.2126 * lin(r) + 0.7152 * lin(g) + 0.0722 * lin(b) }

    /// Darker until its luminance is at most `most` (same hue).
    static func darker(_ c: Color, most: Double) -> Color {
        var (r, g, b) = parts(c)
        var f = 1.0
        while luminance(r * f, g * f, b * f) > most && f > 0.2 { f -= 0.02 }
        r *= f; g *= f; b *= f
        return Color(.sRGB, red: r, green: g, blue: b)
    }
    /// Lighter (towards white) until its luminance is at least `least`.
    static func lighter(_ c: Color, least: Double) -> Color {
        let (r, g, b) = parts(c)
        var t = 0.0
        func mix(_ v: Double) -> Double { v + (1 - v) * t }
        while luminance(mix(r), mix(g), mix(b)) < least && t < 0.9 { t += 0.02 }
        return Color(.sRGB, red: mix(r), green: mix(g), blue: mix(b))
    }
    /// Words in a part's colour: 4.5 : 1 or better on a white panel and on its own pale tint (pills) by day, and on the deep violet panel by night.
    static func text(_ c: Color, dark: Bool) -> Color { dark ? lighter(c, least: 0.40) : darker(c, most: 0.125) }
    /// A fill that white words sit on: white on it reads at 4.6 : 1 or better.
    static func fill(_ c: Color) -> Color { darker(c, most: 0.175) }
    /// A fill that a white symbol (not words) sits on: 3 : 1 or better.
    static func iconFill(_ c: Color) -> Color { darker(c, most: 0.30) }
}

/// A part colour that stays readable as words: made deeper by day and lighter by night until it reads at 4.5 : 1 (0.6.2).
struct PartColor: ViewModifier {
    @Environment(\.colorScheme) private var scheme
    var color: Color
    func body(content: Content) -> some View { content.foregroundStyle(Readable.text(color, dark: scheme == .dark)) }
}
extension View { func partColor(_ c: Color) -> some View { modifier(PartColor(color: c)) } }

/// A symbol in a full-colour rounded square with a soft top light.
struct IconTile: View {
    var symbol: String
    var color: Color
    var size: CGFloat = 36
    init(_ symbol: String, color: Color, size: CGFloat = 36) { self.symbol = symbol; self.color = color; self.size = size }
    var body: some View {
        Image(systemName: symbol)
            .font(.system(size: size * 0.48, weight: .semibold))
            .foregroundStyle(.white)
            .frame(width: size, height: size)
            .background(LinearGradient(colors: [Readable.iconFill(color).opacity(0.86), Readable.iconFill(color)], startPoint: .top, endPoint: .bottom),
                        in: RoundedRectangle(cornerRadius: size * 0.29, style: .continuous))
            .accessibilityHidden(true)
    }
}

/// A panel with a heading in its part's colour.
struct Card<Content: View>: View {
    var title: String
    var symbol: String
    var color: Color
    @ViewBuilder var content: Content
    init(_ title: String, symbol: String, color: Color, @ViewBuilder content: () -> Content) {
        self.title = title; self.symbol = symbol; self.color = color; self.content = content()
    }
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label(title, systemImage: symbol)
                .font(.headline)
                .partColor(color)
            content
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .panel()
    }
}

/// Health as a symbol and a word in its colour — never colour alone.
struct StatusPill: View {
    @Environment(\.colorScheme) private var scheme
    var health: Health
    var text: String
    init(_ health: Health, text: String) { self.health = health; self.text = text }
    var body: some View {
        HStack(spacing: 4) {
            Image(systemName: health.symbol)
            // "Late" is said once: the word is added only when the text does not already say it.
            Text(health == .late && !text.localizedCaseInsensitiveContains("late") ? "Late · \(text)" : text)
        }
        .font(.footnote.weight(.semibold))
        .foregroundStyle(Readable.text(Paint.of(health), dark: scheme == .dark))
        .padding(.horizontal, 9).padding(.vertical, 5)
        .background(Paint.of(health).opacity(scheme == .dark ? 0.16 : 0.12), in: Capsule())
        .accessibilityElement(children: .combine)
    }
}

/// A keyboard shortcut and the grey sign that shows it. The keys work wherever there is a keyboard; the grey signs show on the Mac.
struct Key {
    let key: KeyEquivalent
    let mods: EventModifiers
    let label: String
    static func cmd(_ c: Character) -> Key { Key(key: KeyEquivalent(c), mods: .command, label: "⌘" + String(c).uppercased()) }
    static func plain(_ c: Character) -> Key { Key(key: KeyEquivalent(c), mods: [], label: String(c).uppercased()) }
    static let cmdReturn = Key(key: .return, mods: .command, label: "⌘↩")
    static var shown: Bool {
        #if os(macOS)
        true
        #else
        false
        #endif
    }
}

/// The grey sign for a key: pale on colour, grey on a white panel.
struct KeyHint: View {
    var label: String
    var onColour = true
    init(_ label: String, onColour: Bool = true) { self.label = label; self.onColour = onColour }
    var body: some View {
        if Key.shown {
            Text(label)
                .font(.caption.weight(.semibold))
                // 0.6.2: the sign itself is near white on a darker chip (was 66 % white on a white chip: 2.4 : 1 on the coral button).
                .foregroundStyle(onColour ? Color.white.opacity(0.92) : Color.subtle)
                .padding(.horizontal, 5).padding(.vertical, 1.5)
                .background(onColour ? Color.black.opacity(0.20) : Color.primary.opacity(0.07), in: RoundedRectangle(cornerRadius: 5, style: .continuous))
                .fixedSize()
                .accessibilityHidden(true)
        }
    }
}

/// A word with its key in grey, for Cancel / Save / Done.
struct KeyedWord: View {
    var word: String
    var key: String
    init(_ word: String, _ key: String) { self.word = word; self.key = key }
    var body: some View {
        HStack(spacing: 5) {
            Text(word)
            if Key.shown { Text(key).font(.caption).foregroundStyle(.subtle) }
        }
    }
}

extension View {
    @ViewBuilder func key(_ k: Key?) -> some View {
        if let k { keyboardShortcut(k.key, modifiers: k.mods) } else { self }
    }
}

/// The main button: always full colour, a symbol and a word; its key in grey at the right.
struct MainButton: View {
    var title: String
    var symbol: String
    var color: Color
    var key: Key?
    var action: () -> Void
    init(_ title: String, symbol: String, color: Color, key: Key? = nil, action: @escaping () -> Void) {
        self.title = title; self.symbol = symbol; self.color = color; self.key = key; self.action = action
    }
    var body: some View {
        Button(action: action) {
            Label(title, systemImage: symbol)
                .font(.body.weight(.semibold))
                .foregroundStyle(.white)
                .padding(.horizontal, 16).padding(.vertical, 12)
                .frame(maxWidth: .infinity)
                .overlay(alignment: .trailing) { if let key { KeyHint(key.label).padding(.trailing, 12) } }
                // 0.6.2: the fill is the part colour made deep enough for white words (coral was 3.5 : 1, sky blue 2.8 : 1).
                .background(LinearGradient(colors: [Readable.fill(color).opacity(0.90), Readable.fill(color)], startPoint: .top, endPoint: .bottom), in: Capsule())
                .shadow(color: .black.opacity(0.20), radius: 8, y: 4)
                .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .key(key)
    }
}

/// What to do next: one clear line with a straight arrow that sits on the text's own line.
struct ActionLine: View {
    var text: String
    var color: Color
    init(_ text: String, color: Color) { self.text = text; self.color = color }
    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 6) {
            Image(systemName: "arrow.right.circle.fill").imageScale(.medium)
            Text(text).fixedSize(horizontal: false, vertical: true)
        }
        .font(.subheadline.weight(.medium))
        .partColor(color)
    }
}

/// A fact line: icon, a name and its value next to it.
struct FactRow: View {
    var symbol: String
    var color: Color
    var name: String
    var value: String
    var body: some View {
        HStack(spacing: 10) {
            IconTile(symbol, color: color, size: 30)
            Text(name)
            Spacer(minLength: 4)
            Text(value).foregroundStyle(.subtle).multilineTextAlignment(.trailing)
        }
        .font(.subheadline)
    }
}

/// 270 degrees of a circle, from bottom left round the top to bottom right.
struct Arc: Shape {
    var from: Double, to: Double
    func path(in r: CGRect) -> Path {
        var p = Path()
        p.addArc(center: CGPoint(x: r.midX, y: r.midY), radius: min(r.width, r.height) / 2,
                 startAngle: .degrees(135 + 270 * from), endAngle: .degrees(135 + 270 * to), clockwise: false)
        return p
    }
}

/// A round instrument: how old a backup is against how old it may get. The dark notch is the limit.
struct AgeDial: View {
    @Environment(\.colorScheme) private var scheme
    var days: Double?
    var limit: Double
    var health: Health
    var big: String
    var unit: String
    var size: CGFloat = 150
    /// Where the limit sits on the scale.
    static let limitAt = 0.72
    var body: some View {
        let dark = scheme == .dark
        let w = size * 0.085
        let ink: Color = dark ? .white : Color(red: 0.13, green: 0.12, blue: 0.30)
        let frac = days.map { min($0 / max(limit, 1) * Self.limitAt, 1) }
        ZStack {
            Circle().fill(LinearGradient(colors: dark ? [Color(red: 0.08, green: 0.07, blue: 0.18), Color(red: 0.13, green: 0.11, blue: 0.26)]
                                                     : [Color(red: 0.97, green: 0.97, blue: 1.0), Color(red: 0.90, green: 0.91, blue: 0.99)],
                                         startPoint: .top, endPoint: .bottom))
            Circle().strokeBorder(LinearGradient(colors: [.white.opacity(dark ? 0.22 : 0.9), .black.opacity(dark ? 0.35 : 0.10)],
                                                 startPoint: .top, endPoint: .bottom), lineWidth: 1.5)
            Group {
                Arc(from: 0, to: 1).stroke(ink.opacity(dark ? 0.14 : 0.10), style: StrokeStyle(lineWidth: w, lineCap: .round))
                if let frac {
                    Arc(from: 0, to: max(frac, 0.001)).stroke(Paint.of(health), style: StrokeStyle(lineWidth: w, lineCap: .round))
                }
                Arc(from: Self.limitAt - 0.008, to: Self.limitAt + 0.008).stroke(ink.opacity(0.85), style: StrokeStyle(lineWidth: w + 8, lineCap: .butt))
            }
            .padding(size * 0.13)
            VStack(spacing: -2) {
                Text(big).font(.system(size: size * (big.count > 2 ? 0.22 : 0.28), weight: .bold, design: .rounded)).foregroundStyle(ink)
                    .minimumScaleFactor(0.5).lineLimit(1)
                Text(unit).font(.system(size: size * 0.11, weight: .medium)).foregroundStyle(ink.opacity(0.78))
            }
            .frame(width: size * 0.56)
            .offset(y: -size * 0.02)
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
}


extension View {
    /// Cancel, Save and Done on a sheet with the coloured bar: white on the iPhone (the app violet there was about 1.5 : 1);
    /// on the Mac the bar is the system's own pale or dark one, so the system's own colour stays (0.6.2).
    @ViewBuilder func sheetDoneTint() -> some View {
        #if os(iOS)
        self.tint(.white)
        #else
        self
        #endif
    }
}

/// Second-level words (0.6.2). Apple's grey "secondary" is about 3.5 : 1 on a white panel; this one is about 5 : 1
/// by day and by night and still clearly quieter than the main words.
extension ShapeStyle where Self == Color {
    static var subtle: Color { Color.primary.opacity(0.58) }
    /// Small signs such as the chevron at a row's end: 3 : 1 or better.
    static var faint: Color { Color.primary.opacity(0.45) }
}
