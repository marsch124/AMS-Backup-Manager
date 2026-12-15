import Foundation

// 0.6 Mac checks: rules for what the Mac reads about itself and its disks, and for "your word" checks.
// Pure rules only; the Mac's readers live in App/Sources/MacProbe.swift.

public enum MacChecks {
    /// Time Machine quiet this long while the Mac was on: the silent-stop alarm.
    public static let silentDays = 3.0
    /// A disk is "filling up" under 10 % free or under 100 GB free.
    public static let fullShare = 0.10
    public static let fullBytes: Int64 = 100_000_000_000
    /// The Mac's own disk: care from 80 % worn or under 10 % spare (or the drive's own warning).
    public static let wornPercent = 80
    public static let sparePercent = 10
    /// Photos filling the smallest swap disk in under this many months: care.
    public static let photoMonths = 6.0
    public static let daysPerMonth = 30.44

    // MARK: 3 Silent stop

    /// Time Machine copies that should run on their own (the mirror box over Wi-Fi, or a disk plugged in all along)
    /// but have not written for more than 3 days while the Mac was on (it reported within the last day).
    /// `pluggedSince`: copies the Mac has seen plugged in without a break, and since when (Mac only, not stored).
    public static func silentStops(_ library: Library, now: Date, pluggedSince: [UUID: Date] = [:]) -> [BackupCopy] {
        guard let report = library.macReport, now.timeIntervalSince(report.reportedAt) < 86_400, report.canReadTimeMachine else { return [] }
        let limit = silentDays * 86_400
        return library.copies.filter { c in
            guard c.setUp, c.tool == .timeMachine, c.evidence == .app, let last = c.lastBackup else { return false }
            guard now.timeIntervalSince(last) > limit else { return false }
            if c.kind == .mirrorBox { return true }
            if let since = pluggedSince[c.id] { return now.timeIntervalSince(since) > limit }
            return false
        }
    }

    // MARK: 4 Disk filling up

    public struct Fullness: Equatable, Sendable {
        /// Percent full, when the disk's size is known.
        public var percentFull: Int?
        public var freeBytes: Int64
    }

    /// nil: enough room, or nothing known.
    public static func fullness(_ copy: BackupCopy) -> Fullness? {
        guard copy.setUp, copy.kind != .internet, let free = copy.freeBytes, free >= 0 else { return nil }
        var percent: Int?
        if let total = copy.totalBytes, total > 0 {
            percent = min(100, max(0, Int((Double(total - free) / Double(total) * 100).rounded())))
        }
        let lowShare = copy.totalBytes.map { $0 > 0 && Double(free) / Double($0) < fullShare } ?? false
        guard free < fullBytes || lowShare else { return nil }
        return Fullness(percentFull: percent, freeBytes: free)
    }

    /// "Swap disk A is 92 % full" or "Swap disk A has 80 GB free".
    public static func fullTitle(_ copy: BackupCopy, _ f: Fullness) -> String {
        if let p = f.percentFull { return "\(copy.name) is \(p) % full" }
        return "\(copy.name) has \(ByteCountFormatter.string(fromByteCount: f.freeBytes, countStyle: .file)) free"
    }

    // MARK: 35 Photos growth

    /// Months until `freeBytes` is used up at the growth rate of the samples. nil: too few samples (two, at least 25 days apart),
    /// or the library is not growing.
    public static func monthsUntilFull(_ samples: [SizeSample], freeBytes: Int64) -> Double? {
        let sorted = samples.sorted { $0.date < $1.date }
        guard let first = sorted.first, let last = sorted.last, freeBytes >= 0 else { return nil }
        let days = last.date.timeIntervalSince(first.date) / 86_400
        guard days >= 25 else { return nil }
        let perMonth = Double(last.bytes - first.bytes) / (days / daysPerMonth)
        guard perMonth > 0 else { return nil }
        return Double(freeBytes) / perMonth
    }

    /// The smallest swap disk (least free space) and how many months until the photos fill it.
    public static func photoGrowth(_ library: Library) -> (disk: BackupCopy, months: Double)? {
        let swaps = library.copies.filter { $0.kind == .swapDisk && $0.setUp && $0.freeBytes != nil }
        guard let smallest = swaps.min(by: { ($0.freeBytes ?? 0) < ($1.freeBytes ?? 0) }),
              let months = monthsUntilFull(library.photoSizes, freeBytes: smallest.freeBytes ?? 0) else { return nil }
        return (smallest, months)
    }

