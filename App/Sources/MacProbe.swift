#if os(macOS)
import SwiftUI
import AppKit
import BackupCore

struct PluggedDisk: Identifiable, Equatable {
    var id: String      // the disk's own id, never its name
    var name: String
    var total: Int64?
    var free: Int64?
}

/// What the Mac knows about Carbon Copy Cloner's note (written by Tools/ccc-after-run.sh after each clone).
enum ClonerNoteState: Equatable {
    case notChecked
    /// No note yet: the one-time step in Carbon Copy Cloner is still to do (or no clone has run since).
    case missing
    /// The note is there but holds no run the app understands.
    case empty
    case found(lastRun: Date, failed: Bool)
}

/// What the Mac found about Backblaze (0.6).
enum BackblazeState: Equatable {
    case notChecked
    /// No record file: Backblaze is not on this Mac (or has never finished a backup).
    case notFound
    /// The record is there but holds no date the app understands.
    case unreadable
    case found(Date)
}

/// What only the Mac can find out: which disks are plugged in, what Time Machine and
/// Carbon Copy Cloner recorded, the mirror box's health, and whether an Apple update is waiting. It only reads.
@MainActor
final class MacProbe: ObservableObject {
    @Published var volumes: [PluggedDisk] = []
    @Published var destinations: [TMDestination] = []
    @Published var clonerDisks: [String] = []
    @Published var timeMachine: TimeMachineAccess = .notChecked
    @Published var clonerNote: ClonerNoteState = .notChecked
    @Published var canReadTimeMachine = false
    @Published var canReadCloner = false
    /// The mirror box: a reading is running / what went wrong last time (plain words), nil when it worked.
    @Published var boxBusy = false
    @Published var boxProblem: String?
    // 0.6: what the Mac reads about itself. nil = could not read ("Can't check"), never "fine".
    @Published var ssd: (used: Int, spare: Int, warning: Bool)? = nil
    @Published var fileVault: Bool?
    @Published var backblaze: BackblazeState = .notChecked
    @Published var photosBytes: Int64?
    /// Copies the Mac has seen plugged in without a break, and since when (for the silent-stop alarm). Not stored.
    private var pluggedSince: [UUID: Date] = [:]
    /// Disks just plugged in: their "last plugged in" is written at once, not after 6 hours.
    private var freshMounts: Set<String> = []
    private var selfReadAt: Date?
    private var photoSamplePending = false
    private var clonerLatest: [String: Date] = [:]
    private var clonerFailures: [String: Date] = [:]
    private var historyRuns: [ClonerRun] = []
    private var updateWaiting: String?
    private weak var store: Store?
    private var timer: Timer?
    private var boxTimer: Timer?

    nonisolated static let recordPath = "/Library/Preferences/com.apple.TimeMachine.plist"
    nonisolated static let clonerTool = "/Applications/Carbon Copy Cloner.app/Contents/MacOS/ccc"
    /// In a folder only an administrator can change; the app has a read-only pass for it.
    nonisolated static var clonerNoteURL: URL {
        URL(fileURLWithPath: "/Library/Application Support/AMS Backup Manager").appendingPathComponent(ClonerNote.fileName)
    }

    func start(store: Store) {
        guard self.store == nil else { return }
        self.store = store
        guard !store.isSample else { pretend(); return }
        let center = NSWorkspace.shared.notificationCenter
        center.addObserver(forName: NSWorkspace.didUnmountNotification, object: nil, queue: .main) { [weak self] _ in Task { @MainActor in self?.refresh() } }
        // A disk plugged in: matched by its volume id, never its name.
        center.addObserver(forName: NSWorkspace.didMountNotification, object: nil, queue: .main) { [weak self] note in
            let url = note.userInfo?[NSWorkspace.volumeURLUserInfoKey] as? URL
            let uuid = (try? url?.resourceValues(forKeys: [.volumeUUIDStringKey]))?.volumeUUIDString
            Task { @MainActor in self?.mounted(uuid) }
        }
        photosBytes = store.library.macReport?.photosLibraryBytes
        timer = Timer.scheduledTimer(withTimeInterval: 1_800, repeats: true) { [weak self] _ in Task { @MainActor in self?.refresh() } }
        boxTimer = Timer.scheduledTimer(withTimeInterval: 6 * 3_600, repeats: true) { [weak self] _ in Task { @MainActor in _ = await self?.readBox() } }
        refresh()
        Task { await checkUpdate() }
        Task { _ = await readBox() }
    }

