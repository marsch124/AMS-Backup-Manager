import SwiftUI
import BackupCore

/// Short words for a copy's age: a figure and its unit, for dials and tiles.
enum AgeWords {
    static func parts(_ copy: BackupCopy, now: Date) -> (big: String, unit: String) {
        guard copy.setUp else { return ("–", "not set up") }
        guard let date = copy.lastBackup else { return ("?", "no date yet") }
        let seconds = max(0, now.timeIntervalSince(date))
        if seconds < 3_600 { return ("now", "just backed up") }
        if seconds < 86_400 { let h = Int(seconds / 3_600); return ("\(h)", h == 1 ? "hour" : "hours") }
        let d = Int(seconds / 86_400)
        return ("\(d)", d == 1 ? "day" : "days")
    }
    static func line(_ copy: BackupCopy, now: Date) -> String {
        let p = parts(copy, now: now)
        return Int(p.big) == nil ? p.unit.prefix(1).uppercased() + p.unit.dropFirst() : "\(p.big) \(p.unit)"
    }
}

/// The first page: one big instrument, one sentence, one button, and the copies as tiles.
struct OverviewView: View {
    @EnvironmentObject var store: Store
    @EnvironmentObject var nav: Nav
    @Environment(\.colorScheme) private var scheme
    @State private var showing: BackupCopy?

    private func blind(_ copy: BackupCopy) -> Bool {
        copy.tool == .timeMachine && copy.evidence == .app && store.library.macReport?.canReadTimeMachine == false
    }
    private func health(_ copy: BackupCopy) -> Health {
        blind(copy) ? .unknown : Rules.status(of: copy, now: store.now).health
    }

    var body: some View {
        GeometryReader { geo in
            let wide = geo.size.width > 640
            ScrollView {
                Group {
                    if wide {
                        HStack(alignment: .top, spacing: 28) {
                            VStack(spacing: 0) { hero(orb: min(geo.size.width * 0.36, geo.size.height * 0.46, 300)) }.frame(width: min(geo.size.width * 0.46, 400))
                            VStack(spacing: 14) { tiles(columns: geo.size.width > 900 ? 3 : 2, big: true); waiting; footer }.frame(maxWidth: 520)
                        }
                        .padding(.top, 26)
                    } else {
                        VStack(spacing: 0) {
                            hero(orb: min(geo.size.width * 0.72, geo.size.height * 0.40, 290))
                            Spacer().frame(height: 26)
                            tiles(columns: min(max(store.library.copies.count, 1), 5), big: false)
                            Spacer().frame(height: 14)
                            waiting
                            footer.padding(.top, 12)
                        }
                        .padding(.top, 8)
                    }
                }
                .pagePadding()
                .frame(maxWidth: .infinity)
            }
        }
        .sheet(item: $showing) { CopyDetailView(copyID: $0.id) }
    }

    // MARK: The instrument

