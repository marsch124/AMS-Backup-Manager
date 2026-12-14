import Foundation

/// The words of "How it works", "Signs in this app" and "What's new". Data only.
struct GuidePart: Identifiable {
    let id: String
    let title: String
    let symbol: String
    let colorName: String
    /// Asset name of the picture; shown only when the image exists.
    let picture: String
    /// One sentence each. Line 1 matches circle 1 on the picture.
    let lines: [String]
}

/// A sign is drawn with the app's own parts; `kind` says which drawing.
struct GuideSign: Identifiable {
    enum Kind: String {
        case segmentFresh, segmentSoon, segmentLate, segmentUnknown
        case badgeFresh, badgeSoon, badgeLate, badgeUnknown, brightTile
        case notch, seal, hand
        case home, work, internet
        case mainButton
        case keyHint, practiceBar, practiceTick
    }
    let kind: Kind
    let name: String
    let meaning: String
    var id: String { kind.rawValue }
}

struct GuideSignGroup: Identifiable {
    let title: String
    let symbol: String
    let colorName: String
    let signs: [GuideSign]
    var id: String { title }
}

struct WhatsNewEntry: Identifiable {
    let version: String
    let date: String
    /// One sentence that sums the version up.
    let summary: String
    let new: [String]
    let changed: [String]
    let fixed: [String]
    var id: String { version }
}

enum Guide {
    static let parts: [GuidePart] = [
        GuidePart(id: "overview", title: "Today", symbol: "gauge.with.needle.fill", colorName: "overview", picture: "guide-overview", lines: [
            "The big ring says how many of your copies are fresh, for example 4 of 5.",
            "The ring has one piece per copy: coloured when fresh, dotted when not.",
            "One sentence below says the one thing to do now.",
            "The coral button starts this month's session.",
            "The tiles are your copies; a brighter tile needs you.",
        ]),
        GuidePart(id: "copy", title: "A copy's dial", symbol: "gauge.with.dots.needle.67percent", colorName: "disks", picture: "guide-copy", lines: [
            "Tap a tile to open that copy's own dial.",
            "The coloured arc is the copy's age since its last backup.",
            "The dark notch is the oldest the backup may get.",
            "The facts below say where the copy is and who says so.",
        ]),
        GuidePart(id: "session", title: "Session", symbol: "checklist", colorName: "session", picture: "guide-session", lines: [
            "Once a month the session shows one step at a time.",
            "Each step says what to plug in or look at.",
            "One step brings a single file back and the Mac compares it.",
            "Later puts a step off; it then waits on the Today page.",
            "At the end one tap prepares a message to your partner.",
        ]),
        GuidePart(id: "disks", title: "Copies", symbol: "externaldrive.fill", colorName: "disks", picture: "guide-disks", lines: [
            "Every copy is listed with its age and where it is.",
            "On the Mac the page also shows what this Mac can see right now.",
            "Full Disk Access is switched on once, so the app can read Time Machine's dates.",
            "Carbon Copy Cloner leaves a small note after each run, so the clone's date is checked too.",
        ]),
        GuidePart(id: "box", title: "Mirror box", symbol: "externaldrive.fill.badge.wifi", colorName: "box", picture: "guide-box", lines: [
            "This page is ready for the health of the two disks in the Synology box.",
            "Connect it once the box is at home.",
            "Then it shows each disk's health and temperature.",
        ]),
        GuidePart(id: "photos", title: "Photos", symbol: "photo.fill.on.rectangle.fill", colorName: "photos", picture: "guide-photos", lines: [
            "Every three months your photos are exported to a disk.",
            "The page shows when the last export was.",
            "The steps say how to export in the Photos app.",
            "Tap Note an export when it is finished.",
        ]),
        GuidePart(id: "rescue", title: "Rescue", symbol: "lifepreserver.fill", colorName: "rescue", picture: "guide-rescue", lines: [
            "This page is for the person who helps when you are not there.",
            "It says where the disks are, what to do and who to call.",
            "On iPhone a Call button rings the number written there.",
            "Never write passwords or keys here.",
            "Share or print it, and check it again every six months.",
        ]),
        GuidePart(id: "widget", title: "Widget", symbol: "square.grid.2x2.fill", colorName: "overview", picture: "guide-widget", lines: [
            "Add the widget to your iPhone's Home Screen.",
            "It shows the headline, for example 4 of 5 copies fresh.",
            "Tap it to open the Today page.",
        ]),
        GuidePart(id: "practice", title: "Practice round", symbol: "graduationcap.fill", colorName: "practice", picture: "guide-practice", lines: [
            "The first start on a device offers it once: Start practice or Not now.",
            "Start it from Settings or Today, or press P.",
            "Forgot how it works? The monthly reminder has a Practice button.",
            "The dark bar says you are practising: nothing is saved.",
            "Five things to try; each ticks itself when done.",
            "Tap a line to go to its page.",
            "End practice brings your own copies back, untouched.",
            "Then a card says when your real next session is (or that it is open now).",
        ]),
        GuidePart(id: "keys", title: "Keys (Mac)", symbol: "keyboard.fill", colorName: "settings", picture: "guide-keys", lines: [
            "Every key shows in grey beside its button.",
            "⌘1 to ⌘7 open the pages.",
            "⌘↩ presses the page's main button.",
            "1 to 5 open a copy on Today and on Copies.",
            "⌘N adds, ⌘E edits, ⌘S saves, esc cancels or goes back.",
            "Session: ⌘L later, ⌘P PARAGON, ⌘T message, ⌘R again.",
            "Copies: ⌘O the switch, ⌘I the installer, ⌘K Carbon Copy Cloner.",
            "Settings: H How it works, W What's new, S Signs.",
        ]),
    ]