    /// Sample mode: invented findings for pictures. "-noaccess" shows the two setup panels instead.
    private func pretend() {
        let now = SampleData.now
        #if DEBUG
        if ProcessInfo.processInfo.arguments.contains("-noaccess") {
            timeMachine = .notPermitted; canReadTimeMachine = false
            clonerNote = .missing; canReadCloner = false
            return
        }
        #endif
        let dests = [TMDestination(id: "SAMPLE-1", volumeName: "Home Mirror", lastSnapshot: now.addingTimeInterval(-7_800), isNetwork: true),
                     TMDestination(id: "SAMPLE-2", volumeName: "Swap A", lastSnapshot: now.addingTimeInterval(-18 * 86_400))]
        timeMachine = .readable(dests); destinations = dests; canReadTimeMachine = true
        clonerNote = .found(lastRun: now.addingTimeInterval(-18 * 86_400), failed: false); canReadCloner = true
        clonerDisks = ["Clone"]
        volumes = [PluggedDisk(id: "SAMPLE-V1", name: "Swap A", total: 4_000_000_000_000, free: 560_000_000_000)]
        let r = store?.library.macReport
        ssd = r?.ssdUsedPercent.map { ($0, r?.ssdSparePercent ?? 100, r?.ssdWarning ?? false) }
        fileVault = r?.fileVaultOn
        backblaze = r?.backblazeLast.map { .found($0) } ?? .notFound
        photosBytes = r?.photosLibraryBytes
    }

    /// A disk was plugged in. A known backup disk gets its "last plugged in" at once, and a Time Machine disk a notice.
    private func mounted(_ uuid: String?) {
        guard let store, !store.isSample else { return }
        if let uuid, let copy = store.library.copies.first(where: { $0.volumeUUID == uuid && $0.setUp }) {
            freshMounts.insert(uuid)
            if copy.tool == .timeMachine { MacNotices.plugged(copy, store: store) }
            // Time Machine starts on its own: look at its record again once it has had time to run.
            DispatchQueue.main.asyncAfter(deadline: .now() + 15 * 60) { [weak self] in self?.refresh() }
        }
        refresh()
    }

    /// Opens System Settings at Full Disk Access. Newer macOS first, then the older address.
    /// false: neither opened, so the page must say where to go by hand.
    @discardableResult
    func openPrivacySettings() -> Bool {
        let addresses = ["x-apple.systempreferences:com.apple.settings.PrivacySecurity.extension?Privacy_AllFiles",
                         "x-apple.systempreferences:com.apple.preference.security?Privacy_AllFiles"]
        for a in addresses { if let url = URL(string: a), NSWorkspace.shared.open(url) { return true } }
        return false
    }

    /// Opens Carbon Copy Cloner. false: it is not on this Mac.
    @discardableResult
    func openCloner() -> Bool {
        let ids = ["com.bombich.ccc", "com.bombich.ccc7", "com.bombich.ccc6"]
        let found = ids.lazy.compactMap { NSWorkspace.shared.urlForApplication(withBundleIdentifier: $0) }.first
            ?? (FileManager.default.fileExists(atPath: "/Applications/Carbon Copy Cloner.app") ? URL(fileURLWithPath: "/Applications/Carbon Copy Cloner.app") : nil)
        guard let found else { return false }
        NSWorkspace.shared.openApplication(at: found, configuration: NSWorkspace.OpenConfiguration())
        return true
    }

