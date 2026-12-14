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

/// What only the Mac can find out: which disks are plugged in, what Time Machine and
/// Carbon Copy Cloner recorded, and whether an Apple update is waiting. It only reads.
@MainActor
final class MacProbe: ObservableObject {
    @Published var volumes: [PluggedDisk] = []
    @Published var destinations: [TMDestination] = []
    @Published var clonerDisks: [String] = []
    @Published var canReadTimeMachine = false
    @Published var canReadCloner = false
    private var clonerLatest: [String: Date] = [:]
    private var updateWaiting: String?
    private weak var store: Store?
    private var timer: Timer?

    nonisolated static let recordPath = "/Library/Preferences/com.apple.TimeMachine.plist"
    nonisolated static let clonerTool = "/Applications/Carbon Copy Cloner.app/Contents/MacOS/ccc"

    func start(store: Store) {
        guard self.store == nil else { return }
        self.store = store
        guard !store.isSample else {
            canReadTimeMachine = true; canReadCloner = true
            return
        }
        let center = NSWorkspace.shared.notificationCenter
        for name in [NSWorkspace.didMountNotification, NSWorkspace.didUnmountNotification] {
            center.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in Task { @MainActor in self?.refresh() } }
        }
        timer = Timer.scheduledTimer(withTimeInterval: 1_800, repeats: true) { [weak self] _ in Task { @MainActor in self?.refresh() } }
        refresh()
        Task { await checkUpdate() }
    }

    func openPrivacySettings() {
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_AllFiles") { NSWorkspace.shared.open(url) }
    }

    func refresh() {
        guard let store, !store.isSample else { return }
        Task {
            // All reading happens off the main thread: a slow disk must never freeze the window.
            let found = await Task.detached { () -> ([PluggedDisk], [TMDestination]?, String?) in
                let vols = Self.readVolumes()
                let dests = (try? Data(contentsOf: URL(fileURLWithPath: Self.recordPath))).flatMap { TimeMachineRecord.destinations(from: $0) }
                return (vols, dests, Self.clonerHistory())
            }.value
            volumes = found.0
            destinations = found.1 ?? []
            canReadTimeMachine = found.1 != nil
            let text = found.2
            if let text {
                let runs = ClonerHistory.runs(from: text)
                clonerLatest = ClonerHistory.latestSuccess(runs)
                clonerDisks = Array(Set(runs.map(\.destination))).sorted()
                canReadCloner = true
            } else {
                canReadCloner = false
            }
            apply()
            #if DEBUG
            print("PROBE tm=\(canReadTimeMachine) ccc=\(canReadCloner) vols=\(volumes.count) dests=\(destinations.count)")
            #endif
        }
    }

    /// Writes what was found into the shared library. A date from here is proof ("Checked by the app").
    private func apply() {
        guard let store else { return }
        let now = store.now
        var lib = store.library
        for i in lib.copies.indices {
            var c = lib.copies[i]
            // "Last plugged in" moves at most every 6 hours, so the shared file is not rewritten all day.
            if let uuid = c.volumeUUID, let v = volumes.first(where: { $0.id == uuid }),
               now.timeIntervalSince(c.lastSeen ?? .distantPast) > 6 * 3_600 {
                c.lastSeen = now; c.freeBytes = v.free ?? c.freeBytes; c.volumeName = v.name
            }
            if let id = c.tmDestinationID, let d = destinations.first(where: { $0.id == id }) {
                // Only forwards: a date never moves back, and the app's finding replaces your word once it is as new.
                if let snap = d.lastSnapshot, snap > (c.lastBackup ?? .distantPast) || (snap == c.lastBackup && c.evidence != .app) { c.lastBackup = snap; c.evidence = .app }
                if let free = d.bytesAvailable, c.volumeUUID == nil { c.freeBytes = free }
            }
            if let disk = c.cccTaskName, let date = clonerLatest[disk], date > (c.lastBackup ?? .distantPast) || (date == c.lastBackup && c.evidence != .app) {
                c.lastBackup = date; c.evidence = .app
            }
            if c != lib.copies[i] { c.updatedAt = now; lib.copies[i] = c }
        }
        let report = MacReport(macName: Host.current().localizedName ?? "Mac", reportedAt: now, canReadTimeMachine: canReadTimeMachine,
                               canReadCloner: canReadCloner, systemVersion: Self.systemVersion, updateWaiting: updateWaiting)
        let old = lib.macReport
        // Do not rewrite the shared file every half hour when nothing changed.
        let sameFacts = old.map { $0.canReadTimeMachine == report.canReadTimeMachine && $0.canReadCloner == report.canReadCloner
            && $0.updateWaiting == report.updateWaiting && $0.systemVersion == report.systemVersion && now.timeIntervalSince($0.reportedAt) < 6 * 3_600 } ?? false
        if !sameFacts { lib.macReport = report }
        if lib != store.library { store.library = lib; store.save() }
    }

    static var systemVersion: String {
        let v = ProcessInfo.processInfo.operatingSystemVersion
        return "\(v.majorVersion).\(v.minorVersion)" + (v.patchVersion > 0 ? ".\(v.patchVersion)" : "")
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

    /// Asks Carbon Copy Cloner's own tool for its history. Nil: not installed, or not allowed.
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
