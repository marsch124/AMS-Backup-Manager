import Foundation

// Mirror box (Synology) health. Pure models, a tolerant parser and the rules. No network here.

public enum DiskHealth: String, Codable, Sendable, Comparable {
    case healthy, warning, failing, unknown
    private var rank: Int { switch self { case .healthy: return 0; case .unknown: return 1; case .warning: return 2; case .failing: return 3 } }
    public static func < (a: DiskHealth, b: DiskHealth) -> Bool { a.rank < b.rank }
}

public enum PoolStatus: String, Codable, Sendable, Comparable {
    case normal, degraded, crashed, unknown
    private var rank: Int { switch self { case .normal: return 0; case .unknown: return 1; case .degraded: return 2; case .crashed: return 3 } }
    public static func < (a: PoolStatus, b: PoolStatus) -> Bool { a.rank < b.rank }
}

public struct BoxDisk: Codable, Equatable, Sendable, Identifiable {
    public var id: String { slot ?? name }
    /// The name the box gives it, e.g. "Drive 1".
    public var name: String
    /// The device name, e.g. "sata1", when the box says it.
    public var slot: String?
    public var model: String
    public var temperatureC: Int?
    public var health: DiskHealth
    public init(name: String, slot: String? = nil, model: String = "", temperatureC: Int? = nil, health: DiskHealth) {
        self.name = name; self.slot = slot; self.model = model; self.temperatureC = temperatureC; self.health = health
    }
}

/// What one read of the box found. Holds no serial numbers and no file names.
public struct BoxHealth: Codable, Equatable, Sendable {
    public var disks: [BoxDisk]
    public var pool: PoolStatus
    public var readAt: Date
    // 0.6, read beside the health. nil = not read or not understood, never "fine". Unverified until a real box answers.
    /// The shared folder Time Machine writes to, and its size limit.
    public var timeMachineShare: BoxShareQuota?
    /// true: the box says an update is waiting; false: it says it is up to date.
    public var updateWaiting: Bool?
    /// The waiting update's name, when the box says it.
    public var updateVersion: String?
    public init(disks: [BoxDisk], pool: PoolStatus, readAt: Date, timeMachineShare: BoxShareQuota? = nil, updateWaiting: Bool? = nil, updateVersion: String? = nil) {
        self.disks = disks; self.pool = pool; self.readAt = readAt
        self.timeMachineShare = timeMachineShare; self.updateWaiting = updateWaiting; self.updateVersion = updateVersion
    }
}

/// A shared folder's size limit on the box (0.6). `limitBytes` nil: no limit is set (Time Machine may fill the whole box).
public struct BoxShareQuota: Codable, Equatable, Sendable {
    public var name: String
    public var limitBytes: Int64?
    public var usedBytes: Int64?
    public init(name: String, limitBytes: Int64?, usedBytes: Int64? = nil) { self.name = name; self.limitBytes = limitBytes; self.usedBytes = usedBytes }
}

public enum BoxState: String, Codable, Sendable { case needsYou, watch, fine, cantTell }

public struct BoxHeadline: Equatable, Sendable {
    public var state: BoxState
    /// Plain-words reasons, worst first. Never empty.
    public var reasons: [String]
}

public enum BoxRules {
    public static let hotLimitC = 50
    public static let staleDays = 7.0