    func refresh() {
        guard let store, !store.isSample else { return }
        Task {
            // All reading happens off the main thread: a slow disk must never freeze the window.
            let found = await Task.detached { () -> ([PluggedDisk], TimeMachineAccess, String??, String?) in
                (Self.readVolumes(), Self.readTimeMachine(), Self.readNote(), Self.clonerHistory())
            }.value
            volumes = found.0
            historyRuns = found.3.map { ClonerHistory.runs(from: $0) } ?? []
            // 0.6: Backblaze's record every time; the Mac's own disk and FileVault every 6 hours.
            let readSelf = Date().timeIntervalSince(selfReadAt ?? .distantPast) > 6 * 3_600
            let mine = await Task.detached { () -> (BackblazeState, (Int, Int, Bool)??, Bool??) in
                (Self.readBackblaze(), readSelf ? .some(Self.readSSD()) : nil, readSelf ? .some(Self.readFileVault()) : nil)
            }.value
            backblaze = mine.0
            if let s = mine.1 { ssd = s.map { (used: $0.0, spare: $0.1, warning: $0.2) } }
            if let f = mine.2 { fileVault = f }
            if readSelf { selfReadAt = Date() }
            take(found.1, note: found.2, historyReadable: found.3 != nil)
            measurePhotosIfDue()
            #if DEBUG
            print("PROBE tm=\(canReadTimeMachine) ccc=\(canReadCloner) vols=\(volumes.count) dests=\(destinations.count)")
            #endif
        }
    }

    /// The quick look while a setup panel is showing: only Time Machine's record and the clone note.
    func recheckAccess() {
        guard let store, !store.isSample else { return }
        Task {
            let found = await Task.detached { (Self.readTimeMachine(), Self.readNote()) }.value
            take(found.0, note: found.1, historyReadable: !historyRuns.isEmpty)
        }
    }

    /// `note`: nil = no note file; .some(nil) = there but unreadable.
    private func take(_ tm: TimeMachineAccess, note: String??, historyReadable: Bool) {
        timeMachine = tm
        if case .readable(let d) = tm { destinations = d } else { destinations = [] }
        canReadTimeMachine = tm.isReadable
        let noteRuns: [ClonerRun]
        switch note {
        case .none: noteRuns = []; clonerNote = .missing
        case .some(.none): noteRuns = []; clonerNote = .empty
        case .some(.some(let text)):
            noteRuns = ClonerNote.runs(from: text)
            if let last = noteRuns.max(by: { $0.date < $1.date }) { clonerNote = .found(lastRun: last.date, failed: !last.success) } else { clonerNote = .empty }
        }
        let runs = noteRuns + historyRuns
        clonerLatest = ClonerHistory.latestSuccess(runs)
        clonerFailures = ClonerHistory.latestFailure(runs)
        clonerDisks = Array(Set(runs.map(\.destination))).sorted()
        canReadCloner = note != nil || historyReadable
        apply()
    }

