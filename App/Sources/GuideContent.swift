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
        case healthGood, healthSoon, healthLate, healthUnknown
        case notch, seal, hand
        case home, work, internet
        case mainButton, keyHint, practiceBar
        case monthDone, monthSkipped, monthOpen, monthMissed, readAloud, howToNumber, ifStuck
        case barDone, barNow, barTodo
        case away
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
            "The card says it in one word: Safe, Nearly safe or Needs you, and how many copies are fresh.",
            "If the Mac died now: how old your newest copy is, against your limit (7 days to start with).",
            "While you are away a line says the home copies wait and which copy counts now.",
            "Each tile is one copy with its age; a late copy has a red edge and says what to do.",
            "Also waiting shows the three most urgent things; a line like 2 more opens the rest.",
            "I'm away… and Before a trip sit under the copies.",
        ]),
        GuidePart(id: "away", title: "Away and trips", symbol: "airplane", colorName: "away", picture: "guide-away", lines: [
            "I'm away: one switch and the day you are back, picked in the calendar.",
            "While away the monthly reminders rest; the card never says Safe because of it.",
            "One reminder comes the evening you are back: your first session after the trip.",
            "Before a trip: tick Time Machine, the clone and the internet copy, decide on the swap disk, set Away until.",
        ]),
        GuidePart(id: "internet", title: "Starting the internet copy", symbol: "cloud.fill", colorName: "disks", picture: "guide-internet", lines: [
            "Four numbered steps: sign up, install, Photos originals on this Mac, the first upload.",
            "Steps 1 and 2 are your word: tap them when done.",
            "Step 4 is watched: Checked by the app once the Mac reads a finished backup, else Can't check.",
            "Count the internet copy adds it to your copies, checked or your word.",
        ]),
        GuidePart(id: "copy", title: "A copy's dial", symbol: "gauge.with.dots.needle.67percent", colorName: "disks", picture: "guide-copy", lines: [
            "Tap a tile to open that copy's own dial.",
            "The coloured arc is the copy's age since its last backup.",
            "The dark notch is the oldest the backup may get.",
            "The facts below say where the copy is and who says so.",
        ]),
        GuidePart(id: "session", title: "Session", symbol: "checklist", colorName: "session", picture: "guide-session", lines: [
            "The card on top names the month, counts the steps and says why: so a fire, a theft or a broken disk can't take every copy.",
            "Its step bar has one piece per step: white = done, outlined = now, faint = still to do.",
            "A copy older than 45 days makes it a catch-up session: the Time Machine disk first, then the clone, then the test; start in the evening.",
            "N quick questions asks the due your-word questions together: Yes, No or Not sure; Later skips them.",
            "Bring one file back can come from the internet copy: download one file from Backblaze, the Mac compares it.",
            "Once a month the session shows one step at a time.",
            "Each step says what to plug in or look at.",
            "Under each step, How to do it lists every move in numbered lines; the wrench line says what to do if it does not work.",
            "One step brings a single file back and the Mac compares it.",
            "Later puts a step off; it then waits on the Today page.",
            "Back a step, or a swipe to the right, brings the step before back so you can do it again.",
            "At the end the page says how many steps were done and lists the ones put off, each with Do it now.",
            "The message to your partner can be changed before you send it; after practice it says it was only practice.",
            "At the end one tap prepares a message to your partner.",
            "The speaker switch reads each step aloud; Say it again reads it once more.",
            "The This year strip shows 12 months: done, skipped, missed, open now or still to come.",
            "Skip this month asks why (Away, Ill, Disks elsewhere, Other) and stops that month's reminders.",
            "The evening before, a notice says which disks to find; the next workday morning, one says which swap disk to take to work.",
            "Your calendar card puts a monthly Backup session in your calendar, once for all your devices; Update calendar moves it when the day changes.",
            "Note it in PARAGON saves what this session found, in one line.",
            "On the iPhone the Lock Screen shows the step you are on while the session runs.",
            "In December and January a review card sums up the year.",
        ]),
        GuidePart(id: "disks", title: "Copies", symbol: "externaldrive.fill", colorName: "disks", picture: "guide-disks", lines: [
            "Every copy is listed with its age and where it is.",
            "The photo export is a row here too, with the same age pill; it opens the Photos page.",
            "The internet copy, not yet set up, opens a guided start in four steps.",
            "On the Mac the page also shows what this Mac can see right now.",
            "Full Disk Access is switched on once, so the app can read Time Machine's dates.",
            "Carbon Copy Cloner leaves a small note after each run, so the clone's date is checked too.",
            "On the Mac a panel This Mac shows the Mac's own disk wear, FileVault and Backblaze's last backup.",
            "Wear and Backblaze say Checked by the app only when the Mac could read them.",
            "FileVault the app cannot confirm, so it asks you: your word.",
            "When you plug a swap disk in, its date and free room update at once.",
            "A disk with less than 10 % or 100 GB left shows as filling up.",
        ]),
        GuidePart(id: "box", title: "Mirror box", symbol: "externaldrive.fill.badge.wifi", colorName: "box", picture: "guide-box", lines: [
            "This page is ready for the health of the two disks in the Synology box.",
            "Connect it once the box is at home.",
            "Then it shows each disk's health and temperature.",
            "A card shows the Time Machine folder's size limit and whether an update is waiting.",
            "The card says Unverified until the box is here: the app has not seen a real box answer these yet.",
        ]),
        GuidePart(id: "photos", title: "Photos", symbol: "photo.fill.on.rectangle.fill", colorName: "photos", picture: "guide-photos", lines: [
            "Open it from its row on Copies; every three months your photos are exported to a disk.",
            "The page shows when the last export was.",
            "The steps say how to export in the Photos app.",
            "Tap Note an export when it is finished; add the count and a note if you like.",
            "Room for photos shows the library's size and how long the swap disk lasts at this rate.",
            "Under 6 months of room becomes a care line on Today.",
            "Your word: whether Photos keeps every original on this Mac.",
        ]),
        GuidePart(id: "rescue", title: "Rescue", symbol: "lifepreserver.fill", colorName: "rescue", picture: "guide-rescue", lines: [
            "This page is for the person who helps when you are not there.",
            "It says where the disks are, what to do and who to call.",
            "On iPhone a Call button rings the number written there.",
            "Never write passwords or keys here.",
            "Share or print it, and check it again every six months.",
            "Five groups: For Anna, Your word, When something happens, Keys, Drill.",
            "Print or save the rescue sheet makes a 2-page PDF; it never holds a secret.",
            "Make this year's letter writes one page to your partner; it is due again after a year.",
            "Key places say WHERE a key is kept, never the key itself.",
            "The yearly drill brings a whole folder back; it is due after 365 days.",
            "Four guides walk through a stolen Mac, a new Mac, ransomware and retiring a disk.",
            "Your word rows ask: one copy unplugged, two-step sign-in, iPhone and iPad backup.",
        ]),
        GuidePart(id: "widget", title: "Widget", symbol: "square.grid.2x2.fill", colorName: "overview", picture: "guide-widget", lines: [
            "Add the widget to your iPhone's Home Screen.",
            "It shows the headline, for example 4 of 5 copies fresh.",
            "Tap it to open the Today page.",
        ]),
        GuidePart(id: "thismac", title: "On this Mac and where it shows", symbol: "macbook", colorName: "settings", picture: "guide-thismac", lines: [
            "Settings has an On this Mac card with switches: Mac notices and Mark in the menu bar.",
            "The menu bar mark shows the headline's health sign; its menu lists each copy and its age.",
            "A Mac notice says when a swap disk is plugged in and when Time Machine has gone quiet for 3 days.",
            "Settings › Session has three switches: read aloud, the evening before, and next workday's swap disk.",
            "Siri answers How are my backups in AMS Backup Manager without opening the app.",
        ]),
        GuidePart(id: "practice", title: "Practice round", symbol: "graduationcap.fill", colorName: "practice", picture: "guide-practice", lines: [
            "Start it from the last row of Settings, or press P there.",
            "The dark bar says you are practising: nothing is saved.",
            "Five things to try; each ticks itself when done.",
            "Tap a line to go to its page.",
            "End practice brings your own copies back, untouched.",
            "Then a card says when your real next session is (or that it is open now).",
        ]),
        GuidePart(id: "keys", title: "Keys (Mac)", symbol: "keyboard.fill", colorName: "settings", picture: "guide-keys", lines: [
            "Every key shows in grey beside its button.",
            "⌘1 to ⌘6 open the pages.",
            "⌘↩ presses the page's main button.",
            "1 to 5 open a copy on Today and on Copies; on Copies the next number (6) opens Photos, esc goes back.",
            "Internet start: ⌘↩ counts the internet copy. Away and Questions: ⌘S saves, esc cancels.",
            "⌘N adds, ⌘E edits, ⌘S saves, esc cancels or goes back.",
            "Session: ⌘L later, ⌘P PARAGON, ⌘T message, ⌘R again, ⌘G say it again, ⌘D calendar, ⌘J note it in PARAGON, ⌘Y year review.",
            "Rescue: ⌘E edit, ⌘P rescue sheet, ⌘T send as text, ⌘L letter, ⌘D drill, ⌘K add a key place.",
            "Copies: ⌘O the switch, ⌘I the installer, ⌘K Carbon Copy Cloner.",
            "Settings: H How it works, W What's new, S Signs.",
        ]),
    ]

    /// 0.7: each sign once. A colour means the same on Today's card, a tile, a copy row, the menu bar and the widget.
    static let signGroups: [GuideSignGroup] = [
        GuideSignGroup(title: "Colours and their marks", symbol: "paintpalette.fill", colorName: "overview", signs: [
            GuideSign(kind: .healthGood, name: "Green with a tick", meaning: "Fresh; on Today's card: Safe, every copy fresh and proven."),
            GuideSign(kind: .healthSoon, name: "Amber with a clock", meaning: "Soon; on Today's card: Nearly safe, something is due or not proven."),
            GuideSign(kind: .healthLate, name: "Red with a cross", meaning: "Late; on Today's card: Needs you. A late tile also gets a red edge."),
            GuideSign(kind: .healthUnknown, name: "Grey with a question mark", meaning: "Not known: no date, not set up, can't check, or Not sure."),
        ]),
        GuideSignGroup(title: "A copy's dial", symbol: "gauge.with.dots.needle.67percent", colorName: "disks", signs: [
            GuideSign(kind: .notch, name: "The dark notch", meaning: "The oldest this backup may get."),
        ]),
        GuideSignGroup(title: "Who says so", symbol: "person.fill.questionmark", colorName: "session", signs: [
            GuideSign(kind: .seal, name: "Seal", meaning: "Checked by the app: the Mac read it itself."),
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
        GuideSignGroup(title: "Session", symbol: "checklist", colorName: "session", signs: [
            GuideSign(kind: .barDone, name: "A white piece of the step bar", meaning: "That step is done."),
            GuideSign(kind: .barNow, name: "A half-lit outlined piece", meaning: "The step at hand."),
            GuideSign(kind: .barTodo, name: "A faint piece", meaning: "Still to do, also a step put off for later."),
            GuideSign(kind: .monthDone, name: "A ticked month in the year strip", meaning: "That month's session is done."),
            GuideSign(kind: .monthSkipped, name: "A skip sign", meaning: "That month was skipped; tap it for the reason."),
            GuideSign(kind: .monthOpen, name: "A dashed ring", meaning: "This month's session is still open."),
            GuideSign(kind: .monthMissed, name: "An empty ring", meaning: "That month was missed."),
            GuideSign(kind: .readAloud, name: "Speaker", meaning: "The steps are read aloud."),
            GuideSign(kind: .howToNumber, name: "A coloured circle with a number", meaning: "One step of a how-to, in order."),
            GuideSign(kind: .ifStuck, name: "Wrench", meaning: "What to do when a step does not work."),
        ]),
        GuideSignGroup(title: "Away", symbol: "airplane", colorName: "away", signs: [
            GuideSign(kind: .away, name: "Aeroplane", meaning: "You are away: reminders rest until the evening you are back."),
        ]),
        GuideSignGroup(title: "Practice round", symbol: "graduationcap.fill", colorName: "practice", signs: [
            GuideSign(kind: .practiceBar, name: "The dark dashed bar with a cap", meaning: "You are practising; nothing is saved."),
        ]),
    ]

    static let whatsNew: [WhatsNewEntry] = [
        WhatsNewEntry(
            version: "0.7.3", date: "31 Dec 2026",
            summary: "Every box you type in can now be seen.",
            new: [], changed: [],
            fixed: [
                "Boxes to type in. Before: on the Mac several had no frame at all (your name, your partner's name and number, what a key is and where it is kept, the name of a copy), and at night the others almost disappeared. Now: every one stands in a clear box, by day and by night, with its name beside it or an example inside."]),
        WhatsNewEntry(
            version: "0.7.2", date: "26 Dec 2026",
            summary: "The monthly reminders are safer.",
            new: [], changed: [],
            fixed: [
                "Notifications switched off in the system's Settings. Before: the app still showed Reminders as on and said nothing. Now: an orange line in Settings says so.",
                "Planning the reminders. Before: all were taken away first, on the screen's own time, so the app could stand still, and an app closed at that moment had none left. Now: it happens in the background, and only those no longer needed go.",
                "A click on the reminder on the Mac with the window closed. Before: nothing opened. Now: the window opens on the session."]),
        WhatsNewEntry(
            version: "0.7.1", date: "26 Dec 2026",
            summary: "One repair: a tap on the monthly reminder.",
            new: [], changed: [],
            fixed: ["A tap on the monthly reminder could crash the app on the iPhone or iPad. Before: the app told iOS \"done\" in a way iOS does not allow and was closed. Now: the tap opens the session."]),
        WhatsNewEntry(
            version: "0.7", date: "15 Dec 2026",
            summary: "Eleven of your picks: away until a date, If the Mac died now, a catch-up session, a guided internet copy, the quick questions in one go, and a calmer Today. Update iPhone, iPad and Mac together.",
            new: [
                "Today: the card now says If the Mac died now, for example Your newest copy is 64 days old; your limit is 7 days. Before, there was no such line. The limit is a setting (Settings › Session › Most work you can lose, 7 days to start with).",
                "Away until a date: one switch and the day you are back, picked in the calendar (no day is guessed). While away the monthly reminders rest, Today says the home copies wait and which copy counts now, and one reminder comes the evening you are back. Before, there was only Skip this month. Open it from Today (I'm away…) or Settings › Session.",
                "Before a trip: a short checklist from Today and from the Away page — run Time Machine, run the clone, check the internet copy, take or leave the swap disk, set Away until. Each copy shows its real age beside it.",
                "Internet copy, step by step: before it said only Not set up and one general line. Now its tile opens a guided start in four steps — sign up at Backblaze, install it, keep the Photos originals on this Mac, let the first upload run. The app only guides and watches; it never signs up, pays or installs anything. It counts as Checked by the app only when the Mac really read a finished backup; otherwise it is your word.",
                "Catch-up session: when a copy is more than 45 days old, the session puts the Time Machine disk first (it may run all night), then the clone, then the one-file test, and says how long each may take, so you start in the evening. Before, the order was always the same.",
                "Restore test from the internet copy: Bring one file back can now say From the internet copy — download one file from Backblaze's website and the Mac compares it with the original. On the iPhone and iPad it is your word.",
                "N quick questions: the your-word questions that are due (Mac mini, FileVault, iPhone and iPad backup, two-step sign-in, one copy unplugged, Photos originals) now come together as one optional session step with Yes, No and Not sure. Not sure comes again next month. Before, they waited on the Rescue and Copies pages only.",
            ],
            changed: [
                "Today: the card never says Safe while your newest copy is older than your limit (before, all copies fresh and proven was enough). Being away never makes it say Safe either.",
                "Today: an internet copy dated only on your word now keeps the card at Nearly safe, like every other copy (before it was let through, because the Mac could not read Backblaze). The Mac menu bar mark and the widget follow the same rule.",
                "Catch-up counts only the copies the session can reach: a swap disk at work being old does not turn it into a catch-up.",
                "Today: Also waiting shows the three most urgent things (before: all of them, sometimes eight); a line like 2 more opens the rest. Order: the Mac's own disk and a quiet Time Machine first, then a filling disk, FileVault and the one switch, then proof, then upkeep.",
                "Copies: the quarterly photo export is now a row on Copies with the same age pill as the copies; it opens the Photos page. Before, Photos was its own page under More and in the Mac's side list.",
                "Mac side list: six pages, ⌘1 to ⌘6 (before seven, ⌘1 to ⌘7). On Copies the number after the copies (6) opens Photos; esc goes back to Copies.",
                "Practice: now only a row at the bottom of Settings. Before, it was offered at the first start, had a button on every reminder and a line on Today.",
                "Reminders: one button, Open the session (before: Practice).",
                "Session: the step bar has three kinds of piece — done, now, to do (before also a fourth, put off with a clock; a put-off step is now simply still to do).",
                "Signs in this app: each sign once — 24 rows (before 31, with the colours repeated for the card, the tiles and the menu bar). New: the aeroplane for Away.",
                "Widget (medium) and the Mac menu bar show the same If the Mac died now line as Today.",
                "Stored data is now format 2. An older version of the app sees this and saves nothing until it is updated, so it can never drop the new parts. Update iPhone, iPad and Mac together.",
            ],
            fixed: [
                "Parts of the shared file that a newer version adds are now kept when this version saves, instead of being dropped.",
            ]),
        WhatsNewEntry(
            version: "0.6.4", date: "14 Dec 2026",
            summary: "The monthly session goes into your calendar once, not once per device.",
            new: [],
            changed: [
                "Session: whether the Backup session is in your calendar is now shared between your devices through iCloud. Before, each device only knew about itself, so the iPhone and the Mac could each add one and you saw two.",
                "Session: the calendar card says which device added it, for example In your calendar, added on the iPhone.",
                "Session: Update calendar can now move the event on any of your devices; before only on the device that added it.",
            ],
            fixed: [
                "Two Backup session events in the calendar when it was added on both the iPhone and the Mac.",
                "A Backup session removed in the Calendar app can be put back: Not there any more? Check it looks for it and adds it again when it is gone.",
            ]),
        WhatsNewEntry(
            version: "0.6.3", date: "14 Dec 2026",
            summary: "Rescue has a new colour: navy ink instead of brown.",
            new: [],
            changed: [
                "Rescue: its colour is now navy ink; before it was a brown that looked almost like the amber of Soon. Now amber only ever means Soon.",
                "The printed rescue page has navy headings too (were brown).",
                "How it works: the Rescue picture is new.",
            ],
            fixed: []),
        WhatsNewEntry(
            version: "0.6.2", date: "14 Dec 2026",
            summary: "Every word is now easy to read, on iPhone and Mac, by day and by night.",
            new: [
                "Restore: a tap on It came back fine or It did not work before choosing a copy now says: Choose the copy first, at the top.",
            ],
            changed: [
                "Mac: Done and its esc sign on a sheet are now dark on the pale bar; before they were white on light grey and could not be read.",
                "Day colours behind the pages are deeper, so white words on them read clearly (before about 2.5 to 1, now above 5 to 1).",
                "Coloured words, such as headings, status labels and the red do-this lines, are darker by day and lighter by night.",
                "Main buttons, age labels and numbered circles have deeper colours, so their white words stand out.",
                "iPhone: Cancel, Save and Done on the coloured bar of a sheet are white; before they were violet on violet.",
                "Second lines in grey are a darker grey; faded words, such as future months, step numbers and key signs, are stronger.",
                "Restore: its two buttons stay in full colour instead of looking faded.",
                "Copies: Checked by the app wraps onto a second line instead of being cut off.",
                "Lock Screen session card: a deeper coral behind its white words.",
                "How it works: the pictures of Today, Session, Copies, Photos, Rescue, Mirror box and a copy are new.",
            ],
            fixed: [
                "A copy's label said Late · Late; it now says Late once.",
            ]),
        WhatsNewEntry(
            version: "0.6.1", date: "14 Dec 2026",
            summary: "No more rings: Today says in one word whether your copies are safe, and the session says why it is done. Plus your notes from the iPad practice round.",
            new: [
                "Today: the ring is gone. A card on top says Safe (green), Nearly safe (amber) or Needs you (red), then for example 4 of 5 copies fresh and the one thing to do. A tap opens the copy that needs you.",
                "Today: each copy is a small tile with its sign and its age on the right, for example 2 hours or 71 days. A late copy gets a red edge and says what to do, for example Bring Swap disk B home from work and plug it in.",
                "Session: the ring is gone. A card names the month (for example December session), counts the steps (8 steps, then Step 3 of 8) and says why the session is done: so a fire, a theft or a broken disk can't take every copy.",
                "Session: a step bar with one piece per step: white = done, outlined = the step at hand, faint = still to do, a small clock = put off (the same clock as the Later button). The finished page shows the full bar with for example 5 of 5 done and the next date.",
                "Session: Back a step (or swipe right, ⌘[ on the Mac) brings the step before back, so you can do it again.",
                "Session: the message to your partner can be changed before you send it; Back to the app's words undoes your changes.",
                "Photos: a photo export can have a note of your own, shown under it in the list.",
            ],
            changed: [
                "Signs in this app: On the ring is now On Today's card (green, amber, red, plain); the copy tiles' signs are drawn as age labels; Session has four new step-bar signs.",
                "Session: the end page now says how many steps were done, for example 3 of 5 done, 2 put off, and lists the ones put off, each with Do it now. It used to say All steps handled, also when steps were only put off.",
                "Practice: the message to your partner now says it was only a practice round, with your own partner's name and number; it no longer shows the invented copies.",
                "PARAGON: the next session goes in with PARAGON's own date mark, for example >2026-12-27T17:00 (was a calendar sign and the date).",
            ],
            fixed: [
                "Practice: Put next in PARAGON no longer opens PARAGON during practice.",
            ]),
        WhatsNewEntry(
            version: "0.6", date: "14 Dec 2026",
            summary: "The Mac checks more by itself, the session is easier to live with, and Rescue is ready for a bad day.",
            new: [
                "Session: Under each step a How to do it panel lists every move in numbered lines, with a wrench line for when it does not work; it shows in the practice round too (your wish from the iPad).",
                "Mac checks: Plugging in a swap disk now updates its last-plugged-in date, free room and size at once, and Time Machine is read again straight away and 15 minutes later.",
                "Mac checks: A Mac notice says a swap disk is plugged in and offers Open Time Machine settings; the app cannot start Time Machine itself.",
                "Mac checks: Time Machine has gone quiet: the mirror box, or a plugged-in Time Machine disk, silent for more than 3 days shows a line on Today and one notice a day.",
                "Mac checks: A disk with less than 10 % or 100 GB free shows as filling up on Today, for example Swap disk A is 92 % full.",
                "Mac checks: The Mac's own disk: Copies › This Mac shows the wear in percent, Checked by the app; Today speaks up at 80 % worn, under 10 % spare or the drive's own warning.",
                "Mac checks: Backblaze: the app reads Backblaze's record of its last finished backup and moves the internet copy's date forward; Copies › This Mac says Last backup 3 hours ago, Not found on this Mac or Can't check.",
                "Mac checks: Your word rows on Copies › This Mac: Photos keeps the originals on this Mac (yearly), Nothing is only on the Mac mini (every 3 months), and FileVault is on.",
                "Mac checks: Each your-word row shows Your word with the day you said it, and goes amber with Say it again when it is due.",
                "Session: Read aloud: a speaker switch on the running step reads each step; Say it again (⌘G) reads it once more; also in Settings › Session.",
                "Session: The evening before (18:00) a notice names the disks to find, for example Swap disk A and the full clone; none if the month is done or skipped.",
                "Session: The next workday at 07:30 (never Saturday or Sunday) a notice says which swap disk to take to work and which to bring home.",
                "Session: A This year strip of 12 months: tick = done, skip sign = skipped, empty ring = missed, dashed ring = this month still open, faint dot = still to come; plus N of 12 months done.",
                "Session: Skip this month: choose Away, Ill, Disks elsewhere or Other; the month shows Skipped, its reminders stop, and Do the session after all takes it back.",
                "Session: Two skipped months in a row show a care line: the copies grow older.",
                "Session: A calendar card: Put it in my calendar adds a monthly Backup session; Update calendar moves it when the day or hour changes.",
                "Session: Note it in PARAGON (⌘J) saves one line of what this session found: how many copies were fresh and whether the restore test passed (compared by the Mac, or your word).",
                "Session: The partner message now also says where the disks are, when you filled that in on the Rescue page.",
                "Session: A year review card, 2026 in backups (⌘Y), shows in December and January: sessions done of 12, restore tests, photo exports, months skipped, disks retired and the longest time between sessions; Share sends it as text.",
                "Rescue: The page has five groups: For Anna, Your word, When something happens, Keys and Drill.",
                "Rescue: Print or save the rescue sheet (⌘P): a 2-page A4 PDF with the rescue words, each copy and its last date marked checked by the app or your word, and the key places. It never holds a secret.",
                "Rescue: Send as text (⌘T) is the old text share, now with the key places too.",
                "Rescue: Make this year's letter (⌘L): a one-page PDF to your partner saying what the copies are, where the disks are and who to call; due again after 365 days, with a care line in December.",
                "Rescue: Key places (⌘K): write where a recovery key is kept, never the key; the app refuses text that looks like a key.",
                "Rescue: Yearly drill (⌘D): bring a whole folder back in 6 steps; due after 365 days, with a care line on Today. It is your word, never proof.",
                "Rescue: Four guides: Mac stolen, new Mac, ransomware and Retire a disk; a retired disk leaves your copies and is kept as a record.",
                "Rescue: Four your-word rows: one copy unplugged now, two-step sign-in on your Apple Account, iPhone backed up to iCloud, iPad backed up to iCloud.",
                "Where it shows: Menu bar (Mac): a mark in the headline's health sign; its menu lists each copy with its age, Open and Quit. Switch Mark in the menu bar in Settings › On this Mac.",
                "Where it shows: Siri: How are my backups in AMS Backup Manager answers from what is saved on the device, without opening the app.",
                "Where it shows: Lock Screen (iPhone): a card Backup session, step 3 of 7 with the step's name and a bar; also in the Dynamic Island.",
                "Photos: Room for photos: the library's size, measured by the Mac at most once a day, and how many months the smallest swap disk lasts; under 6 months is a care line.",
                "Mirror box: A card Time Machine folder and updates: the folder's size limit and whether an update is waiting.",
                "Settings: an On this Mac card (Mac notices, Mark in the menu bar) and three session switches.",
                "Not proven yet: Backblaze reading: Backblaze is not installed here yet, so it is tried only on invented data.",
                "Not proven yet: Mirror box size limit and update: the box is not here yet, so the answers are unverified.",
                "Not proven yet: FileVault: the Mac app cannot confirm it is on, so it asks you; your word, never proof.",
                "Not proven yet: Photos keeps the originals, Nothing is only on the Mac mini, iPhone and iPad backup, two-step sign-in: all your word.",
                "Not proven yet: The calendar entry and the Lock Screen card are not tried on a real device yet.",
                "Not proven yet: The yearly review shows the longest time between sessions; the oldest a copy got is not kept.",
            ],
            changed: [
                "The Rescue page is rebuilt in five groups; before it was four text panels.",
                "A yearly folder drill no longer replaces the monthly restore test as proof.",
                "Today and Copies show more care lines; each opens the page where you fix it.",
            ],
            fixed: [
                "A disk's date and free room were up to 6 hours late after plugging in; now at once.",
            ]),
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
