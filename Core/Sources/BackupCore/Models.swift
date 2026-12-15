import Foundation

/// What a copy is. Each kind has its own age limits (see `Limits`).
public enum CopyKind: String, Codable, CaseIterable, Sendable {
    case mirrorBox, swapDisk, clone, internet
    public var word: String {
        switch self {
        case .mirrorBox: return "Mirror box"
        case .swapDisk: return "Swap disk"
        case .clone: return "Full clone"
        case .internet: return "Internet copy"
        }
    }
}

public enum Place: String, Codable, CaseIterable, Sendable {
    case home, work, internet
    public var word: String {
        switch self {
        case .home: return "At home"
        case .work: return "At work"
        case .internet: return "On the internet"
        }
    }
}

public enum Tool: String, Codable, CaseIterable, Sendable {
    case timeMachine, carbonCopyCloner, backblaze, other
    public var word: String {
        switch self {
        case .timeMachine: return "Time Machine"
        case .carbonCopyCloner: return "Carbon Copy Cloner"
        case .backblaze: return "Backblaze"
        case .other: return "Other"
        }
    }
}

/// Where a date comes from. Only `.app` counts as proof.
public enum Evidence: String, Codable, Sendable {
    case app, told, none
    public var word: String {
        switch self {
        case .app: return "Checked by the app"
        case .told: return "You told us"
        case .none: return "Nothing known"
        }
    }
}

public struct BackupCopy: Codable, Identifiable, Equatable, Sendable {
    public var id: UUID
    public var name: String
    public var kind: CopyKind
    public var tool: Tool
    public var place: Place
    /// false: planned but not there yet (the mirror box before it is bought).
    public var setUp: Bool
    public var volumeUUID: String?
    public var volumeName: String?
    public var tmDestinationID: String?
    public var cccTaskName: String?
    public var lastBackup: Date?
    public var evidence: Evidence
    /// The last time the Mac saw this disk plugged in.
    public var lastSeen: Date?
    public var freeBytes: Int64?
    /// The disk's whole size, when the Mac saw it plugged in (0.6, for "92 % full"). Nil: not known.
    public var totalBytes: Int64?
    public var boughtYear: Int?
    /// When the Mac last saw a run for this copy report a problem (Carbon Copy Cloner's note). Nil: none known.
    /// Only counts while it is newer than `lastBackup`.
    public var lastFailure: Date?
    public var updatedAt: Date

    public init(id: UUID = UUID(), name: String, kind: CopyKind, tool: Tool, place: Place, setUp: Bool = true,
                volumeUUID: String? = nil, volumeName: String? = nil, tmDestinationID: String? = nil, cccTaskName: String? = nil,
                lastBackup: Date? = nil, evidence: Evidence = .none, lastSeen: Date? = nil, freeBytes: Int64? = nil,
                boughtYear: Int? = nil, lastFailure: Date? = nil, updatedAt: Date = Date(), totalBytes: Int64? = nil) {
        self.id = id; self.name = name; self.kind = kind; self.tool = tool; self.place = place; self.setUp = setUp
        self.volumeUUID = volumeUUID; self.volumeName = volumeName; self.tmDestinationID = tmDestinationID
        self.cccTaskName = cccTaskName; self.lastBackup = lastBackup; self.evidence = evidence; self.lastSeen = lastSeen
        self.freeBytes = freeBytes; self.boughtYear = boughtYear; self.lastFailure = lastFailure; self.updatedAt = updatedAt
        self.totalBytes = totalBytes
    }
}

/// One photo export to a disk. Asked for every quarter.
public struct PhotoExport: Codable, Identifiable, Equatable, Sendable {
    public var id: UUID
    public var date: Date
    public var itemCount: Int?
    public var copyID: UUID?
    /// 0.6.1: a short note of his own ("Dive trip in, videos left out"). Nil: none.
    public var note: String?
    public init(id: UUID = UUID(), date: Date, itemCount: Int? = nil, copyID: UUID? = nil, note: String? = nil) {
        self.id = id; self.date = date; self.itemCount = itemCount; self.copyID = copyID; self.note = note
    }
}

