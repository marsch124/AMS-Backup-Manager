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
    public var boughtYear: Int?
    public var updatedAt: Date

    public init(id: UUID = UUID(), name: String, kind: CopyKind, tool: Tool, place: Place, setUp: Bool = true,
                volumeUUID: String? = nil, volumeName: String? = nil, tmDestinationID: String? = nil, cccTaskName: String? = nil,
                lastBackup: Date? = nil, evidence: Evidence = .none, lastSeen: Date? = nil, freeBytes: Int64? = nil,
                boughtYear: Int? = nil, updatedAt: Date = Date()) {
        self.id = id; self.name = name; self.kind = kind; self.tool = tool; self.place = place; self.setUp = setUp
        self.volumeUUID = volumeUUID; self.volumeName = volumeName; self.tmDestinationID = tmDestinationID
        self.cccTaskName = cccTaskName; self.lastBackup = lastBackup; self.evidence = evidence; self.lastSeen = lastSeen
        self.freeBytes = freeBytes; self.boughtYear = boughtYear; self.updatedAt = updatedAt
    }
}

/// One photo export to a disk. Asked for every quarter.
public struct PhotoExport: Codable, Identifiable, Equatable, Sendable {
    public var id: UUID
    public var date: Date
    public var itemCount: Int?
    public var copyID: UUID?
    public init(id: UUID = UUID(), date: Date, itemCount: Int? = nil, copyID: UUID? = nil) {
        self.id = id; self.date = date; self.itemCount = itemCount; self.copyID = copyID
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
    public init(id: UUID = UUID(), date: Date, copyID: UUID? = nil, passed: Bool, compared: Bool) {
        self.id = id; self.date = date; self.copyID = copyID; self.passed = passed; self.compared = compared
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
    public init(id: UUID = UUID(), month: String, startedAt: Date, finishedAt: Date? = nil, done: [String] = [],
                later: [String] = [], annaTold: Bool = false) {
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
    public init(ownerName: String = "Martin", partnerName: String = "Anna", partnerAddress: String = "",
                sessionDay: Int = 27, sessionHour: Int = 17, remindersOn: Bool = true) {
        self.ownerName = ownerName; self.partnerName = partnerName; self.partnerAddress = partnerAddress
        self.sessionDay = sessionDay; self.sessionHour = sessionHour; self.remindersOn = remindersOn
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
    public init(macName: String, reportedAt: Date, canReadTimeMachine: Bool, canReadCloner: Bool, systemVersion: String, updateWaiting: String? = nil) {
        self.macName = macName; self.reportedAt = reportedAt; self.canReadTimeMachine = canReadTimeMachine
        self.canReadCloner = canReadCloner; self.systemVersion = systemVersion; self.updateWaiting = updateWaiting
    }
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

    public static let currentFormat = 1

    public init(copies: [BackupCopy] = [], photoExports: [PhotoExport] = [], restoreTests: [RestoreTest] = [],
                sessions: [SessionRecord] = [], rescue: Rescue = Rescue(), settings: AppSettings = AppSettings(),
                macReport: MacReport? = nil, removed: [UUID] = []) {
        self.formatVersion = Self.currentFormat
        self.copies = copies; self.photoExports = photoExports; self.restoreTests = restoreTests
        self.sessions = sessions; self.rescue = rescue; self.settings = settings; self.macReport = macReport; self.removed = removed
    }

    private enum Keys: String, CodingKey { case formatVersion, copies, photoExports, restoreTests, sessions, rescue, settings, macReport, removed }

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
    }

    /// The plan agreed on 14 Dec 2026: five copies, none proven yet.
    public static func starter(now: Date = Date()) -> Library {
        Library(copies: [
            BackupCopy(name: "Mirror box", kind: .mirrorBox, tool: .timeMachine, place: .home, setUp: false, updatedAt: now),
            BackupCopy(name: "Swap disk A", kind: .swapDisk, tool: .timeMachine, place: .home, updatedAt: now),
            BackupCopy(name: "Swap disk B", kind: .swapDisk, tool: .timeMachine, place: .work, updatedAt: now),
            BackupCopy(name: "Full clone of the Mac", kind: .clone, tool: .carbonCopyCloner, place: .home, updatedAt: now),
            BackupCopy(name: "Internet copy", kind: .internet, tool: .backblaze, place: .internet, setUp: false, updatedAt: now),
        ])
    }
}
