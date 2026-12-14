import Foundation

/// One Time Machine destination as the Mac's own record describes it.
public struct TMDestination: Equatable, Sendable {
    public var id: String
    public var volumeName: String
    public var lastSnapshot: Date?
    public var lastAttempt: Date?
    public var bytesAvailable: Int64?
    public var isNetwork: Bool
}

public enum TimeMachineRecord {
    /// Reads `/Library/Preferences/com.apple.TimeMachine.plist`. Nil: not a Time Machine record.
    public static func destinations(from data: Data) -> [TMDestination]? {
        guard let root = try? PropertyListSerialization.propertyList(from: data, format: nil) as? [String: Any],
              let list = root["Destinations"] as? [[String: Any]] else { return nil }
        return list.compactMap { d in
            guard let id = d["DestinationID"] as? String else { return nil }
            let snaps = (d["SnapshotDates"] as? [Date]) ?? []
            let tries = (d["AttemptDates"] as? [Date]) ?? []
            let free = (d["BytesAvailable"] as? NSNumber)?.int64Value
            return TMDestination(id: id, volumeName: ((d["LastKnownVolumeName"] as? String) ?? "").trimmingCharacters(in: .whitespaces),
                                 lastSnapshot: snaps.max(), lastAttempt: tries.max(), bytesAvailable: free,
                                 isNetwork: d["NetworkURL"] != nil)
        }
    }
}

public struct ClonerRun: Equatable, Sendable {
    public var task: String
    public var source: String
    public var destination: String
    public var date: Date
    public var success: Bool
}

public enum ClonerHistory {
    /// Reads the lines of `ccc --history`: task|source|destination|2026-10-12, 22:20|time|size|Success|n
    public static func runs(from text: String, timeZone: TimeZone = .current) -> [ClonerRun] {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX"); f.dateFormat = "yyyy-MM-dd, HH:mm"; f.timeZone = timeZone
        return text.split(whereSeparator: \.isNewline).compactMap { line in
            let p = line.split(separator: "|", omittingEmptySubsequences: false).map { $0.trimmingCharacters(in: .whitespaces) }
            guard p.count >= 7, let date = f.date(from: p[3]) else { return nil }
            return ClonerRun(task: p[0], source: p[1], destination: p[2], date: date, success: p[6].lowercased().hasPrefix("success"))
        }
    }

    /// The newest good run per destination disk.
    public static func latestSuccess(_ runs: [ClonerRun]) -> [String: Date] {
        var out: [String: Date] = [:]
        for r in runs where r.success { if r.date > (out[r.destination] ?? .distantPast) { out[r.destination] = r.date } }
        return out
    }
}