    /// "At this rate the photos fill Swap disk A in about 14 months".
    public static func photoGrowthSentence(_ disk: BackupCopy, months: Double) -> String {
        if months > 120 { return "At this rate the photos fill \(disk.name) in more than 10 years" }
        if months < 1 { return "At this rate the photos fill \(disk.name) within a month" }
        let m = Int(months.rounded())
        return "At this rate the photos fill \(disk.name) in about \(m) \(m == 1 ? "month" : "months")"
    }

    /// A sample is added at most once a month.
    public static func wantsSizeSample(_ samples: [SizeSample], now: Date) -> Bool {
        guard let last = samples.map(\.date).max() else { return true }
        return now.timeIntervalSince(last) >= 28 * 86_400
    }

    // MARK: 5 The Mac's own disk

    public static func ssdWorn(_ report: MacReport) -> Bool {
        (report.ssdUsedPercent ?? 0) >= wornPercent || (report.ssdSparePercent.map { $0 < sparePercent } ?? false) || report.ssdWarning == true
    }

    // MARK: 6 Backblaze

    /// Backblaze's own record moves the internet copy's date forwards, as "Checked by the app". true: the copy changed.
    @discardableResult
    public static func takeBackblaze(_ copy: inout BackupCopy, last: Date) -> Bool {
        guard copy.tool == .backblaze else { return false }
        guard last > (copy.lastBackup ?? .distantPast) || (last == copy.lastBackup && copy.evidence != .app) else { return false }
        copy.lastBackup = last; copy.evidence = .app
        return true
    }

    // MARK: Your word

    /// How often each your-word check is asked again, in months. The ONE rule for every page (This Mac, Rescue).
    public static func askEvery(_ key: WordCheck.Key) -> Int {
        switch key {
        case .oneUnplugged, .iPhoneBackup, .iPadBackup: return 1
        case .macMiniUnique: return 3
        case .twoStep, .photosOriginals, .backblaze, .fileVault: return 12
        }
    }

    public static func word(_ library: Library, _ key: WordCheck.Key) -> WordCheck? {
        library.wordChecks.first { $0.id == key.rawValue }
    }

    /// true: never said, or said longer ago than the interval: ask again.
    public static func wordDue(_ check: WordCheck?, everyMonths: Int, now: Date) -> Bool {
        guard let check else { return true }
        // 0.7: "Not sure" is asked again at the next monthly session.
        let months = check.sure ? everyMonths : min(everyMonths, 1)
        guard let due = Rules.calendar.date(byAdding: .month, value: months, to: check.confirmedAt) else { return true }
        return now >= due
    }

    // MARK: Today

    public static func careItems(_ library: Library, now: Date) -> [CareItem] {
        var items: [CareItem] = []
        for c in silentStops(library, now: now) {
            let d = Rules.days(from: c.lastBackup ?? now, to: now)
            items.append(CareItem(id: "silent-\(c.id)", title: "Time Machine has gone quiet",
                                  detail: "No backup to \(c.name) for \(d) days while the Mac was on. Open Time Machine settings and look.",
                                  symbol: "clock.badge.exclamationmark.fill"))
        }
        for c in library.copies {
            if let f = fullness(c) {
                items.append(CareItem(id: "full-\(c.id)", title: fullTitle(c, f),
                                      detail: c.tool == .timeMachine ? "Time Machine then removes its oldest backups. Plan a bigger disk."
                                                                     : "The copy may stop when the disk is full. Plan a bigger disk.",
                                      symbol: "externaldrive.fill.badge.exclamationmark"))
            }
        }
        if let report = library.macReport {
            if ssdWorn(report) {
                let worn = report.ssdUsedPercent.map { "It is \($0) % worn. " } ?? ""
                items.append(CareItem(id: "ssd", title: "This Mac's own disk is wearing out",
                                      detail: worn + "Keep the backups fresh and plan a new disk or Mac.", symbol: "internaldrive.fill"))
            }
            if report.fileVaultOn == false {
                items.append(CareItem(id: "filevault", title: "FileVault is off on this Mac",
                                      detail: "A lost Mac can then be read by anyone. Switch it on in System Settings, Privacy & Security.", symbol: "lock.open.fill"))
            }
        }
        if library.macReport?.fileVaultOn == nil, word(library, .fileVault).map({ $0.sure && !$0.answer }) == true {
            items.append(CareItem(id: "filevault", title: "FileVault is off on this Mac",
                                  detail: "Your word. Switch it on in System Settings, Privacy & Security.", symbol: "lock.open.fill"))
        }
        if let g = photoGrowth(library), g.months < photoMonths {
            items.append(CareItem(id: "photos-full", title: "Photos will soon fill \(g.disk.name)",
                                  detail: photoGrowthSentence(g.disk, months: g.months) + ". Plan a bigger disk.", symbol: "photo.stack.fill"))
        }
        return items
    }
}