    /// Writes what was found into the shared library. A date from here is proof ("Checked by the app").
    private func apply() {
        guard let store else { return }
        let now = store.now
        var lib = store.library
        for c in lib.copies {
            if let uuid = c.volumeUUID, volumes.contains(where: { $0.id == uuid }) { pluggedSince[c.id] = pluggedSince[c.id] ?? now }
            else { pluggedSince[c.id] = nil }
        }
        for i in lib.copies.indices {
            var c = lib.copies[i]
            // "Last plugged in" moves at most every 6 hours, so the shared file is not rewritten all day;
            // a disk that was just plugged in is written at once (0.6).
            if let uuid = c.volumeUUID, let v = volumes.first(where: { $0.id == uuid }),
               now.timeIntervalSince(c.lastSeen ?? .distantPast) > 6 * 3_600 || freshMounts.contains(uuid) {
                c.lastSeen = now; c.freeBytes = v.free ?? c.freeBytes; c.totalBytes = v.total ?? c.totalBytes; c.volumeName = v.name
            }
            // Backblaze's own record: the internet copy's date, checked by the app (0.6).
            if case .found(let last) = backblaze, c.kind == .internet { MacChecks.takeBackblaze(&c, last: last) }
            if let id = c.tmDestinationID, let d = destinations.first(where: { $0.id == id }) {
                // Only forwards: a date never moves back, and the app's finding replaces your word once it is as new.
                if let snap = d.lastSnapshot, snap > (c.lastBackup ?? .distantPast) || (snap == c.lastBackup && c.evidence != .app) { c.lastBackup = snap; c.evidence = .app }
                if let free = d.bytesAvailable, c.volumeUUID == nil { c.freeBytes = free }
            }
            if let disk = c.cccTaskName {
                if let date = clonerLatest[disk], date > (c.lastBackup ?? .distantPast) || (date == c.lastBackup && c.evidence != .app) {
                    c.lastBackup = date; c.evidence = .app
                }
                // A newer run that failed is shown, never hidden; it clears once a good run is newer.
                if let failed = clonerFailures[disk], failed > (c.lastBackup ?? .distantPast) {
                    c.lastFailure = failed
                } else if c.lastFailure != nil && canReadCloner {
                    c.lastFailure = nil
                }
            }
            if c != lib.copies[i] { c.updatedAt = now; lib.copies[i] = c }
        }
        freshMounts.removeAll()
        let bbLast: Date? = { if case .found(let d) = backblaze { return d } else { return nil } }()
        let report = MacReport(macName: Host.current().localizedName ?? "Mac", reportedAt: now, canReadTimeMachine: canReadTimeMachine,
                               canReadCloner: canReadCloner, systemVersion: Self.systemVersion, updateWaiting: updateWaiting,
                               ssdUsedPercent: ssd?.used, ssdSparePercent: ssd?.spare, ssdWarning: ssd?.warning, fileVaultOn: fileVault,
                               backblazeLast: bbLast, photosLibraryBytes: photosBytes)
        let old = lib.macReport
        // Do not rewrite the shared file every half hour when nothing changed.
        let sameFacts = old.map { o -> Bool in
            var same = o; same.reportedAt = now
            return same == report && now.timeIntervalSince(o.reportedAt) < 6 * 3_600
        } ?? false
        if !sameFacts { lib.macReport = report }
        // The Photos library's size: one sample a month at most, for "fills the disk in N months".
        if photoSamplePending, let bytes = photosBytes {
            photoSamplePending = false
            if MacChecks.wantsSizeSample(lib.photoSizes, now: now) { lib.photoSizes.append(SizeSample(date: now, bytes: bytes)) }
        }
        guard !store.isSample else { return }   // practice began while the disks were read
        if lib != store.library { store.library = lib; store.save() }
        MacNotices.silent(MacChecks.silentStops(lib, now: now, pluggedSince: pluggedSince), store: store)
    }

    // MARK: The Photos library (0.6)

    private static let photosMeasuredKey = "photosMeasuredAt"
    private var measuring = false

    /// At most once a day, off the main thread: the size the library takes on the disk.
    private func measurePhotosIfDue() {
        guard let store, !store.isSample, !measuring else { return }
        let last = UserDefaults.standard.object(forKey: Self.photosMeasuredKey) as? Date ?? .distantPast
        guard Date().timeIntervalSince(last) > 86_400 else { return }
        measuring = true
        Task {
            let bytes = await Task.detached(priority: .utility) { Self.measurePhotos() }.value
            measuring = false
            UserDefaults.standard.set(Date(), forKey: Self.photosMeasuredKey)
            photosBytes = bytes
            photoSamplePending = bytes != nil
            apply()
        }
    }

