import Foundation

/// One Time Machine destination as the Mac's own record describes it.
public struct TMDestination: Equatable, Sendable {
    public var id: String
    public var volumeName: String
    public var lastSnapshot: Date?
    public var lastAttempt: Date?
    public var bytesAvailable: Int64?
    public var isNetwork: Bool
    public init(id: String, volumeName: String, lastSnapshot: Date? = nil, lastAttempt: Date? = nil, bytesAvailable: Int64? = nil, isNetwork: Bool = false) {
        self.id = id; self.volumeName = volumeName; self.lastSnapshot = lastSnapshot; self.lastAttempt = lastAttempt
        self.bytesAvailable = bytesAvailable; self.isNetwork = isNetwork
    }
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
    public init(task: String, source: String, destination: String, date: Date, success: Bool) {
        self.task = task; self.source = source; self.destination = destination; self.date = date; self.success = success
    }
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

// MARK: Time Machine: why the record can or cannot be read

/// Why Time Machine's record was or was not read. Never a silent nil: each reason has its own sentence.
public enum TimeMachineAccess: Equatable, Sendable {
    case readable([TMDestination])
    /// The file is not there: Time Machine was never set up on this Mac.
    case notSetUp
    /// macOS refused: Full Disk Access is not switched on for the app.
    case notPermitted
    /// The file was read but it is not a Time Machine record the app understands.
    case unreadable
    /// Not looked yet (the first reading is still running).
    case notChecked

    public var isReadable: Bool { if case .readable = self { return true }; return false }

    public var sentence: String {
        switch self {
        case .readable: return "Time Machine: checked by the app."
        case .notSetUp: return "Time Machine has never been set up on this Mac, so there is nothing to read."
        case .notPermitted: return "macOS keeps Time Machine's record locked until Full Disk Access is switched on for this app."
        case .unreadable: return "Time Machine's record is there, but the app cannot make sense of it."
        case .notChecked: return "Looking at Time Machine's record…"
        }
    }

    /// Sorts the outcome of reading the record file: data, or the error the system gave.
    public static func from(data: Data?, error: Error?) -> TimeMachineAccess {
        if let data { return TimeMachineRecord.destinations(from: data).map { .readable($0) } ?? .unreadable }
        guard let error else { return .unreadable }
        return isMissing(error) ? .notSetUp : (isRefused(error) ? .notPermitted : .unreadable)
    }

    static func codes(_ error: Error) -> [(String, Int)] {
        var out: [(String, Int)] = []
        var e: NSError? = error as NSError
        while let n = e { out.append((n.domain, n.code)); e = n.userInfo[NSUnderlyingErrorKey] as? NSError }
        return out
    }
    static func isMissing(_ error: Error) -> Bool {
        codes(error).contains { ($0.0 == NSCocoaErrorDomain && ($0.1 == NSFileReadNoSuchFileError || $0.1 == NSFileNoSuchFileError))
            || ($0.0 == NSPOSIXErrorDomain && $0.1 == Int(ENOENT)) }
    }
    static func isRefused(_ error: Error) -> Bool {
        codes(error).contains { ($0.0 == NSCocoaErrorDomain && $0.1 == NSFileReadNoPermissionError)
            || ($0.0 == NSPOSIXErrorDomain && ($0.1 == Int(EPERM) || $0.1 == Int(EACCES))) }
    }
}

// MARK: Carbon Copy Cloner: the note its after-run script leaves

extension ClonerHistory {
    /// The newest run per destination disk, good or not.
    public static func latestRun(_ runs: [ClonerRun]) -> [String: ClonerRun] {
        var out: [String: ClonerRun] = [:]
        for r in runs where r.date > (out[r.destination]?.date ?? .distantPast) { out[r.destination] = r }
        return out
    }

    /// Destinations whose NEWEST run failed, with that run's date. A failure older than a good run is not listed.
    public static func latestFailure(_ runs: [ClonerRun]) -> [String: Date] {
        latestRun(runs).compactMapValues { $0.success ? nil : $0.date }
    }
}

/// The note written by `Tools/ccc-after-run.sh`, which Carbon Copy Cloner runs after each clone.
/// One line per run: `2027-03-11T21:04:00Z|Clone|0` (time in UTC, destination disk name, exit status; 0 = success).
public enum ClonerNote {
    public static let fileName = "cloner-note.txt"

    /// Tolerant: blank lines, comments and lines that do not fit are skipped, never a crash.
    public static func runs(from text: String) -> [ClonerRun] {
        let plain = ISO8601DateFormatter()
        let fraction = ISO8601DateFormatter(); fraction.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return text.split(whereSeparator: \.isNewline).compactMap { raw in
            let line = raw.trimmingCharacters(in: .whitespaces)
            guard !line.isEmpty, !line.hasPrefix("#") else { return nil }
            let p = line.split(separator: "|", omittingEmptySubsequences: false).map { $0.trimmingCharacters(in: .whitespaces) }
            guard p.count >= 3, let date = plain.date(from: p[0]) ?? fraction.date(from: p[0]),
                  let status = Int(p[p.count - 1]) else { return nil }
            let destination = p[1..<(p.count - 1)].joined(separator: "|")
            guard !destination.isEmpty else { return nil }
            return ClonerRun(task: "", source: "", destination: destination, date: date, success: status == 0)
        }
    }
}
