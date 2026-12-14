import SwiftUI
import BackupCore

/// Copies › This Mac (0.6): what the Mac read about itself (seal: checked by the app), and the your-word checks
/// it cannot read (raised hand). iPhone and iPad show what the Mac last reported.
struct ThisMacPanel: View {
    @EnvironmentObject var store: Store
    #if os(macOS)
    @EnvironmentObject var probe: MacProbe
    #endif

    private var report: MacReport? { store.library.macReport }

    var body: some View {
        Card("This Mac", symbol: "laptopcomputer", color: Paint.disks) {
            if report == nil {
                Text("Open the app on the Mac once so it can check itself.").font(.footnote).foregroundStyle(.secondary)
            }
            fact("internaldrive.fill", "Mac's own disk", ssdText, id: "thismac-ssd")
            Divider().padding(.leading, 40)
            if let on = report?.fileVaultOn {
                fact(on ? "lock.fill" : "lock.open.fill", "FileVault", on ? "On" : "Off", id: "thismac-filevault")
            } else {
                WordCheckRow("FileVault is on", key: .fileVault)
            }
            Divider().padding(.leading, 40)
            fact("cloud.fill", "Backblaze", backblaze.text, id: "thismac-backblaze", checked: backblaze.checked)
            Divider().padding(.leading, 40)
            fact("photo.stack.fill", "Photos library", report?.photosLibraryBytes.map { CopiesView.size($0) }, id: "thismac-photos",
                 missing: "Not measured yet")
            Divider().padding(.leading, 40)
            WordCheckRow("Photos keeps the originals on this Mac", key: .photosOriginals)
            Divider().padding(.leading, 40)
            WordCheckRow("Nothing is only on the Mac mini", key: .macMiniUnique)
        }
        .accessibilityIdentifier("disks-this-mac")
    }

    private var ssdText: String? {
        guard let r = report, let used = r.ssdUsedPercent else { return nil }
        var t = "\(used) % worn"
        if let spare = r.ssdSparePercent, spare < MacChecks.sparePercent { t += ", \(spare) % spare" }
        if r.ssdWarning == true { t += ", warning" }
        return t
    }

    /// Backblaze: the Mac's own finding wins (it can tell "not found" from "can't read"); elsewhere the report.
    /// No date in the report can mean "not there" or "could not read": then "Can't check", never "not found".
    private var backblaze: (text: String?, checked: Bool) {
        #if os(macOS)
        if !store.isSample {
            switch probe.backblaze {
            case .found(let d): return ("Last backup " + Rules.ageText(d, now: store.now).lowercased(), true)
            case .notFound: return ("Not found on this Mac", true)
            case .unreadable: return (nil, false)
            case .notChecked: break
            }
        }
        #endif
        if let d = report?.backblazeLast { return ("Last backup " + Rules.ageText(d, now: store.now).lowercased(), true) }
        return (nil, false)
    }

    /// A fact the Mac read. No value: "Can't check" (grey question mark), never a guess.
    private func fact(_ symbol: String, _ name: String, _ value: String?, id: String, checked: Bool = true,
                      missing: String = "Can't check") -> some View {
        HStack(spacing: 10) {
            IconTile(symbol, color: Paint.disks, size: 30)
            VStack(alignment: .leading, spacing: 1) {
                Text(name).font(.subheadline)
                if value != nil && checked {
                    Label("Checked by the app", systemImage: "checkmark.seal.fill")
                        .labelStyle(CopyEvidenceLabel(color: Paint.disks)).font(.footnote).foregroundStyle(.secondary)
                }
            }
            Spacer(minLength: 6)
            if let value {
                Text(value).font(.subheadline).foregroundStyle(.secondary).multilineTextAlignment(.trailing)
            } else {
                Label(missing, systemImage: "questionmark.circle.fill").font(.subheadline).foregroundStyle(Paint.of(Health.unknown))
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier(id)
    }
}
