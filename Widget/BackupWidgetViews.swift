import SwiftUI
import WidgetKit
import BackupCore

/// One moment of the widget: the snapshot the app left, and the day it is drawn for.
struct BackupEntry: TimelineEntry {
    var date: Date
    var snapshot: WidgetSnapshot?
}

/// The widget's own paint box: health colours and the copy colours, the same as the app (no teal).
enum WidgetPaint {
    static func health(_ h: Health) -> Color {
        switch h {
        case .good: return Color(red: 0.16, green: 0.62, blue: 0.25)
        case .soon: return Color(red: 0.85, green: 0.55, blue: 0.05)
        case .late: return Color(red: 0.84, green: 0.18, blue: 0.18)
        case .unknown: return Color(red: 0.50, green: 0.52, blue: 0.56)
        }
    }
    static func copy(_ key: String) -> Color {
        switch key {
        case "mirrorBox": return Color(red: 0.20, green: 0.47, blue: 0.95)
        case "swapDisk": return Color(red: 0.52, green: 0.40, blue: 0.92)
        case "swapDiskWork": return Color(red: 0.33, green: 0.36, blue: 0.86)
        case "clone": return Color(red: 0.95, green: 0.42, blue: 0.24)
        default: return Color(red: 0.25, green: 0.62, blue: 0.96)
        }
    }
    static func backdrop(dark: Bool) -> LinearGradient {
        let cols: [Color] = dark
            ? [Color(red: 0.10, green: 0.09, blue: 0.30), Color(red: 0.30, green: 0.13, blue: 0.45), Color(red: 0.55, green: 0.17, blue: 0.42)]
            // 0.6.2: the app's deeper day colours, so the white words read at 4.5 : 1 or better (were 2.4–3.0 : 1).
            : [Color(red: 0.20, green: 0.26, blue: 0.78), Color(red: 0.40, green: 0.20, blue: 0.72), Color(red: 0.62, green: 0.16, blue: 0.42)]
        return LinearGradient(colors: cols, startPoint: .topLeading, endPoint: .bottomTrailing)
    }
}

