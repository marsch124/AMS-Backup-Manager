import SwiftUI
import BackupCore
import CryptoKit

/// The monthly session: a pilot's checklist, one step at a time.
/// Before: a card with the month, the step count, the step bar and why. Running: the bar fills step by step and one panel shows the step at hand.
/// Finished: the bar is full and the card says when the next session is.
struct SessionView: View {
    @EnvironmentObject var store: Store
    @EnvironmentObject var nav: Nav
    @Environment(\.openURL) private var openURL
    #if os(macOS)
    @EnvironmentObject var probe: MacProbe
    #endif
    @State private var sheet: SessionSheet?
    @State private var changing: SessionStep?
    /// 11: reads each step aloud while this page shows.
    @StateObject private var voice = StepVoice()
    @State private var practiceNote: String?

    enum SessionSheet: String, Identifiable { case restore, photos, tell, skip, review, questions; var id: String { rawValue } }

    private var month: String { Rules.monthKey(store.now) }
    private var record: SessionRecord? { store.library.sessions.last { $0.month == month } }
    /// A running session keeps the list it started with.
    private var steps: [SessionStep] {
        if let r = record, r.finishedAt == nil, let kept = r.steps { return kept }
        return Rules.sessionSteps(store.library, now: store.now)
    }
    private func newRecord() -> SessionRecord {
        SessionRecord(month: month, startedAt: store.now, steps: Rules.sessionSteps(store.library, now: store.now))
    }

    var body: some View {
        GeometryReader { geo in
            let wide = geo.size.width > 640
            ScrollView {
                Group {
                    if let record, record.finishedAt == nil {
                        running(record, wide: wide, width: geo.size.width)
                    } else if let record, let finished = record.finishedAt {
                        finishedPage(record, finished, wide: wide, width: geo.size.width)
                    } else if let skip = Rules.skip(store.library, month: month) {
                        skippedPage(skip, wide: wide, width: geo.size.width)
                    } else {
                        startPage(wide: wide, width: geo.size.width)
                    }
                }
                .pagePadding()
                .padding(.top, wide ? 18 : 4)
                .frame(maxWidth: .infinity)
            }
        }
        .sheet(item: $sheet) { which in
            switch which {
            case .restore: RestoreSheet { mark("restore", done: true) }
            case .photos: PhotoExportSheet { mark("photos", done: true) }
            case .tell: TellSheet { mark("tell", done: true); store.update { lib in
                if let i = lib.sessions.lastIndex(where: { $0.month == month }) { lib.sessions[i].annaTold = true } } }
            case .skip: SkipSheet(month: month)
            case .review: YearReviewView(year: reviewYear ?? Rules.calendar.component(.year, from: store.now))
            case .questions:
                // The questions due now; if none is left (answered elsewhere meanwhile), the step is simply done.
                QuestionsSheet(keys: Rules.dueQuestions(store.library, now: store.now)) { mark("questions", done: true) }
            }
        }
        // 11 and 19: the step at hand is read aloud and shown on the Lock Screen; both stop when the page goes.
        .onAppear { follow(nil) }
        .onChange(of: liveKey) { old, _ in follow(old) }
        .onChange(of: store.library.settings.readAloud) { _, on in if on { sayCurrent() } else { voice.stop() } }
        .onDisappear { voice.stop(); SessionLive.end() }
        .confirmationDialog(changing?.title ?? "", isPresented: Binding(get: { changing != nil }, set: { if !$0 { changing = nil } }), titleVisibility: .visible) {
            if let step = changing {
                Button(record?.later.contains(step.id) == true ? "Do it now" : "Not done after all") { unmark(step.id) }
                Button("Cancel", role: .cancel) { }
            }
        }
        #if DEBUG
        .onAppear(perform: pictureState)
        #endif
    }

    // MARK: The step at hand (voice, Lock Screen)

    /// The running session's step at hand; nil when no session runs or every step is handled.
    private var currentStep: SessionStep? {
        guard let r = record, r.finishedAt == nil else { return nil }
        return steps.first { !r.done.contains($0.id) && !r.later.contains($0.id) }
    }

    /// Changes whenever the Lock Screen card must change: "step|number|total", or "" when no session runs.
    private var liveKey: String {
        guard let r = record, r.finishedAt == nil else { return "" }
        let all = steps
        let handled = all.filter { r.done.contains($0.id) || r.later.contains($0.id) }.count
        return "\(currentStep?.id ?? "end")|\(handled)|\(all.count)"
    }

    private func follow(_ oldKey: String?) {
        let newStep = liveKey.split(separator: "|").first.map(String.init)
        let oldStep = oldKey?.split(separator: "|").first.map(String.init)
        if newStep != oldStep || oldKey == nil { sayCurrent() }
        // Practice and pictures: no Lock Screen card.
        guard !store.isSample, let r = record, r.finishedAt == nil else { SessionLive.end(); return }
        let all = steps
        let handled = all.filter { r.done.contains($0.id) || r.later.contains($0.id) }.count
        if let step = currentStep {
            SessionLive.show(month: month, state: (handled + 1, all.count, step.title, step.symbol))
        } else {
            SessionLive.show(month: month, state: (all.count + 1, all.count, "Finish the session", "flag.checkered"))
        }
    }

    private func sayCurrent() {
        guard store.library.settings.readAloud, let step = currentStep else { voice.stop(); return }
        voice.say(step)
    }

    private var reviewYear: Int? {
        #if DEBUG
        if store.isSample, ProcessInfo.processInfo.arguments.contains("-yearReview") { return 2026 }
        #endif
        return Rules.reviewYear(now: store.now)
    }

