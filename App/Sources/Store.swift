import SwiftUI
import BackupCore

/// Holds the library and keeps it in iCloud Drive (library.json), shared by every device on the Apple account.
/// Status only: never a file name or a path from a backup.
@MainActor
final class Store: ObservableObject {
    @Published var library: Library { didSet { if !practice { WidgetBridge.publish(library) } } }
    @Published var saveProblem: String?
    /// true: invented values for pictures and tests; nothing is read or written.
    var isSample: Bool { launchedSample || practice }
    private let launchedSample: Bool
    private let fixedNow: Date?

    // MARK: Practice
    /// Practice: every page shows invented copies. Nothing is read from or written to the shared file, the widget or
    /// the reminders until it ends; the real library waits untouched in `realLibrary` (and on disk).
    @Published private(set) var practice = false
    @Published private(set) var practiceDone: Set<String> = []
    private var realLibrary: Library?
    /// His own names and partner's number, also during practice (the practice copies carry invented ones).
    var realSettings: AppSettings { realLibrary?.settings ?? library.settings }

    struct PracticeTask: Identifiable { let id: String; let title: String; let symbol: String; let screen: Screen }
    static let practiceTasks: [PracticeTask] = [
        PracticeTask(id: "copy", title: "Open a copy's dial", symbol: "gauge.with.needle.fill", screen: .overview),
        PracticeTask(id: "session", title: "Start the session", symbol: "play.fill", screen: .session),
        PracticeTask(id: "later", title: "Put one step off with Later", symbol: "clock.fill", screen: .session),
        PracticeTask(id: "photos", title: "Note a photo export", symbol: "photo.fill", screen: .photos),
        PracticeTask(id: "rescue", title: "Read the Rescue page", symbol: "lifepreserver.fill", screen: .rescue),
    ]

    func startPractice() {
        guard !practice else { return }
        if offerPractice { practiceOfferSeen() }    // started another way (reminder, P): the offer is done too
        realLibrary = library
        practiceDone = []
        practice = true                      // first: from here on nothing is saved or sent to the widget
        library = SampleData.practiceLibrary
    }

    /// Set when a round ends: the card "You're ready" shows once, with the real next session (0.5.1).
    @Published var practiceEnded = false

    func endPractice() {
        guard practice, let real = realLibrary else { return }
        practiceEnded = true
        practice = false
        practiceDone = []
        library = real                       // exactly what was there before
        realLibrary = nil
        reload()                             // and anything another device changed meanwhile
    }

    // MARK: First start
    /// The practice round is offered once on each device, at its first start, for a newcomer (0.5).
    @Published var offerPractice = false
    static let offeredKey = "practiceOffered"
    /// Called when the offer closes, whichever way: it never comes back on this device.
    func practiceOfferSeen() {
        if !launchedSample { UserDefaults.standard.set(true, forKey: Self.offeredKey) }
        offerPractice = false
    }

    /// Ticks a thing off the practice list. Does nothing outside practice.
    func practiced(_ id: String) { if practice { practiceDone.insert(id) } }
    private var fileURL: URL?
    /// false while the shared file is known to exist but has not been read: then nothing is written to it.
    private var cloudReady = true

    var now: Date { practice ? SampleData.now : (fixedNow ?? Date()) }

    init() {
        let args = ProcessInfo.processInfo.arguments
        if args.contains("-sample") {
            launchedSample = true
            fixedNow = SampleData.now
            library = args.contains("-empty") ? Library.starter(now: SampleData.now) : SampleData.library
            offerPractice = args.contains("-firstStart")
            #if DEBUG
            if args.contains("-practiceEnded") { practiceEnded = true }   // picture of the "You're ready" card
            if args.contains("-practice") { DispatchQueue.main.async { self.startPractice(); self.practiced("copy"); self.practiced("rescue") } }
            #endif
            return
        }
        launchedSample = false
        fixedNow = nil
        library = Library.starter()
        offerPractice = !UserDefaults.standard.bool(forKey: Self.offeredKey)
        let local = Self.localURL()
        if let data = try? Data(contentsOf: local), let lib = try? Self.decoder.decode(Library.self, from: data) { library = lib }
        fileURL = local
        // The widget gets this device's figures at once, also when iCloud is off or slow.
        WidgetBridge.publish(library)
        Task { await findCloud() }
    }

