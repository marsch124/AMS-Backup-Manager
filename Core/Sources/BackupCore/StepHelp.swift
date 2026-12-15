import Foundation

/// "How to do it" for one session step (0.6, his wish from the iPad practice round):
/// a few numbered lines, one action each, worked out when the step is shown.
public struct StepHelp: Equatable, Sendable {
    public var lines: [String]
    /// One line on what to do when it does not work. Nil: none.
    public var ifStuck: String?
    public init(lines: [String], ifStuck: String? = nil) { self.lines = lines; self.ifStuck = ifStuck }
}

public enum StepHelpRules {
    /// Help for a step. Steps saved by older versions work too: the help comes from the step's id and its copy.
    public static func help(for step: SessionStep, in library: Library) -> StepHelp {
        let copy = step.copyID.flatMap { id in library.copies.first { $0.id == id } }
        let partner = library.settings.partnerName
        if step.id.hasPrefix("plug-"), let copy {
            if copy.tool == .carbonCopyCloner {
                return StepHelp(lines: [
                    "Plug the clone disk into the Mac.",
                    "Carbon Copy Cloner starts by itself; its icon in the menu bar turns busy.",
                    "Wait until it shows a green tick. That takes from a few minutes to an hour.",
                    "Eject the disk: in Finder, click the eject arrow next to its name.",
                    "Unplug it and put it back in its place.",
                ], ifStuck: "Nothing starts: open Carbon Copy Cloner and click Start on the task.")
            }
            return StepHelp(lines: [
                "Plug \(copy.name) into the Mac.",
                "Time Machine starts by itself within a minute.",
                "Click the Time Machine sign in the menu bar to watch it: it shows how much is left.",
                "Wait until it says the backup is finished.",
                "Eject the disk: in Finder, click the eject arrow next to its name.",
            ], ifStuck: "Nothing starts: click the Time Machine sign in the menu bar, then Back Up Now.")
        }
        if step.id.hasPrefix("check-"), let copy {
            if copy.kind == .mirrorBox {
                return StepHelp(lines: [
                    "Look at the box: its lights are steady, none blinks orange.",
                    "On the Mac, click the Time Machine sign in the menu bar.",
                    "It shows the latest backup to the box: it should be today or yesterday.",
                    "Open the Mirror box page in this app for the health of its two disks.",
                ], ifStuck: "A light blinks orange or the backup is old: open the Mirror box page on the Mac.")
            }
            return StepHelp(lines: [
                "On the Mac, click the Backblaze flame in the menu bar.",
                "It says when the last backup finished: it should be today.",
                "It also says how many files are still to go: a small number is fine.",
            ], ifStuck: "It says the backup is old: click Backup Now in the Backblaze window.")
        }
        switch step.id {
        case "questions":
            return StepHelp(lines: [
                "Tap the button: the questions open together on one page.",
                "Answer each with Yes, No or Not sure; the app cannot check these itself.",
                "Not sure is fine: that question comes again next month.",
                "Save. Short of time? Later skips them for this session.",
            ], ifStuck: "Don't know where to look: each question names the place in a small line.")
        case "restore":
            return StepHelp(lines: [
                "Plug in today's disk if it is not plugged in.",
                "In Finder, open a folder you know, for example Documents.",
                "Click the Time Machine sign in the menu bar, then Browse Time Machine Backups.",
                "Go back a few days with the arrows on the right and pick one file.",
                "Click Restore: the file comes back next to the original.",
                "Open both and check they look the same, then remove the copy that came back.",
                "Or bring the file from the internet copy: choose it in the test, download one file from Backblaze's website and compare it on the Mac.",
            ], ifStuck: "The file will not open: try another file and tell the app it did not work.")
        case "photos":
            return StepHelp(lines: [
                "Open Photos on the Mac and plug in the photo disk.",
                "In Library, choose Years, then the months of this quarter, and select them all.",
                "Choose File, Export, Export Unmodified Originals.",
                "Pick a folder on the photo disk named for the quarter, for example 2026 Q4.",
                "Wait until the export is done, then eject the disk.",
            ], ifStuck: "Photos says originals are missing: they are only in iCloud; turn on Download Originals in Photos' settings first.")
        case "swap":
            let other = library.copies.first { $0.kind == .swapDisk && $0.setUp && $0.id != step.copyID }
            return StepHelp(lines: [
                "Eject \(copy?.name ?? "the disk") and put it in your work bag now.",
                "Take it to work and put it in its place there.",
                "Bring \(other?.name ?? "the other swap disk") home the same day.",
                "Next month the one at home gets the backup.",
            ], ifStuck: "Forgot it: the app reminds you the next workday morning.")
        case "tell":
            return StepHelp(lines: [
                "Tap the button: the message to \(partner) opens, already written.",
                "Read it; it names what is safe and what was not checked.",
                "Send it.",
            ])
        default:
            return StepHelp(lines: [step.detail])
        }
    }
}