/// Backblaze's own record on the Mac: `bzstat_lastbackupcompleted.xml`, attribute `gmt_millis` of `lastbackupcompleted`
/// (epoch milliseconds). Files still to send: no known source, so never read.
public enum BackblazeRecord {
    public static let path = "/Library/Backblaze.bzpkg/bzdata/bzreports/bzstat_lastbackupcompleted.xml"

    /// nil: not the record, or no sensible date in it.
    public static func lastCompleted(_ data: Data) -> Date? {
        let finder = Finder()
        let parser = XMLParser(data: data)
        parser.delegate = finder
        _ = parser.parse()
        guard let ms = finder.millis, ms > 946_684_800_000 else { return nil }   // after 1 Jan 2000
        return Date(timeIntervalSince1970: ms / 1000)
    }

    private final class Finder: NSObject, XMLParserDelegate {
        var millis: Double?
        func parser(_ parser: XMLParser, didStartElement name: String, namespaceURI: String?, qualifiedName: String?, attributes: [String: String] = [:]) {
            guard millis == nil, name.lowercased() == "lastbackupcompleted",
                  let raw = attributes.first(where: { $0.key.lowercased() == "gmt_millis" })?.value,
                  let v = Double(raw.trimmingCharacters(in: .whitespaces)) else { return }
            millis = v
        }
    }
}

// MARK: Mirror box extras (0.6): Time Machine folder limit and update. Answer shapes are not proven; tolerant, nil when unsure.

public enum SynologyExtrasParser {
    /// `SYNO.Core.Share` `list` with `additional=["share_quota"]`: finds the Time Machine folder and its limit.
    /// Limit in MB under `quota_value` / `share_quota` (0 = no limit); used under `share_quota_used` (MB).
    public static func timeMachineShare(_ data: Data) -> BoxShareQuota? {
        guard let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any], (root["success"] as? Bool) != false else { return nil }
        let body = (root["data"] as? [String: Any]) ?? root
        guard let shares = body["shares"] as? [[String: Any]] else { return nil }
        func isTM(_ s: [String: Any]) -> Bool {
            for key in ["is_time_machine", "enable_time_machine", "time_machine", "is_timemachine"] {
                if let b = s[key] as? Bool { return b }
                if let n = s[key] as? NSNumber { return n.boolValue }
            }
            let name = ((s["name"] as? String) ?? "").lowercased().replacingOccurrences(of: " ", with: "").replacingOccurrences(of: "_", with: "")
            return name.contains("timemachine")
        }
        guard let tm = shares.first(where: isTM), let name = tm["name"] as? String else { return nil }
        let extra = (tm["additional"] as? [String: Any]) ?? [:]
        func mb(_ keys: [String]) -> Double? {
            for k in keys { for src in [tm, extra] {
                if let n = src[k] as? NSNumber { return n.doubleValue }
                if let s = src[k] as? String, let v = Double(s) { return v }
                if let d = src[k] as? [String: Any], let n = (d["quota_value"] ?? d["value"]) as? NSNumber { return n.doubleValue }
            } }
            return nil
        }
        guard let limit = mb(["quota_value", "share_quota"]) else { return nil }   // no limit field: not understood
        let used = mb(["share_quota_used", "quota_used"])
        return BoxShareQuota(name: name, limitBytes: limit > 0 ? Int64(limit * 1_048_576) : nil, usedBytes: used.map { Int64($0 * 1_048_576) })
    }

    /// `SYNO.Core.Upgrade.Server` `check` (data.available / data.update.available, version) or
    /// `SYNO.Core.Upgrade` `basic_status` ({allow_upgrade, status}; "none" = up to date). nil: not understood.
    public static func update(_ data: Data) -> (waiting: Bool, version: String?)? {
        guard let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any], (root["success"] as? Bool) != false else { return nil }
        let body = (root["data"] as? [String: Any]) ?? root
        for src in [(body["update"] as? [String: Any]) ?? [:], body] {
            if let a = src["available"] as? Bool {
                let v = (src["version"] as? String) ?? (src["version_string"] as? String)
                return (a, a ? v : nil)
            }
        }
        if let status = (body["status"] as? String)?.lowercased() {
            if status == "none" || status == "up_to_date" || status == "uptodate" { return (false, nil) }
            if let allow = body["allow_upgrade"] as? Bool, allow, ["available", "ready", "downloaded"].contains(status) { return (true, body["version"] as? String) }
        }
        return nil
    }
}
