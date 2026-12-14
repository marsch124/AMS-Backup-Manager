import SwiftUI
import BackupCore

/// Photos: one instrument for the days since the last export, one button, then the how and the why.
struct PhotosView: View {
    @EnvironmentObject var store: Store
    @State private var adding = false

    var body: some View {
        GeometryReader { geo in
            let wide = geo.size.width > 640
            ScrollView {
                Group {
                    if wide {
                        HStack(alignment: .top, spacing: 28) {
                            VStack(spacing: 0) { hero(dial: 220) }.frame(width: 320)
                            VStack(spacing: 12) { panels }.frame(maxWidth: 440)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.top, 18)
                    } else {
                        VStack(spacing: 0) {
                            hero(dial: min(geo.size.width * 0.5, 200))
                            VStack(spacing: 12) { panels }.padding(.top, 22)
                        }
                        .frame(maxWidth: 560)
                        .padding(.top, 4)
                    }
                }
                .pagePadding()
                .frame(maxWidth: .infinity)
            }
        }
        .sheet(isPresented: $adding) { PhotoExportSheet { } }
        #if DEBUG
        .onAppear { DebugSheet.open("photoexport") { adding = true } }
        #endif
    }

    // MARK: The instrument

    @ViewBuilder private func hero(dial: CGFloat) -> some View {
        let status = Rules.photosStatus(store.library, now: store.now)
        let last = store.library.photoExports.map(\.date).max()
        let days = last.map { max(0, store.now.timeIntervalSince($0) / 86_400) }
        let limit = Limits.photos.good
        ZStack {
            Circle().fill(.white.opacity(0.10)).frame(width: dial * 1.13, height: dial * 1.13)
            AgeDial(days: days, limit: Double(limit), health: status.health,
                    big: days.map { "\(Int($0))" } ?? "–", unit: days.map { Int($0) == 1 ? "day" : "days" } ?? "no export yet", size: dial)
                .shadow(color: .black.opacity(0.28), radius: 18, y: 12)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(days.map { "\(Int($0)) days since the last export, \(status.health.word)" } ?? "No export yet")
        .accessibilityIdentifier("photos-dial")
        Text(last == nil ? "No export noted yet" : "days since the last export · may be up to \(limit)")
            .font(.footnote.weight(.medium)).foregroundStyle(.white.opacity(0.92))
            .multilineTextAlignment(.center)
            .padding(.top, 10)

        Text(Rules.quarterName(store.now)).font(.title.weight(.bold)).foregroundStyle(.white)
            .multilineTextAlignment(.center).padding(.top, 14)
        Text(sentence(status: status, last: last)).font(.callout.weight(.medium)).foregroundStyle(.white.opacity(0.9))
            .multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true)
            .padding(.top, 3).padding(.horizontal, 8)
        MainButton("Note an export", symbol: "plus", color: Paint.photos, key: .cmd("n")) { adding = true }
            .accessibilityIdentifier("photos-add")
            .frame(maxWidth: 320)
            .padding(.top, 18)
    }

    private func sentence(status: CopyStatus, last: Date?) -> String {
        if let action = status.action { return action }
        guard let last else { return "Export this quarter's photos to a disk." }
        let due = last.addingTimeInterval(Double(Limits.photos.good) * 86_400)
        return "All good. The next export is due by \(due.formatted(.dateTime.day().month(.wide)))."
    }

    // MARK: How, why, and what was done

