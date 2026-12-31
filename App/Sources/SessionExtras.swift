import SwiftUI
import AVFoundation
import EventKit
import BackupCore
#if os(iOS)
import ActivityKit
#endif

// MARK: 11 Steps read aloud

/// Reads a step's title and detail aloud. Lives only while the Session page shows: leaving the page stops it.
@MainActor final class StepVoice: ObservableObject {
    private let synth = AVSpeechSynthesizer()
    func say(_ step: SessionStep) {
        stop()
        let u = AVSpeechUtterance(string: step.title + ". " + step.detail)
        u.voice = AVSpeechSynthesisVoice(language: "en-GB")
        synth.speak(u)
    }
    func stop() { if synth.isSpeaking { synth.stopSpeaking(at: .immediate) } }
}

// MARK: 19 Lock Screen live session (iPhone)

/// Starts, updates and ends the Live Activity. Never in practice or pictures (the caller passes nil then).
@MainActor enum SessionLive {
    static func show(month: String, state: (number: Int, total: Int, title: String, symbol: String)?) {
        #if os(iOS)
        guard let state else { end(); return }
        let content = ActivityContent(state: SessionActivityAttributes.ContentState(number: state.number, total: state.total, title: state.title, symbol: state.symbol), staleDate: nil)
        let running = Activity<SessionActivityAttributes>.activities
        if let a = running.first(where: { $0.attributes.month == month }) {
            Task { await a.update(content) }
            for other in running where other.id != a.id { Task { await other.end(nil, dismissalPolicy: .immediate) } }
        } else {
            for other in running { Task { await other.end(nil, dismissalPolicy: .immediate) } }
            guard ActivityAuthorizationInfo().areActivitiesEnabled else { return }
            _ = try? Activity.request(attributes: SessionActivityAttributes(month: month), content: content, pushType: nil)
        }
        #endif
    }

    static func end() {
        #if os(iOS)
        for a in Activity<SessionActivityAttributes>.activities { Task { await a.end(nil, dismissalPolicy: .immediate) } }
        #endif
    }
}

// MARK: 18 The session in the calendar

/// Puts one repeating monthly event "Backup session" in the calendar.
/// 0.6.4: whether it is there is kept in the SHARED library (synced by iCloud), so a second device never adds it again.
/// This device also keeps the event's own id, so it can move the event later without searching.
@MainActor final class SessionCalendar: ObservableObject {
    static let idKey = "calendarEventID"
    static let slotKey = "calendarEventSlot"   // before 0.6.4: this device only
    @Published var message: String?
    @Published var busy = false

    static var deviceName: String {
        #if os(macOS)
        return "the Mac"   // not Host.current(): it can block the main thread for seconds
        #else
        return UIDevice.current.userInterfaceIdiom == .pad ? "the iPad" : "the iPhone"
        #endif
    }

    func state(_ store: Store) -> CalendarState { Rules.calendarState(store.library.calendar, settings: store.library.settings) }

    /// A device that added the event before 0.6.4 says so once in the shared library.
    func shareOldMark(_ store: Store) {
        guard !store.isSample, store.library.calendar == nil, let old = UserDefaults.standard.string(forKey: Self.slotKey) else { return }
        let parts = old.split(separator: "-").compactMap { Int($0) }
        guard parts.count == 2 else { return }
        // Oldest possible time: a real mark from another device (made since 0.6.4) always wins the merge.
        store.update { $0.calendar = CalendarMark(day: parts[0], hour: parts[1], device: Self.deviceName, at: .distantPast) }
    }

    private func remember(_ event: EKEvent, _ store: Store) {
        let s = store.library.settings
        UserDefaults.standard.set(event.eventIdentifier, forKey: Self.idKey)
        UserDefaults.standard.set("\(s.sessionDay)-\(s.sessionHour)", forKey: Self.slotKey)
        store.update { $0.calendar = CalendarMark(day: s.sessionDay, hour: s.sessionHour, device: Self.deviceName, at: store.now) }
    }