    static let decoder: JSONDecoder = { let d = JSONDecoder(); d.dateDecodingStrategy = .iso8601; return d }()
    static let encoder: JSONEncoder = {
        let e = JSONEncoder(); e.dateEncodingStrategy = .iso8601; e.outputFormatting = [.prettyPrinted, .sortedKeys]; return e
    }()

    private static func localURL() -> URL {
        let dir = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir.appendingPathComponent("library.json")
    }

    /// Finds the iCloud folder off the main thread, then joins what is there with what is here.
    private func findCloud() async {
        let url = await Task.detached { () -> URL? in
            guard let base = FileManager.default.url(forUbiquityContainerIdentifier: nil) else { return nil }
            let docs = base.appendingPathComponent("Documents")
            try? FileManager.default.createDirectory(at: docs, withIntermediateDirectories: true)
            return docs.appendingPathComponent("library.json")
        }.value
        guard let url else { return }
        fileURL = url
        reload()
    }

    /// Reads the shared file again and joins it with what this device holds.
    func reload() {
        guard !isSample, let url = fileURL else { return }
        defer { WidgetBridge.publish(library) }
        try? FileManager.default.startDownloadingUbiquitousItem(at: url)
        var theirs: Library?
        var failed = false
        var unread = false
        let fm = FileManager.default
        // A file that is there (or still on its way down from iCloud) but could not be read must never be written over.
        let placeholder = url.deletingLastPathComponent().appendingPathComponent("." + url.lastPathComponent + ".icloud")
        let exists = fm.fileExists(atPath: url.path) || fm.fileExists(atPath: placeholder.path)
        var coordError: NSError?
        NSFileCoordinator().coordinate(readingItemAt: url, options: [], error: &coordError) { u in
            guard let data = try? Data(contentsOf: u) else { unread = exists; return }
            if let lib = try? Self.decoder.decode(Library.self, from: data) { theirs = lib } else { failed = true }
        }
        if coordError != nil || unread {
            // Not here yet: keep what this device has in memory, write nothing, try again at the next opening.
            cloudReady = false
            return
        }
        cloudReady = true
        if failed {
            // Never write over a file this build cannot read.
            saveProblem = "The shared file could not be read. Nothing is saved until this is fixed: update the app on all devices."
            return
        }
        if let theirs {
            if theirs.formatVersion > Library.currentFormat {
                saveProblem = "Another device runs a newer version. Update this one to save changes."
                library = theirs
                return
            }
            let merged = Rules.merge(library, theirs)
            if merged != library { library = merged }
            if merged != theirs { write() }
        } else {
            write()
        }
    }

    func update(_ change: (inout Library) -> Void) {
        change(&library)
        save()
    }

    func save() {
        guard !isSample, saveProblem == nil else { return }
        if !cloudReady { reload() }
        write()
    }

    private func write() {
        guard !isSample else { return }      // practice or pictures: never on disk
        guard let data = try? Self.encoder.encode(library) else { saveProblem = "Could not save: the data could not be written out."; return }
        try? data.write(to: Self.localURL(), options: .atomic)
        guard let url = fileURL, cloudReady else { return }
        var problem: String?
        NSFileCoordinator().coordinate(writingItemAt: url, options: .forReplacing, error: nil) { u in
            do { try data.write(to: u, options: .atomic) } catch { problem = "Could not save: \(error.localizedDescription)" }
        }
        if let problem { saveProblem = problem }
    }
}