/// The ring: one segment per copy, in the copy's colour when fresh, dotted in its health colour when not.
struct WidgetRing: View {
    struct Segment { var key: String; var health: Health }
    var segments: [Segment]
    var width: CGFloat
    var body: some View {
        let n = max(segments.count, 1)
        let gap = n == 1 ? 0.0 : 0.014
        ZStack {
            if segments.isEmpty { Circle().stroke(.white.opacity(0.25), lineWidth: width) }
            ForEach(Array(segments.enumerated()), id: \.offset) { i, s in
                let from = Double(i) / Double(n) + gap, to = Double(i + 1) / Double(n) - gap
                if s.health == .good {
                    Circle().trim(from: from, to: to).stroke(.white.opacity(0.45), style: StrokeStyle(lineWidth: width + 2, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                    Circle().trim(from: from, to: to)
                        .stroke(WidgetPaint.copy(s.key), style: StrokeStyle(lineWidth: width, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                } else {
                    Circle().trim(from: from, to: to).stroke(.white.opacity(0.25), style: StrokeStyle(lineWidth: width, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                    Circle().trim(from: from, to: to)
                        .stroke(WidgetPaint.health(s.health), style: StrokeStyle(lineWidth: width, lineCap: .round, dash: [0.5, width * 1.4]))
                        .rotationEffect(.degrees(-90))
                }
            }
        }
    }
}

/// The ring round a white orb with the big number.
struct WidgetInstrument: View {
    var snapshot: WidgetSnapshot
    var date: Date
    var size: CGFloat
    var body: some View {
        let fresh = snapshot.freshCount(on: date)
        let ink = Color(red: 0.22, green: 0.18, blue: 0.50)
        ZStack {
            WidgetRing(segments: snapshot.copies.map { .init(key: $0.key, health: $0.health(on: date)) }, width: size * 0.07)
                .frame(width: size, height: size)
            Circle().fill(RadialGradient(colors: [.white, Color(red: 0.90, green: 0.90, blue: 1.0)], center: UnitPoint(x: 0.35, y: 0.28), startRadius: 2, endRadius: size * 0.6))
                .frame(width: size * 0.76, height: size * 0.76)
            VStack(spacing: -size * 0.03) {
                Text("\(fresh)").font(.system(size: size * 0.36, weight: .bold, design: .rounded))
                Text("of \(snapshot.total)").font(.caption.weight(.semibold)).opacity(0.8)
            }
            .foregroundStyle(ink)
            .minimumScaleFactor(0.6)
        }
        .frame(width: size, height: size)
    }
}

extension WidgetSnapshot {
    /// "as of 11 Dec"
    func asOf() -> String { "as of " + writtenAt.formatted(.dateTime.day().month(.abbreviated)) }
}

/// Everything a family draws. The widget wrapper adds the background; Lock Screen families have none.
struct BackupWidgetContent: View {
    var entry: BackupEntry
    var family: WidgetFamily

    var body: some View {
        switch family {
        case .accessoryCircular: circular
        case .accessoryInline: inline
        case .systemMedium: medium
        default: small
        }
    }

    private var small: some View {
        Group {
            if let s = entry.snapshot {
                VStack(spacing: 6) {
                    WidgetInstrument(snapshot: s, date: entry.date, size: 108)
                    VStack(spacing: 0) {
                        Text("copies fresh").font(.footnote.weight(.semibold))
                        if s.isOld(on: entry.date) { Text(s.asOf()).font(.caption2).opacity(0.92) }
                    }
                }
                .foregroundStyle(.white)
            } else { empty }
        }
    }

    private var medium: some View {
        Group {
            if let s = entry.snapshot {
                let words = s.words(on: entry.date)
                HStack(spacing: 14) {
                    WidgetInstrument(snapshot: s, date: entry.date, size: 118)
                    VStack(alignment: .leading, spacing: 4) {
                        Text(words.title).font(.title3.weight(.bold)).lineLimit(2).minimumScaleFactor(0.8)
                        if let loss = s.lossText(on: entry.date) {
                            Text(loss).font(.footnote.weight(.medium)).opacity(0.92).lineLimit(3).minimumScaleFactor(0.85)   // 0.7: If the Mac died now
                        } else {
                            Text(words.sentence).font(.footnote.weight(.medium)).opacity(0.92).lineLimit(2)
                        }
                        Spacer(minLength: 0)
                        if let next = s.nextSession, next > entry.date {
                            Label("Next session \(next.formatted(.dateTime.day().month(.abbreviated)))", systemImage: "calendar")
                                .font(.caption.weight(.semibold)).lineLimit(1).minimumScaleFactor(0.8)
                        }
                        if s.isOld(on: entry.date) {
                            Label(s.asOf().capitalizedFirst, systemImage: "clock").font(.caption2).opacity(0.92)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .foregroundStyle(.white)
            } else { empty }
        }
    }

    private var empty: some View {
        VStack(spacing: 6) {
            Image(systemName: "externaldrive.fill.badge.checkmark").font(.title)
            Text("Open the app once").font(.footnote.weight(.semibold)).multilineTextAlignment(.center)
            if family != .systemMedium { Text("to see your copies here").font(.caption2).opacity(0.92).multilineTextAlignment(.center) }
        }
        .foregroundStyle(.white)
    }

    private var circular: some View {
        Group {
            if let s = entry.snapshot {
                let fresh = s.freshCount(on: entry.date)
                Gauge(value: Double(fresh), in: 0...Double(max(s.total, 1))) { Text("Copies") } currentValueLabel: { Text("\(fresh)/\(s.total)") }
                    .gaugeStyle(.accessoryCircular)
            } else {
                Image(systemName: "externaldrive.fill").font(.title2)
            }
        }
    }

    private var inline: some View {
        Group {
            if let s = entry.snapshot {
                Label("\(s.freshCount(on: entry.date)) of \(s.total) copies fresh", systemImage: "externaldrive.fill")
            } else {
                Label("Open Backup Manager once", systemImage: "externaldrive.fill")
            }
        }
    }
}

private extension String {
    var capitalizedFirst: String { prefix(1).uppercased() + dropFirst() }
}
