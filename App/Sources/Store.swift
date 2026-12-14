import SwiftUI
import BackupCore

/// Holds the library and keeps it in iCloud Drive (library.json), shared by every device on the Apple account.
/// Status only: never a file name or a path from a backup.
@MainActor
final class Store: ObservableObject {
    @Published var library: Library
    @Published var saveProblem: String?
    /// true: invented values for pictures and tests; nothing is read or written.
    let isSample: Bool
    private let fixedNow: Date?
    private var fileURL: URL?

    var now: Date { fixedNow ?? Date() }

    init() {
        let args = ProcessInfo.processInfo.arguments
        if args.contains("-sample") {
            isSample = true
            fixedNow = SampleData.now
            library = args.contains("-empty") ? Library.starter(now: SampleData.now) : SampleData.library
            return
        }
        isSample = false
        fixedNow = nil
        library = Library.starter()
        let local = Self.localURL()
        if let data = try? Data(contentsOf: local), let lib = try? Self.decoder.decode(Library.self, from: data) { library = lib }
        fileURL = local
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
        try? FileManager.default.startDownloadingUbiquitousItem(at: url)
        var theirs: Library?
        var failed = false
        NSFileCoordinator().coordinate(readingItemAt: url, options: [], error: nil) { u in
            guard let data = try? Data(contentsOf: u) else { return }
            if let lib = try? Self.decoder.decode(Library.self, from: data) { theirs = lib } else { failed = true }
        }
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
        write()
    }

    private func write() {
        guard let url = fileURL, let data = try? Self.encoder.encode(library) else { return }
        var problem: String?
        NSFileCoordinator().coordinate(writingItemAt: url, options: .forReplacing, error: nil) { u in
            do { try data.write(to: u, options: .atomic) } catch { problem = "Could not save: \(error.localizedDescription)" }
        }
        try? data.write(to: Self.localURL(), options: .atomic)
        if let problem { saveProblem = problem }
    }
}