    public static func headline(_ h: BoxHealth?, now: Date) -> BoxHeadline {
        guard let h else { return BoxHeadline(state: .cantTell, reasons: ["The box has not been read yet."]) }
        if now.timeIntervalSince(h.readAt) > staleDays * 86_400 {
            return BoxHeadline(state: .cantTell, reasons: ["The last reading is older than 7 days."])
        }
        var urgent: [String] = [], watch: [String] = []
        switch h.pool {
        case .crashed: urgent.append("The storage pool has crashed.")
        case .degraded: urgent.append("The storage pool is degraded: one disk may have failed.")
        case .unknown: watch.append("The box did not say how its storage pool is.")
        case .normal: break
        }
        for d in h.disks {
            switch d.health {
            case .failing: urgent.append("\(d.name) is failing.")
            case .warning: watch.append("\(d.name) shows a warning.")
            case .unknown: watch.append("\(d.name): health not known.")
            case .healthy: break
            }
            if let t = d.temperatureC, t >= hotLimitC { watch.append("\(d.name) is hot (\(t) °C).") }
        }
        if h.disks.isEmpty && h.pool == .unknown { return BoxHeadline(state: .cantTell, reasons: ["The box listed no disks."]) }
        if !urgent.isEmpty { return BoxHeadline(state: .needsYou, reasons: urgent + watch) }
        if !watch.isEmpty { return BoxHeadline(state: .watch, reasons: watch) }
        return BoxHeadline(state: .fine, reasons: ["\(h.disks.count) disks healthy, pool normal."])
    }
}

public enum BoxParseError: Error, Equatable, Sendable {
    /// success=false; the box's own error code (105 = no permission, 119 = session lost ...).
    case apiError(Int)
    case notStorageAnswer
}

/// Reads the answer of `SYNO.Storage.CGI.Storage` / `load_info`. Tolerant: missing or odd fields become unknown, never a crash.
public enum SynologyStorageParser {
    public static func parse(_ data: Data, readAt: Date) throws -> BoxHealth {
        guard let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else { throw BoxParseError.notStorageAnswer }
        if let ok = root["success"] as? Bool, !ok {
            throw BoxParseError.apiError(((root["error"] as? [String: Any])?["code"] as? NSNumber)?.intValue ?? 0)
        }
        // The payload sits under "data"; tolerate it at the top level.
        let body = (root["data"] as? [String: Any]) ?? root
        guard let disksRaw = body["disks"] as? [[String: Any]] else { throw BoxParseError.notStorageAnswer }
        let disks = disksRaw.map { d -> BoxDisk in
            let name = str(d["name"]) ?? str(d["longName"]) ?? str(d["device"]) ?? "Disk"
            return BoxDisk(name: name, slot: str(d["device"]), model: (str(d["model"]) ?? "").trimmingCharacters(in: .whitespaces),
                           temperatureC: int(d["temp"]), health: health(d))
        }
        var pool = PoolStatus.normal
        var seen = false
        for key in ["storagePools", "volumes"] {
            for item in (body[key] as? [[String: Any]]) ?? [] {
                seen = true
                pool = max(pool, poolStatus(str(item["status"])))
            }
        }
        return BoxHealth(disks: disks, pool: seen ? pool : .unknown, readAt: readAt)
    }

    static func health(_ d: [String: Any]) -> DiskHealth {
        var worst = DiskHealth.healthy
        var anyKnown = false
        for key in ["smart_status", "status", "overview_status"] {
            guard let s = str(d[key])?.lowercased() else { continue }
            anyKnown = true
            let h: DiskHealth
            switch s {
            case "normal", "initialized", "not_initialized", "passed", "ok": h = .healthy
            case "warning", "attention", "danger": h = .warning
            case "critical", "failing", "failed", "crashed", "fail": h = .failing
            default: h = .unknown
            }
            worst = max(worst, h)
        }
        // The box's own wear flags: community-known, so only ever a warning.
        if (d["exceed_bad_sector_thr"] as? Bool) == true || (d["below_remain_life_thr"] as? Bool) == true { worst = max(worst, .warning) }
        return anyKnown ? worst : .unknown
    }

    static func poolStatus(_ s: String?) -> PoolStatus {
        switch s?.lowercased() {
        case "normal": return .normal
        case "degrade", "degraded": return .degraded
        case "crashed", "crash": return .crashed
        default: return .unknown
        }
    }
    private static func str(_ v: Any?) -> String? { (v as? String).flatMap { $0.isEmpty ? nil : $0 } }
    private static func int(_ v: Any?) -> Int? { (v as? NSNumber)?.intValue ?? (v as? String).flatMap(Int.init) }
}