/// One file brought back from a copy and compared. Never holds the file's name.
public struct RestoreTest: Codable, Identifiable, Equatable, Sendable {
    public var id: UUID
    public var date: Date
    public var copyID: UUID?
    public var passed: Bool
    /// true: the two files were compared byte for byte by the Mac. false: you said it worked.
    public var compared: Bool
    /// true: the yearly drill, a whole folder brought back (0.6). nil/false: one file.
    public var folder: Bool?
    public init(id: UUID = UUID(), date: Date, copyID: UUID? = nil, passed: Bool, compared: Bool, folder: Bool? = nil) {
        self.id = id; self.date = date; self.copyID = copyID; self.passed = passed; self.compared = compared; self.folder = folder
    }
}

public struct SessionRecord: Codable, Identifiable, Equatable, Sendable {
    public var id: UUID
    /// "2026-12"
    public var month: String
    public var startedAt: Date
    public var finishedAt: Date?
    public var done: [String]
    /// Steps put off with "Later". They stay visible on the Overview.
    public var later: [String]
    public var annaTold: Bool
    /// The steps as they were when the session started, so a swap in the middle does not change the list.
    public var steps: [SessionStep]?
    public init(id: UUID = UUID(), month: String, startedAt: Date, finishedAt: Date? = nil, done: [String] = [],
                later: [String] = [], annaTold: Bool = false, steps: [SessionStep]? = nil) {
        self.steps = steps
        self.id = id; self.month = month; self.startedAt = startedAt; self.finishedAt = finishedAt
        self.done = done; self.later = later; self.annaTold = annaTold
    }
}

/// The page "If Martin is not here".
public struct Rescue: Codable, Equatable, Sendable {
    public var whereDisks: String
    public var whatToDo: String
    public var whoToCall: String
    public var accounts: String
    public var updatedAt: Date
    public init(whereDisks: String = "", whatToDo: String = "", whoToCall: String = "", accounts: String = "", updatedAt: Date = Date()) {
        self.whereDisks = whereDisks; self.whatToDo = whatToDo; self.whoToCall = whoToCall; self.accounts = accounts; self.updatedAt = updatedAt
    }
}

public struct AppSettings: Codable, Equatable, Sendable {
    public var ownerName: String
    public var partnerName: String
    /// Phone number or Apple address for the message. Empty: the share sheet is used.
    public var partnerAddress: String
    public var sessionDay: Int
    public var sessionHour: Int
    public var remindersOn: Bool
    /// 0.6: the session steps are read aloud.
    public var readAloud: Bool = false
    /// 0.6: a notice the day before the session: "find your disks".
    public var dayBeforeNudge: Bool = true
    /// 0.6: a notice the morning after the session to take the swap disk to work.
    public var takeDiskReminder: Bool = true
    /// 0.6 (Mac): a notice when a backup disk is plugged in, and the silent-stop alarm.
    public var macNotices: Bool = true
    /// 0.7: the most work he can lose, in days (his answer: one week). "If the Mac died now" compares the newest copy with it.
    public var lossLimitDays: Int = 7
    public var updatedAt: Date = .distantPast
    public init(ownerName: String = "Martin", partnerName: String = "Anna", partnerAddress: String = "",
                sessionDay: Int = 27, sessionHour: Int = 17, remindersOn: Bool = true) {
        self.ownerName = ownerName; self.partnerName = partnerName; self.partnerAddress = partnerAddress
        self.sessionDay = sessionDay; self.sessionHour = sessionHour; self.remindersOn = remindersOn
    }

    private enum Keys: String, CodingKey { case ownerName, partnerName, partnerAddress, sessionDay, sessionHour, remindersOn, readAloud, dayBeforeNudge, takeDiskReminder, macNotices, lossLimitDays, updatedAt }

