import SwiftUI
import WidgetKit
import ActivityKit

/// The session on the Lock Screen and in the Dynamic Island: "Step 3 of 7" and the step at hand, in the Session coral.
struct SessionLiveActivity: Widget {
    static let coral = Color(red: 0.90, green: 0.36, blue: 0.16)
    /// The Lock Screen card's fill: the coral made deep enough for white words (4.8 : 1; the plain coral was 3.5 : 1) (0.6.2).
    static let deepCoral = Color(red: 0.76, green: 0.30, blue: 0.13)

    var body: some WidgetConfiguration {
        ActivityConfiguration(for: SessionActivityAttributes.self) { context in
            SessionLockView(state: context.state)
                .activityBackgroundTint(Self.deepCoral)
                .activitySystemActionForegroundColor(.white)
                .widgetURL(URL(string: "amsbackup://session"))
        } dynamicIsland: { context in
            let s = context.state
            return DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    Image(systemName: s.symbol).font(.title2.weight(.semibold)).foregroundStyle(Self.coral)
                        .padding(.leading, 4)
                }
                DynamicIslandExpandedRegion(.trailing) {
                    Text(stepWords(s)).font(.headline.monospacedDigit()).foregroundStyle(Self.coral)
                }
                DynamicIslandExpandedRegion(.center) {
                    Text("Backup session").font(.caption.weight(.semibold)).foregroundStyle(.secondary)
                }
                DynamicIslandExpandedRegion(.bottom) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text(s.title).font(.body.weight(.semibold)).lineLimit(2)
                        ProgressView(value: Double(min(s.number - 1, s.total)), total: Double(max(s.total, 1))).tint(Self.coral)
                    }
                }
            } compactLeading: {
                Image(systemName: s.symbol).foregroundStyle(Self.coral)
            } compactTrailing: {
                Text("\(min(s.number, s.total))/\(s.total)").font(.caption.weight(.semibold).monospacedDigit()).foregroundStyle(Self.coral)
            } minimal: {
                Text("\(min(s.number, s.total))").font(.caption.weight(.bold).monospacedDigit()).foregroundStyle(Self.coral)
            }
            .widgetURL(URL(string: "amsbackup://session"))
            .keylineTint(Self.coral)
        }
    }
}

private func stepWords(_ s: SessionActivityAttributes.ContentState) -> String {
    s.number > s.total ? "All done" : "\(s.number) of \(s.total)"
}

struct SessionLockView: View {
    var state: SessionActivityAttributes.ContentState
    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: state.symbol)
                .font(.system(size: 24, weight: .semibold))
                .foregroundStyle(SessionLiveActivity.coral)
                .frame(width: 48, height: 48)
                .background(.white, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            VStack(alignment: .leading, spacing: 3) {
                Text(state.number > state.total ? "Backup session · all steps handled" : "Backup session · step \(state.number) of \(state.total)")
                    .font(.footnote.weight(.semibold)).foregroundStyle(.white.opacity(0.95))
                Text(state.title).font(.headline).foregroundStyle(.white).lineLimit(2)
                ProgressView(value: Double(min(state.number - 1, state.total)), total: Double(max(state.total, 1)))
                    .tint(.white)
            }
            Spacer(minLength: 0)
        }
        .padding(16)
    }
}