    private func fill(_ event: EKEvent, _ s: AppSettings, now: Date) {
        let start = Rules.nextSession(after: now, day: s.sessionDay, hour: s.sessionHour)
        event.title = "Backup session"
        event.startDate = start
        event.endDate = start.addingTimeInterval(3_600)
        event.notes = "AMS Backup Manager: about 20 minutes, plus waiting for the disks."
        event.url = URL(string: "amsbackup://session")
        for r in event.recurrenceRules ?? [] { event.removeRecurrenceRule(r) }
        event.addRecurrenceRule(EKRecurrenceRule(recurrenceWith: .monthly, interval: 1, daysOfTheWeek: nil,
                                                 daysOfTheMonth: [NSNumber(value: s.sessionDay)], monthsOfTheYear: nil,
                                                 weeksOfTheYear: nil, daysOfTheYear: nil, setPositions: nil, end: nil))
        for a in event.alarms ?? [] { event.removeAlarm(a) }
        event.addAlarm(EKAlarm(relativeOffset: 0))
    }

    /// Adds the event. Only asks to write, never to read the calendar. Refuses when another device already added it.
    /// `again`: the shared mark says it is there, but Update found no event (removed in Calendar), so a fresh one is added.
    func add(store: Store, again: Bool = false) async {
        guard !store.isSample else { message = "Not in the practice round: your calendar is not touched."; return }
        if !again, let mark = store.library.calendar {
            message = "Already in your calendar, added on \(mark.device). Your devices share one calendar, so it is not added again."
            return
        }
        busy = true; defer { busy = false }
        let es = EKEventStore()
        let granted = (try? await es.requestWriteOnlyAccessToEvents()) ?? false
        guard granted else { message = "The app may not write to your calendar. Allow it in Settings, Privacy, Calendars."; return }
        guard let cal = es.defaultCalendarForNewEvents else { message = "No calendar to write to. Add one in the Calendar app."; return }
        let event = EKEvent(eventStore: es)
        event.calendar = cal
        fill(event, store.library.settings, now: store.now)
        do {
            try es.save(event, span: .futureEvents)
            remember(event, store)
            message = "In your calendar: every month on day \(store.library.settings.sessionDay) at \(String(format: "%02d:00", store.library.settings.sessionHour))."
        } catch {
            message = "Could not add it: \(error.localizedDescription)"
        }
    }

    /// Finds the app's own event: by the id this device kept, else by its title and link (an event added on another device).
    private func find(_ es: EKEventStore, now: Date) -> EKEvent? {
        if let id = UserDefaults.standard.string(forKey: Self.idKey), let e = es.event(withIdentifier: id) { return e }
        let from = now.addingTimeInterval(-40 * 86_400), to = now.addingTimeInterval(70 * 86_400)
        let found = es.events(matching: es.predicateForEvents(withStart: from, end: to, calendars: nil))
            .filter { $0.title == "Backup session" && $0.url?.absoluteString == "amsbackup://session" }
        return found.first { $0.hasRecurrenceRules } ?? found.first
    }

    /// Moves the event to the new day and hour. Needs to find it, so it asks to see the calendar; refused = says so.
    func update(store: Store) async {
        guard !store.isSample else { message = "Not in the practice round: your calendar is not touched."; return }
        busy = true; defer { busy = false }
        let es = EKEventStore()
        let granted = (try? await es.requestFullAccessToEvents()) ?? false
        let s = store.library.settings
        guard granted else {
            message = "To move it, the app must see your calendar. Or move \"Backup session\" in Calendar to day \(s.sessionDay) at \(String(format: "%02d:00", s.sessionHour))."
            return
        }
        guard let event = find(es, now: store.now) else {
            // Not found anywhere (removed in Calendar): add a fresh one; its newer mark replaces the old one on all devices.
            // (The mark is never set to nil: the merge would bring the other copy's old mark back.)
            UserDefaults.standard.removeObject(forKey: Self.idKey)
            await add(store: store, again: true)
            return
        }
        fill(event, s, now: store.now)
        do {
            try es.save(event, span: .futureEvents)
            remember(event, store)
            message = "Calendar updated: every month on day \(s.sessionDay) at \(String(format: "%02d:00", s.sessionHour))."
        } catch {
            message = "Could not update it: \(error.localizedDescription)"
        }
    }
}

