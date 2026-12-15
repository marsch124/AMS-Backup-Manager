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
    @State private var internetStart = false
    @State private var awaySheet = false
    /// "2 more" opens the rest of Also waiting (0.7).
    @State private var allWaiting = false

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
                            VStack(spacing: 0) { hero() }.frame(width: min(geo.size.width * 0.46, 400))
                            VStack(spacing: 14) { tiles(columns: geo.size.width > 900 ? 3 : 2, big: true); waiting; footer }.frame(maxWidth: 520)
                        }
                        .padding(.top, 26)
                    } else {
                        VStack(spacing: 0) {
                            hero()
                            Spacer().frame(height: 16)
                            tiles(columns: 2, big: false)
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
        .defaultScrollAnchor(ProcessInfo.processInfo.arguments.contains("-scrollend") ? .bottom : .top)
        .sheet(item: $showing) { CopyDetailView(copyID: $0.id) }
        .sheet(isPresented: $internetStart) { InternetStartSheet() }
        .sheet(isPresented: $awaySheet) { AwaySheet() }
        #if DEBUG
        .onAppear {
            DebugSheet.open("internet") { internetStart = true }
            if ProcessInfo.processInfo.arguments.contains("-allWaiting") { allWaiting = true }
            // The late copy if there is one: it shows the most signs.
            let pick = { store.library.copies.first { health($0) == .late } ?? store.library.copies.first }
            DebugSheet.open("copy") { showing = pick() }
            DebugSheet.open("copyedit") { showing = pick() }
        }
        #endif
    }

    // MARK: The instrument

    @ViewBuilder private func hero() -> some View {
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
        // 0.6.1: words instead of a ring — one verdict, how many copies are fresh, and the one thing to do.
        // 0.7: one rule for Today, the widget and the menu bar; the newest copy older than his limit is never Safe.
        let verdict = Rules.todayVerdict(lib, now: store.now)
        let loss = Rules.lossLine(lib, now: store.now)
        let ready = story.total > 0 && lib.copies.contains { $0.setUp && $0.lastBackup != nil }
        Button {
            if let id = story.focus, let c = lib.copies.first(where: { $0.id == id }) { open(c) }
        } label: {
            HStack(alignment: .top, spacing: 14) {
                Image(systemName: ready ? (verdict.health == .good ? "checkmark.shield.fill" : "exclamationmark.shield.fill") : "shield.lefthalf.filled")
                    .font(.system(size: 30, weight: .semibold))
                    .symbolRenderingMode(.palette).foregroundStyle(.white, ready ? Paint.of(verdict.health) : Paint.overview)
                    .frame(width: 54, height: 54)
                    .background(Circle().fill(.white.opacity(0.95)))
                VStack(alignment: .leading, spacing: 2) {
                    Text(ready ? verdict.word : story.title).font(.title.weight(.bold))
                        .accessibilityIdentifier("overview-title")
                    if ready {
                        Text("\(story.fresh) of \(story.total) copies fresh").font(.headline).opacity(0.9)
                            .contentTransition(.numericText())
                        // B3: If the Mac died now — one figure, shown nowhere else beside it.
                        VStack(alignment: .leading, spacing: 0) {
                            Text("If the Mac died now").font(.caption.weight(.bold)).textCase(.uppercase).opacity(0.85)
                            Text(loss.text).font(.subheadline.weight(.semibold))
                                .fixedSize(horizontal: false, vertical: true).multilineTextAlignment(.leading)
                        }
                        .padding(.top, 4)
                        .accessibilityElement(children: .combine)
                        .accessibilityIdentifier("overview-loss-line")
                    }
                    Text(story.sentence).font(.callout.weight(.medium)).opacity(0.9)
                        .fixedSize(horizontal: false, vertical: true).multilineTextAlignment(.leading)
                        .padding(.top, 2)
                }
                Spacer(minLength: 0)
                if story.focus != nil { Image(systemName: "chevron.right").font(.footnote.weight(.bold)).opacity(0.85).padding(.top, 8) }
            }
            .foregroundStyle(.white)
            .padding(16).frame(maxWidth: .infinity, alignment: .leading)
            .background(ready ? Readable.fill(Paint.of(verdict.health)).opacity(0.78) : .white.opacity(0.14), in: RoundedRectangle(cornerRadius: 22, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous).strokeBorder(.white.opacity(0.35), lineWidth: 1))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("overview-headline")
        .padding(.top, 6)

        if let away = Rules.awaySentence(lib, now: store.now) {
            Button { awaySheet = true } label: {
                HStack(alignment: .top, spacing: 10) {
                    IconTile("airplane", color: Paint.away, size: 32)
                    Text(away).font(.subheadline.weight(.semibold)).foregroundStyle(.white)
                        .fixedSize(horizontal: false, vertical: true).multilineTextAlignment(.leading)
                    Spacer(minLength: 0)
                    Image(systemName: "chevron.right").font(.footnote.weight(.bold)).foregroundStyle(.white).opacity(0.85).padding(.top, 6)
                }
                .padding(12).frame(maxWidth: .infinity, alignment: .leading).glass(radius: 18)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .padding(.top, 10)
            .accessibilityIdentifier("overview-away")
        }
        let skipped = done || running ? nil : Rules.skip(lib, month: month)
        let awayPlan = Rules.isAway(lib, now: store.now) ? lib.away : nil
        let afterSkip = Rules.monthKey(next) == month ? Rules.nextSession(after: next, day: lib.settings.sessionDay, hour: lib.settings.sessionHour) : next
        Group {
            if let awayPlan, !running, !done {
                // B2: while away the session waits for the evening he is back.
                let back = Rules.returnEvening(awayPlan, hour: lib.settings.sessionHour)
                Button { nav.go(.session) } label: {
                    Label("First session: \(back.formatted(.dateTime.weekday(.wide).day().month(.wide))), \(back.formatted(date: .omitted, time: .shortened))", systemImage: "airplane.arrival")
                        .font(.subheadline.weight(.semibold)).foregroundStyle(.white)
                        .padding(.vertical, 11).padding(.horizontal, 12).frame(maxWidth: .infinity).glass(radius: 24)
                        .contentShape(Capsule())
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("overview-session-away")
            } else if let skipped {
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

    /// B1: the internet copy that is not set up opens its guided start; every other copy its dial.
    private func open(_ copy: BackupCopy) {
        if copy.kind == .internet && !copy.setUp { internetStart = true } else { showing = copy }
    }

    private func tiles(columns: Int, big: Bool) -> some View {
        let copies = store.library.copies
        return LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 7, alignment: .top), count: max(columns, 1)), spacing: 7) {
            ForEach(Array(copies.enumerated()), id: \.element.id) { i, copy in
                Button { open(copy) } label: {
                    tile(copy, big: big)
                        .overlay(alignment: .bottomTrailing) { if i < 9 { KeyHint("\(i + 1)").padding(7) } }
                }
                    .buttonStyle(.plain)
                    .key(i < 9 ? .plain(Character("\(i + 1)")) : nil)
                    .accessibilityIdentifier("copy-tile-\(copy.kind.rawValue)")
            }
        }
    }

    /// 0.6.1: a small card per copy — its sign and age on top, its name below; a late copy gets a red edge and says what to do.
    private func tile(_ copy: BackupCopy, big: Bool) -> some View {
        let h = health(copy)
        let action = h == .good || blind(copy) ? nil : Rules.status(of: copy, now: store.now).action
        return VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 6) {
                Image(systemName: Paint.symbol(copy)).font(.system(size: 17, weight: .semibold)).foregroundStyle(Readable.iconFill(Paint.of(copy)))
                    .frame(width: 30, height: 30).background(Circle().fill(.white.opacity(0.95)))
                Spacer(minLength: 2)
                Label(blind(copy) ? "Can't check" : AgeWords.line(copy, now: store.now), systemImage: h.symbol)
                    .font(.caption.weight(.bold)).lineLimit(1).minimumScaleFactor(0.7)
                    .padding(.horizontal, 7).padding(.vertical, 3)
                    .background(Capsule().fill(h == .good ? Color.black.opacity(0.16) : Readable.fill(Paint.of(h))))
            }
            Text(copy.name).font(.subheadline.weight(.semibold)).lineLimit(2).minimumScaleFactor(0.8)
            if let action { Text(action).font(.caption.weight(.medium)).lineLimit(3).fixedSize(horizontal: false, vertical: true) }
        }
        .foregroundStyle(.white)
        .padding(10).frame(maxWidth: .infinity, alignment: .topLeading)
        .glass(lit: h != .good)
        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(h == .late ? Paint.of(.late) : .clear, lineWidth: 2))
        .contentShape(Rectangle())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(copy.name), \(blind(copy) ? "Can't check" : AgeWords.line(copy, now: store.now)), \(h.word)")
    }

    // MARK: Also waiting

    @ViewBuilder private var waiting: some View {
        let all = TodayStory.alsoWaiting(store.library, now: store.now)
        // B9: the three most urgent; "2 more" opens the rest.
        let split = Rules.waitingSplit(all.map(\.id))
        let order = split.top + (allWaiting ? split.more : [])
        let items = order.compactMap { id in all.first { $0.id == id } }
        if !items.isEmpty {
            VStack(alignment: .leading, spacing: 10) {
                Text("Also waiting for you").font(.subheadline.weight(.semibold)).foregroundStyle(.white.opacity(0.92))
                ForEach(items) { item in
                    Button { if let s = item.opens { nav.go(s) } } label: {
                        HStack(spacing: 10) {
                            IconTile(item.symbol, color: item.color, size: 32)
                            VStack(alignment: .leading, spacing: 1) {
                                Text(item.title).font(.subheadline.weight(.semibold))
                                Text(item.detail).font(.footnote).opacity(0.92).fixedSize(horizontal: false, vertical: true).multilineTextAlignment(.leading)
                            }
                            Spacer(minLength: 0)
                            if item.opens != nil { Image(systemName: "chevron.right").font(.footnote.weight(.bold)).opacity(0.85) }
                        }
                        .foregroundStyle(.white)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("waiting-\(item.id)")
                }
                if !split.more.isEmpty {
                    Button { withAnimation(.snappy) { allWaiting.toggle() } } label: {
                        Label(allWaiting ? "Show the three most urgent" : "\(split.more.count) more", systemImage: allWaiting ? "chevron.up" : "chevron.down")
                            .font(.subheadline.weight(.semibold)).foregroundStyle(.white)
                            .padding(.vertical, 4).contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("waiting-more")
                }
            }
            .padding(14).frame(maxWidth: .infinity, alignment: .leading).glass(radius: 20)
            .accessibilityIdentifier("overview-care")
        }
    }

    private var footer: some View {
        VStack(spacing: 10) {
            if !store.practice { TripButtons().frame(maxWidth: 420) }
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
        .font(.footnote).foregroundStyle(.white.opacity(0.92))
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
    @State private var internetStart = false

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
                                .font(.footnote).foregroundStyle(.subtle)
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
                        if copy.kind == .internet && !copy.setUp {
                            MainButton("Start it, step by step", symbol: "list.number", color: Paint.of(copy), key: .cmdReturn) { internetStart = true }
                                .accessibilityIdentifier("copy-detail-internet-start")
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
                ToolbarItem(placement: .confirmationAction) { Button { dismiss() } label: { KeyedWord("Done", "esc") }.keyboardShortcut(.cancelAction).sheetDoneTint().fontWeight(.semibold).accessibilityIdentifier("copy-detail-done") }
            }
            .sheet(item: $editing) { CopyEditView(copy: $0, isNew: false) }
            .sheet(isPresented: $internetStart) { InternetStartSheet() }
        }
        .onAppear {
            store.practiced("copy")
            #if DEBUG
            DebugSheet.open("copyedit") { editing = store.library.copies.first { $0.id == copyID } }
            #endif
        }
        #if os(macOS)
        .frame(minWidth: 460, minHeight: 600)
        #endif
    }
}
