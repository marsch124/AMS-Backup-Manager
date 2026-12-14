import SwiftUI
import BackupCore

struct PhotosView: View {
    @EnvironmentObject var store: Store
    @State private var adding = false

    var body: some View {
        let status = Rules.photosStatus(store.library, now: store.now)
        let exports = store.library.photoExports.sorted { $0.date > $1.date }
        ScrollView {
            VStack(alignment: .leading, spacing: 6) {
                Card("Export every 3 months", symbol: "photo.fill.on.rectangle.fill", color: Paint.photos) {
                    HStack(spacing: 8) {
                        IconTile("photo.stack.fill", color: Paint.photos, size: 44)
                        VStack(alignment: .leading, spacing: 1) {
                            Text("This quarter: \(Rules.quarterName(store.now))").font(.body.weight(.medium))
                            Text(status.action ?? "The last export is recent.").font(.footnote).foregroundStyle(.secondary)
                        }
                        Spacer(minLength: 4)
                        StatusPill(status.health, text: status.text)
                    }
                    MainButton("Note an export", symbol: "plus", color: Paint.photos) { adding = true }
                        .accessibilityIdentifier("photos-add")
                }
                Card("How to export", symbol: "list.number", color: Paint.session) {
                    step(1, "Open Photos on the Mac and choose the three months.")
                    step(2, "Select all, then File › Export › Export Unmodified Originals.")
                    step(3, "Save to a folder on a disk, named like 2027 Q1.")
                    step(4, "Come back here and note how many items it was.")
                }
                Card("Why this matters", symbol: "exclamationmark.triangle.fill", color: Paint.care) {
                    Label("iCloud Photos mirrors: a photo removed by mistake is gone everywhere after 30 days.", systemImage: "icloud.fill").font(.footnote)
                    Label("The internet copy only holds photos whose originals are downloaded on that Mac.", systemImage: "cloud.fill").font(.footnote)
                }
                Card("Exports so far", symbol: "tray.full.fill", color: Paint.disks) {
                    if exports.isEmpty {
                        Text("None yet. The first one is part of the next session.").font(.footnote).foregroundStyle(.secondary)
                    }
                    ForEach(exports) { e in
                        FactRow(symbol: "photo.fill", color: Paint.photos,
                                name: "\(Rules.quarterName(e.date)) · \(e.date.formatted(date: .abbreviated, time: .omitted))",
                                value: (e.itemCount.map { "\($0) items" } ?? "Count not noted") + (store.library.copies.first { $0.id == e.copyID }.map { " · \($0.name)" } ?? ""))
                            .contextMenu {
                                Button("Remove", role: .destructive) { store.update { lib in lib.photoExports.removeAll { $0.id == e.id }; lib.removed.append(e.id) } }
                            }
                    }
                }
            }
            .pagePadding()
            .frame(maxWidth: 720)
            .frame(maxWidth: .infinity)
        }
        .sheet(isPresented: $adding) { PhotoExportSheet { } }
    }

    private func step(_ n: Int, _ text: String) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            Text("\(n)").font(.footnote.weight(.bold)).foregroundStyle(.white)
                .frame(width: 20, height: 20).background(Paint.session, in: Circle())
            Text(text).font(.subheadline)
        }
    }
}