    /// Tolerant: a missing value reads as its default.
    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: Keys.self)
        ownerName = try c.decodeIfPresent(String.self, forKey: .ownerName) ?? "Martin"
        partnerName = try c.decodeIfPresent(String.self, forKey: .partnerName) ?? "Anna"
        partnerAddress = try c.decodeIfPresent(String.self, forKey: .partnerAddress) ?? ""
        sessionDay = try c.decodeIfPresent(Int.self, forKey: .sessionDay) ?? 27
        sessionHour = try c.decodeIfPresent(Int.self, forKey: .sessionHour) ?? 17
        remindersOn = try c.decodeIfPresent(Bool.self, forKey: .remindersOn) ?? true
        readAloud = try c.decodeIfPresent(Bool.self, forKey: .readAloud) ?? false
        dayBeforeNudge = try c.decodeIfPresent(Bool.self, forKey: .dayBeforeNudge) ?? true
        takeDiskReminder = try c.decodeIfPresent(Bool.self, forKey: .takeDiskReminder) ?? true
        macNotices = try c.decodeIfPresent(Bool.self, forKey: .macNotices) ?? true
        lossLimitDays = max(1, (try? c.decodeIfPresent(Int.self, forKey: .lossLimitDays)) ?? 7)
        updatedAt = try c.decodeIfPresent(Date.self, forKey: .updatedAt) ?? .distantPast
    }
}

/// What the Mac last found out. iPhone and iPad only show it.
public struct MacReport: Codable, Equatable, Sendable {
    public var macName: String
    public var reportedAt: Date
    /// false: the Mac may not read Time Machine's records, so nothing from it is proof.
    public var canReadTimeMachine: Bool
    public var canReadCloner: Bool
    public var systemVersion: String
    public var updateWaiting: String?
    // 0.6 readings. nil = the Mac could not read it, so it is never shown as checked.
    /// The Mac's own SSD: percent of its rated life used, spare left, and the drive's own warning flag.
    public var ssdUsedPercent: Int?
    public var ssdSparePercent: Int?
    public var ssdWarning: Bool?
    /// FileVault on the Mac's own disk.
    public var fileVaultOn: Bool?
    /// Backblaze's own record on this Mac: last finished backup and files still to send.
    public var backblazeLast: Date?
    public var backblazeRemaining: Int?
    /// Size of the Photos library on this Mac, and whether its originals are all on this Mac.
    public var photosLibraryBytes: Int64?
    public var photosOriginalsHere: Bool?
    public init(macName: String, reportedAt: Date, canReadTimeMachine: Bool, canReadCloner: Bool, systemVersion: String, updateWaiting: String? = nil,
                ssdUsedPercent: Int? = nil, ssdSparePercent: Int? = nil, ssdWarning: Bool? = nil, fileVaultOn: Bool? = nil,
                backblazeLast: Date? = nil, backblazeRemaining: Int? = nil, photosLibraryBytes: Int64? = nil, photosOriginalsHere: Bool? = nil) {
        self.macName = macName; self.reportedAt = reportedAt; self.canReadTimeMachine = canReadTimeMachine
        self.canReadCloner = canReadCloner; self.systemVersion = systemVersion; self.updateWaiting = updateWaiting
        self.ssdUsedPercent = ssdUsedPercent; self.ssdSparePercent = ssdSparePercent; self.ssdWarning = ssdWarning; self.fileVaultOn = fileVaultOn
        self.backblazeLast = backblazeLast; self.backblazeRemaining = backblazeRemaining
        self.photosLibraryBytes = photosLibraryBytes; self.photosOriginalsHere = photosOriginalsHere
    }
}

/// A fact the app cannot check for itself: the person says so. Always shown as "your word", never as checked (0.6).
/// Fixed ids, see `WordCheck.Key`.
public struct WordCheck: Codable, Identifiable, Equatable, Sendable {
    public enum Key: String, CaseIterable, Sendable {
        case macMiniUnique, iPhoneBackup, iPadBackup, twoStep, photosOriginals, backblaze, fileVault, oneUnplugged
    }
    public var id: String
    public var confirmedAt: Date
    /// true: fine (yes, done, on). false: not fine.
    public var answer: Bool
    /// 0.7: "Not sure". Then `answer` means nothing; the question comes again at the next session.
    public var unsure: Bool?
    public init(id: String, confirmedAt: Date, answer: Bool, unsure: Bool? = nil) {
        self.id = id; self.confirmedAt = confirmedAt; self.answer = answer; self.unsure = unsure
    }
    /// A real Yes or No (not "Not sure").
    public var sure: Bool { unsure != true }
}

