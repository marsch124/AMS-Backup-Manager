import SwiftUI
import WidgetKit
import BackupCore

struct BackupProvider: TimelineProvider {
    func placeholder(in context: Context) -> BackupEntry { BackupEntry(date: Date(), snapshot: Self.sample) }

    func getSnapshot(in context: Context, completion: @escaping (BackupEntry) -> Void) {
        completion(BackupEntry(date: Date(), snapshot: context.isPreview ? Self.sample : WidgetSnapshotStore.read()))
    }

    /// One entry now and one at each moment a copy turns amber or red; asks again after 6 hours.
    func getTimeline(in context: Context, completion: @escaping (Timeline<BackupEntry>) -> Void) {
        let now = Date()
        let snapshot = WidgetSnapshotStore.read()
        var entries = [BackupEntry(date: now, snapshot: snapshot)]
        if let snapshot {
            entries += snapshot.changeDates(after: now).map { BackupEntry(date: $0, snapshot: snapshot) }
            // The "as of" line appears 3 days after the app last wrote.
            let old = snapshot.writtenAt.addingTimeInterval(3 * 86_400 + 1)
            if old > now { entries.append(BackupEntry(date: old, snapshot: snapshot)) }
        }
        entries.sort { $0.date < $1.date }
        completion(Timeline(entries: entries, policy: .after(now.addingTimeInterval(6 * 3_600))))
    }

    /// Invented values for previews and the widget gallery.
    static var sample: WidgetSnapshot {
        let now = Date()
        func ago(_ d: Int) -> Date { now.addingTimeInterval(Double(-d) * 86_400) }
        return WidgetSnapshot(writtenAt: now, fresh: 4, total: 5, title: "Nearly there", sentence: "Plug in the work disk and let the backup finish.",
                              nextSession: now.addingTimeInterval(9 * 86_400),
                              copies: [.init(key: "mirrorBox", setUp: true, lastBackup: ago(1), goodDays: 3, soonDays: 7),
                                       .init(key: "swapDisk", setUp: true, lastBackup: ago(12), goodDays: 35, soonDays: 60),
                                       .init(key: "swapDiskWork", setUp: true, lastBackup: ago(45), goodDays: 35, soonDays: 60),
                                       .init(key: "clone", setUp: true, lastBackup: ago(20), goodDays: 35, soonDays: 60),
                                       .init(key: "internet", setUp: true, lastBackup: ago(0), goodDays: 2, soonDays: 7)])
    }
}

struct BackupWidgetView: View {
    @Environment(\.widgetFamily) private var family
    @Environment(\.colorScheme) private var scheme
    var entry: BackupEntry
    var body: some View {
        BackupWidgetContent(entry: entry, family: family)
            .widgetURL(URL(string: "amsbackup://today"))
            .containerBackground(for: .widget) { WidgetPaint.backdrop(dark: scheme == .dark) }
    }
}

struct BackupWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "BackupFreshness", provider: BackupProvider()) { entry in BackupWidgetView(entry: entry) }
            .configurationDisplayName("Copies fresh")
            .description("How many of your backup copies are fresh.")
            .supportedFamilies([.systemSmall, .systemMedium, .accessoryCircular, .accessoryInline])
    }
}

@main
struct BackupWidgetBundle: WidgetBundle {
    var body: some Widget {
        BackupWidget()
        SessionLiveActivity()
    }
}

#Preview("Small", as: .systemSmall) { BackupWidget() } timeline: { BackupEntry(date: Date(), snapshot: BackupProvider.sample) }
#Preview("Medium", as: .systemMedium) { BackupWidget() } timeline: { BackupEntry(date: Date(), snapshot: BackupProvider.sample) }
#Preview("Lock", as: .accessoryCircular) { BackupWidget() } timeline: { BackupEntry(date: Date(), snapshot: BackupProvider.sample) }
