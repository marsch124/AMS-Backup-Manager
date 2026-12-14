import Foundation

/// The words of "How it works", "Signs in this app" and "What's new". Data only.
struct GuidePart: Identifiable {
    let id: String
    let title: String
    let symbol: String
    let colorName: String
    /// Asset name of the picture; shown only when the image exists.
    let picture: String
    /// Line 1 matches circle 1 on the picture.
    let lines: [String]
}

enum Guide {
    static let parts: [GuidePart] = [
        GuidePart(id: "overview", title: "Overview", symbol: "gauge.with.dots.needle.67percent", colorName: "overview", picture: "guide-overview", lines: [
            "The big card says in one line if your copies are safe.",
            "It turns green only when every copy is fresh and a file really came back.",
            "Each copy has a row with a word: Fresh, Soon, Late or Not known.",
            "Tap a row to see what to do next.",
            "The next session date is at the bottom."
        ]),
        GuidePart(id: "session", title: "Session", symbol: "checklist", colorName: "session", picture: "guide-session", lines: [
            "Once a month, on the 27th at 17:00, the app walks you through your copies.",
            "Each step says what to plug in or look at.",
            "One step brings a single file back from a copy and compares it.",
            "Put a step off with Later and it stays on the Overview.",
            "At the end one tap prepares a message to your partner."
        ]),
        GuidePart(id: "disks", title: "Disks", symbol: "externaldrive.fill", colorName: "disks", picture: "guide-disks", lines: [
            "Here are your five copies: mirror box, two swap disks, full clone, internet copy.",
            "Each shows its last backup and where it is.",
            "A small eye or hand says if the app checked it or you told it.",
            "Open a copy to change its place or tell the app a date."
        ]),
        GuidePart(id: "photos", title: "Photos", symbol: "photo.fill.on.rectangle.fill", colorName: "photos", picture: "guide-photos", lines: [
            "Every quarter your photos are exported to a disk.",
            "The card shows when the last export was.",
            "The steps say how to export in the Photos app.",
            "Tap Done when the export is finished."
        ]),
        GuidePart(id: "rescue", title: "Rescue", symbol: "lifepreserver.fill", colorName: "rescue", picture: "guide-rescue", lines: [
            "This page is for the person who helps when you are not there.",
            "It says where the disks are and what to do.",
            "It lists who to call and where recovery sheets are kept.",
            "Never write passwords or keys here.",
            "Share or print it, and check it again every six months."
        ]),
        GuidePart(id: "care", title: "Only for your devices", symbol: "exclamationmark.shield.fill", colorName: "care", picture: "guide-care", lines: [
            "This card appears only when something needs you.",
            "It can say an Apple update is waiting.",
            "It can say both swap disks are in one place.",
            "It can say the Mac cannot read Time Machine yet.",
            "It can say a disk is five years old or more."
        ]),
    ]

    static let signs: [(symbol: String, colorName: String, meaning: String)] = [
        ("checkmark.circle.fill", "good", "Green tick: fresh. The last backup is recent enough."),
        ("clock.fill", "soon", "Amber clock: soon. It is getting old, plan to refresh it."),
        ("xmark.circle.fill", "late", "Red cross: late. It is too old, do something now."),
        ("questionmark.circle.fill", "unknown", "Grey question mark: not known. Not set up, or no date yet."),
        ("eye.fill", "overview", "Eye: checked by the app. The Mac read this date itself."),
        ("hand.raised.fill", "session", "Hand: you told us. The date is your word, not proof."),
        ("house.fill", "disks", "At home: the disk is in your home."),
        ("building.2.fill", "rescue", "At work: the disk is at your workplace."),
        ("cloud.fill", "overview", "On the internet: the copy is held online."),
        ("square.fill", "overview", "Blue tile: Overview."),
        ("square.fill", "session", "Coral tile: Session."),
        ("square.fill", "disks", "Violet tile: Disks."),
        ("square.fill", "photos", "Pink tile: Photos."),
        ("square.fill", "rescue", "Brown tile: Rescue."),
        ("square.fill", "settings", "Slate tile: Settings."),
    ]

    static let whatsNew: [(version: String, date: String, items: [String])] = [
        ("0.1", "14 Dec 2026", [
            "First version of AMS Backup Manager for Mac, iPhone and iPad.",
            "It only watches and guides. It never copies, moves or removes anything on your disks.",
            "Five copies are tracked: mirror box, swap disk A, swap disk B, full clone of the Mac, internet copy.",
            "The mirror box and the internet copy start as Not set up, until you have them.",
            "Every copy is Fresh, Soon, Late or Not known, with its own age limits in days.",
            "The big card is green only when every copy is fresh, a restore test passed within 35 days, and the swap disks are in different places.",
            "A monthly session on the 27th at 17:00 guides you step by step, with reminders on the day, 2 days later and 5 days later, then quiet.",
            "Every session brings one file back as a restore test.",
            "Photos are exported to a disk every quarter, and the app reminds you.",
            "After a session one tap prepares a message to your partner that says what is fresh and what was not checked.",
            "The next session can be put into PARAGON as an Inbox task with one tap.",
            "A rescue page, If you are not here, can be shared or printed.",
            "The Mac needs Full Disk Access once, to read Time Machine's own record. Without it Time Machine rows say Can't check.",
            "Limits: disk health of USB disks cannot be read, and the internet copy holds only photos whose originals are downloaded on that Mac.",
        ]),
    ]
}