    static let signGroups: [GuideSignGroup] = [
        GuideSignGroup(title: "On the ring", symbol: "circle.dashed", colorName: "overview", signs: [
            GuideSign(kind: .segmentFresh, name: "A piece in the copy's colour", meaning: "That copy is fresh."),
            GuideSign(kind: .segmentSoon, name: "Dotted amber", meaning: "That copy is due soon."),
            GuideSign(kind: .segmentLate, name: "Dotted red", meaning: "That copy is late."),
            GuideSign(kind: .segmentUnknown, name: "Dotted grey", meaning: "Not known, or not set up yet."),
        ]),
        GuideSignGroup(title: "On a copy's tile", symbol: "square.grid.3x1.below.line.grid.1x2.fill", colorName: "disks", signs: [
            GuideSign(kind: .badgeFresh, name: "Green tick", meaning: "Fresh: the last backup is recent enough."),
            GuideSign(kind: .badgeSoon, name: "Amber clock", meaning: "Soon: plan to refresh it."),
            GuideSign(kind: .badgeLate, name: "Red cross", meaning: "Late: do something now."),
            GuideSign(kind: .badgeUnknown, name: "Grey question mark", meaning: "Not known: no date yet, or not set up."),
            GuideSign(kind: .brightTile, name: "A brighter tile", meaning: "This copy needs you."),
        ]),
        GuideSignGroup(title: "On a copy's dial", symbol: "gauge.with.dots.needle.67percent", colorName: "disks", signs: [
            GuideSign(kind: .notch, name: "The dark notch", meaning: "The oldest this backup may get."),
        ]),
        GuideSignGroup(title: "Who says so", symbol: "person.fill.questionmark", colorName: "session", signs: [
            GuideSign(kind: .seal, name: "Seal", meaning: "Checked by the app: the Mac read the date itself."),
            GuideSign(kind: .hand, name: "Raised hand", meaning: "Your word: you told the app, it is not proof."),
        ]),
        GuideSignGroup(title: "Where a copy is", symbol: "mappin.and.ellipse", colorName: "rescue", signs: [
            GuideSign(kind: .home, name: "House", meaning: "At home."),
            GuideSign(kind: .work, name: "Office building", meaning: "At work."),
            GuideSign(kind: .internet, name: "Cloud", meaning: "Kept on the internet."),
        ]),
        GuideSignGroup(title: "Buttons", symbol: "hand.tap.fill", colorName: "photos", signs: [
            GuideSign(kind: .mainButton, name: "The full-colour capsule", meaning: "The main thing to do on this page."),
            GuideSign(kind: .keyHint, name: "A small grey key, like ⌘N", meaning: "Press it instead of clicking (Mac)."),
        ]),
        GuideSignGroup(title: "Practice round", symbol: "graduationcap.fill", colorName: "practice", signs: [
            GuideSign(kind: .practiceBar, name: "The dark dashed bar with a cap", meaning: "You are practising; nothing is saved."),
            GuideSign(kind: .practiceTick, name: "A white tick in the bar", meaning: "You tried that one."),
        ]),
    ]