    @ViewBuilder private var panels: some View {
        let exports = store.library.photoExports.sorted { $0.date > $1.date }
        room
        Card("How to export", symbol: "list.number", color: Paint.photos) {
            VStack(alignment: .leading, spacing: 10) {
                step(1, "Open Photos on the Mac and choose the three months.")
                step(2, "Select all, then File › Export › Export Unmodified Originals.")
                step(3, "Save to a folder on a disk, named like 2027 Q1.")
                step(4, "Come back here and note how many items it was.")
            }
        }
        Card("Why this matters", symbol: "info.circle.fill", color: Paint.care) {
            VStack(alignment: .leading, spacing: 8) {
                reason("trash.fill", "iCloud mirrors: a photo removed by mistake is gone everywhere after 30 days.")
                reason("icloud.and.arrow.down.fill", "The internet copy only keeps photos whose originals are on that Mac.")
            }
        }
        Card("Exports so far", symbol: "tray.full.fill", color: Paint.photos) {
            if exports.isEmpty {
                Text("None yet. The first one is part of the next session.").font(.subheadline).foregroundStyle(.subtle)
            }
            ForEach(Array(exports.enumerated()), id: \.element.id) { i, e in
                if i > 0 { Divider().padding(.leading, 42) }
                exportRow(e)
                    .contextMenu {
                        Button("Remove", role: .destructive) { store.update { lib in lib.photoExports.removeAll { $0.id == e.id }; lib.removed.append(e.id) } }
                    }
            }
        }
    }

    /// Room for photos (0.6): the library's size as the Mac measured it, and when it fills the smallest swap disk.
    private var room: some View {
        let bytes = store.library.macReport?.photosLibraryBytes
        let growth = MacChecks.photoGrowth(store.library)
        return Card("Room for photos", symbol: "chart.line.uptrend.xyaxis", color: Paint.photos) {
            FactRow(symbol: "photo.stack.fill", color: Paint.photos, name: "Library on the Mac", value: bytes.map { CopiesView.size($0) } ?? "Not measured yet")
            if bytes != nil {
                Label("Checked by the app", systemImage: "checkmark.seal.fill").labelStyle(CopyEvidenceLabel(color: Paint.photos))
                    .font(.footnote).foregroundStyle(.subtle).padding(.leading, 40)
            }
            if let growth {
                let sentence = MacChecks.photoGrowthSentence(growth.disk, months: growth.months) + "."
                if growth.months < MacChecks.photoMonths { ActionLine(sentence + " Plan a bigger disk.", color: Paint.of(Health.soon)) }
                else { Text(sentence).font(.subheadline).fixedSize(horizontal: false, vertical: true) }
            } else {
                Text("The Mac measures the library once a month; the forecast needs two measurements a month apart.")
                    .font(.footnote).foregroundStyle(.subtle).fixedSize(horizontal: false, vertical: true)
            }
        }
        .accessibilityIdentifier("photos-room")
    }

    private func exportRow(_ e: PhotoExport) -> some View {
        let disk = store.library.copies.first { $0.id == e.copyID }?.name
        return HStack(spacing: 12) {
            IconTile("photo.stack.fill", color: Paint.photos, size: 30)
            VStack(alignment: .leading, spacing: 1) {
                Text(Rules.quarterName(e.date)).font(.subheadline.weight(.semibold))
                Text(e.date.formatted(date: .abbreviated, time: .omitted) + (disk.map { " · \($0)" } ?? ""))
                    .font(.footnote).foregroundStyle(.subtle)
                if let note = e.note {
                    Text(note).font(.footnote).foregroundStyle(.subtle).italic().fixedSize(horizontal: false, vertical: true)
                }
            }
            Spacer(minLength: 4)
            Text(e.itemCount.map { "\($0.formatted()) items" } ?? "Count not noted")
                .font(.subheadline).foregroundStyle(.subtle)
        }
        .accessibilityElement(children: .combine)
    }

    private func step(_ n: Int, _ text: String) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 10) {
            Text("\(n)").font(.footnote.weight(.bold)).foregroundStyle(.white)
                .frame(width: 22, height: 22).background(Readable.fill(Paint.photos), in: Circle())
                .alignmentGuide(.firstTextBaseline) { $0[VerticalAlignment.center] + 5 }
            Text(text).font(.subheadline).fixedSize(horizontal: false, vertical: true)
        }
    }

    private func reason(_ symbol: String, _ text: String) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 10) {
            Image(systemName: symbol).font(.subheadline).partColor(Paint.care).frame(width: 22)
            Text(text).font(.subheadline).fixedSize(horizontal: false, vertical: true)
        }
    }
}
