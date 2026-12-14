import SwiftUI
import AppKit

// Invented values only. Three first-page approaches, drawn in real SwiftUI.

struct C {
    let name: String, short: String, symbol: String
    let color: Color
    let age: Double, limit: Double
    let big: String, unit: String
    let checked: Bool
    var health: Int { age <= limit ? 0 : (age <= limit * 1.3 ? 1 : 2) }
    var frac: Double { min(age / limit * 0.72, 1) }
}

let blue = Color(red: 0.20, green: 0.47, blue: 0.95)
let violet = Color(red: 0.52, green: 0.40, blue: 0.92)
let indigo = Color(red: 0.33, green: 0.36, blue: 0.86)
let coral = Color(red: 0.95, green: 0.42, blue: 0.24)
let sky = Color(red: 0.25, green: 0.62, blue: 0.96)
let pink = Color(red: 0.90, green: 0.32, blue: 0.58)
let good = Color(red: 0.22, green: 0.72, blue: 0.40)
let amber = Color(red: 0.96, green: 0.65, blue: 0.14)
let red = Color(red: 0.92, green: 0.30, blue: 0.26)

let copies: [C] = [
    C(name: "Mirror box", short: "Box", symbol: "externaldrive.fill.badge.wifi", color: blue, age: 0.1, limit: 7, big: "2", unit: "hours", checked: true),
    C(name: "Swap disk A", short: "Disk A", symbol: "externaldrive.fill", color: violet, age: 18, limit: 35, big: "18", unit: "days", checked: true),
    C(name: "Swap disk B", short: "Disk B", symbol: "building.2.fill", color: indigo, age: 71, limit: 35, big: "71", unit: "days", checked: false),
    C(name: "Full clone", short: "Clone", symbol: "doc.on.doc.fill", color: coral, age: 18, limit: 35, big: "18", unit: "days", checked: true),
    C(name: "Internet copy", short: "Online", symbol: "cloud.fill", color: sky, age: 1, limit: 7, big: "1", unit: "day", checked: false),
]
func hc(_ h: Int) -> Color { [good, amber, red][h] }

struct Arc: Shape {
    var from: Double, to: Double
    func path(in r: CGRect) -> Path {
        var p = Path()
        p.addArc(center: CGPoint(x: r.midX, y: r.midY), radius: min(r.width, r.height) / 2,
                 startAngle: .degrees(135 + 270 * from), endAngle: .degrees(135 + 270 * to), clockwise: false)
        return p
    }
}

/// A round instrument: age against the allowed age. The tick is the limit.
struct Dial: View {
    let c: C; let size: CGFloat; let dark: Bool
    var faceTop: Color; var faceBottom: Color; var ink: Color; var track: Color
    var body: some View {
        let w = size * 0.085
        ZStack {
            Circle().fill(LinearGradient(colors: [faceTop, faceBottom], startPoint: .top, endPoint: .bottom))
            Circle().strokeBorder(LinearGradient(colors: [Color.white.opacity(dark ? 0.22 : 0.9), Color.black.opacity(dark ? 0.35 : 0.10)],
                                                 startPoint: .top, endPoint: .bottom), lineWidth: 1.5)
            Group {
                Arc(from: 0, to: 1).stroke(track, style: StrokeStyle(lineWidth: w, lineCap: .round))
                Arc(from: 0, to: c.frac).stroke(hc(c.health), style: StrokeStyle(lineWidth: w, lineCap: .round))
                // the limit
                Arc(from: 0.712, to: 0.728).stroke(ink.opacity(0.85), style: StrokeStyle(lineWidth: w + 8, lineCap: .butt))
                // where it stands now
                Circle().fill(.white).frame(width: w + 5, height: w + 5)
                    .overlay(Circle().strokeBorder(hc(c.health), lineWidth: 2.5))
                    .shadow(color: .black.opacity(0.25), radius: 1.5, y: 1)
                    .offset(y: -(size * 0.5 - size * 0.13 - w / 2)).rotationEffect(.degrees(135 + 270 * c.frac + 90))
            }
            .padding(size * 0.13)
            VStack(spacing: -2) {
                Text(c.big).font(.system(size: size * 0.28, weight: .bold, design: .rounded)).foregroundStyle(ink)
                Text(c.unit).font(.system(size: size * 0.115, weight: .medium)).foregroundStyle(ink.opacity(0.6))
            }
            .offset(y: -size * 0.03)
            Image(systemName: c.symbol).font(.system(size: size * 0.13, weight: .semibold)).foregroundStyle(c.color)
                .offset(y: size * 0.33)
        }
        .frame(width: size, height: size)
    }
}