    /// The year strip, the yearly review card and the calendar: shown under the start, finished and skipped pages.
    @ViewBuilder private func yearParts() -> some View {
        YearStrip()
        if let y = reviewYear {
            Button { sheet = .review } label: {
                HStack(spacing: 10) {
                    IconTile("sparkles", color: Paint.session, size: 34)
                    VStack(alignment: .leading, spacing: 1) {
                        Text("\(String(y)) in backups").font(.subheadline.weight(.semibold))
                        Text("Your year: sessions, tests, exports.").font(.footnote).foregroundStyle(.subtle)
                    }
                    Spacer(minLength: 4)
                    KeyHint("⌘Y", onColour: false)
                    Image(systemName: "chevron.right").font(.footnote.weight(.semibold)).foregroundStyle(.subtle)
                }
                .padding(12).frame(maxWidth: .infinity, alignment: .leading).panel(radius: 16)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .keyboardShortcut("y", modifiers: .command)
            .accessibilityIdentifier("session-year-review")
        }
        CalendarCard()
    }

    /// Two or more months skipped in a row: one calm care line.
    @ViewBuilder private var skipCare: some View {
        let n = Rules.skipsInARow(store.library, now: store.now)
        if n >= 2 {
            Label(n == 2 ? "Two months skipped. The copies grow older." : "\(n) months skipped. The copies grow older.",
                  systemImage: "calendar.badge.exclamationmark")
                .font(.subheadline.weight(.semibold)).partColor(Paint.care)
                .padding(12).frame(maxWidth: .infinity, alignment: .leading).panel(radius: 16)
                .accessibilityIdentifier("session-skip-care")
        }
    }

    // MARK: Two layouts: hero above the rest on the iPhone, hero beside the rest on a wide page

    @ViewBuilder private func layout<Hero: View, Rest: View>(wide: Bool, @ViewBuilder hero: () -> Hero, @ViewBuilder rest: () -> Rest) -> some View {
        if wide {
            HStack(alignment: .top, spacing: 28) {
                VStack(spacing: 0) { hero() }.frame(width: 320)
                VStack(alignment: .leading, spacing: 12) { rest() }.frame(maxWidth: 440)
            }
            .frame(maxWidth: .infinity)
        } else {
            VStack(spacing: 0) {
                hero()
                VStack(alignment: .leading, spacing: 12) { rest() }.padding(.top, 22)
            }
            .frame(maxWidth: 560)
        }
    }

    private var monthTitle: String { "\(store.now.formatted(.dateTime.month(.wide))) session" }

    // MARK: Before starting

    private func startPage(wide: Bool, width: CGFloat) -> some View {
        let all = steps
        return layout(wide: wide) {
            let catchUp = Rules.needsCatchUp(store.library, now: store.now)
            StepBarCard(title: catchUp ? "Catch-up session" : monthTitle, count: "\(all.count) steps", marks: all.map { _ in .todo },
                        why: Rules.sessionWhy(all),
                        note: catchUp ? "A copy is more than \(Rules.catchUpDays) days old. Start in the evening: the slow disks go first and may run for hours."
                                      : "About 20 minutes, plus waiting for the disks.")
                .accessibilityIdentifier(catchUp ? "session-catch-up" : "session-card")
            if let plan = store.library.away, Rules.isAway(store.library, now: store.now) {
                let back = Rules.returnEvening(plan, hour: store.library.settings.sessionHour)
                Label("You are away. The first session is the evening you are back: \(back.formatted(.dateTime.weekday(.wide).day().month(.wide))), \(back.formatted(date: .omitted, time: .shortened)).",
                      systemImage: "airplane.arrival")
                    .font(.subheadline.weight(.semibold)).foregroundStyle(.white)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(12).frame(maxWidth: .infinity, alignment: .leading).glass(radius: 16)
                    .padding(.top, 10)
                    .accessibilityIdentifier("session-away")
            }
            MainButton("Start session", symbol: "play.fill", color: Paint.session, key: .cmdReturn) {
                let r = newRecord(); store.update { $0.sessions.append(r) }
                store.practiced("session")
            }
            .accessibilityIdentifier("session-start")
            .frame(maxWidth: 320)
            .padding(.top, 14)
            Button { sheet = .skip } label: {
                Label("Skip this month", systemImage: "forward.end").font(.footnote.weight(.semibold))
                    .foregroundStyle(.white.opacity(0.95)).padding(.vertical, 6).padding(.horizontal, 12)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .padding(.top, 8)
            .accessibilityIdentifier("session-skip")
        } rest: {
            skipCare
            Text("The steps").font(.subheadline.weight(.semibold)).foregroundStyle(.white.opacity(0.92))
                .padding(.leading, 4)
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 7), GridItem(.flexible(), spacing: 7)], spacing: 7) {
                ForEach(Array(all.enumerated()), id: \.element.id) { i, step in
                    HStack(spacing: 8) {
                        Text("\(i + 1)").font(.caption.weight(.bold)).opacity(0.85).frame(width: 14)
                        Image(systemName: step.symbol).font(.body.weight(.semibold)).frame(width: 24)
                        Text(step.title).font(.footnote.weight(.semibold))
                            .lineLimit(3).fixedSize(horizontal: false, vertical: true)
                        Spacer(minLength: 0)
                    }
                    .foregroundStyle(.white)
                    .padding(.horizontal, 10).padding(.vertical, 8)
                    .frame(maxWidth: .infinity, minHeight: 52, alignment: .leading)
                    .glass(radius: 14)
                    .accessibilityElement(children: .combine)
                }
            }
            yearParts()
        }
    }

    // MARK: Skipped (17)

    private func skippedPage(_ skip: SessionSkip, wide: Bool, width: CGFloat) -> some View {
        let s = store.library.settings
        var next = Rules.nextSession(after: store.now, day: s.sessionDay, hour: s.sessionHour)
        if Rules.monthKey(next) == month { next = Rules.nextSession(after: next, day: s.sessionDay, hour: s.sessionHour) }
        return layout(wide: wide) {
            StepBarCard(title: "Skipped: \(skip.reason)", count: "", marks: [],
                        why: "No reminders this month.", note: "Next session \(next.formatted(.dateTime.weekday(.wide).day().month(.wide))).")
                .accessibilityIdentifier("session-skipped")
            QuietButton("Do the session after all", symbol: "play.fill", color: .white, onGlass: true) {
                store.update { lib in
                    let gone = lib.skips.filter { $0.month == month }.map(\.id)
                    lib.removed.append(contentsOf: gone)
                    lib.skips.removeAll { $0.month == month }
                }
                Reminders.plan(store: store)
            }
            .frame(maxWidth: 320)
            .padding(.top, 18)
            .accessibilityIdentifier("session-unskip")
        } rest: {
            skipCare
            yearParts()
        }
    }

    // MARK: Running

    private func running(_ record: SessionRecord, wide: Bool, width: CGFloat) -> some View {
        let all = steps
        let handled = all.filter { record.done.contains($0.id) || record.later.contains($0.id) }
        let current = all.first { !record.done.contains($0.id) && !record.later.contains($0.id) }
        let after = current.flatMap { c in all.drop { $0.id != c.id }.dropFirst().first { !record.done.contains($0.id) && !record.later.contains($0.id) } }
        let marks: [StepMark] = all.map { s in
            // B13: three kinds only — done, now, to do (a put-off step is still to do).
            record.done.contains(s.id) ? .done : (s.id == current?.id ? .now : .todo)
        }
        let number = min(handled.count + 1, all.count)
        return layout(wide: wide) {
            StepBarCard(title: monthTitle, count: current == nil ? "All \(all.count) handled" : "Step \(number) of \(all.count)", marks: marks,
                        why: Rules.sessionWhy(all), note: progressWords(record, all))
                .accessibilityElement(children: .combine)
                .accessibilityValue("\(handled.count) of \(all.count) handled")
                .accessibilityIdentifier("session-progress")
        } rest: {
            let back = Rules.previousStep(all, record: record)
            Group {
                if let step = current {
                    stepPanel(step, next: after, back: back)
                    howToPanel(step)
                } else {
                    finishPanel(record, back: back)
                }
            }
            // 0.6.1: swipe right to go back a step and do it again.
            .simultaneousGesture(DragGesture(minimumDistance: 30).onEnded { g in
                if g.translation.width > 90, abs(g.translation.height) < 60, let back { goBack(to: back) }
            })
            if !handled.isEmpty { handledStrip(handled, record) }
        }
    }

    private func progressWords(_ record: SessionRecord, _ all: [SessionStep]) -> String {
        // Count only this session's own steps, so the words always agree with the step bar above.
        let d = all.filter { record.done.contains($0.id) }.count, l = all.filter { record.later.contains($0.id) }.count
        if d + l == 0 { return "Take your time. One step at a time." }
        let doneWords = d == 1 ? "1 step done" : "\(d) steps done"
        return l == 0 ? "\(doneWords). Going well." : "\(doneWords), \(l) put off for later."
    }

    /// Takes the step before back, so it is the step at hand again (0.6.1). Its earlier answer is undone, not its dates.
    private func goBack(to step: SessionStep) {
        withAnimation(.snappy) { unmark(step.id) }
    }

    private func backButton(_ back: SessionStep?) -> some View {
        Group {
            if let back {
                Button { goBack(to: back) } label: {
                    HStack(spacing: 5) {
                        Label("Back a step", systemImage: "chevron.backward")
                        KeyHint("⌘[", onColour: false)
                    }
                    .font(.footnote.weight(.semibold)).partColor(Paint.session)
                }
                .buttonStyle(.plain)
                .keyboardShortcut("[", modifiers: .command)
                .accessibilityLabel("Back a step: \(back.title)")
                .accessibilityIdentifier("session-back")
                Text("or swipe right").font(.footnote).foregroundStyle(.subtle)
            }
        }
    }

    private func stepPanel(_ step: SessionStep, next: SessionStep?, back: SessionStep?) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .top, spacing: 14) {
                IconTile(step.symbol, color: Paint.session, size: 54)
                VStack(alignment: .leading, spacing: 4) {
                    Text("Now").font(.footnote.weight(.semibold)).partColor(Paint.session)
                    Text(step.title).font(.title3.weight(.bold)).fixedSize(horizontal: false, vertical: true)
                    Text(step.detail).font(.subheadline).foregroundStyle(.subtle).fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 0)
            }
            VStack(spacing: 8) {
                MainButton(doneWord(step), symbol: doneSymbol(step), color: Paint.session, key: .cmdReturn) { act(step) }
                    .accessibilityIdentifier("session-done")
                QuietButton("Later", symbol: "clock", color: Paint.session, key: .cmd("l")) { mark(step.id, done: false) }
                    .accessibilityIdentifier("session-later")
            }
            HStack(spacing: 10) {
                Image(systemName: "speaker.wave.2.fill").partColor(Paint.session).frame(width: 22)
                Toggle("Read aloud", isOn: Binding(
                    get: { store.library.settings.readAloud },
                    set: { on in store.update { $0.settings.readAloud = on; $0.settings.updatedAt = store.now } }))
                    .toggleStyle(.switch).tint(Paint.session)
                    .font(.subheadline)
                    .accessibilityIdentifier("session-read-aloud")
                if store.library.settings.readAloud {
                    Button { voice.say(step) } label: {
                        HStack(spacing: 5) { Label("Say it again", systemImage: "arrow.counterclockwise"); KeyHint("⌘G", onColour: false) }
                            .font(.footnote.weight(.semibold)).partColor(Paint.session)
                            .padding(.horizontal, 10).padding(.vertical, 6)
                            .background(Color.primary.opacity(0.07), in: Capsule())
                    }
                    .buttonStyle(.plain)
                    .keyboardShortcut("g", modifiers: .command)
                    .accessibilityIdentifier("session-say-again")
                }
            }
            if next != nil || back != nil { Divider() }
            if let next {
                Label("Then: \(next.title)", systemImage: "arrow.down")
                    .font(.footnote).foregroundStyle(.subtle)
            }
            if back != nil { HStack(spacing: 8) { backButton(back); Spacer(minLength: 0) } }
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .panel()
    }

    /// "How to do it": a few numbered lines under the step (0.6, his wish from the iPad practice round). Shown in practice too.
    private func howToPanel(_ step: SessionStep) -> some View {
        let help = StepHelpRules.help(for: step, in: store.library)
        return VStack(alignment: .leading, spacing: 10) {
            Label("How to do it", systemImage: "list.number")
                .font(.headline).partColor(Paint.session)
            ForEach(Array(help.lines.enumerated()), id: \.offset) { i, line in
                HStack(alignment: .firstTextBaseline, spacing: 10) {
                    Text("\(i + 1)").font(.footnote.weight(.bold)).foregroundStyle(.white)
                        .frame(width: 22, height: 22).background(Readable.fill(Paint.session), in: Circle())
                    Text(line).font(.subheadline).fixedSize(horizontal: false, vertical: true)
                    Spacer(minLength: 0)
                }
            }
            if let stuck = help.ifStuck {
                HStack(alignment: .firstTextBaseline, spacing: 10) {
                    Image(systemName: "wrench.adjustable.fill").partColor(Paint.session).frame(width: 22)
                    Text(stuck).font(.footnote).foregroundStyle(.subtle).fixedSize(horizontal: false, vertical: true)
                }
                .padding(.top, 2)
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .panel()
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("session-howto")
    }

    private func finishPanel(_ record: SessionRecord, back: SessionStep?) -> some View {
        // Count only this session's own steps, so a stale id can never make "6 of 5".
        let total = steps.count
        let doneCount = steps.filter { record.done.contains($0.id) }.count
        let putOff = steps.filter { record.later.contains($0.id) }
        return VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .top, spacing: 14) {
                IconTile("flag.checkered", color: Paint.session, size: 54)
                VStack(alignment: .leading, spacing: 4) {
                    // 0.6.1: never "all handled" when some were only put off; say how many were done.
                    Text(putOff.isEmpty ? "All \(total) steps done" : "\(doneCount) of \(total) done, \(putOff.count) put off")
                        .font(.title3.weight(.bold))
                        .accessibilityIdentifier("session-finish-title")
                    Text(putOff.isEmpty ? "Finish the session and the app plans the next one."
                                        : "Do them now, or finish: what you put off waits on Today until the next session.")
                        .font(.subheadline).foregroundStyle(.subtle).fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 0)
            }
            ForEach(putOff) { step in
                Button { withAnimation(.snappy) { unmark(step.id) } } label: {
                    HStack(spacing: 10) {
                        Image(systemName: "clock.fill").partColor(Paint.session).frame(width: 22)
                        Text(step.title).font(.subheadline.weight(.medium)).foregroundStyle(.primary)
                        Spacer(minLength: 4)
                        Text("Do it now").font(.footnote.weight(.semibold)).partColor(Paint.session)
                        Image(systemName: "chevron.right").font(.footnote.weight(.semibold)).partColor(Paint.session)
                    }
                    .padding(.vertical, 4).contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("session-doNow-\(step.id)")
            }
            MainButton("Finish session", symbol: "flag.checkered", color: Paint.session, key: .cmdReturn) {
                store.update { lib in
                    if let i = lib.sessions.lastIndex(where: { $0.month == month }) { lib.sessions[i].finishedAt = store.now }
                }
                SessionLive.end()
                Reminders.plan(store: store)
            }
            .accessibilityIdentifier("session-finish")
            if back != nil { HStack(spacing: 8) { backButton(back); Spacer(minLength: 0) } }
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .panel()
    }

    /// The steps already handled, small and quiet. A tap lets you change one.
    private func handledStrip(_ handled: [SessionStep], _ record: SessionRecord) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Handled · tap one to change it").font(.footnote.weight(.semibold)).foregroundStyle(.white.opacity(0.92))
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 150), spacing: 6, alignment: .leading)], alignment: .leading, spacing: 6) {
                ForEach(handled) { step in
                    let later = record.later.contains(step.id)
                    Button { changing = step } label: {
                        HStack(spacing: 6) {
                            Image(systemName: later ? "clock.fill" : "checkmark.circle.fill")
                                .foregroundStyle(.white.opacity(later ? 0.8 : 1))
                                .brightness(later ? 0.12 : 0)
                            Text(step.title).lineLimit(1).truncationMode(.tail)
                            Spacer(minLength: 0)
                        }
                        .font(.footnote.weight(.medium)).foregroundStyle(.white)
                        .padding(.horizontal, 10).padding(.vertical, 7)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .glass(radius: 12)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("\(step.title), \(later ? "put off" : "done")")
                    .accessibilityIdentifier("session-handled-\(step.id)")
                }
            }
        }
    }

    // MARK: Finished

    private func finishedPage(_ record: SessionRecord, _ finished: Date, wide: Bool, width: CGFloat) -> some View {
        let next = Rules.nextSession(after: store.now, day: store.library.settings.sessionDay, hour: store.library.settings.sessionHour)
        // The bar follows the record's own steps in order when it kept them; older records fall back to their two lists.
        let kept = (record.steps ?? []).filter { record.done.contains($0.id) || record.later.contains($0.id) }
        let marks: [StepMark] = kept.isEmpty
            ? Array(repeating: .done, count: record.done.count) + Array(repeating: .todo, count: record.later.count)
            : kept.map { record.done.contains($0.id) ? .done : .todo }
        let doneCount = marks.filter { $0 == .done }.count
        let titles = (record.steps ?? [])
        let putOff = record.later.map { id in titles.first { $0.id == id }?.title ?? id }
        let partner = store.realSettings.partnerName
        return layout(wide: wide) {
            StepBarCard(title: "Done for \(store.now.formatted(.dateTime.month(.wide)))", count: "\(doneCount) of \(marks.count) done", marks: marks.isEmpty ? [.done] : marks,
                        why: Rules.sessionWhy(record.steps ?? steps), note: "Next session \(next.formatted(.dateTime.weekday(.wide).day().month(.wide))) at \(next.formatted(date: .omitted, time: .shortened)).")
                .accessibilityIdentifier("session-done-card")
            MainButton("Put next in PARAGON", symbol: "tray.and.arrow.down.fill", color: Paint.paragon, key: .cmd("p")) {
                if store.isSample { practiceNote = "Not in the practice round: PARAGON is not opened."; return }
                if let url = Rules.paragonLink(text: Rules.paragonSessionText(next)) { openURL(url) }
            }
            .accessibilityIdentifier("session-paragon")
            .frame(maxWidth: 320)
            .padding(.top, 18)
        } rest: {
            Card("This session", symbol: "checklist", color: Paint.session) {
                FactRow(symbol: "flag.checkered", color: Paint.session, name: "Finished", value: finished.formatted(date: .abbreviated, time: .shortened))
                FactRow(symbol: "checkmark", color: Paint.session, name: "Steps done", value: "\(doneCount) of \(marks.count)")
                FactRow(symbol: "message.fill", color: Paint.partner, name: "\(partner) told", value: record.annaTold ? "Yes" : "Not yet")
                if !record.annaTold {
                    QuietButton("Write the message to \(partner)", symbol: "message.fill", color: Paint.partner, key: .cmd("t")) { sheet = .tell }
                        .accessibilityIdentifier("session-tell")
                }
                // 16: a short summary into PARAGON's Inbox. PARAGON itself is never touched: the link only opens it.
                QuietButton("Note it in PARAGON", symbol: "note.text.badge.plus", color: Paint.paragon, key: .cmd("j")) {
                    if store.isSample { practiceNote = "Not in the practice round: PARAGON is not opened."; return }
                    if let url = Rules.paragonLink(text: Rules.sessionSummary(store.library, session: record, now: store.now)) { openURL(url) }
                }
                .accessibilityIdentifier("session-paragon-note")
                if let practiceNote { Text(practiceNote).font(.footnote).foregroundStyle(.subtle) }
            }
            if !putOff.isEmpty {
                Card("Put off for later", symbol: "clock.fill", color: Paint.session) {
                    ForEach(putOff, id: \.self) { t in
                        Label(t, systemImage: "clock").font(.subheadline)
                    }
                    Text("They wait on Today until you do them.").font(.footnote).foregroundStyle(.subtle)
                }
            }
            QuietButton("Do the session again", symbol: "arrow.clockwise", color: .white, onGlass: true, key: .cmd("r")) {
                let r = newRecord(); store.update { $0.sessions.append(r) }
            }
            .accessibilityIdentifier("session-again")
            yearParts()
        }
    }

    // MARK: Actions

    private func doneWord(_ step: SessionStep) -> String {
        switch step.id {
        case "restore": return "Bring one file back"
        case "photos": return "Note the export"
        case "tell": return "Write the message"
        case "questions": return "Answer the questions"
        default: return "Done, next step"
        }
    }

    private func doneSymbol(_ step: SessionStep) -> String {
        switch step.id {
        case "restore": return "arrow.uturn.backward"
        case "photos": return "square.and.pencil"
        case "tell": return "message.fill"
        case "questions": return "hand.raised.fill"
        default: return "checkmark"
        }
    }

    private func act(_ step: SessionStep) {
        switch step.id {
        case "restore": sheet = .restore
        case "photos": sheet = .photos
        case "tell": sheet = .tell
        case "questions": sheet = .questions
        default:
            if step.id == "swap" {
                // The disk at home goes to work, the other one comes home.
                store.update { lib in
                    for i in lib.copies.indices where lib.copies[i].kind == .swapDisk && lib.copies[i].setUp {
                        lib.copies[i].place = lib.copies[i].place == .home ? .work : .home
                        lib.copies[i].updatedAt = store.now
                    }
                }
            } else if let id = step.copyID {
                #if os(macOS)
                probe.refresh()
                #endif
                store.update { lib in
                    guard let i = lib.copies.firstIndex(where: { $0.id == id }) else { return }
                    // A copy the Mac can check itself gets its date from the Mac only. For the others "Done" is your word.
                    let linked = lib.copies[i].tmDestinationID != nil || lib.copies[i].cccTaskName != nil
                    if !linked && lib.copies[i].evidence != .app {
                        lib.copies[i].lastBackup = store.now
                        lib.copies[i].evidence = .told
                        lib.copies[i].updatedAt = store.now
                    }
                }
            }
            mark(step.id, done: true)
        }
    }

    private func mark(_ id: String, done: Bool) {
        store.update { lib in
            guard let i = lib.sessions.lastIndex(where: { $0.month == month }) else { return }
            lib.sessions[i].done.removeAll { $0 == id }
            lib.sessions[i].later.removeAll { $0 == id }
            if done { lib.sessions[i].done.append(id) } else { lib.sessions[i].later.append(id) }
        }
        if !done { store.practiced("later") }
    }

    /// Takes a handled step back, so it is the step at hand again.
    private func unmark(_ id: String) {
        store.update { lib in
            guard let i = lib.sessions.lastIndex(where: { $0.month == month }) else { return }
            lib.sessions[i].done.removeAll { $0 == id }
            lib.sessions[i].later.removeAll { $0 == id }
        }
    }

    #if DEBUG
    /// Pictures only, with the invented sample: "-session-running" or "-session-finished".
    private func pictureState() {
        let args = ProcessInfo.processInfo.arguments
        guard store.isSample, record == nil else { return }
        let all = Rules.sessionSteps(store.library, now: store.now)
        guard all.count >= 3 else { return }
        if args.contains("-skipSheet") { DispatchQueue.main.async { sheet = .skip } }
        if args.contains("-yearReview") { DispatchQueue.main.async { sheet = .review } }
        for s in ["restore", "photos", "tell", "skip", "review", "questions"] { DebugSheet.open(s) { sheet = SessionSheet(rawValue: s) } }
        if args.contains("-session-skipped") {
            let skip = SessionSkip(month: month, reason: "Away", at: store.now)
            store.update { $0.skips.append(skip) }
            return
        }
        if args.contains("-session-running") {
            let r = SessionRecord(month: month, startedAt: store.now, done: [all[0].id, all[2].id], later: [all[1].id], steps: all)
            store.update { $0.sessions.append(r) }
        } else if args.contains("-session-finished") {
            let r = SessionRecord(month: month, startedAt: store.now, finishedAt: store.now,
                                  done: all.dropFirst().map(\.id), later: [all[0].id], annaTold: false, steps: all)
            store.update { $0.sessions.append(r) }
        }
    }
    #endif
}