/// A month's session left out on purpose, with the reason (0.6).
public struct SessionSkip: Codable, Identifiable, Equatable, Sendable {
    public var id: UUID
    public var month: String
    public var reason: String
    public var at: Date
    public init(id: UUID = UUID(), month: String, reason: String, at: Date) { self.id = id; self.month = month; self.reason = reason; self.at = at }
}

/// Where a recovery key or code is kept: the PLACE only, never the key itself (0.6).
public struct KeyPlace: Codable, Identifiable, Equatable, Sendable {
    public var id: UUID
    public var what: String
    public var place: String
    public var updatedAt: Date
    public init(id: UUID = UUID(), what: String, place: String, updatedAt: Date) { self.id = id; self.what = what; self.place = place; self.updatedAt = updatedAt }
}

/// A disk taken out of service (0.6). The copy itself is removed; this keeps the record.
public struct RetiredDisk: Codable, Identifiable, Equatable, Sendable {
    public var id: UUID
    public var name: String
    public var date: Date
    /// true: you said it was erased before it left the house.
    public var erased: Bool
    public init(id: UUID = UUID(), name: String, date: Date, erased: Bool) { self.id = id; self.name = name; self.date = date; self.erased = erased }
}

/// The Photos library's size on a day, measured by the Mac (0.6), for "disk full in N months".
public struct SizeSample: Codable, Identifiable, Equatable, Sendable {
    public var id: UUID
    public var date: Date
    public var bytes: Int64
    public init(id: UUID = UUID(), date: Date, bytes: Int64) { self.id = id; self.date = date; self.bytes = bytes }
}

/// The monthly "Backup session" event: which day and hour it was put in for, on which device, and when (0.6.4).
public struct CalendarMark: Codable, Equatable, Sendable {
    public var day: Int
    public var hour: Int
    public var device: String
    public var at: Date
    public init(day: Int, hour: Int, device: String, at: Date) { self.day = day; self.hour = hour; self.device = device; self.at = at }
}

public enum CalendarState: Equatable, Sendable { case notAdded, upToDate, changed }

/// "I'm away until <date>" (0.7). Shared by every device; the newest change wins.
public struct AwayPlan: Codable, Equatable, Sendable {
    public var on: Bool
    /// The day he is back (any time of that day).
    public var until: Date
    public var updatedAt: Date
    public init(on: Bool, until: Date, updatedAt: Date) { self.on = on; self.until = until; self.updatedAt = updatedAt }
}

/// The guided start of the internet copy (0.7): what he said he did. Your word only; the finished first backup is read by the Mac.
public struct InternetSetup: Codable, Equatable, Sendable {
    public var signedUpAt: Date?
    public var installedAt: Date?
    public var updatedAt: Date
    public init(signedUpAt: Date? = nil, installedAt: Date? = nil, updatedAt: Date) {
        self.signedUpAt = signedUpAt; self.installedAt = installedAt; self.updatedAt = updatedAt
    }
}

/// Any JSON value, kept as it was read (0.7): parts of the file this build does not know are written back unchanged.
public enum JSONValue: Codable, Equatable, Sendable {
    case string(String), number(Double), bool(Bool), null, array([JSONValue]), object([String: JSONValue])
    public init(from decoder: Decoder) throws {
        let c = try decoder.singleValueContainer()
        if c.decodeNil() { self = .null }
        else if let b = try? c.decode(Bool.self) { self = .bool(b) }
        else if let n = try? c.decode(Double.self) { self = .number(n) }
        else if let s = try? c.decode(String.self) { self = .string(s) }
        else if let a = try? c.decode([JSONValue].self) { self = .array(a) }
        else { self = .object(try c.decode([String: JSONValue].self)) }
    }
    public func encode(to encoder: Encoder) throws {
        var c = encoder.singleValueContainer()
        switch self {
        case .string(let s): try c.encode(s)
        case .number(let n): try c.encode(n)
        case .bool(let b): try c.encode(b)
        case .null: try c.encodeNil()
        case .array(let a): try c.encode(a)
        case .object(let o): try c.encode(o)
        }
    }
}