    // MARK: The mirror box

    /// Reads the box once, if it is connected. Returns nil when it worked, else one plain sentence (also kept in `boxProblem`).
    @discardableResult
    func readBox() async -> String? {
        guard let store, !store.isSample else { return nil }
        guard let config = store.library.box?.config, config.isComplete else { boxProblem = nil; return nil }
        guard !boxBusy else { return nil }
        boxBusy = true
        defer { boxBusy = false }
        do {
            let health = try await SynologyClient(config: config).readHealth(now: Date())
            guard !store.isSample else { return nil }   // practice began meanwhile: keep it for the next reading
            store.update { $0.boxHealth = health }
            boxProblem = nil
        } catch {
            boxProblem = BoxWords.sentence(error)
        }
        return boxProblem
    }

    // MARK: Reading, off the main thread

    /// Backblaze's own record of its last finished backup.
    nonisolated static func readBackblaze() -> BackblazeState {
        let url = URL(fileURLWithPath: BackblazeRecord.path)
        guard FileManager.default.fileExists(atPath: url.path) else { return .notFound }
        guard let data = try? Data(contentsOf: url), let date = BackblazeRecord.lastCompleted(data) else { return .unreadable }
        // A date in the future would stick (dates only move forwards): not trusted.
        guard date < Date().addingTimeInterval(3_600) else { return .unreadable }
        return .found(date)
    }

    /// The Mac's own SSD, from its NVMe SMART record. nil: blocked or not an NVMe disk.
    nonisolated static func readSSD() -> (Int, Int, Bool)? {
        let w = ams_nvme_wear()
        guard w.ok == 1 else { return nil }
        return (Int(w.used), Int(w.spare), w.warning != 0)
    }

    /// `fdesetup isactive` prints true or false, no administrator needed. nil: not a plain "true".
    nonisolated static func readFileVault() -> Bool? {
        let p = Process()
        p.executableURL = URL(fileURLWithPath: "/usr/bin/fdesetup")
        p.arguments = ["isactive"]
        let out = Pipe()
        p.standardOutput = out; p.standardError = Pipe()
        do { try p.run() } catch { return nil }
        let killer = DispatchWorkItem { if p.isRunning { p.terminate() } }
        DispatchQueue.global().asyncAfter(deadline: .now() + 10, execute: killer)
        let data = out.fileHandleForReading.readDataToEndOfFile()
        p.waitUntilExit(); killer.cancel()
        // Only "true" is trusted: inside the sandbox fdesetup says "false" even with FileVault on (seen 14 Dec 2026),
        // so "false" means "can't tell" and FileVault becomes your word.
        return String(data: data, encoding: .utf8)?.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() == "true" ? true : nil
    }

    /// The space the Photos library takes on this Mac. nil: not found, or any part could not be read (never a part-size).
    nonisolated static func measurePhotos() -> Int64? {
        // The real home folder, not the app's own container.
        guard let pw = getpwuid(getuid()), let dir = pw.pointee.pw_dir else { return nil }
        let lib = URL(fileURLWithPath: String(cString: dir)).appendingPathComponent("Pictures/Photos Library.photoslibrary")
        let fm = FileManager.default
        let inner = ["originals", "Masters"].map { lib.appendingPathComponent($0).path }
        guard inner.contains(where: { (try? fm.contentsOfDirectory(atPath: $0)) != nil }) else { return nil }
        var failed = false
        let keys: [URLResourceKey] = [.totalFileAllocatedSizeKey, .isRegularFileKey]
        guard let e = fm.enumerator(at: lib, includingPropertiesForKeys: keys, options: [], errorHandler: { _, _ in failed = true; return true }) else { return nil }
        var total: Int64 = 0
        for case let url as URL in e {
            guard let v = try? url.resourceValues(forKeys: Set(keys)), v.isRegularFile == true else { continue }
            total += Int64(v.totalFileAllocatedSize ?? 0)
        }
        return failed || total == 0 ? nil : total
    }

