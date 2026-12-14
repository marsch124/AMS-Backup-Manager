import SwiftUI
import BackupCore
#if os(macOS)
import AppKit
#endif
import UniformTypeIdentifiers

// MARK: Making an A4 PDF from SwiftUI pages

@MainActor
enum Paper {
    static let a4 = CGSize(width: 595.2, height: 841.8)
    static let margin: CGFloat = 48

    /// Each view becomes one A4 page. A page that is too tall is shrunk to fit, never cut.
    static func pdf(_ pages: [AnyView]) -> Data {
        let data = NSMutableData()
        var box = CGRect(origin: .zero, size: a4)
        guard let consumer = CGDataConsumer(data: data as CFMutableData),
              let ctx = CGContext(consumer: consumer, mediaBox: &box, nil) else { return Data() }
        let width = a4.width - 2 * margin, height = a4.height - 2 * margin
        for page in pages {
            let renderer = ImageRenderer(content: page
                .frame(width: width, alignment: .topLeading)
                .environment(\.colorScheme, .light))
            renderer.proposedSize = ProposedViewSize(width: width, height: nil)
            renderer.render { size, draw in
                let scale = min(1, height / max(size.height, 1))
                ctx.beginPDFPage(nil)
                ctx.saveGState()
                ctx.translateBy(x: margin, y: a4.height - margin - size.height * scale)
                ctx.scaleBy(x: scale, y: scale)
                draw(ctx)
                ctx.restoreGState()
                ctx.endPDFPage()
            }
        }
        ctx.closePDF()
        return data as Data
    }

    static func date(_ d: Date) -> String {
        let f = DateFormatter(); f.locale = Locale(identifier: "en_GB"); f.dateFormat = "d MMM yyyy"
        f.calendar = Rules.calendar; f.timeZone = Rules.calendar.timeZone
        return f.string(from: d)
    }

    // MARK: The two papers

    /// Pick 20: "If Martin is not here" — rescue words, the copies with their dates, the key places. Never a secret.
    static func rescueSheet(_ lib: Library, now: Date) -> Data {
        pdf([AnyView(RescueSheetFront(lib: lib, now: now)), AnyView(RescueSheetBack(lib: lib, now: now))])
    }

    /// Pick 50: the yearly letter to the partner.
    static func letter(_ lib: Library, now: Date) -> Data {
        pdf([AnyView(PartnerLetter(lib: lib, now: now))])
    }
}

// MARK: Paper parts (black on white, navy headings)

private let ink = Color.black
private let brown = Color(red: 0.12, green: 0.25, blue: 0.45)   // navy ink, as Rescue in the app (0.6.3)

private struct PaperHeading: View {
    var text: String
    var body: some View {
        Text(text).font(.system(size: 14, weight: .bold)).foregroundStyle(brown)
            .padding(.top, 10)
    }
}

private struct PaperText: View {
    var text: String
    var empty = "(not filled in yet)"
    var body: some View {
        // Older text written before the key guard: a line that looks like a key or a code never goes on paper.
        let t = text.split(separator: "\n", omittingEmptySubsequences: false)
            .map { RescueRules.looksLikeSecret(String($0)) ? "(left out: it looks like a key or a code)" : String($0) }
            .joined(separator: "\n").trimmingCharacters(in: .whitespacesAndNewlines)
        Text(t.isEmpty ? empty : t)
            .font(.system(size: 12)).foregroundStyle(t.isEmpty ? Color.gray : ink)
            .lineSpacing(2)
            .fixedSize(horizontal: false, vertical: true)
    }
}

struct RescueSheetFront: View {
    var lib: Library
    var now: Date
    var body: some View {
        let owner = lib.settings.ownerName.isEmpty ? "the owner" : lib.settings.ownerName
        VStack(alignment: .leading, spacing: 6) {
            Text("If \(owner) is not here").font(.system(size: 26, weight: .bold)).foregroundStyle(ink)
            Text("Printed \(Paper.date(now)) · rescue words last changed \(Paper.date(lib.rescue.updatedAt))")
                .font(.system(size: 10)).foregroundStyle(.gray)
            Text("Take it one step at a time. The disks are safe as they are.")
                .font(.system(size: 12, weight: .medium)).foregroundStyle(ink).padding(.top, 4)
            PaperHeading(text: "Where the disks are")
            PaperText(text: lib.rescue.whereDisks)
            PaperHeading(text: "What to do")
            PaperText(text: lib.rescue.whatToDo)
            PaperHeading(text: "Who to call")
            PaperText(text: lib.rescue.whoToCall)
            PaperHeading(text: "Accounts and recovery sheets")
            PaperText(text: lib.rescue.accounts)
            Text("This sheet never holds a password or a key: only where they are kept.")
                .font(.system(size: 10, weight: .semibold)).foregroundStyle(brown).padding(.top, 12)
        }
    }
}

