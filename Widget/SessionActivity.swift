#if os(iOS)
import Foundation
import ActivityKit

/// The Lock Screen card while a session runs on the iPhone (0.6). Shared by the app (starts and updates it)
/// and the widget (draws it): this file is in both targets (project.yml).
struct SessionActivityAttributes: ActivityAttributes {
    struct ContentState: Codable, Hashable {
        /// 1-based number of the step at hand; equals `total` + 1 when every step is handled.
        var number: Int
        var total: Int
        var title: String
        var symbol: String
    }
    /// "2027-03"
    var month: String
}
#endif
