import SwiftUI
import BackupCore

/// Shown on every page while practising: says nothing is saved, lists five things to try, and ends the round.
struct PracticeBar: View {
    @EnvironmentObject var store: Store
    @EnvironmentObject var nav: Nav
    #if os(macOS)
    @EnvironmentObject var probe: MacProbe
    @State private var open = true
    private let endWord = "End practice"
    #else
    @State private var open = false          // the iPhone screen is small: folded until tapped
    private let endWord = "End"
    #endif

    private var done: Int { Store.practiceTasks.filter { store.practiceDone.contains($0.id) }.count }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 10) {
                Image(systemName: "graduationcap.fill").font(.title3)
                VStack(alignment: .leading, spacing: 0) {
                    Text("Practice round").font(.headline).lineLimit(1)
                    Text("Invented copies. Nothing is saved.").font(.caption).opacity(0.92).lineLimit(2)
                }
                Spacer(minLength: 6)
                Button { withAnimation(.snappy) { open.toggle() } } label: {
                    HStack(spacing: 4) {
                        Text("\(done)/\(Store.practiceTasks.count) tried").accessibilityIdentifier("practice-list-word")
                        Image(systemName: open ? "chevron.up" : "chevron.down")
                    }
                    .font(.subheadline.weight(.semibold)).fixedSize()
                    .padding(.horizontal, 10).padding(.vertical, 6)
                    .background(.white.opacity(0.14), in: Capsule())
                    .contentShape(Capsule())
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("practice-list-toggle")
                Button { withAnimation(.snappy) { store.endPractice(); nav.go(.overview) }
                    #if os(macOS)
                    probe.refresh()                      // a disk plugged in while practising is read now
                    Task { await probe.readBox() }
                    #endif
                } label: {
                    HStack(spacing: 6) {
                        Label(endWord, systemImage: "xmark.circle.fill").accessibilityIdentifier("practice-end-word")
                        KeyHint("⌘.", onColour: false)
                    }
                    .font(.subheadline.weight(.semibold)).fixedSize()
                    .foregroundStyle(Paint.practice)
                    .padding(.horizontal, 12).padding(.vertical, 6)
                    .background(.white, in: Capsule())
                    // The chip is white by day and by night, so its grey key sign keeps the day colours (0.6.2).
                    .environment(\.colorScheme, .light)
                    .contentShape(Capsule())
                }
                .buttonStyle(.plain)
                .keyboardShortcut(".", modifiers: .command)
                .accessibilityIdentifier("practice-end")
            }
            if open {
                VStack(alignment: .leading, spacing: 2) {
                    ForEach(Array(Store.practiceTasks.enumerated()), id: \.element.id) { i, task in
                        let ticked = store.practiceDone.contains(task.id)
                        Button { nav.go(task.screen) } label: {
                            HStack(spacing: 10) {
                                // Ticked = tried in this round. White on ink: not the green "fresh" of a copy.
                                Image(systemName: ticked ? "checkmark.circle.fill" : "circle")
                                    .font(.body.weight(.semibold)).frame(width: 22)
                                    .accessibilityIdentifier(ticked ? "practice-tick-\(task.id)" : "practice-open-\(task.id)")
                                Image(systemName: task.symbol).frame(width: 20).opacity(0.85)
                                Text("\(i + 1). \(task.title)").strikethrough(ticked, color: .white.opacity(0.8))
                                Spacer(minLength: 4)
                                Text(ticked ? "Tried" : "Go there").font(.caption).opacity(0.92)
                            }
                            .font(.subheadline)
                            .opacity(ticked ? 0.75 : 1)
                            .padding(.vertical, 5).padding(.horizontal, 6)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityIdentifier("practice-task-\(task.id)")
                        .accessibilityValue(ticked ? "tried" : "not tried")
                    }
                    Text(done == Store.practiceTasks.count
                         ? "All five tried. End brings your own copies back, exactly as they were."
                         : "Each line ticks itself when done; tap one to go there. End brings your own copies back, exactly as they were.")
                        .font(.caption).opacity(0.92).padding(.top, 4).padding(.leading, 6)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
        .foregroundStyle(.white)
        .padding(.horizontal, 14).padding(.vertical, 10)
        .background(Paint.practice, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(.white.opacity(0.25), style: StrokeStyle(lineWidth: 1.5, dash: [6, 4])))
        .shadow(color: .black.opacity(0.25), radius: 10, y: 4)
        .accessibilityIdentifier("practice-bar")
    }
}

/// The row that starts a round, on Settings and Today.
struct PracticeStart: View {
    @EnvironmentObject var store: Store
    @EnvironmentObject var nav: Nav
    var onGlass = false
    var body: some View {
        QuietButton("Practice round", symbol: "graduationcap.fill", color: Paint.practice, onGlass: onGlass, key: .plain("p")) {
            withAnimation(.snappy) { store.startPractice(); nav.go(.overview) }
        }
        .accessibilityIdentifier("practice-start")
    }
}

/// Settings: the practice round as a row like the guide rows.
struct PracticeRow: View {
    @EnvironmentObject var store: Store
    @EnvironmentObject var nav: Nav
    var body: some View {
        Button { withAnimation(.snappy) { store.startPractice(); nav.go(.overview) } } label: {
            HStack(spacing: 12) {
                IconTile("graduationcap.fill", color: Paint.practice, size: 40)
                VStack(alignment: .leading, spacing: 1) {
                    Text("Practice round").font(.headline)
                    Text("Three minutes with invented copies; yours are not touched").font(.subheadline).foregroundStyle(.subtle)
                }
                Spacer(minLength: 4)
                KeyHint("P", onColour: false)
                Image(systemName: "chevron.right").font(.footnote.weight(.bold)).foregroundStyle(.faint)
            }
            .padding(.horizontal, 12).padding(.vertical, 9)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .keyboardShortcut("p", modifiers: [])
        .accessibilityIdentifier("practice-start")
    }
}

/// First start on a device: offers the practice round once, for a newcomer (0.5).
struct PracticeOffer: View {
    @EnvironmentObject var store: Store
    @EnvironmentObject var nav: Nav
    @Environment(\.dismiss) private var dismiss
    var body: some View {
        VStack(spacing: 14) {
            IconTile("graduationcap.fill", color: Paint.practice, size: 56)
            Text("New here?").font(.title2.weight(.bold))
            VStack(alignment: .leading, spacing: 6) {
                Label("A three-minute practice round shows you the whole app.", systemImage: "play.circle.fill")
                Label("It uses invented copies; nothing you do is saved.", systemImage: "lock.circle.fill")
                Label("Later: Settings, first row \"Practice round\".", systemImage: "gearshape.circle.fill")
            }
            .font(.subheadline)
            .symbolRenderingMode(.hierarchical)
            .foregroundStyle(.primary)
            .frame(maxWidth: .infinity, alignment: .leading)
            MainButton("Start practice", symbol: "graduationcap.fill", color: Paint.practice, key: .cmdReturn) {
                store.practiceOfferSeen()
                dismiss()
                withAnimation(.snappy) { store.startPractice(); nav.go(.overview) }
            }
            .accessibilityIdentifier("offer-start")
            Button { store.practiceOfferSeen(); dismiss() } label: { KeyedWord("Not now", "esc") }
                .buttonStyle(.plain).foregroundStyle(.subtle)
                .keyboardShortcut(.cancelAction)
                .accessibilityIdentifier("offer-not-now")
        }
        .padding(22)
        .frame(maxWidth: 420)
        .frame(maxWidth: .infinity)
        .presentationDetents([.medium])
        .presentationBackground(Self.solidBackground)
        .screenMark("practice-offer")
        // Seen once it shows, even if the app is quit with the card open.
        .onAppear { if !ProcessInfo.processInfo.arguments.contains("-sample") { UserDefaults.standard.set(true, forKey: Store.offeredKey) } }
    }
    static var solidBackground: Color {
        #if os(iOS)
        Color(uiColor: .systemBackground)
        #else
        Color(nsColor: .windowBackgroundColor)
        #endif
    }
}

/// After End practice: one calm line about the real next session (0.5.1).
struct PracticeReady: View {
    @EnvironmentObject var store: Store
    @EnvironmentObject var nav: Nav
    @Environment(\.dismiss) private var dismiss
    private var line: String {
        switch Rules.afterPractice(store.library, now: store.now) {
        case .openNow: return "This month's session is open now."
        case .next(let date):
            return "Your next session is on \(date.formatted(.dateTime.weekday(.wide).day().month(.wide))) at \(date.formatted(.dateTime.hour().minute()))."
        }
    }
    private var openNow: Bool { Rules.afterPractice(store.library, now: store.now) == .openNow }
    var body: some View {
        VStack(spacing: 14) {
            IconTile("graduationcap.fill", color: Paint.practice, size: 56)
            Text("You're ready").font(.title2.weight(.bold))
            VStack(alignment: .leading, spacing: 6) {
                Label("Your own copies are back, exactly as they were.", systemImage: "arrow.uturn.backward.circle.fill")
                Label(line, systemImage: "calendar.circle.fill").accessibilityIdentifier("ready-line")
                Label("Forgot how? The reminder has a Practice button.", systemImage: "bell.circle.fill")
            }
            .font(.subheadline).symbolRenderingMode(.hierarchical)
            .frame(maxWidth: .infinity, alignment: .leading)
            if openNow {
                MainButton("Start the session", symbol: "play.fill", color: Paint.session, key: .cmdReturn) {
                    store.practiceEnded = false; dismiss(); nav.go(.session)
                }
                .accessibilityIdentifier("ready-session")
                Button { store.practiceEnded = false; dismiss() } label: { KeyedWord("Later", "esc") }
                    .buttonStyle(.plain).foregroundStyle(.subtle).keyboardShortcut(.cancelAction)
            } else {
                MainButton("Done", symbol: "checkmark", color: Paint.practice, key: .cmdReturn) {
                    store.practiceEnded = false; dismiss()
                }
                .keyboardShortcut(.cancelAction)
                .accessibilityIdentifier("ready-done")
            }
        }
        .padding(22).frame(maxWidth: 420).frame(maxWidth: .infinity)
        .presentationDetents([.medium])
        .presentationBackground(PracticeOffer.solidBackground)
        .screenMark("practice-ready")
    }
}