    static let whatsNew: [WhatsNewEntry] = [
        WhatsNewEntry(
            version: "0.5.1", date: "14 Dec 2026",
            summary: "A practice round now ends with \"You're ready\" and your real next session.",
            new: [
                "After End practice a card \"You're ready\" says your own copies are back, when your next real session is (day, date and time), and that the reminder has a Practice button. Done (⌘↩ or esc) closes it.",
                "If this month's session day has passed and the session is not finished, the card says it is open now and offers Start the session (⌘↩) or Later (esc).",
            ],
            changed: [],
            fixed: []),
        WhatsNewEntry(
            version: "0.5", date: "14 Dec 2026",
            summary: "The practice round now finds you: once on first start, and in the monthly reminder.",
            new: [
                "First start on a device: a card \"New here?\" offers the practice round, with Start practice (⌘↩) and Not now (esc). It comes once per device, whichever you pick; good for a newcomer such as Anna.",
                "The monthly reminder has a Practice button (press and hold it on the iPhone, or Options on the Mac). It opens the app straight into a practice round, for when you have forgotten how it works.",
                "A tap on the reminder itself now opens the Session page.",
            ],
            changed: [
                "A reminder that arrives while the app is open now shows as a banner with sound (before, it stayed silent).",
                "How it works › Practice round tells both new ways in.",
            ],
            fixed: []),
        WhatsNewEntry(
            version: "0.4", date: "14 Dec 2026",
            summary: "A practice round: try everything with invented copies, nothing is saved.",
            new: [
                "Practice round, started from Settings (first row) or from Today (under the copies); key P.",
                "While practising, every page shows invented copies and a dark bar at the top: \"Practice round. Invented copies. Nothing you do here is saved.\"",
                "On the iPhone the bar is folded; tap \"2/5 tried\" to see the list. The bar lists five things to try: open a copy's dial, start the session, put one step off with Later, note a photo export, read the Rescue page.",
                "Each line ticks itself when you have done it; a tap on a line goes to its page; the bar shows how many of 5 you tried and folds away.",
                "End practice (⌘.) brings your own copies back exactly as they were, and anything another device saved meanwhile.",
                "While practising nothing goes to iCloud, the widget, the reminders or the Mac's reading.",
            ],
            changed: [],
            fixed: [
                "The grey key sign on a white button was white on white; now grey.",
                "While practising, the mirror box's connect page saves nothing and never touches the real password.",
                "A disk plugged in while practising is read as soon as practice ends.",
            ]),
        WhatsNewEntry(
            version: "0.3", date: "14 Dec 2026",
            summary: "Keyboard shortcuts everywhere on the Mac, each shown in grey beside its button.",
            new: [
                "Pages: ⌘1 Today, ⌘2 Session, ⌘3 Copies, ⌘4 Photos, ⌘5 Mirror box, ⌘6 Rescue, ⌘7 Settings; the key shows in grey in the side list.",
                "The main button of a page: ⌘↩ on Today and in the session (Start, Done, Finish).",
                "Today and Copies: press 1 to 5 to open that copy; the number shows in grey on its tile or row.",
                "Copies: ⌘N adds a copy, ⌘O opens the Full Disk Access switch, ⌘I shows the installer, ⌘K opens Carbon Copy Cloner.",
                "Session: ⌘L puts a step off, ⌘P puts the next session in PARAGON, ⌘T writes the message, ⌘R does the session again.",
                "Photos: ⌘N notes an export. Mirror box: ⌘K connects, ⌘R reads again. Rescue: ⌘E edits, ⌘P shares or prints.",
                "Settings: ⌘E changes session and names; H opens How it works, W What's new, S Signs in this app.",
                "Every Cancel shows esc and every Save shows ⌘S in grey; a copy's dial closes with esc, and ⌘E changes the copy.",
                "How it works has a new part, Keys, with the whole list.",
            ],
            changed: [
                "Installing the clone note: before a Terminal window that asked for the password without showing a cursor; now the normal macOS password box.",
            ],
            fixed: [
                "Nothing was broken; Time Machine reading is now proven on the Mac after the Full Disk Access switch.",
            ]),
        WhatsNewEntry(
            version: "0.2", date: "14 Dec 2026",
            summary: "A completely new look, fewer tabs, and more dates checked by the app itself.",
            new: [
                "A colour backdrop behind every page, with the content on light panels (dark panels by night).",
                "The Today page has one big instrument: a ring that says, for example, \"4 of 5 copies fresh\".",
                "The ring has one piece per copy: in the copy's own colour when it is fresh, dotted when it is not.",
                "Under the ring: one sentence with the one thing to do, and one button to start the session.",
                "Your copies are tiles under the ring; a tile that needs you is brighter.",
                "Tap a tile to see that copy's own dial: its age against the oldest it may get.",
                "On the Mac a one-time Full Disk Access step, so the app reads Time Machine's dates itself.",
                "Carbon Copy Cloner's date now comes from a small note the clone task writes after each run, so it reads \"Checked by the app\".",
                "A Mirror box page, ready for the health of the Synology box's two disks; you connect it once the box is there.",
                "An iPhone widget that shows the headline on your Home Screen.",
                "The clone note is installed from the Copies page with one button; the script sits in a protected folder that only an administrator can change.",
                "On the Mac, a bigger window shows everything bigger: maximised on a 16-inch MacBook Pro the page is about 1.4 times as large and fills the screen.",
                "The app icon is redrawn: the arrow is straight and centred, on the app's indigo.",
                "The widget and the headline never call a copy fresh after a failed run or while the Mac cannot check it.",
                "Today now says so when the mirror box could not be read.",
                "On iPhone a Call button on the Rescue page when a phone number is written under Who to call.",
                "Signs in this app now draws every mark the way it looks in the app.",
            ],
            changed: [
                "iPhone tabs: before five (Overview, Session, Disks, Photos, Rescue); now four: Today, Session, Rescue and More.",
                "More holds Copies, Photos, Mirror box and Settings.",
                "Settings: before a separate sheet with a Done button; now a page under More on iPhone, and in the side list on the Mac.",
                "The session: before a long list of every step; now one step at a time.",
                "The Rescue page: before small cards in one brown; now a calm page with large text, one colour per part and two equal buttons.",
                "Health pills are quieter: a soft tint behind a symbol and a word.",
                "The eye for \"checked by the app\" is now a seal.",
                "How it works: before long cards; now one picture and a few one-sentence lines per part.",
            ],
            fixed: [
                "The crooked arrows next to \"what to do\" lines are gone; the arrow now sits on the text's own line.",
                "0.1's TestFlight copy could not read Time Machine's dates; after the Full Disk Access step it can.",
                "The clone's date was only your word in 0.1; it is now checked by the app.",
            ]),
        WhatsNewEntry(
            version: "0.1", date: "14 Dec 2026",
            summary: "First version for Mac, iPhone and iPad; it only watches and guides.",
            new: [
                "It never copies, moves or removes anything on your disks.",
                "Five copies are tracked: mirror box, swap disk A, swap disk B, full clone of the Mac, internet copy.",
                "The mirror box and the internet copy start as Not set up, until you have them.",
                "Every copy is Fresh, Soon, Late or Not known, with its own age limits in days.",
                "The headline is green only when every copy is fresh, a file came back and was compared within 35 days, the swap disks are in different places, and the dates were checked by the app.",
                "A date that is only your word shows a hand and keeps the headline amber.",
                "A monthly session on the 27th at 17:00, with reminders on the day, 2 days later and 5 days later, then quiet.",
                "Every session brings one file back as a restore test.",
                "Photos are exported to a disk every quarter, and the app reminds you.",
                "After a session one tap prepares a message to your partner.",
                "The next session can be put into PARAGON's Inbox with one tap.",
                "A rescue page, If you are not here, can be shared or printed.",
            ],
            changed: [],
            fixed: []),
    ]
}