/// 0.6.1: the session's card instead of a ring — the month, a count, one bar piece per step and why it is done.
/// 0.7: three kinds of piece — done = solid white, the step at hand = half lit and outlined, still to do (also put off) = faint.
struct StepBarCard: View {
    var title: String
    var count: String
    var marks: [StepMark]
    var why: String
    var note: String

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .firstTextBaseline) {
                Text(title).font(.title2.weight(.bold)).lineLimit(2).minimumScaleFactor(0.8)
                Spacer(minLength: 6)
                if !count.isEmpty { Text(count).font(.headline).opacity(0.9).contentTransition(.numericText()) }
            }
            HStack(spacing: 4) {
                ForEach(Array(marks.enumerated()), id: \.offset) { _, m in
                    piece(m).frame(height: 10).frame(maxWidth: .infinity)
                }
            }
            .accessibilityHidden(true)
            Label(why, systemImage: "lightbulb.fill").font(.subheadline.weight(.semibold))
                .fixedSize(horizontal: false, vertical: true)
            if !note.isEmpty { Text(note).font(.footnote).opacity(0.92).fixedSize(horizontal: false, vertical: true) }
        }
        .foregroundStyle(.white)
        .padding(16).frame(maxWidth: .infinity, alignment: .leading)
        .background(Readable.fill(Paint.session).opacity(0.78), in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous).strokeBorder(.white.opacity(0.35), lineWidth: 1))
    }

    @ViewBuilder private func piece(_ m: StepMark) -> some View {
        let shape = Capsule()
        switch m {
        case .done: shape.fill(.white)
        case .now: shape.fill(.white.opacity(0.5)).overlay(shape.strokeBorder(.white, lineWidth: 1.5))
        case .todo: shape.fill(.white.opacity(0.22))
        }
    }
}

