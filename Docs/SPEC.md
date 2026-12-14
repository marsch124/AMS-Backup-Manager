# AMS Backup Manager: specification, version 0.2 (14 Dec 2026)

## Purpose
A read-only watcher and guide for one person's backups. It never copies, moves or removes anything on a disk. It looks at dates, tells plainly how fresh each copy is, walks through a monthly session, and prepares a message to a partner. One shared codebase for Mac and iPhone/iPad.

## Screens and navigation (0.2)
- **iPhone and iPad**: four tabs: Today, Session, Rescue, More. More holds Copies, Photos, Mirror box and Settings as large rows; each opens as a pushed page with a Back button. Settings is a pushed page (no sheet, no Done button).
- **Mac**: a side list on the left: Today, Session, Copies, Photos, Mirror box, Rescue, Settings; the version number at its foot. The page title stands large in white above each page except Today. On the Mac, How it works, What's new and Signs open in place inside Settings, with a "Settings" back capsule; Escape goes back.
- **Today**: one big instrument: "N of M copies fresh" inside a ring with one segment per copy; under it one title, one sentence (the one thing to do) and one main button (start or go on with this month's session, or a quiet "session is done" line). Then the copies as tiles (one row of five on iPhone, a grid on the Mac). "Also waiting for you" lists the restore test, the photo export and device care, only when they need you. A footer says which Mac last checked and when.
- **A copy's dial** (tap a tile, or the ring): an age dial (age since the last backup against the allowed age, the dark notch is the limit), a status pill, the action line, the facts (what it is, where, who says so, last plugged in, free space) and "Change this copy".
- **Session**: one step at a time (see "The session").
- **Rescue**: see "The rescue page".
- **Settings**: a panel with three large rows (How it works, What's new, Signs in this app); a Session panel (session day, session hour, reminders switch); a Names panel (your name, partner's name, phone or Apple address); the main button "Change session and names" opens the edit form (Cancel and Save; Escape = Cancel on the Mac); the version line "AMS Backup Manager · Version X (build)" in white under it.
- **Widget** (iPhone): the headline "N of M copies fresh"; a tap opens Today.

## The look (0.2)
- Every page sits on one colour backdrop (blue to violet to pink by day, deep indigo to plum by night), applied by the frame; pages never set their own background.
- Text straight on the backdrop is white (headings) or white at 85 % (lines); never grey system text on the backdrop.
- Content sits on panels (near white by day, deep violet by night, normal text colours) or glass tiles (see-through, white text).
- Each part has its own colour for headings and icon tiles: Today blue, Session coral, Copies violet, Photos pink, Mirror box blue, Rescue brown, Settings slate, partner crimson, care purple, restore indigo. No teal anywhere.
- Green, amber, red and grey mean health only.
- One main button per page: a full-colour capsule. The coral capsule is the main action.
- Apple text styles, SF Symbols, no emoji, no glow. Page content is capped at about 600 points and centred on the Mac.
- Lines are one sentence; never paragraphs.

## Signs (one meaning each, listed in the app under Settings, Signs in this app)
| Sign | Meaning |
|---|---|
| Ring segment in the copy's colour | That copy is fresh |
| Dotted amber segment | That copy is due soon |
| Dotted red segment | That copy is late |
| Dotted grey segment | Not known, or not set up |
| Green tick badge on a tile | Fresh |
| Amber clock badge | Soon |
| Red cross badge | Late |
| Grey question mark badge | Not known |
| A brighter tile | This copy needs you |
| Dark notch on a dial | The oldest this backup may get |
| Seal (checkmark.seal) | Checked by the app (replaces 0.1's eye) |
| Raised hand | Your word, not proof |
| House / office building / cloud | At home / at work / on the internet |
| Coral capsule | The main action of the page |

Each sign is drawn in the guide with the app's own parts on a small piece of the backdrop.

## The five copies
1. **Mirror box** at home: two 8 TB disks mirrored, Time Machine over Wi-Fi. Starts as "Not set up" until bought.
2. **Swap disk A** and 3. **Swap disk B**: take turns at home and at work. Time Machine.
4. **Full clone of the Mac**: Carbon Copy Cloner, at home.
5. **Internet copy**: Backblaze. Starts as "Not set up". It holds only photos whose originals are downloaded on that Mac.

## Health words (one meaning everywhere)
Fresh = green tick, Soon = amber clock, Late = red cross, Not known = grey question mark. Always a symbol and a word with the colour. Health pills are quiet: a soft tint of the health colour behind the symbol and the word.

## Age limits (days: up to the first number green, up to the second amber, older red)
| Item | Green | Amber |
|---|---|---|
| Mirror box | 3 | 7 |
| Swap disks | 35 | 60 |
| Full clone | 35 | 60 |
| Internet copy | 2 | 7 |
| Photos export | 100 | 130 |
| Restore test | 35 | 45 |

A copy not set up reads "Not set up" (Not known). A set-up copy without a date reads "No date yet". No restore test: "Never tested". No photo export: "Never exported".

## Headline
Worst copy first: if any set-up copy is not Fresh the headline is Soon or Late and names it. Else, if copies are not set up: Soon. Else, if no restore test passed within 35 days: Soon, "Not proven yet". Else, if both swap disks are in the same place: Soon. Green ("All N copies are fresh and proven") only when every copy is Fresh, a restore test passed within 35 days, and the two swap disks are in different places.

## Where each date comes from
- **Checked by the app** (eye): the Mac read it itself (Time Machine's own record, Carbon Copy Cloner's task record, the date a disk was last seen plugged in). Only this counts as proof.
- **You told us** (hand): the person typed the date. Never proof.
- Time Machine's record needs Full Disk Access, switched on once in System Settings, Privacy & Security. Without it Time Machine rows say "Can't check".
- Disk health of USB disks cannot be read. The app never claims a disk is healthy.

## What is synced
Status only, through iCloud Drive in the file `library.json`: copies, dates, places, restore results, sessions, rescue page text, settings, and what the Mac last found out. Never file names, never paths from a backup, never file contents. Two devices are merged per record: the newer change wins for copies; lists join by id; removed ids stay removed. A file from a newer format is never overwritten; a file that cannot be read is never overwritten.

## The session
Monthly on day 27 at 17:00 (day 1 to 28 and the hour can be changed in Settings). Steps are built from the copies set up:
1. Look at the mirror box (lights steady, Time Machine ran this week).
2. Plug in the swap disk that is at home; wait for Time Machine.
3. Plug in the clone disk; Carbon Copy Cloner starts by itself.
4. Look at the internet copy.
5. Bring one file back and compare it (the restore test, every session).
6. Export the photos of the quarter, only if the photo export is not Fresh.
7. Pack the swap disk from home for work, and bring the other home.
8. Message to the partner.
The session shows one step at a time. A step can be put off with "Later"; it then stays visible on the Today page.

## Reminders
Three, then quiet: on the day, 2 days later, 5 days later. Can be switched off in Settings. A finished session stops them.

## Photos
Every quarter the photos are exported (Unmodified Originals) to a disk. The app shows the last export date and the quarter's name.

## PARAGON link
The next session can be added to PARAGON's Inbox with one tap: `amspara://capture?text=…&target=inbox`. The text is "Backup session (AMS Backup Manager) HH:mm" plus the date.

## The partner message
Wording rule: never a bare "all safe". It says the number of fresh copies, then either which copies are not fresh and why, or whether a restore test proves it. It always ends by pointing to the rescue page. The app only opens a ready message (to the number or Apple address in Settings, or the share sheet when empty). It never sends by itself.

## The rescue page "If <name> is not here"
Written for the person who opens it in a bad moment: calm, large, obvious.
- Heading on the backdrop: a lifebuoy in a soft white circle, "If <name> is not here" (title, bold, white) and one kind line: "Everything you need is on this page. Take it one step at a time."
- Four panels, body-size text, each with its own colour: Where the disks are (blue), What to do (violet), Who to call (crimson), Accounts and recovery sheets (brown). An empty part shows a grey italic prompt.
- Who to call, on iPhone: when the text holds a phone number (found by Apple's data detector), a "Call <number>" capsule opens a `tel:` link. The Mac shows no Call button.
- Accounts and recovery sheets always carries the red note "Never write passwords or keys here".
- Under the panels, in white: "Last changed <date> · check again after <date + 6 months>".
- Two equal buttons side by side, 48 points tall: Edit (white glass capsule) and Share or print (the coral main capsule). Share or print shares the page as plain text.
- Edit opens the form on the backdrop: four text boxes (Enter = new line), the red warning, Cancel and Save (Escape = Cancel on the Mac).

## Also waiting for you (was "Only for your devices")
A glass card on Today shown only when something needs attention, next to the restore test and the photo export: an Apple update is waiting; both swap disks are in one place; the Mac cannot read Time Machine; a disk is 5 or more years old; the Mac has not reported for more than 14 days.

## In-app guide (Settings)
- **How it works**: one panel per part (Today, A copy's dial, Session, Copies, Mirror box, Photos, Rescue, Widget): its icon and title, one picture of the real screen (click or tap to see it bigger), and 3 to 5 numbered one-sentence lines that match numbered circles on the picture. Picture asset names: guide-overview, guide-copy, guide-session, guide-disks, guide-box, guide-photos, guide-rescue, guide-widget. A part whose picture is missing shows its lines only.
- **What's new**: every version, newest first; each with a one-sentence summary and the lists New, Changed and Fixed.
- **Signs in this app**: the table above, grouped: On the ring, On a copy's tile, On a copy's dial, Who says so, Where a copy is, Buttons.

## Privacy and safety
- Read-only: nothing on a backup disk is written, moved or removed.
- No account, no server of our own, no tracking. Data lives in the person's own iCloud.
- Passwords and keys are never stored; the rescue page warns against it.
- This public repository holds invented values only.

## Known limits
- Disk health of USB disks cannot be read.
- The internet copy holds only photos whose originals are downloaded on that Mac.
- iPhone and iPad only show what the Mac reported.
- Dates the person typed are not proof.

## Hardware recommendation
- Mirror: Synology DS725+ with two 8 TB disks, Time Machine over Wi-Fi.
- Internet copy: Backblaze, photos only if the originals are downloaded.

## Evidence rules added after the second review (0.1)

- The headline is green only when every copy that is set up is fresh, the newest restore test passed AND was compared by the Mac, the swap disks are in different places, and every date (except the internet copy's, which 0.1 cannot check) is "Checked by the app". A date that is only your word gives the amber line "Your word only: <copy>".
- Restore test: the newest test counts. Failed = red. "It came back fine" without a comparison = amber at best. A comparison needs two truly different files of the same size above 0 bytes; one file chosen twice, or a link to itself, is refused.
- "Done" on a session step never writes a date for a copy the Mac can check itself (linked to a Time Machine disk or a Cloner disk); for other copies it writes today's date as "You told us".
- A running session keeps the step list it started with; the swap step is one step ("swap") and can be done once.
- Dates from the Mac only move forwards. Linking a copy to another disk clears the old disk's date.
- "Last plugged in" is written at most every 6 hours.
- The shared file is never written while it exists but could not be read (still coming down from iCloud).
- The five starter copies have fixed ids, so two devices that both start fresh end with five copies, not ten.
- Settings carry a change date; the newer settings win between devices.
- Reminders: if this month's session is already finished, the next reminders are next month's. They are planned again whenever a setting changes.
- 0.1 cannot read Carbon Copy Cloner's history from inside Apple's sandbox: the clone's date is "You told us" and the app shows when the clone disk was last plugged in.

## Mirror box health (prepared)

Prepared in Core, no screen yet. Target: Synology DS725+, DSM 7.3. Public API: `SynologyClient(config:).readHealth()` returns a `BoxHealth` (disks: name, slot, model, temperature, health; pool status; read date); `BoxRules.headline(_:now:)` gives needs you / watch / fine / can't tell. `SynologyConfig` (address, port, account, pinned certificate) is Codable for settings; the password only in `SynologyKeychain` (this device, never iCloud, never logged).

How it reads: DSM Web API over HTTPS, POST form body (password never in a URL). Login `SYNO.API.Auth` v6 `format=sid` on `entry.cgi`; then `SYNO.Storage.CGI.Storage` `load_info`; then logout. Field names and status words of `load_info` are community-known, not in Synology's published guide; the parser is tolerant (unknown reads as "not known", never a guess). SNMP was set aside: it needs SNMP switched on in DSM, has no per-disk SMART verdict without Synology's own MIB tables, and gives no pool/disk wording as simple as the Web API.

Rules: pool degraded or crashed, or any disk failing: needs you now. Any warning, unknown disk/pool, or a disk at 50 °C or more: watch. Reading older than 7 days or never read: can't tell. Else fine.

Self-signed certificate: never trusted silently. "Test connection" connects without any account, shows the certificate's fingerprint, and only an explicit "Trust this certificate" stores it (`pinnedCertificateSHA256`). A changed pinned certificate fails with `certificateChanged`.

The screen must offer exactly: Address (and port, default 5001); Account name (a read-only DSM user; note that DSM may require the administrators group to read Storage Manager, to be checked on the real box); Password (stored in the Keychain, field never shows it again); Test connection (with the certificate question when needed, and plain-word errors for: wrong password, two-step verification on, no permission, not reachable, certificate changed); Last read (date and the headline). Reading runs on the Mac and is reported through the shared library, like the other Mac findings.