    static var systemVersion: String {
        let v = ProcessInfo.processInfo.operatingSystemVersion
        return "\(v.majorVersion).\(v.minorVersion)" + (v.patchVersion > 0 ? ".\(v.patchVersion)" : "")
    }

    nonisolated static func readTimeMachine() -> TimeMachineAccess {
        do { return TimeMachineAccess.from(data: try Data(contentsOf: URL(fileURLWithPath: recordPath)), error: nil) }
        catch { return TimeMachineAccess.from(data: nil, error: error) }
    }

    /// nil: no note file. .some(nil): there, but not readable as text.
    nonisolated static func readNote() -> String?? {
        let url = clonerNoteURL
        guard FileManager.default.fileExists(atPath: url.path) else { return nil }
        return .some((try? Data(contentsOf: url)).flatMap { String(data: $0, encoding: .utf8) })
    }

    nonisolated static func readVolumes() -> [PluggedDisk] {
        let keys: [URLResourceKey] = [.volumeNameKey, .volumeUUIDStringKey, .volumeTotalCapacityKey, .volumeAvailableCapacityKey, .volumeIsInternalKey, .volumeIsLocalKey]
        let urls = FileManager.default.mountedVolumeURLs(includingResourceValuesForKeys: keys, options: [.skipHiddenVolumes]) ?? []
        return urls.compactMap { url in
            guard let v = try? url.resourceValues(forKeys: Set(keys)), v.volumeIsInternal != true,
                  let id = v.volumeUUIDString, let name = v.volumeName else { return nil }
            return PluggedDisk(id: id, name: name, total: v.volumeTotalCapacity.map(Int64.init), free: v.volumeAvailableCapacity.map(Int64.init))
        }
    }

    /// Asks Carbon Copy Cloner's own tool for its history. Nil: not installed, or not allowed (always so in the sandbox:
    /// the clone note is the way in; this stays as a fallback for a build without the sandbox).
    nonisolated static func clonerHistory() -> String? {
        guard FileManager.default.isExecutableFile(atPath: clonerTool) else { return nil }
        let p = Process()
        p.executableURL = URL(fileURLWithPath: clonerTool)
        p.arguments = ["--history"]
        let out = Pipe()
        p.standardOutput = out; p.standardError = Pipe()
        do { try p.run() } catch { return nil }
        let killer = DispatchWorkItem { if p.isRunning { p.terminate() } }
        DispatchQueue.global().asyncAfter(deadline: .now() + 20, execute: killer)
        let data = out.fileHandleForReading.readDataToEndOfFile()
        p.waitUntilExit(); killer.cancel()
        guard p.terminationStatus == 0, let text = String(data: data, encoding: .utf8), text.contains("|") else { return nil }
        return text
    }

    /// Apple's public list of current system versions. Says only whether a newer macOS of the same family is out.
    private func checkUpdate() async {
        guard let url = URL(string: "https://gdmf.apple.com/v2/pmv") else { return }
        guard let (data, _) = try? await URLSession.shared.data(from: url),
              let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let sets = root["PublicAssetSets"] as? [String: Any], let mac = sets["macOS"] as? [[String: Any]] else { return }
        let mine = ProcessInfo.processInfo.operatingSystemVersion
        func parts(_ s: String) -> [Int] { s.split(separator: ".").compactMap { Int($0) } + [0, 0, 0] }
        let newer = mac.compactMap { $0["ProductVersion"] as? String }
            .map { ($0, parts($0)) }
            .filter { $0.1[0] == mine.majorVersion && ($0.1[1], $0.1[2]) > (mine.minorVersion, mine.patchVersion) }
            .max { ($0.1[1], $0.1[2]) < ($1.1[1], $1.1[2]) }
        updateWaiting = newer.map { "macOS \($0.0)" }
        apply()
    }
}
#endif