/// The quiet second button: same shape as the main one, lower and without colour fill.
struct QuietButton: View {
    var title: String
    var symbol: String
    var color: Color
    var onGlass = false
    var key: Key?
    var action: () -> Void
    init(_ title: String, symbol: String, color: Color, onGlass: Bool = false, key: Key? = nil, action: @escaping () -> Void) {
        self.title = title; self.symbol = symbol; self.color = color; self.onGlass = onGlass; self.key = key; self.action = action
    }
    var body: some View {
        Button(action: action) {
            Group {
                if onGlass {
                    Label(title, systemImage: symbol).foregroundStyle(.white)
                        .padding(.horizontal, 14).padding(.vertical, 9).frame(maxWidth: .infinity)
                        .overlay(alignment: .trailing) { if let key { KeyHint(key.label).padding(.trailing, 10) } }
                        .glass(radius: 22)
                } else {
                    Label(title, systemImage: symbol).partColor(color)
                        .padding(.horizontal, 14).padding(.vertical, 9).frame(maxWidth: .infinity)
                        .overlay(alignment: .trailing) { if let key { KeyHint(key.label, onColour: false).padding(.trailing, 10) } }
                        .background(Color.primary.opacity(0.07), in: Capsule())
                }
            }
            .font(.subheadline.weight(.semibold))
            .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .key(key)
    }
}


/// The restore test: one file brought back and compared. The file's name is never kept.
struct RestoreSheet: View {
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) private var dismiss
    var onSaved: () -> Void
    @State private var copyID: UUID?
    @State private var original: URL?
    @State private var restored: URL?
    @State private var verdict: Bool?
    @State private var picking: Int?
    @State private var round = 0
    @State private var needCopy = false
    /// B6 (0.7): the file comes from the internet copy, downloaded from Backblaze's website.
    @State private var fromInternet = false
    private var internetCopy: BackupCopy? { store.library.copies.first { $0.kind == .internet && $0.setUp } }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    Picker("From", selection: $fromInternet) {
                        Text("From a disk").tag(false)
                        Text("From the internet copy").tag(true)
                    }
                    .pickerStyle(.segmented)
                    .labelsHidden()
                    .accessibilityIdentifier("restore-source")
                    .onChange(of: fromInternet) { _, net in copyID = net ? internetCopy?.id : nil; verdict = nil }
                    if fromInternet {
                        Card("Download one file from the internet copy", symbol: "cloud.fill", color: Paint.of(CopyKind.internet)) {
                            if internetCopy == nil {
                                Label("The internet copy is not set up yet: its tile on Today has the guided start.", systemImage: "questionmark.circle.fill")
                                    .font(.footnote.weight(.semibold)).partColor(Paint.of(Health.unknown))
                                    .accessibilityIdentifier("restore-internet-missing")
                            }
                            ForEach(Array(["Sign in at backblaze.com and choose View/Restore Files.",
                                           "Pick one file you know and download it.",
                                           Self.canCompare ? "Then choose both files below: the Mac compares them byte for byte."
                                                           : "Compare it with the original yourself: on the iPhone and iPad this is your word."].enumerated()), id: \.offset) { i, line in
                                HStack(alignment: .firstTextBaseline, spacing: 8) {
                                    Text("\(i + 1)").font(.footnote.weight(.bold)).foregroundStyle(.white)
                                        .frame(width: 22, height: 22).background(Readable.fill(Paint.of(CopyKind.internet)), in: Circle())
                                    Text(line).font(.subheadline).fixedSize(horizontal: false, vertical: true)
                                }
                            }
                        }
                        .accessibilityIdentifier("restore-internet-steps")
                    } else {
                        Card("Which copy did the file come from?", symbol: "externaldrive.fill", color: Paint.disks) {
                            Picker("Copy", selection: $copyID) {
                                Text("Choose").tag(UUID?.none)
                                ForEach(store.library.copies.filter { $0.setUp && $0.kind != .internet }) { Text($0.name).tag(UUID?.some($0.id)) }
                            }
                            .labelsHidden()
                            .accessibilityIdentifier("restore-copy")
                        }
                    }
                    #if os(macOS)
                    Card("Compare on this Mac", symbol: "equal.circle.fill", color: Paint.restore) {
                        Text("Bring a file back from the copy to the Desktop. Then choose both files: the one on the Mac and the one that came back.")
                            .font(.footnote).foregroundStyle(.subtle)
                        HStack(spacing: 6) {
                            MainButton(original == nil ? "File on the Mac" : "Mac file chosen", symbol: "doc.fill", color: Paint.restore) { picking = 0 }
                            MainButton(restored == nil ? "File that came back" : "Returned file chosen", symbol: "doc.badge.arrow.up.fill", color: Paint.restore) { picking = 1 }
                        }
                        if let verdict {
                            Label(verdict ? "The two files are the same. Proven." : "The two files differ. This copy needs a closer look.",
                                  systemImage: verdict ? "checkmark.circle.fill" : "xmark.circle.fill")
                                .font(.subheadline.weight(.semibold)).partColor(Paint.of(verdict ? .good : .late))
                                .accessibilityIdentifier("restore-verdict")
                        }
                    }
                    #endif
                    Card("Or say how it went", symbol: "hand.raised.fill", color: Paint.settings) {
                        // 0.6.2: the two buttons stay in full colour (they were faded to 45 %, white words at about 1.8 : 1).
                        // Without a chosen copy a tap says why instead of doing nothing.
                        HStack(spacing: 6) {
                            MainButton("It came back fine", symbol: "hand.thumbsup.fill", color: Paint.restore) {
                                if copyID == nil { needCopy = true } else { save(passed: true, compared: false) }
                            }
                                .accessibilityIdentifier("restore-fine")
                            MainButton("It did not work", symbol: "hand.thumbsdown.fill", color: Paint.settings) {
                                if copyID == nil { needCopy = true } else { save(passed: false, compared: false) }
                            }
                                .accessibilityIdentifier("restore-failed")
                        }
                        if copyID == nil && needCopy {
                            Label(fromInternet ? "Set up the internet copy first: its tile on Today has the guided start." : "Choose the copy first, at the top.", systemImage: "arrow.up.circle.fill")
                                .font(.footnote.weight(.semibold)).partColor(Paint.of(.late))
                                .accessibilityIdentifier("restore-need-copy")
                        } else {
                            Text(copyID == nil ? "Choose the copy first." : "Your word counts as amber, not green. Only a comparison on the Mac is proof.")
                                .font(.footnote).foregroundStyle(.subtle)
                        }
                    }
                }
                .pagePadding()
                .frame(maxWidth: 560).frame(maxWidth: .infinity)
            }
            .sheetBackdrop()
            .navigationTitle("Bring one file back")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button { dismiss() } label: { KeyedWord("Cancel", "esc") }.sheetDoneTint().keyboardShortcut(.cancelAction) }
                ToolbarItem(placement: .confirmationAction) {
                    Button { if let verdict { save(passed: verdict, compared: true) } } label: { KeyedWord("Save", "⌘S") }.sheetDoneTint().keyboardShortcut("s", modifiers: .command)
                        .disabled(verdict == nil || copyID == nil)
                }
            }
            .fileImporter(isPresented: Binding(get: { picking != nil }, set: { if !$0 { picking = nil } }), allowedContentTypes: [.item]) { result in
                if case .success(let url) = result {
                    if picking == 0 { original = url } else { restored = url }
                    compare()
                }
                picking = nil
            }
        }
        #if os(macOS)
        .frame(minWidth: 480, minHeight: 420)
        #endif
    }

    #if os(macOS)
    static let canCompare = true
    #else
    static let canCompare = false
    #endif

    private func compare() {
        guard let a = original, let b = restored else { return }
        verdict = nil
        round += 1
        let mine = round
        Task.detached {
            let same = Self.reallyTwoEqualFiles(a, b)
            // Only the newest comparison may answer.
            await MainActor.run { if mine == round { verdict = same } }
        }
    }

    /// Same contents, but truly two files: not one file chosen twice, not a link to itself, not empty.
    nonisolated static func reallyTwoEqualFiles(_ a: URL, _ b: URL) -> Bool {
        let sa = a.startAccessingSecurityScopedResource(), sb = b.startAccessingSecurityScopedResource()
        defer { if sa { a.stopAccessingSecurityScopedResource() }; if sb { b.stopAccessingSecurityScopedResource() } }
        let ra = a.resolvingSymlinksInPath(), rb = b.resolvingSymlinksInPath()
        guard ra.path != rb.path else { return false }
        let keys: Set<URLResourceKey> = [.fileResourceIdentifierKey, .fileSizeKey]
        guard let va = try? ra.resourceValues(forKeys: keys), let vb = try? rb.resourceValues(forKeys: keys),
              let size = va.fileSize, size > 0, size == vb.fileSize else { return false }
        if let ia = va.fileResourceIdentifier, let ib = vb.fileResourceIdentifier, ia.isEqual(ib) { return false }
        guard let ha = hash(ra), let hb = hash(rb) else { return false }
        return ha == hb
    }

    /// SHA-256 of a file, read in pieces so a big file does not fill the memory.
    nonisolated static func hash(_ url: URL) -> String? {
        let scoped = url.startAccessingSecurityScopedResource()
        defer { if scoped { url.stopAccessingSecurityScopedResource() } }
        guard let handle = try? FileHandle(forReadingFrom: url) else { return nil }
        defer { try? handle.close() }
        var hasher = SHA256()
        while let chunk = try? handle.read(upToCount: 1 << 20), !chunk.isEmpty { hasher.update(data: chunk) }
        return hasher.finalize().map { String(format: "%02x", $0) }.joined()
    }

    private func save(passed: Bool, compared: Bool) {
        store.update { $0.restoreTests.append(RestoreTest(date: store.now, copyID: copyID, passed: passed, compared: compared)) }
        onSaved()
        dismiss()
    }
}