/// The calendar panel on the Session page.
struct CalendarCard: View {
    @EnvironmentObject var store: Store
    @StateObject private var cal = SessionCalendar()
    var body: some View {
        let s = store.library.settings
        let when = "Day \(s.sessionDay) of each month at \(String(format: "%02d:00", s.sessionHour))"
        Card("Your calendar", symbol: "calendar.badge.plus", color: Paint.session) {
            switch cal.state(store) {
            case .notAdded:
                Text(when + ", one hour, with an alert.").font(.footnote).foregroundStyle(.subtle)
                QuietButton("Put it in my calendar", symbol: "calendar.badge.plus", color: Paint.session, key: .cmd("d")) {
                    Task { await cal.add(store: store) }
                }
                .disabled(cal.busy)
                .accessibilityIdentifier("session-calendar-add")
            case .changed:
                Text("The day or hour changed. Your calendar still has the old time.").font(.footnote).foregroundStyle(.subtle)
                QuietButton("Update calendar", symbol: "arrow.triangle.2.circlepath", color: Paint.session, key: .cmd("d")) {
                    Task { await cal.update(store: store) }
                }
                .disabled(cal.busy)
                .accessibilityIdentifier("session-calendar-update")
            case .upToDate:
                Label("In your calendar, added on \(store.library.calendar?.device ?? "this device"): " + when.lowercased(), systemImage: "checkmark")
                    .font(.footnote).foregroundStyle(.subtle)
                    .accessibilityIdentifier("session-calendar-done")
                QuietButton("Not there any more? Check it", symbol: "magnifyingglass", color: Paint.session, key: .cmd("d")) {
                    Task { await cal.update(store: store) }
                }
                .disabled(cal.busy)
                .accessibilityIdentifier("session-calendar-check")
            }
            if let m = cal.message {
                Text(m).font(.footnote.weight(.medium)).fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier("session-calendar-message")
            }
        }
        .onAppear { cal.shareOldMark(store) }
    }
}

// MARK: 15 The year strip

/// Twelve months: done = tick, skipped = skip sign (tap for the reason), missed = empty, future = faint.
struct YearStrip: View {
    @EnvironmentObject var store: Store
    @State private var picked: String?
    private static let letters = ["J", "F", "M", "A", "M", "J", "J", "A", "S", "O", "N", "D"]
    private static let names = ["January", "February", "March", "April", "May", "June", "July", "August", "September", "October", "November", "December"]

    var body: some View {
        let year = Rules.calendar.component(.year, from: store.now)
        let cells = Rules.yearMonths(store.library, year: year, now: store.now)
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("This year").font(.subheadline.weight(.semibold)).foregroundStyle(.white.opacity(0.92))
                Spacer()
                Text(Rules.yearCountText(cells)).font(.footnote.weight(.semibold)).foregroundStyle(.white)
                    .accessibilityIdentifier("session-year-count")
            }
            HStack(spacing: 4) {
                ForEach(cells) { cell in
                    Button { picked = picked == cell.id ? nil : cell.id } label: {
                        VStack(spacing: 3) {
                            mark(cell.state)
                                .frame(width: 22, height: 22)
                            Text(Self.letters[cell.month - 1]).font(.caption2.weight(.semibold))
                                .foregroundStyle(.white.opacity(cell.state == .future ? 0.85 : 1))
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 5)
                        .background(picked == cell.id ? Color.white.opacity(0.18) : .clear, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("\(Self.names[cell.month - 1]): \(words(cell.state))")
                    .accessibilityIdentifier("session-year-\(cell.id)")
                }
            }
            if let id = picked, let cell = cells.first(where: { $0.id == id }) {
                Text("\(Self.names[cell.month - 1]): \(words(cell.state))")
                    .font(.footnote.weight(.medium)).foregroundStyle(.white)
                    .accessibilityIdentifier("session-year-picked")
            }
        }
        .padding(12)
        .glass(radius: 16)
    }

    @ViewBuilder private func mark(_ s: MonthState) -> some View {
        switch s {
        case .done: Image(systemName: "checkmark.circle.fill").font(.system(size: 20)).foregroundStyle(.white)
        case .skipped: Image(systemName: "forward.end.circle.fill").font(.system(size: 20)).foregroundStyle(.white.opacity(0.9))
        case .missed: Circle().strokeBorder(.white.opacity(0.75), lineWidth: 1.6)
        case .open: Circle().strokeBorder(.white, style: StrokeStyle(lineWidth: 1.6, dash: [2.5, 2.5]))
        case .future: Circle().fill(.white.opacity(0.14))
        }
    }