    @ViewBuilder private func hero(orb: CGFloat) -> some View {
        let lib = store.library
        let story = TodayStory.make(lib, now: store.now, blind: blind)
        let month = Rules.monthKey(store.now)
        let running = lib.sessions.last { $0.month == month && $0.finishedAt == nil } != nil
        let done = Rules.sessionDone(lib, month: month)
        let next = Rules.nextSession(after: store.now, day: lib.settings.sessionDay, hour: lib.settings.sessionHour)
        if let problem = store.saveProblem {
            Label(problem, systemImage: "exclamationmark.triangle.fill")
                .font(.footnote.weight(.semibold)).foregroundStyle(.white)
                .padding(10).frame(maxWidth: .infinity, alignment: .leading)
                .background(Paint.of(.late), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                .padding(.bottom, 10)
        }
        Button {
            if let id = story.focus, let c = lib.copies.first(where: { $0.id == id }) { showing = c }
        } label: {
            ZStack {
                Circle().fill(.white.opacity(0.10)).frame(width: orb * 1.13, height: orb * 1.13)
                CopiesRing(segments: lib.copies.map { .init(color: Paint.of($0), health: health($0)) }, size: orb, width: orb * 0.063)
                Circle().fill(RadialGradient(colors: [.white, Color(red: 0.90, green: 0.90, blue: 1.0)], center: UnitPoint(x: 0.35, y: 0.28), startRadius: 4, endRadius: orb * 0.6))
                    .frame(width: orb * 0.75, height: orb * 0.75)
                    .shadow(color: .black.opacity(0.28), radius: 18, y: 12)
                VStack(spacing: -6) {
                    HStack(alignment: .firstTextBaseline, spacing: 4) {
                        Text("\(story.fresh)").font(.system(size: orb * 0.30, weight: .bold, design: .rounded))
                            .contentTransition(.numericText())
                        Text("of \(story.total)").font(.system(size: orb * 0.10, weight: .semibold, design: .rounded)).opacity(0.55)
                    }
                    Text("copies fresh").font(.subheadline.weight(.semibold)).opacity(0.6)
                }
                .foregroundStyle(Color(red: 0.22, green: 0.18, blue: 0.50))
            }
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(story.fresh) of \(story.total) copies fresh")
        .accessibilityIdentifier("overview-headline")
        .padding(.top, 6)

        Text(story.title).font(.title.weight(.bold)).foregroundStyle(.white)
            .multilineTextAlignment(.center).padding(.top, 18)
            .accessibilityIdentifier("overview-title")
        Text(story.sentence).font(.callout.weight(.medium)).foregroundStyle(.white.opacity(0.9))
            .multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true)
            .padding(.top, 3).padding(.horizontal, 8)

        let skipped = done || running ? nil : Rules.skip(lib, month: month)
        let afterSkip = Rules.monthKey(next) == month ? Rules.nextSession(after: next, day: lib.settings.sessionDay, hour: lib.settings.sessionHour) : next
        Group {
            if let skipped {
                // 17: a skipped month is not nagged about.
                Button { nav.go(.session) } label: {
                    Label("Skipped: \(skipped.reason) · next \(afterSkip.formatted(.dateTime.day().month(.wide)))", systemImage: "forward.end.fill")
                        .font(.subheadline.weight(.semibold)).foregroundStyle(.white)
                        .padding(.vertical, 11).frame(maxWidth: .infinity).glass(radius: 24)
                        .contentShape(Capsule())
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("overview-session-skipped")
            } else if done && !running {
                Label("This month's session is done · next \(next.formatted(.dateTime.day().month(.wide)))", systemImage: "checkmark.circle.fill")
                    .font(.subheadline.weight(.semibold)).foregroundStyle(.white)
                    .padding(.vertical, 11).frame(maxWidth: .infinity).glass(radius: 24)
                    .accessibilityIdentifier("overview-session-done")
            } else {
                MainButton(running ? "Go on with the session" : "Start this month's session", symbol: "play.fill", color: Paint.session, key: .cmdReturn) { nav.go(.session) }
                    .accessibilityIdentifier("overview-start-session")
            }
        }
        .frame(maxWidth: 340)
        .padding(.top, 20)
    }

    // MARK: The copies

    private func tiles(columns: Int, big: Bool) -> some View {
        let copies = store.library.copies
        return LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 7), count: max(columns, 1)), spacing: 7) {
            ForEach(Array(copies.enumerated()), id: \.element.id) { i, copy in
                Button { showing = copy } label: {
                    tile(copy, big: big)
                        .overlay(alignment: .topLeading) { if i < 9 { KeyHint("\(i + 1)").padding(7) } }
                }
                    .buttonStyle(.plain)
                    .key(i < 9 ? .plain(Character("\(i + 1)")) : nil)
                    .accessibilityIdentifier("copy-tile-\(copy.kind.rawValue)")
            }
        }
    }

    private func tile(_ copy: BackupCopy, big: Bool) -> some View {
        let h = health(copy)
        let disc: CGFloat = big ? 58 : 46
        return VStack(spacing: 5) {
            ZStack {
                Circle().fill(.white.opacity(0.95)).frame(width: disc, height: disc)
                Image(systemName: Paint.symbol(copy)).font(.system(size: disc * 0.42, weight: .semibold)).foregroundStyle(Paint.of(copy))
                Image(systemName: h.symbol).font(.system(size: disc * 0.36, weight: .bold))
                    .symbolRenderingMode(.palette).foregroundStyle(.white, Paint.of(h))
                    .background(Circle().fill(.white).padding(1))
                    .offset(x: disc * 0.37, y: -disc * 0.37)
            }
            Text(copy.name).font(big ? .subheadline.weight(.semibold) : .caption.weight(.semibold))
                .lineLimit(2, reservesSpace: !big).multilineTextAlignment(.center).minimumScaleFactor(0.8)
            Text(blind(copy) ? "Can't check" : AgeWords.line(copy, now: store.now)).font(big ? .footnote.weight(.medium) : .caption2.weight(.medium)).opacity(0.85)
                .lineLimit(1).minimumScaleFactor(0.7)
        }
        .foregroundStyle(.white)
        .padding(.vertical, big ? 14 : 9).padding(.horizontal, 3).frame(maxWidth: .infinity, minHeight: big ? 0 : 108, alignment: .top)
        .glass(lit: h != .good)
        .contentShape(Rectangle())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(copy.name), \(AgeWords.line(copy, now: store.now)), \(h.word)")
    }

    // MARK: Also waiting

    @ViewBuilder private var waiting: some View {
        let items = TodayStory.alsoWaiting(store.library, now: store.now)
        if !items.isEmpty {
            VStack(alignment: .leading, spacing: 10) {
                Text("Also waiting for you").font(.subheadline.weight(.semibold)).foregroundStyle(.white.opacity(0.85))
                ForEach(items) { item in
                    Button { if let s = item.opens { nav.go(s) } } label: {
                        HStack(spacing: 10) {
                            IconTile(item.symbol, color: item.color, size: 32)
                            VStack(alignment: .leading, spacing: 1) {
                                Text(item.title).font(.subheadline.weight(.semibold))
                                Text(item.detail).font(.footnote).opacity(0.85).fixedSize(horizontal: false, vertical: true).multilineTextAlignment(.leading)
                            }
                            Spacer(minLength: 0)
                            if item.opens != nil { Image(systemName: "chevron.right").font(.footnote.weight(.bold)).opacity(0.6) }
                        }
                        .foregroundStyle(.white)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("waiting-\(item.id)")
                }
            }
            .padding(14).frame(maxWidth: .infinity, alignment: .leading).glass(radius: 20)
            .accessibilityIdentifier("overview-care")
        }
    }

    private var footer: some View {
        VStack(spacing: 10) {
            if !store.practice { PracticeStart(onGlass: true).frame(maxWidth: 320) }
            checkedLine
        }
    }

    private var checkedLine: some View {
        Group {
            if let report = store.library.macReport {
                Label("Checked by \(report.macName), \(Rules.ageText(report.reportedAt, now: store.now).lowercased())", systemImage: "desktopcomputer")
            } else {
                Label("Open the app on the Mac once so it can check the disks.", systemImage: "desktopcomputer")
            }
        }
        .font(.footnote).foregroundStyle(.white.opacity(0.75))
        .frame(maxWidth: .infinity, alignment: .center)
    }
}