struct PhotoExportSheet: View {
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) private var dismiss
    var onSaved: () -> Void
    @State private var date = Date()
    @State private var count = ""
    @State private var note = ""
    @State private var copyID: UUID?

    var body: some View {
        NavigationStack {
            Form {
                DatePicker("Exported on", selection: $date, displayedComponents: .date)
                TextField("How many photos and videos", text: $count)
                    .textFieldStyle(.seen).multilineTextAlignment(.leading)
                    #if os(iOS)
                    .keyboardType(.numberPad)
                    #endif
                    .accessibilityIdentifier("photos-count")
                Picker("To which disk", selection: $copyID) {
                    Text("Another disk").tag(UUID?.none)
                    ForEach(store.library.copies.filter { $0.kind != .internet }) { Text($0.name).tag(UUID?.some($0.id)) }
                }
                TextField("Note (optional)", text: $note, axis: .vertical)
                    .textFieldStyle(.seen).multilineTextAlignment(.leading)
                    .lineLimit(2...4)
                    .accessibilityIdentifier("photos-note")
            }
            .navigationTitle("Photo export")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button { dismiss() } label: { KeyedWord("Cancel", "esc") }.keyboardShortcut(.cancelAction) }
                ToolbarItem(placement: .confirmationAction) {
                    Button {
                        store.update { $0.photoExports.append(PhotoExport(date: date, itemCount: Int(count), copyID: copyID,
                                                                         note: note.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? nil : note.trimmingCharacters(in: .whitespacesAndNewlines))) }
                        store.practiced("photos")
                        onSaved(); dismiss()
                    } label: { KeyedWord("Save", "⌘S") }.keyboardShortcut("s", modifiers: .command)
                    .accessibilityIdentifier("photos-save")
                }
            }
            .onAppear { date = store.now }
        }
        #if os(macOS)
        .frame(minWidth: 420, minHeight: 260)
        #endif
    }
}

