import SwiftUI
import BackupCore

/// One copy as a row: big icon, name, where the date comes from, and its health.
struct CopyRow: View {
    @EnvironmentObject var store: Store
    var copy: BackupCopy

    private var blind: Bool {
        copy.tool == .timeMachine && copy.evidence == .app && store.library.macReport?.canReadTimeMachine == false
    }

    var body: some View {
        let status = Rules.status(of: copy, now: store.now)
        VStack(alignment: .leading, spacing: 3) {
            HStack(spacing: 8) {
                IconTile(Paint.symbol(copy), color: Paint.of(copy.kind))
                VStack(alignment: .leading, spacing: 1) {
                    Text(copy.name).font(.body.weight(.medium))
                    HStack(spacing: 4) {
                        Text(copy.place.word)
                        if copy.setUp {
                            Text("·")
                            Image(systemName: blind ? "eye.slash.fill" : (copy.evidence == .app ? "eye.fill" : "hand.raised.fill"))
                            Text(blind ? "Can't check now" : copy.evidence.word)
                        }
                    }
                    .font(.footnote).foregroundStyle(.secondary).lineLimit(1).minimumScaleFactor(0.8)
                }
                Spacer(minLength: 4)
                StatusPill(blind ? .unknown : status.health, text: status.text)
            }
            if let action = status.action {
                Label(action, systemImage: "arrow.turn.down.right")
                    .font(.footnote).foregroundStyle(Paint.of(status.health == .unknown ? .unknown : status.health))
                    .padding(.leading, 44)
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("copy-row-\(copy.kind.rawValue)")
    }
}

struct OverviewView: View {
    @EnvironmentObject var store: Store
    @EnvironmentObject var nav: Nav
    @Environment(\.openURL) private var openURL
    @State private var editing: BackupCopy?

    private var next: Date {
        Rules.nextSession(after: store.now, day: store.library.settings.sessionDay, hour: store.library.settings.sessionHour)
    }

    var body: some View {
        let lib = store.library
        let head = Rules.headline(lib, now: store.now)
        let care = Rules.careItems(lib, now: store.now)
        let restore = Rules.restoreStatus(lib, now: store.now)
        let photos = Rules.photosStatus(lib, now: store.now)
        let left = Rules.leftoverSteps(lib)
        ScrollView {
            VStack(alignment: .leading, spacing: 6) {
                if let problem = store.saveProblem {
                    Label(problem, systemImage: "exclamationmark.triangle.fill")
                        .font(.footnote.weight(.semibold)).foregroundStyle(.white)
                        .padding(8).frame(maxWidth: .infinity, alignment: .leading)
                        .background(Paint.of(.late), in: RoundedRectangle(cornerRadius: 10))
                }
                Button {
                    if let id = head.focus, let c = lib.copies.first(where: { $0.id == id }) { editing = c }
                } label: {
                    HStack(spacing: 10) {
                        Image(systemName: head.health == .good ? "checkmark.shield.fill" : "exclamationmark.shield.fill")
                            .font(.system(size: 40)).foregroundStyle(.white)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(head.title).font(.title3.weight(.semibold))
                            Text(head.subtitle).font(.subheadline)
                        }
                        .foregroundStyle(.white)
                        Spacer(minLength: 0)
                    }
                    .padding(10)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Paint.of(head.health), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("overview-headline")

                if !care.isEmpty {
                    Card("Only for your devices", symbol: "hand.raised.square.fill", color: Paint.care) {
                        ForEach(care) { item in
                            HStack(alignment: .top, spacing: 8) {
                                IconTile(item.symbol, color: Paint.care, size: 30)
                                VStack(alignment: .leading, spacing: 1) {
                                    Text(item.title).font(.subheadline.weight(.semibold))
                                    Text(item.detail).font(.footnote).foregroundStyle(.secondary)
                                }
                            }
                        }
                    }
                    .accessibilityIdentifier("overview-care")
                }

                Card("Proven", symbol: "arrow.uturn.backward.circle.fill", color: Paint.restore) {
                    HStack(spacing: 8) {
                        IconTile("arrow.uturn.backward", color: Paint.restore)
                        VStack(alignment: .leading, spacing: 1) {
                            Text("Last file brought back").font(.body.weight(.medium))
                            Text(restore.action ?? "A file came back and was the same.").font(.footnote).foregroundStyle(.secondary)
                        }
                        Spacer(minLength: 4)
                        StatusPill(restore.health, text: restore.text)
                    }
                }
                .accessibilityIdentifier("overview-restore")

                Card("Your \(lib.copies.count) copies", symbol: "square.stack.3d.up.fill", color: Paint.overview) {
                    ForEach(lib.copies) { copy in
                        Button { editing = copy } label: { CopyRow(copy: copy) }
                            .buttonStyle(.plain)
                        if copy.id != lib.copies.last?.id { Divider() }
                    }
                }

                Card("Photos", symbol: "photo.fill.on.rectangle.fill", color: Paint.photos) {
                    Button { nav.screen = .photos } label: {
                        HStack(spacing: 8) {
                            IconTile("photo.stack.fill", color: Paint.photos)
                            VStack(alignment: .leading, spacing: 1) {
                                Text("Export every 3 months").font(.body.weight(.medium))
                                Text(photos.action ?? "The last export is recent.").font(.footnote).foregroundStyle(.secondary)
                            }
                            Spacer(minLength: 4)
                            StatusPill(photos.health, text: photos.text)
                        }
                    }
                    .buttonStyle(.plain)
                }
                .accessibilityIdentifier("overview-photos")

                Card("Next session", symbol: "calendar.badge.clock", color: Paint.session) {
                    HStack(spacing: 8) {
                        IconTile("calendar", color: Paint.session)
                        VStack(alignment: .leading, spacing: 1) {
                            Text(next.formatted(.dateTime.weekday(.wide).day().month(.wide))).font(.body.weight(.medium))
                            Text("at \(next.formatted(.dateTime.hour().minute())) · 3 reminders, then quiet").font(.footnote).foregroundStyle(.secondary)
                        }
                        Spacer(minLength: 0)
                    }
                    if !left.isEmpty {
                        Label("Put off last time: \(left.count) step\(left.count == 1 ? "" : "s")", systemImage: "arrow.uturn.forward.circle.fill")
                            .font(.footnote.weight(.semibold)).foregroundStyle(Paint.of(.soon))
                    }
                    HStack(spacing: 6) {
                        MainButton("Start session", symbol: "play.fill", color: Paint.session) { nav.screen = .session }
                            .accessibilityIdentifier("overview-start-session")
                        MainButton("Put in PARAGON", symbol: "tray.and.arrow.down.fill", color: Paint.paragon) {
                            if let url = Rules.paragonLink(text: Rules.paragonSessionText(next)) { openURL(url) }
                        }
                        .accessibilityIdentifier("overview-paragon")
                    }
                }

                if let report = lib.macReport {
                    Label("Reported by \(report.macName), \(Rules.ageText(report.reportedAt, now: store.now).lowercased())", systemImage: "desktopcomputer")
                        .font(.footnote).foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity, alignment: .center)
                } else {
                    Label("Open the app on the Mac once so it can check the disks.", systemImage: "desktopcomputer")
                        .font(.footnote).foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity, alignment: .center)
                }
            }
            .pagePadding()
            .frame(maxWidth: 720)
            .frame(maxWidth: .infinity)
        }
        .sheet(item: $editing) { copy in CopyEditView(copy: copy, isNew: false) }
    }
}