struct AnyKey: CodingKey {
    var stringValue: String
    var intValue: Int? { nil }
    init(_ s: String) { stringValue = s }
    init?(stringValue: String) { self.stringValue = stringValue }
    init?(intValue: Int) { return nil }
}

public struct Library: Codable, Equatable, Sendable {
    public var formatVersion: Int
    public var copies: [BackupCopy]
    public var photoExports: [PhotoExport]
    public var restoreTests: [RestoreTest]
    public var sessions: [SessionRecord]
    public var rescue: Rescue
    public var settings: AppSettings
    public var macReport: MacReport?
    /// Ids removed on purpose, so a late device does not bring them back.
    public var removed: [UUID]
    /// The mirror box's last reading, made by the Mac. iPhone and iPad only show it.
    public var boxHealth: BoxHealth?
    /// Where the mirror box is and which account reads it. Never the password.
    public var box: BoxSettings?
    // 0.6
    public var wordChecks: [WordCheck]
    public var skips: [SessionSkip]
    public var keyPlaces: [KeyPlace]
    public var retired: [RetiredDisk]
    public var photoSizes: [SizeSample]
    /// When the yearly letter for the partner was last made.
    public var letterMadeAt: Date?
    /// 0.6.4: the monthly calendar event, shared by all devices so it is added once.
    public var calendar: CalendarMark?
    // 0.7
    public var away: AwayPlan?
    public var internetSetup: InternetSetup?
    /// Top-level parts written by a newer build: kept and written back unchanged, never dropped.
    public var extras: [String: JSONValue] = [:]

    /// 2 since 0.7: an older build (format 1) sees a newer file and saves nothing, so it cannot drop the 0.7 parts.
    public static let currentFormat = 2

    public init(copies: [BackupCopy] = [], photoExports: [PhotoExport] = [], restoreTests: [RestoreTest] = [],
                sessions: [SessionRecord] = [], rescue: Rescue = Rescue(), settings: AppSettings = AppSettings(),
                macReport: MacReport? = nil, removed: [UUID] = [], boxHealth: BoxHealth? = nil, box: BoxSettings? = nil,
                wordChecks: [WordCheck] = [], skips: [SessionSkip] = [], keyPlaces: [KeyPlace] = [], retired: [RetiredDisk] = [],
                photoSizes: [SizeSample] = [], letterMadeAt: Date? = nil, calendar: CalendarMark? = nil) {
        self.formatVersion = Self.currentFormat
        self.copies = copies; self.photoExports = photoExports; self.restoreTests = restoreTests
        self.sessions = sessions; self.rescue = rescue; self.settings = settings; self.macReport = macReport; self.removed = removed
        self.boxHealth = boxHealth; self.box = box
        self.wordChecks = wordChecks; self.skips = skips; self.keyPlaces = keyPlaces; self.retired = retired
        self.photoSizes = photoSizes; self.letterMadeAt = letterMadeAt; self.calendar = calendar
    }

    private enum Keys: String, CodingKey { case formatVersion, copies, photoExports, restoreTests, sessions, rescue, settings, macReport, removed, boxHealth, box,
        wordChecks, skips, keyPlaces, retired, photoSizes, letterMadeAt, calendar, away, internetSetup }