/// Five segments, one per copy.
struct FiveRing: View {
    let size: CGFloat; let width: CGFloat; let track: Color
    var body: some View {
        ZStack {
            ForEach(0..<5, id: \.self) { i in
                let c = copies[i]
                Circle().trim(from: Double(i) / 5 + 0.012, to: Double(i + 1) / 5 - 0.012)
                    .stroke(c.health == 0 ? AnyShapeStyle(LinearGradient(colors: [c.color, c.color.opacity(0.8)], startPoint: .top, endPoint: .bottom)) : AnyShapeStyle(track),
                            style: StrokeStyle(lineWidth: width, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                if c.health != 0 {
                    Circle().trim(from: Double(i) / 5 + 0.012, to: Double(i + 1) / 5 - 0.012)
                        .stroke(hc(c.health), style: StrokeStyle(lineWidth: width, lineCap: .round, dash: [2, width * 1.5]))
                        .rotationEffect(.degrees(-90))
                }
            }
        }
        .frame(width: size, height: size)
    }
}

struct StatusBar: View {
    let ink: Color
    var body: some View {
        HStack {
            Text("09:41").font(.system(size: 16, weight: .semibold))
            Spacer()
            Image(systemName: "wifi").font(.system(size: 14, weight: .semibold))
            Image(systemName: "battery.100").font(.system(size: 20))
        }
        .foregroundStyle(ink).padding(.horizontal, 34).padding(.top, 18).frame(height: 50)
    }
}

struct TabBar: View {
    let ink: Color; let fill: Color; let tint: Color
    var body: some View {
        HStack(spacing: 0) {
            ForEach(Array([("gauge.with.needle.fill", "Today"), ("checklist", "Session"), ("lifepreserver.fill", "Rescue"), ("ellipsis.circle.fill", "More")].enumerated()), id: \.offset) { i, t in
                VStack(spacing: 3) {
                    Image(systemName: t.0).font(.system(size: 20, weight: .semibold))
                    Text(t.1).font(.system(size: 10, weight: .semibold))
                }
                .foregroundStyle(i == 0 ? tint : ink.opacity(0.55)).frame(maxWidth: .infinity)
            }
        }
        .padding(.vertical, 9).padding(.horizontal, 8)
        .background(fill, in: Capsule())
        .overlay(Capsule().strokeBorder(ink.opacity(0.10), lineWidth: 1))
        .shadow(color: .black.opacity(0.18), radius: 12, y: 5)
        .padding(.horizontal, 40).padding(.bottom, 22)
    }
}

func evidence(_ c: C, ink: Color) -> some View {
    HStack(spacing: 3) {
        Image(systemName: c.checked ? "checkmark.seal.fill" : "hand.raised.fill").font(.system(size: 10, weight: .semibold))
        Text(c.checked ? "Checked" : "Your word").font(.system(size: 11, weight: .medium))
    }
    .foregroundStyle(ink.opacity(0.6))
}

// 1 — Cockpit panel
struct Cockpit: View {
    let dark: Bool
    var body: some View {
        let ink: Color = dark ? .white : Color(red: 0.10, green: 0.13, blue: 0.22)
        let bgTop = dark ? Color(red: 0.07, green: 0.09, blue: 0.17) : Color(red: 0.89, green: 0.92, blue: 0.97)
        let bgBot = dark ? Color(red: 0.03, green: 0.04, blue: 0.09) : Color(red: 0.80, green: 0.85, blue: 0.94)
        let panelTop = dark ? Color(red: 0.13, green: 0.16, blue: 0.27) : Color.white
        let panelBot = dark ? Color(red: 0.09, green: 0.11, blue: 0.20) : Color(red: 0.95, green: 0.97, blue: 1.0)
        let faceTop = dark ? Color(red: 0.06, green: 0.07, blue: 0.13) : Color(red: 0.97, green: 0.98, blue: 1.0)
        let faceBot = dark ? Color(red: 0.10, green: 0.12, blue: 0.21) : Color(red: 0.90, green: 0.93, blue: 0.98)
        let track = ink.opacity(dark ? 0.14 : 0.10)
        ZStack {
            LinearGradient(colors: [bgTop, bgBot], startPoint: .top, endPoint: .bottom)
            VStack(spacing: 10) {
                StatusBar(ink: ink)
                // main instrument
                VStack(spacing: 12) {
                    ZStack {
                        Circle().fill(LinearGradient(colors: [Color(red: 0.05, green: 0.06, blue: 0.12), Color(red: 0.10, green: 0.12, blue: 0.22)], startPoint: .top, endPoint: .bottom)).frame(width: 250, height: 250)
                        Circle().strokeBorder(LinearGradient(colors: [.white.opacity(0.28), .black.opacity(0.4)], startPoint: .top, endPoint: .bottom), lineWidth: 2).frame(width: 250, height: 250)
                        FiveRing(size: 208, width: 17, track: Color.white.opacity(0.14))
                        VStack(spacing: -4) {
                            HStack(alignment: .firstTextBaseline, spacing: 4) {
                                Text("4").font(.system(size: 76, weight: .bold, design: .rounded))
                                Text("of 5").font(.system(size: 24, weight: .semibold, design: .rounded)).opacity(0.6)
                            }
                            Text("copies fresh").font(.system(size: 15, weight: .medium)).opacity(0.7)
                        }
                        .foregroundStyle(.white)
                    }
                    // annunciator: lit only when something needs you
                    HStack(spacing: 9) {
                        Image(systemName: "exclamationmark.triangle.fill").font(.system(size: 17, weight: .bold))
                        VStack(alignment: .leading, spacing: 0) {
                            Text("Swap disk B is late").font(.system(size: 15, weight: .semibold))
                            Text("Bring it home from work and plug it in").font(.system(size: 12, weight: .medium)).opacity(0.85)
                        }
                        Spacer(minLength: 0)
                        Image(systemName: "chevron.right").font(.system(size: 13, weight: .bold)).opacity(0.7)
                    }
                    .foregroundStyle(Color(red: 0.25, green: 0.05, blue: 0.03))
                    .padding(.horizontal, 12).padding(.vertical, 8)
                    .background(LinearGradient(colors: [Color(red: 1.0, green: 0.55, blue: 0.45), red], startPoint: .top, endPoint: .bottom), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                }
                .padding(14)
                .frame(maxWidth: .infinity)
                .background(LinearGradient(colors: [Color(red: 0.15, green: 0.18, blue: 0.32), Color(red: 0.09, green: 0.11, blue: 0.21)], startPoint: .top, endPoint: .bottom), in: RoundedRectangle(cornerRadius: 26, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 26, style: .continuous).strokeBorder(ink.opacity(dark ? 0.10 : 0.06), lineWidth: 1))
                .shadow(color: .black.opacity(dark ? 0.5 : 0.12), radius: 14, y: 8)

                // five instruments
                VStack(spacing: 10) {
                    HStack(spacing: 8) { ForEach(0..<3, id: \.self) { tile(copies[$0], ink, faceTop, faceBot, track, panelTop, panelBot) } }
                    HStack(spacing: 8) {
                        ForEach(3..<5, id: \.self) { tile(copies[$0], ink, faceTop, faceBot, track, panelTop, panelBot) }
                        // session instrument
                        VStack(spacing: 4) {
                            ZStack {
                                Circle().fill(LinearGradient(colors: [coral, Color(red: 0.85, green: 0.28, blue: 0.20)], startPoint: .top, endPoint: .bottom))
                                VStack(spacing: -2) {
                                    Text("13").font(.system(size: 26, weight: .bold, design: .rounded))
                                    Text("days").font(.system(size: 10, weight: .semibold)).opacity(0.85)
                                }.foregroundStyle(.white)
                            }
                            .frame(width: 96, height: 96)
                            Text("Next session").font(.system(size: 13, weight: .semibold)).foregroundStyle(ink)
                            Text("27 March").font(.system(size: 11, weight: .medium)).foregroundStyle(ink.opacity(0.6))
                        }
                        .padding(.vertical, 9).frame(maxWidth: .infinity)
                        .background(LinearGradient(colors: [panelTop, panelBot], startPoint: .top, endPoint: .bottom), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).strokeBorder(ink.opacity(dark ? 0.10 : 0.06), lineWidth: 1))
                    }
                }
                Spacer(minLength: 0)
                TabBar(ink: ink, fill: dark ? Color(red: 0.13, green: 0.16, blue: 0.27) : .white, tint: blue)
            }
            .padding(.horizontal, 12)
        }
    }
    func tile(_ c: C, _ ink: Color, _ ft: Color, _ fb: Color, _ track: Color, _ pt: Color, _ pb: Color) -> some View {
        VStack(spacing: 4) {
            Dial(c: c, size: 96, dark: dark, faceTop: ft, faceBottom: fb, ink: ink, track: track)
            Text(c.name).font(.system(size: 13, weight: .semibold)).foregroundStyle(ink).lineLimit(1).minimumScaleFactor(0.8)
            evidence(c, ink: ink)
        }
        .padding(.vertical, 9).frame(maxWidth: .infinity)
        .background(LinearGradient(colors: [pt, pb], startPoint: .top, endPoint: .bottom), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).strokeBorder(c.health == 2 ? red.opacity(0.8) : ink.opacity(dark ? 0.10 : 0.06), lineWidth: c.health == 2 ? 1.5 : 1))
    }
}

// 2 — One big, bright instrument
struct Bright: View {
    let dark: Bool
    var body: some View {
        let ink: Color = .white
        let cols: [Color] = dark
            ? [Color(red: 0.10, green: 0.09, blue: 0.30), Color(red: 0.30, green: 0.13, blue: 0.45), Color(red: 0.55, green: 0.17, blue: 0.42)]
            : [Color(red: 0.36, green: 0.42, blue: 0.98), Color(red: 0.62, green: 0.38, blue: 0.95), Color(red: 0.97, green: 0.45, blue: 0.62)]
        ZStack {
            LinearGradient(colors: cols, startPoint: .topLeading, endPoint: .bottomTrailing)
            // soft shapes for depth
            ZStack {
                Circle().fill(RadialGradient(colors: [.white.opacity(0.22), .clear], center: .center, startRadius: 0, endRadius: 190)).frame(width: 380, height: 380).offset(x: -110, y: -250)
                Circle().fill(RadialGradient(colors: [Color(red: 1, green: 0.7, blue: 0.4).opacity(dark ? 0.22 : 0.40), .clear], center: .center, startRadius: 0, endRadius: 210)).frame(width: 420, height: 420).offset(x: 150, y: 300)
            }
            .frame(width: 393, height: 852).clipped()
            VStack(spacing: 0) {
                StatusBar(ink: ink)
                Spacer().frame(height: 40)
                ZStack {
                    Circle().fill(.white.opacity(0.10)).frame(width: 286, height: 286)
                    FiveRing(size: 252, width: 16, track: .white.opacity(0.22))
                    // the orb
                    Circle().fill(RadialGradient(colors: [.white, Color(red: 0.90, green: 0.90, blue: 1.0)], center: UnitPoint(x: 0.35, y: 0.28), startRadius: 4, endRadius: 150))
                        .frame(width: 190, height: 190)
                        .shadow(color: .black.opacity(0.28), radius: 18, y: 12)
                    VStack(spacing: -6) {
                        HStack(alignment: .firstTextBaseline, spacing: 4) {
                            Text("4").font(.system(size: 76, weight: .bold, design: .rounded))
                            Text("of 5").font(.system(size: 26, weight: .semibold, design: .rounded)).opacity(0.55)
                        }
                        Text("copies fresh").font(.system(size: 15, weight: .semibold)).opacity(0.6)
                    }
                    .foregroundStyle(Color(red: 0.22, green: 0.18, blue: 0.50))
                }
                Spacer().frame(height: 22)
                Text("Nearly all safe").font(.system(size: 28, weight: .bold)).foregroundStyle(ink)
                Text("Swap disk B has waited 71 days.\nBring it home from work and plug it in.")
                    .font(.system(size: 15, weight: .medium)).multilineTextAlignment(.center).foregroundStyle(ink.opacity(0.88)).padding(.top, 4)
                Spacer().frame(height: 26)
                HStack(spacing: 8) {
                    Image(systemName: "play.fill")
                    Text("Start this month's session")
                }
                .font(.system(size: 17, weight: .semibold)).foregroundStyle(.white)
                .padding(.vertical, 13).frame(maxWidth: .infinity)
                .background(LinearGradient(colors: [Color(red: 1.0, green: 0.52, blue: 0.30), coral], startPoint: .top, endPoint: .bottom), in: Capsule())
                .shadow(color: .black.opacity(0.25), radius: 10, y: 6)
                .padding(.horizontal, 30)
                Spacer().frame(height: 30)
                // the five copies
                HStack(spacing: 7) {
                    ForEach(0..<5, id: \.self) { i in
                        let c = copies[i]
                        VStack(spacing: 5) {
                            ZStack {
                                Circle().fill(.white.opacity(0.95)).frame(width: 46, height: 46)
                                Image(systemName: c.symbol).font(.system(size: 19, weight: .semibold)).foregroundStyle(c.color)
                                Circle().fill(hc(c.health)).frame(width: 16, height: 16)
                                    .overlay(Image(systemName: c.health == 0 ? "checkmark" : "exclamationmark").font(.system(size: 9, weight: .black)).foregroundStyle(.white))
                                    .overlay(Circle().strokeBorder(.white, lineWidth: 2))
                                    .offset(x: 17, y: -17)
                            }
                            Text(c.short).font(.system(size: 12, weight: .semibold))
                            Text("\(c.big) \(c.unit)").font(.system(size: 11, weight: .medium)).opacity(0.8)
                        }
                        .foregroundStyle(ink).frame(maxWidth: .infinity).padding(.vertical, 9)
                        .background(.white.opacity(c.health == 0 ? 0.14 : 0.26), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(.white.opacity(c.health == 0 ? 0.18 : 0.75), lineWidth: 1))
                    }
                }
                .padding(.horizontal, 12)
                Spacer(minLength: 0)
                TabBar(ink: dark ? .white : Color(red: 0.15, green: 0.12, blue: 0.35), fill: dark ? Color(red: 0.16, green: 0.12, blue: 0.32) : .white, tint: dark ? Color(red: 0.75, green: 0.68, blue: 1) : violet)
            }
        }
    }
}

// 3 — Calm: only what needs you
struct Calm: View {
    let dark: Bool
    var body: some View {
        let ink: Color = dark ? Color(red: 0.95, green: 0.94, blue: 0.92) : Color(red: 0.16, green: 0.17, blue: 0.24)
        let bgTop = dark ? Color(red: 0.09, green: 0.10, blue: 0.14) : Color(red: 0.99, green: 0.97, blue: 0.94)
        let bgBot = dark ? Color(red: 0.12, green: 0.11, blue: 0.17) : Color(red: 0.95, green: 0.93, blue: 0.98)
        let card = dark ? Color(red: 0.17, green: 0.17, blue: 0.24) : Color.white
        ZStack {
            LinearGradient(colors: [bgTop, bgBot], startPoint: .top, endPoint: .bottom)
            VStack(spacing: 0) {
                StatusBar(ink: ink)
                Spacer().frame(height: 44)
                ZStack {
                    FiveRing(size: 190, width: 14, track: ink.opacity(0.10))
                    Image(systemName: "checkmark.shield.fill").font(.system(size: 76, weight: .semibold))
                        .foregroundStyle(LinearGradient(colors: [Color(red: 0.36, green: 0.80, blue: 0.50), good], startPoint: .top, endPoint: .bottom))
                }
                Spacer().frame(height: 18)
                Text("4 of 5 copies are fresh").font(.system(size: 26, weight: .bold)).foregroundStyle(ink)
                Text("Your work is safe today.").font(.system(size: 16, weight: .medium)).foregroundStyle(ink.opacity(0.65)).padding(.top, 2)
                Spacer().frame(height: 34)
                // the one thing
                VStack(alignment: .leading, spacing: 10) {
                    Text("One thing for you").font(.system(size: 13, weight: .semibold)).foregroundStyle(indigo.opacity(dark ? 1 : 1)).brightness(dark ? 0.25 : 0)
                    HStack(spacing: 12) {
                        Image(systemName: "building.2.fill").font(.system(size: 24, weight: .semibold)).foregroundStyle(.white)
                            .frame(width: 52, height: 52).background(LinearGradient(colors: [violet, indigo], startPoint: .top, endPoint: .bottom), in: RoundedRectangle(cornerRadius: 15, style: .continuous))
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Bring Swap disk B home").font(.system(size: 18, weight: .semibold)).foregroundStyle(ink)
                            Text("It has waited at work for 71 days.").font(.system(size: 14, weight: .medium)).foregroundStyle(ink.opacity(0.65))
                        }
                    }
                    HStack(spacing: 8) {
                        Label("It is plugged in", systemImage: "checkmark").font(.system(size: 16, weight: .semibold)).foregroundStyle(.white)
                            .padding(.vertical, 11).frame(maxWidth: .infinity).background(indigo, in: Capsule())
                        Label("Later", systemImage: "clock").font(.system(size: 16, weight: .semibold)).foregroundStyle(ink)
                            .padding(.vertical, 11).frame(maxWidth: .infinity).background(ink.opacity(0.09), in: Capsule())
                    }
                }
                .padding(16)
                .background(card, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
                .shadow(color: .black.opacity(dark ? 0.4 : 0.08), radius: 16, y: 8)
                .padding(.horizontal, 18)
                Spacer().frame(height: 30)
                // quiet row of the five
                HStack(spacing: 0) {
                    ForEach(0..<5, id: \.self) { i in
                        let c = copies[i]
                        VStack(spacing: 5) {
                            Image(systemName: c.symbol).font(.system(size: 17, weight: .semibold)).foregroundStyle(.white)
                                .frame(width: 40, height: 40).background(c.color, in: Circle())
                                .overlay(Circle().strokeBorder(hc(c.health), lineWidth: c.health == 0 ? 0 : 3).padding(-4))
                            Text(c.short).font(.system(size: 12, weight: .semibold)).foregroundStyle(ink)
                            Text("\(c.big) \(c.unit)").font(.system(size: 11, weight: .medium)).foregroundStyle(c.health == 0 ? ink.opacity(0.55) : red)
                        }
                        .frame(maxWidth: .infinity)
                    }
                }
                .padding(.horizontal, 14)
                Spacer().frame(height: 28)
                HStack(spacing: 10) {
                    Image(systemName: "calendar").font(.system(size: 17, weight: .semibold)).foregroundStyle(coral)
                    Text("Next session").font(.system(size: 15, weight: .medium)).foregroundStyle(ink)
                    Spacer()
                    Text("27 March, 17:00").font(.system(size: 15, weight: .semibold)).foregroundStyle(ink.opacity(0.7))
                }
                .padding(.horizontal, 16).padding(.vertical, 12)
                .background(card.opacity(dark ? 0.7 : 0.8), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                .padding(.horizontal, 18)
                Spacer(minLength: 0)
                TabBar(ink: ink, fill: card, tint: indigo)
            }
        }
    }
}

struct Phone<V: View>: View {
    let n: String; let title: String; let sub: String; let content: V
    var body: some View {
        VStack(spacing: 14) {
            HStack(spacing: 12) {
                Text(n).font(.system(size: 34, weight: .bold, design: .rounded)).foregroundStyle(.white)
                    .frame(width: 54, height: 54).background(Color(red: 0.13, green: 0.15, blue: 0.25), in: Circle())
                VStack(alignment: .leading, spacing: 0) {
                    Text(title).font(.system(size: 22, weight: .bold))
                    Text(sub).font(.system(size: 14, weight: .medium)).opacity(0.6)
                }
                .foregroundStyle(Color(red: 0.13, green: 0.15, blue: 0.25))
                Spacer()
            }
            .frame(width: 393)
            content.frame(width: 393, height: 852)
                .clipShape(RoundedRectangle(cornerRadius: 50, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 50, style: .continuous).strokeBorder(Color.black.opacity(0.85), lineWidth: 6))
                .shadow(color: .black.opacity(0.25), radius: 20, y: 12)
        }
    }
}

struct Sheet: View {
    var body: some View {
        VStack(spacing: 34) {
            Text("PROTOTYPES drawn in SwiftUI with invented values — not yet in the app")
                .font(.system(size: 18, weight: .semibold)).foregroundStyle(Color(red: 0.13, green: 0.15, blue: 0.25).opacity(0.7))
            HStack(alignment: .top, spacing: 44) {
                Phone(n: "1", title: "Cockpit panel", sub: "by day", content: Cockpit(dark: false))
                Phone(n: "2", title: "One big instrument", sub: "by day", content: Bright(dark: false))
                Phone(n: "3", title: "Only what needs you", sub: "by day", content: Calm(dark: false))
            }
            HStack(alignment: .top, spacing: 44) {
                Phone(n: "1", title: "Cockpit panel", sub: "by night", content: Cockpit(dark: true))
                Phone(n: "2", title: "One big instrument", sub: "by night", content: Bright(dark: true))
                Phone(n: "3", title: "Only what needs you", sub: "by night", content: Calm(dark: true))
            }
        }
        .padding(44)
        .background(Color(red: 0.93, green: 0.94, blue: 0.96))
    }
}

@main
struct Main {
    @MainActor static func main() {
        _ = NSApplication.shared
        let r = ImageRenderer(content: Sheet())
        r.scale = 1.5
        guard let img = r.nsImage, let tiff = img.tiffRepresentation, let rep = NSBitmapImageRep(data: tiff),
              let png = rep.representation(using: .png, properties: [:]) else { print("no image"); exit(1) }
        let out = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "look.png"
        try! png.write(to: URL(fileURLWithPath: out))
        print("ok", img.size)
    }
}