/// The words on the first page. Kind, plain, and never more than the evidence allows.
struct TodayStory {
    var fresh: Int
    var total: Int
    var title: String
    var sentence: String
    var focus: UUID?

    struct Waiting: Identifiable { var id: String; var title: String; var detail: String; var symbol: String; var color: Color; var opens: Screen? }

    static func make(_ lib: Library, now: Date, blind: (BackupCopy) -> Bool) -> TodayStory {
        let head = Rules.headline(lib, now: now)
        let total = lib.copies.count
        let fresh = lib.copies.filter { $0.setUp && !blind($0) && Rules.status(of: $0, now: now).health == .good }.count
        let focus = head.focus.flatMap { id in lib.copies.first { $0.id == id } }
        if total == 0 { return TodayStory(fresh: 0, total: 0, title: "Welcome", sentence: "Add your first copy to begin.", focus: nil) }
        if !lib.copies.contains(where: { $0.setUp && $0.lastBackup != nil }) {
            return TodayStory(fresh: 0, total: total, title: "Let's set things up", sentence: "Tap a copy and tell the app about it. One at a time is fine.", focus: lib.copies.first?.id)
        }
        if head.health == .good && fresh == total {
            return TodayStory(fresh: fresh, total: total, title: "All fresh and proven", sentence: "Nothing to do today.", focus: nil)
        }
        let missing = total - fresh
        if head.health == .good {
            return TodayStory(fresh: fresh, total: total, title: "Nearly there", sentence: "The Mac cannot check one copy just now. Open the app on the Mac.", focus: nil)
        }
        let title = missing == 0 ? "All copies are fresh" : (missing == 1 ? "Nearly there" : "\(missing) copies need you")
        if let focus {
            let s = Rules.status(of: focus, now: now)
            return TodayStory(fresh: fresh, total: total, title: title, sentence: s.action ?? head.subtitle, focus: focus.id)
        }
        return TodayStory(fresh: fresh, total: total, title: title, sentence: head.subtitle + ".", focus: nil)
    }

    /// Where a care item leads (0.6: the Mac checks open Copies, the photos forecast opens Photos).
    static func opens(_ id: String) -> Screen? {
        if id == "photos-full" { return .photos }
        if id == "drill" || id == "letter" { return .rescue }
        if id == "access" || id == "ssd" || id == "filevault" || id.hasPrefix("silent-") || id.hasPrefix("full-") { return .disks }
        return nil
    }