struct RescueSheetBack: View {
    var lib: Library
    var now: Date
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            PaperHeading(text: "The copies of the files")
            if lib.copies.isEmpty { PaperText(text: "") }
            ForEach(lib.copies) { copy in
                VStack(alignment: .leading, spacing: 1) {
                    Text("\(copy.name) · \(copy.place.word.lowercased()) · \(copy.tool.word)")
                        .font(.system(size: 12, weight: .semibold)).foregroundStyle(ink)
                    Text(copyLine(copy)).font(.system(size: 11)).foregroundStyle(ink)
                }
            }
            Text("\"Checked by the app\" means the app read the date itself. \"Your word\" means someone typed it in.")
                .font(.system(size: 10)).foregroundStyle(.gray).fixedSize(horizontal: false, vertical: true)
            PaperHeading(text: "Where the recovery keys are kept")
            if lib.keyPlaces.isEmpty { PaperText(text: "", empty: "(none written down yet)") }
            ForEach(lib.keyPlaces.filter { !RescueRules.looksLikeSecret($0.what) && !RescueRules.looksLikeSecret($0.place) }) { place in
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    Text(place.what + ":").font(.system(size: 12, weight: .semibold))
                    Text(place.place).font(.system(size: 12)).fixedSize(horizontal: false, vertical: true)
                }
                .foregroundStyle(ink)
            }
            Text("Made by AMS Backup Manager on \(Paper.date(now)). The app shows today's state.")
                .font(.system(size: 10)).foregroundStyle(.gray).padding(.top, 14)
        }
    }

    private func copyLine(_ copy: BackupCopy) -> String {
        guard copy.setUp else { return "Not set up yet." }
        guard let last = copy.lastBackup else { return "No backup date known." }
        return "Last backup \(Paper.date(last)) (\(RescueRules.evidenceWords(copy)))."
    }
}

struct PartnerLetter: View {
    var lib: Library
    var now: Date
    var body: some View {
        let owner = lib.settings.ownerName.isEmpty ? "me" : lib.settings.ownerName
        let partner = lib.settings.partnerName
        VStack(alignment: .leading, spacing: 9) {
            Text(Paper.date(now)).font(.system(size: 11)).foregroundStyle(.gray)
            Text("Dear \(partner),").font(.system(size: 18, weight: .semibold)).foregroundStyle(ink).padding(.top, 8)
            line("Once a year I write down how our photos and files are kept safe, so you never have to guess.")
            PaperHeading(text: "What the backups are")
            line("Our files are copied to several places, so one lost disk never loses anything.")
            ForEach(lib.copies.filter(\.setUp)) { copy in
                line("· \(copy.name): \(copy.tool.word), \(copy.place.word.lowercased()).")
            }
            PaperHeading(text: "Where the disks are")
            PaperText(text: lib.rescue.whereDisks)
            PaperHeading(text: "Who to call")
            PaperText(text: lib.rescue.whoToCall)
            PaperHeading(text: "Where the rescue sheet is")
            line("Keep this letter with the printed sheet \"If \(owner) is not here\".")
            line("It says what to do, step by step, and where the recovery keys are kept.")
            line("Nothing is urgent: the disks are safe as they are, so do nothing in a hurry.").padding(.top, 6)
            Text("With love,").font(.system(size: 13)).foregroundStyle(ink).padding(.top, 12)
            Text(owner).font(.system(size: 16, weight: .semibold)).foregroundStyle(ink)
        }
    }
    private func line(_ s: String) -> some View {
        Text(s).font(.system(size: 13)).foregroundStyle(ink).fixedSize(horizontal: false, vertical: true)
    }
}

// MARK: Sharing (iPhone/iPad) and opening in Preview (Mac)

/// A PDF made only when it is shared.
struct PaperFile: Transferable {
    var name: String
    var make: @MainActor @Sendable () -> Data
    static var transferRepresentation: some TransferRepresentation {
        DataRepresentation(exportedContentType: .pdf) { file in await file.make() }
            .suggestedFileName { $0.name + ".pdf" }
    }
}

/// The button that makes a paper. In practice and pictures it only says so: nothing is made, saved or sent.
struct PaperButton<Label: View>: View {
    @EnvironmentObject var store: Store
    var name: String
    var make: @MainActor (Library, Date) -> Data
    /// Runs when the paper is really made (for the letter: remember the year).
    var made: (@MainActor () -> Void)? = nil
    var shortcut: KeyEquivalent
    var identifier: String
    var label: Label
    @State private var practiceNote = false
    @State private var problem: String?

    init(name: String, make: @escaping @MainActor (Library, Date) -> Data, made: (@MainActor () -> Void)? = nil,
         shortcut: KeyEquivalent, identifier: String, @ViewBuilder label: () -> Label) {
        self.name = name; self.make = make; self.made = made; self.shortcut = shortcut; self.identifier = identifier; self.label = label()
    }

    var body: some View {
        Group {
            if store.isSample {
                Button { practiceNote = true } label: { label }
            } else {
                #if os(iOS)
                let lib = store.library, now = store.now, make = make, made = made
                ShareLink(item: PaperFile(name: name, make: { let d = make(lib, now); made?(); return d }),
                          preview: SharePreview(name, image: Image(systemName: "doc.richtext"))) { label }
                #else
                Button { openOnMac() } label: { label }
                #endif
            }
        }
        .buttonStyle(.plain)
        .keyboardShortcut(shortcut, modifiers: .command)
        .accessibilityIdentifier(identifier)
        .alert("Practice: nothing is printed or shared", isPresented: $practiceNote) {
            Button("OK", role: .cancel) {}
        } message: { Text("With your own copies, this makes the PDF to print or save.") }
        .alert(problem ?? "", isPresented: Binding(get: { problem != nil }, set: { if !$0 { problem = nil } })) {
            Button("OK", role: .cancel) {}
        }
    }

    #if os(macOS)
    /// Writes the PDF to the app's own temporary folder and opens it in Preview, where it can be printed or saved.
    private func openOnMac() {
        let data = make(store.library, store.now)
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(name + ".pdf")
        do {
            try data.write(to: url, options: .atomic)
            NSWorkspace.shared.open(url)
            made?()
        } catch {
            problem = "Could not make the PDF: \(error.localizedDescription)"
        }
    }
    #endif
}
