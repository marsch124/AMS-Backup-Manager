import SwiftUI
import BackupCore

/// The mirror box's own health (its two disks). Filled in by the Synology reading.
struct BoxHealthView: View {
    var body: some View {
        ScrollView {
            Card("Mirror box health", symbol: "externaldrive.fill.badge.wifi", color: Paint.box) {
                Text("Not connected yet.").font(.subheadline)
            }
            .pagePadding()
        }
    }
}