    /// Tolerant: a missing part reads as empty, so an older file still opens.
    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: Keys.self)
        formatVersion = try c.decodeIfPresent(Int.self, forKey: .formatVersion) ?? 1
        copies = try c.decodeIfPresent([BackupCopy].self, forKey: .copies) ?? []
        photoExports = try c.decodeIfPresent([PhotoExport].self, forKey: .photoExports) ?? []
        restoreTests = try c.decodeIfPresent([RestoreTest].self, forKey: .restoreTests) ?? []
        sessions = try c.decodeIfPresent([SessionRecord].self, forKey: .sessions) ?? []
        rescue = try c.decodeIfPresent(Rescue.self, forKey: .rescue) ?? Rescue()
        settings = try c.decodeIfPresent(AppSettings.self, forKey: .settings) ?? AppSettings()
        macReport = try c.decodeIfPresent(MacReport.self, forKey: .macReport)
        removed = try c.decodeIfPresent([UUID].self, forKey: .removed) ?? []
        // The box parts are extras: a part this build cannot read is dropped, never the whole file.
        boxHealth = (try? c.decodeIfPresent(BoxHealth.self, forKey: .boxHealth)) ?? nil
        box = (try? c.decodeIfPresent(BoxSettings.self, forKey: .box)) ?? nil
        wordChecks = (try? c.decodeIfPresent([WordCheck].self, forKey: .wordChecks)) ?? []
        skips = (try? c.decodeIfPresent([SessionSkip].self, forKey: .skips)) ?? []
        keyPlaces = (try? c.decodeIfPresent([KeyPlace].self, forKey: .keyPlaces)) ?? []
        retired = (try? c.decodeIfPresent([RetiredDisk].self, forKey: .retired)) ?? []
        photoSizes = (try? c.decodeIfPresent([SizeSample].self, forKey: .photoSizes)) ?? []
        letterMadeAt = try? c.decodeIfPresent(Date.self, forKey: .letterMadeAt)
        calendar = (try? c.decodeIfPresent(CalendarMark.self, forKey: .calendar)) ?? nil
        away = (try? c.decodeIfPresent(AwayPlan.self, forKey: .away)) ?? nil
        internetSetup = (try? c.decodeIfPresent(InternetSetup.self, forKey: .internetSetup)) ?? nil
        let all = try decoder.container(keyedBy: AnyKey.self)
        for key in all.allKeys where Keys(rawValue: key.stringValue) == nil {
            if let v = try? all.decode(JSONValue.self, forKey: key) { extras[key.stringValue] = v }
        }
    }

    public func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: Keys.self)
        try c.encode(formatVersion, forKey: .formatVersion)
        try c.encode(copies, forKey: .copies)
        try c.encode(photoExports, forKey: .photoExports)
        try c.encode(restoreTests, forKey: .restoreTests)
        try c.encode(sessions, forKey: .sessions)
        try c.encode(rescue, forKey: .rescue)
        try c.encode(settings, forKey: .settings)
        try c.encodeIfPresent(macReport, forKey: .macReport)
        try c.encode(removed, forKey: .removed)
        try c.encodeIfPresent(boxHealth, forKey: .boxHealth)
        try c.encodeIfPresent(box, forKey: .box)
        try c.encode(wordChecks, forKey: .wordChecks)
        try c.encode(skips, forKey: .skips)
        try c.encode(keyPlaces, forKey: .keyPlaces)
        try c.encode(retired, forKey: .retired)
        try c.encode(photoSizes, forKey: .photoSizes)
        try c.encodeIfPresent(letterMadeAt, forKey: .letterMadeAt)
        try c.encodeIfPresent(calendar, forKey: .calendar)
        try c.encodeIfPresent(away, forKey: .away)
        try c.encodeIfPresent(internetSetup, forKey: .internetSetup)
        var more = encoder.container(keyedBy: AnyKey.self)
        for (k, v) in extras where Keys(rawValue: k) == nil { try more.encode(v, forKey: AnyKey(k)) }
    }

    /// The plan agreed on 14 Dec 2026: five copies, none proven yet.
    public static func starter(now: Date = Date()) -> Library {
        // Fixed ids: every device starts with the SAME five copies, so joining two devices never doubles them.
        func id(_ n: Int) -> UUID { UUID(uuidString: "A0000000-0000-4000-8000-00000000000\(n)")! }
        let start = Date(timeIntervalSince1970: 0)
        _ = now
        return Library(copies: [
            BackupCopy(id: id(1), name: "Mirror box", kind: .mirrorBox, tool: .timeMachine, place: .home, setUp: false, updatedAt: start),
            BackupCopy(id: id(2), name: "Swap disk A", kind: .swapDisk, tool: .timeMachine, place: .home, updatedAt: start),
            BackupCopy(id: id(3), name: "Swap disk B", kind: .swapDisk, tool: .timeMachine, place: .work, updatedAt: start),
            BackupCopy(id: id(4), name: "Full clone of the Mac", kind: .clone, tool: .carbonCopyCloner, place: .home, updatedAt: start),
            BackupCopy(id: id(5), name: "Internet copy", kind: .internet, tool: .backblaze, place: .internet, setUp: false, updatedAt: start),
        ])
    }
}