    /// Things beside the copies. Empty when all is well: then the page stays quiet.
    static func alsoWaiting(_ lib: Library, now: Date) -> [Waiting] {
        var out: [Waiting] = []
        guard lib.copies.contains(where: { $0.setUp && $0.lastBackup != nil }) else { return out }
        let restore = Rules.restoreStatus(lib, now: now)
        if restore.health != .good, let a = restore.action {
            out.append(Waiting(id: "restore", title: "Bring one file back", detail: a, symbol: "arrow.uturn.backward", color: Paint.restore, opens: .session))
        }
        let photos = Rules.photosStatus(lib, now: now)
        if photos.health != .good, let a = photos.action {
            out.append(Waiting(id: "photos", title: "Photos export", detail: a, symbol: "photo.stack.fill", color: Paint.photos, opens: .photos))
        }
        for item in Rules.careItems(lib, now: now) {
            out.append(Waiting(id: item.id, title: item.title, detail: item.detail, symbol: item.symbol, color: Paint.care, opens: Self.opens(item.id)))
        }
        if let box = Rules.boxWaiting(lib, now: now) {
            out.append(Waiting(id: box.id, title: box.title, detail: box.detail, symbol: box.symbol, color: Paint.box, opens: .box))
        }
        return out
    }
}

/// One copy, opened from its tile: its instrument, the plain facts, and what to do.
struct CopyDetailView: View {
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) private var dismiss
    var copyID: UUID
    @State private var editing: BackupCopy?

    var body: some View {
        NavigationStack {
            ScrollView {
                if let copy = store.library.copies.first(where: { $0.id == copyID }) {
                    let status = Rules.status(of: copy, now: store.now)
                    let blind = copy.tool == .timeMachine && copy.evidence == .app && store.library.macReport?.canReadTimeMachine == false
                    let words = AgeWords.parts(copy, now: store.now)
                    let limit = Limits.for(copy.kind)
                    VStack(spacing: 14) {
                        VStack(spacing: 10) {
                            AgeDial(days: copy.setUp ? copy.lastBackup.map { store.now.timeIntervalSince($0) / 86_400 } : nil, limit: Double(limit.good),
                                    health: blind ? .unknown : status.health, big: words.big, unit: words.unit, size: 170)
                            Text(copy.setUp && copy.lastBackup != nil ? "since the last backup · may be up to \(limit.good) days" : "This copy has no backup date yet")
                                .font(.footnote).foregroundStyle(.secondary)
                            StatusPill(blind ? .unknown : status.health, text: blind ? "Can't check now" : status.health.word)
                            if let action = status.action { ActionLine(action, color: Paint.of(status.health == .unknown ? .unknown : status.health)) }
                        }
                        .padding(16).frame(maxWidth: .infinity).panel()
                        .accessibilityIdentifier("copy-detail-dial")

                        Card("The facts", symbol: "list.bullet.rectangle.fill", color: Paint.of(copy)) {
                            FactRow(symbol: Paint.symbol(copy), color: Paint.of(copy), name: "What it is", value: "\(copy.kind.word) · \(copy.tool.word)")
                            FactRow(symbol: copy.place == .home ? "house.fill" : (copy.place == .work ? "building.2.fill" : "globe"), color: Paint.of(copy), name: "Where it is", value: copy.place.word)
                            if copy.setUp {
                                FactRow(symbol: blind ? "questionmark" : (copy.evidence == .app ? "checkmark.seal.fill" : "hand.raised.fill"), color: blind ? Paint.of(.unknown) : Paint.of(copy), name: "Who says so", value: blind ? "Can't check now" : copy.evidence.word)
                            }
                            if copy.kind != .internet {
                                FactRow(symbol: "cable.connector", color: Paint.of(copy), name: "Last plugged in", value: copy.lastSeen.map { Rules.ageText($0, now: store.now) } ?? "Not known")
                                FactRow(symbol: "chart.pie.fill", color: Paint.of(copy), name: "Free space", value: CopiesView.size(copy.freeBytes))
                            }
                        }
                        MainButton("Change this copy", symbol: "pencil", color: Paint.of(copy), key: .cmd("e")) { editing = copy }
                            .accessibilityIdentifier("copy-detail-edit")
                    }
                    .pagePadding()
                    .frame(maxWidth: 520).frame(maxWidth: .infinity)
                    .navigationTitle(copy.name)
                }
            }
            .backdrop()
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(.hidden, for: .navigationBar)
            .toolbarColorScheme(.dark, for: .navigationBar)
            #endif
            .toolbar {
                ToolbarItem(placement: .confirmationAction) { Button { dismiss() } label: { KeyedWord("Done", "esc") }.keyboardShortcut(.cancelAction).tint(.white).fontWeight(.semibold).accessibilityIdentifier("copy-detail-done") }
            }
            .sheet(item: $editing) { CopyEditView(copy: $0, isNew: false) }
        }
        .onAppear { store.practiced("copy") }
        #if os(macOS)
        .frame(minWidth: 460, minHeight: 600)
        #endif
    }
}