    private func words(_ s: MonthState) -> String {
        switch s {
        case .done: return "session done"
        case .skipped(let reason): return "skipped · \(reason)"
        case .missed: return "no session"
        case .open: return "this month, still open"
        case .future: return "still to come"
        }
    }
}

// MARK: 17 Skip a month

struct SkipSheet: View {
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) private var dismiss
    var month: String
    @State private var reason = Rules.skipReasons[0]
    @State private var other = ""

    private var finalReason: String {
        reason == "Other" ? other.trimmingCharacters(in: .whitespacesAndNewlines) : reason
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Picker("Why", selection: $reason) {
                        ForEach(Rules.skipReasons + ["Other"], id: \.self) { Text($0).tag($0) }
                    }
                    .pickerStyle(.inline)
                    .labelsHidden()
                    .accessibilityIdentifier("skip-reason")
                    if reason == "Other" {
                        TextField("Your reason", text: $other)
                            .textFieldStyle(.seen).multilineTextAlignment(.leading)
                            .accessibilityIdentifier("skip-other")
                    }
                } header: {
                    Text("Why this month is left out")
                } footer: {
                    Text("The reminders for this month stop. Next month's session comes as usual.")
                }
            }
            .navigationTitle("Skip this month")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button { dismiss() } label: { KeyedWord("Cancel", "esc") }.keyboardShortcut(.cancelAction) }
                ToolbarItem(placement: .confirmationAction) {
                    Button {
                        let skip = SessionSkip(month: month, reason: finalReason, at: store.now)
                        store.update { $0.skips.append(skip) }
                        Reminders.plan(store: store)
                        dismiss()
                    } label: { KeyedWord("Save", "⌘S") }
                    .keyboardShortcut("s", modifiers: .command)
                    .disabled(finalReason.isEmpty)
                    .accessibilityIdentifier("skip-save")
                }
            }
        }
        #if os(macOS)
        .frame(minWidth: 420, minHeight: 320)
        #endif
    }
}

// MARK: 48 The yearly review

struct YearReviewView: View {
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) private var dismiss
    var year: Int

    var body: some View {
        let r = Rules.yearReview(store.library, year: year)
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    Card("\(String(year)) in backups", symbol: "sparkles", color: Paint.session) {
                        FactRow(symbol: "checkmark.circle.fill", color: Paint.session, name: "Sessions done", value: "\(r.sessionsDone) of 12")
                        FactRow(symbol: "arrow.uturn.backward.circle.fill", color: Paint.restore, name: "Restore tests passed",
                                value: "\(r.restorePassed) · \(r.restoreCompared) compared")
                        FactRow(symbol: "photo.fill", color: Paint.photos, name: "Photo exports", value: "\(r.photoExports)")
                        FactRow(symbol: "forward.end.circle.fill", color: Paint.settings, name: "Months skipped", value: "\(r.monthsSkipped)")
                        FactRow(symbol: "externaldrive.fill.badge.minus", color: Paint.disks, name: "Disks retired", value: "\(r.disksRetired)")
                        FactRow(symbol: "hourglass", color: Paint.care, name: "Longest time between sessions",
                                value: r.longestGapDays.map { "\($0) days" } ?? "Not known yet")
                        Text("Compared = checked by the app. The other restore tests are your word.")
                            .font(.footnote).foregroundStyle(.subtle)
                    }
                    .accessibilityIdentifier("year-review")
                    ShareLink(item: Rules.yearReviewText(r)) {
                        Label("Share", systemImage: "square.and.arrow.up")
                            .font(.body.weight(.semibold)).foregroundStyle(.white)
                            .padding(.horizontal, 16).padding(.vertical, 12).frame(maxWidth: .infinity)
                            .background(Readable.fill(Paint.session), in: Capsule())
                            .contentShape(Capsule())
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("year-review-share")
                }
                .pagePadding()
                .frame(maxWidth: 560).frame(maxWidth: .infinity)
            }
            .backdrop()
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(.hidden, for: .navigationBar)
            .toolbarColorScheme(.dark, for: .navigationBar)
            #endif
            .navigationTitle("Your year")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button { dismiss() } label: { KeyedWord("Done", "esc") }.sheetDoneTint().keyboardShortcut(.cancelAction)
                        .accessibilityIdentifier("year-review-done")
                }
            }
        }
        #if os(macOS)
        .frame(minWidth: 440, minHeight: 420)
        #endif
    }
}