/// The message after a session. You send it yourself: the app only writes it.
struct TellSheet: View {
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    var onSent: () -> Void
    /// 0.6.1: the message can be changed before it goes. It starts as the app's words.
    @State private var text = ""
    @State private var started = false

    /// The app's words: after practice, a plain "it was practice" note, never the invented copies.
    private var appWords: String {
        store.practice ? Rules.practiceMessage(partner: store.realSettings.partnerName, now: Date())
                       : Rules.partnerMessage(store.library, now: store.now)
    }

    var body: some View {
        let partner = store.realSettings.partnerName
        let address = store.realSettings.partnerAddress.trimmingCharacters(in: .whitespaces)
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    Card("Message to \(partner)", symbol: "message.fill", color: Paint.partner) {
                        if store.practice {
                            Label("Practice: the message says it was only practice.", systemImage: "graduationcap.fill")
                                .font(.footnote.weight(.semibold)).partColor(Paint.practice)
                        }
                        TextEditor(text: $text)
                            .font(.body)
                            .frame(minHeight: 150)
                            .scrollContentBackground(.hidden)
                            .modifier(SeenBox())
                            .accessibilityIdentifier("tell-text")
                        HStack {
                            Text("Tap the words to change them.").font(.footnote).foregroundStyle(.subtle)
                            Spacer()
                            if text != appWords {
                                Button("Back to the app's words") { text = appWords }
                                    .font(.footnote.weight(.semibold)).partColor(Paint.partner).buttonStyle(.plain)
                                    .accessibilityIdentifier("tell-reset")
                            }
                        }
                    }
                    if !address.isEmpty, let url = Self.messageURL(to: address, body: text) {
                        MainButton("Open in Messages", symbol: "message.fill", color: Paint.partner, key: .cmdReturn) { openURL(url); onSent(); dismiss() }
                            .accessibilityIdentifier("tell-open")
                    }
                    ShareLink(item: text) {
                        Label("Send another way", systemImage: "square.and.arrow.up")
                            .font(.subheadline.weight(.semibold)).foregroundStyle(.white)
                            .padding(.horizontal, 14).padding(.vertical, 9).frame(maxWidth: .infinity)
                            .glass(radius: 22)
                            .contentShape(Capsule())
                    }
                    .buttonStyle(.plain)
                    if address.isEmpty {
                        Text("Add \(partner)'s number in Settings and one tap opens the ready message.")
                            .font(.footnote).foregroundStyle(.white.opacity(0.92))
                            .frame(maxWidth: .infinity)
                            .multilineTextAlignment(.center)
                    }
                }
                .pagePadding()
                .frame(maxWidth: 560).frame(maxWidth: .infinity)
            }
            .sheetBackdrop()
            .onAppear { if !started { text = appWords; started = true } }
            .navigationTitle("Tell \(partner)")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button { dismiss() } label: { KeyedWord("Cancel", "esc") }.sheetDoneTint().keyboardShortcut(.cancelAction) }
                ToolbarItem(placement: .confirmationAction) { Button { onSent(); dismiss() } label: { KeyedWord("Done", "⌘S") }.sheetDoneTint().keyboardShortcut("s", modifiers: .command).accessibilityIdentifier("tell-done") }
            }
        }
        #if os(macOS)
        .frame(minWidth: 440, minHeight: 320)
        #endif
    }

    static func messageURL(to address: String, body: String) -> URL? {
        var allowed = CharacterSet.urlQueryAllowed
        allowed.remove(charactersIn: "&=+?")
        guard let b = body.addingPercentEncoding(withAllowedCharacters: allowed),
              let a = address.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) else { return nil }
        return URL(string: "sms:\(a)&body=\(b)")
    }
}

private extension View {
    /// A sheet sits on the same colour backdrop as the pages, with a clear bar on top.
    func sheetBackdrop() -> some View {
        self.backdrop()
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(.hidden, for: .navigationBar)
            .toolbarColorScheme(.dark, for: .navigationBar)
            #endif
    }
}

/// How a step stands in the session's step bar.
enum StepMark { case done, now, todo }
