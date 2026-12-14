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
- One main button per page: a full-colour capsule. It is the main action, in its part's colour.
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
| Full-colour capsule | The main action of the page |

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
Since 0.5 every reminder carries the category `session` (`NoteHandler`) with one button, "Practice" (graduation cap, opens the app): it starts a practice round on Today. A tap on the reminder itself opens Session. A tap that launches the app waits until the screens are ready (`NoteHandler.attach`). While the app is open a reminder now shows as a banner with sound (before 0.5 it was silent).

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

## Mirror box health

Core: `SynologyClient(config:).readHealth()` returns a `BoxHealth` (disks: name, slot, model, temperature, health; pool status; read date); `BoxRules.headline(_:now:)` gives needs you / watch / fine / can't tell. Target: Synology DS725+, DSM 7.3.

How it reads: DSM Web API over HTTPS, POST form body (password never in a URL). Login `SYNO.API.Auth` v6 `format=sid` on `entry.cgi`; then `SYNO.Storage.CGI.Storage` `load_info`; then logout. Field names and status words of `load_info` are community-known, not in Synology's published guide; the parser is tolerant (unknown reads as "not known", never a guess). SNMP was set aside (needs SNMP on in DSM, no per-disk SMART verdict without Synology's own MIB, no simple pool wording).

Rules: pool degraded or crashed, or any disk failing: needs you now. Any warning, unknown disk/pool, or a disk at 50 °C or more: watch. Reading older than 7 days or never read: can't tell. Else fine.

Shared library (0.2): `Library.boxHealth` (the last reading) and `Library.box` (`BoxSettings`: address, port, account, pinned certificate fingerprint, change date; never the password). Both decode tolerantly: an older file opens, and a box part a build cannot read is dropped without losing the rest. Merge: the newest reading wins (`readAt`), the newest settings win (`updatedAt`). Removing the connection keeps an empty config with a newer date, so a late device cannot bring it back.

Reading: on the Mac only, at start and every 6 hours while connected, and on "Read again". The password lives in this Mac's Keychain only (never iCloud, never logged). iPhone and iPad show what the Mac last read.

Today: `Rules.boxWaiting(_:now:)` returns a care item (id "box") only when the box is connected and its reading says needs you ("The mirror box needs you") or watch ("Keep an eye on the mirror box"); quiet when fine or can't tell.

The page (Mirror box), three states:
1. Not connected: hero "Ready for your mirror box", one sentence, Mac: "Connect the box"; iPhone/iPad: "Connect it on the Mac".
2. Connect (Mac sheet, Cancel and Save): Address, Port (default 5001), Account name, Password (SecureField, "Saved on this Mac" when stored), Test connection with plain-word results (wrong account or password with the box's code, two-step sign-in on, no permission, not reachable, certificate changed, odd answer). A self-signed certificate shows its SHA-256 fingerprint in groups of four and asks "Trust this certificate"; only that tap stores the pin. Changing the address forgets the pin. Save stores the password in the Keychain first; if that fails nothing is saved and the form says so. "Remove connection" forgets the box and its password on this Mac.
3. Connected: a ring in the health colour of the headline (dotted grey for can't tell) with the word and the pool state; the reasons; "Read N ago by the Mac"; one tile per disk (slot, model, temperature with a bar to 70 °C and a mark at 50 °C, health word); a panel with address and account, "Read again" and "Change" (Mac), and the last reading problem in plain words.

Sample mode (pictures): with no reading in the library the page shows an invented healthy two-disk box. Debug: `-boxempty` shows state 1, `-boxform` shows the form in the page.

## Mac reading

### Time Machine
`TimeMachineAccess` says why the record was or was not read, never a silent nil: readable (with its disks), not set up (file missing: Time Machine never set up), not permitted (macOS refused: Full Disk Access is off), unreadable (the file is not a record the app understands), not checked yet. Each has its own sentence. Fact: the sandboxed app has the read-only exception for `/Library/Preferences/com.apple.TimeMachine.plist`, but macOS still guards that file behind Full Disk Access, which only the owner can switch on.

Copies page, Mac, when not permitted: the panel "One switch, once": 1 Press the button below. 2 In the Full Disk Access list, switch on AMS Backup Manager. 3 Come back: the app checks by itself. The button "Open the switch" opens `x-apple.systempreferences:com.apple.settings.PrivacySecurity.extension?Privacy_AllFiles`, falling back to `x-apple.systempreferences:com.apple.preference.security?Privacy_AllFiles`; if neither opens, the panel says where to go by hand. Apple's forum reports that from macOS 27.3 these links land on Privacy & Security only, so the panel also says "If Settings opens on Privacy & Security, click Full Disk Access there", and "If macOS asks to Quit & Reopen, choose it". The app looks again every 4 seconds while the panel shows, and whenever it becomes active; once readable the panel becomes the quiet fact "Time Machine: checked by the app".

### Carbon Copy Cloner: the clone note
CCC's history database is encrypted and its `ccc --history` tool cannot run inside the sandbox (kept as a fallback). Instead CCC runs a postflight ("after the task") script, as root, after every run, passing $1 source path, $2 destination path, $3 exit status of the copy (0 = success), $4 disk image path. `Tools/ccc-after-run.sh` appends one line `2027-03-11T21:04:00Z|<destination disk name>|<exit status>` to `/Library/Application Support/AMS Backup Manager/cloner-note.txt`, keeps the last 200 lines and always exits 0, so it can never fail the clone.

Safety: the script and the note both live in `/Library/Application Support/AMS Backup Manager`, a folder owned by root that only an administrator can change. Nothing that runs as an ordinary user can alter what root runs or redirect where root writes (the script also refuses links and a folder not owned by root, and writes through `mktemp`). The sandboxed app reads the folder through a read-only exception in its entitlements.

Installing: `Tools/install-ccc-note.sh` needs an administrator. The Mac app carries the scripts; "Show the installer" on the Copies page reveals `Install Clone Note.command`, which asks for the password once. The step left is in CCC: select the clone task, Advanced Settings, Postflight tab, choose the script. The Copies page shows the state: no note yet (setup steps), note found with the last run, or the last run failed.

Parsing (`ClonerNote.runs`): tolerant; blank, comment and broken lines are skipped. `ClonerHistory.latestSuccess` gives the newest good run per disk; `ClonerHistory.latestFailure` lists disks whose NEWEST run failed. The clone copy linked to that disk ("Cloner's disk") gets the date as "Checked by the app". A newer failed run sets `BackupCopy.lastFailure`: the copy is then at best amber, text "Last run failed", action "The last clone run reported a problem. Open Carbon Copy Cloner." It clears when a newer good run arrives.

Copies page, Mac: note found = quiet fact "Clone note: found, last run N ago"; last run failed = the problem, the action line and "Open Carbon Copy Cloner"; no note = the panel "The clone note, once" with 3 steps (install the script, choose it on CCC's Postflight tab, run the clone once) and "Open Carbon Copy Cloner" (says so when CCC is not in Applications).

### Copies page look (0.2)
Every copy is one row in one panel: icon in the copy's colour, name, place, the evidence mark (seal = checked by the app, hand = your word) and a health pill with the age; a tap opens the copy's detail (with "Change this copy"). Then "Add a copy", then on the Mac "What this Mac can see": Time Machine, the clone note, plugged-in disks, disks Time Machine knows. Debug: `-noaccess` (sample) shows both setup panels; `-scrollend` opens a page at its end.


### Mac window size
The page is laid out for a 1040 x 700 window. A larger window scales the whole page (side list included): scale = 1 + (min(width / 1040, height / 700) - 1) x 0.8, never below 1, never above 1.6. Maximised on a 16-inch MacBook Pro (1728 x 1079) that is about 1.43.


### Keyboard shortcuts (0.3)
Every shortcut works wherever there is a keyboard (Mac, iPad); the grey key sign beside the button shows on the Mac only (`KeyHint`: pale on colour, grey on a white panel). One key means one thing on a page.

| Where | Key | Does |
|---|---|---|
| Everywhere | ⌘1 … ⌘7 | Today, Session, Copies, Photos, Mirror box, Rescue, Settings |
| Any sheet | esc / ⌘S | Cancel (or Done, Back) / Save |
| Today | ⌘↩ | Start or go on with the session |
| Today, Copies | 1 … 9 | Open that copy |
| A copy's dial | ⌘E / esc | Change this copy / close |
| Copies | ⌘N, ⌘O, ⌘I, ⌘K | Add a copy, open the Full Disk Access switch, show the installer, open Carbon Copy Cloner |
| Session | ⌘↩, ⌘L, ⌘P, ⌘T, ⌘R | Main button (Start, step done, Finish), Later, Put next in PARAGON, Write the message, Do the session again |
| Photos | ⌘N | Note an export |
| Mirror box | ⌘K, ⌘R | Connect the box, Read again |
| Rescue | ⌘E, ⌘P | Edit, Share or print |
| Settings | ⌘E, H, W, S | Change session and names, How it works, What's new, Signs in this app |

The clone note installer (`Install Clone Note.command`) now asks through the normal macOS password box (`do shell script … with administrator privileges`); the path is passed as an argument, never pasted into the command.


### Practice round (0.4)
- Start: Settings, first row "Practice round" (key P), or Today under the copies (key P). `Store.startPractice()`.
- While practising: `Store.practice == true`, `isSample` is true, so nothing is written to library.json (local or iCloud), nothing is read from iCloud, no widget snapshot, no reminders, and the Mac probe does not write. The real library is held in memory (`realLibrary`) and also stays unchanged on disk.
- Data: `SampleData.practiceLibrary` — the invented sample with this month's session not yet started. The date is the sample's (14 Mar 2027).
- The bar (`PracticeBar`, ink colour `Paint.practice`, dashed white rim, graduation cap): "Practice round. Invented copies. Nothing you do here is saved." It shows "n of 5 tried", folds open/closed, and has End practice (⌘.).
- Five things to try, ticked by the app itself: open a copy's dial (`copy`), start the session (`session`), put one step off with Later (`later`), note a photo export (`photos`), open the Rescue page (`rescue`). A tap on a line goes to its page.
- End: `Store.endPractice()` puts the held library back exactly, then reads iCloud again for anything another device saved meanwhile, and opens Today.
- The practice round is not remembered: quitting the app mid-round starts normally next time with your own copies.
- Screen test: `testPractice` (start from Settings, Start session ticks the line, End removes the bar).

### Practice offer and reminder button (0.5)
- First start: `Store.offerPractice` is true when the device has never shown the offer (`UserDefaults` key `practiceOffered`, per device, not synced). RootView shows the sheet `PracticeOffer`: "New here?", three lines, main button Start practice (⌘↩), Not now (esc). The key is set as soon as the card shows, and again when it closes any way or a practice round starts another way, so it never returns on that device. Existing users see it once after updating to 0.5.
- Pictures and tests never show it unless started with `-firstStart`.
- Reminder button: see Reminders. Debug argument `-noteAction practice|session` acts as if the button / the notice was tapped.
- End card (0.5.1): `Store.endPractice()` sets `practiceEnded`; RootView shows `PracticeReady` "You're ready" with three lines (copies back; next session from `Rules.afterPractice`; the reminder's Practice button). `Rules.afterPractice`: this month's session day passed and not finished → `.openNow` (card offers Start the session ⌘↩ / Later esc); otherwise `.next(date)` — this month's day, or next month's if this month is done (card: Done ⌘↩/esc). Data test `testAfterPractice`; `testPractice` checks the card appears.
- Screen test: `testPracticeOffer` (offer on first start, Start practice shows the bar; `-noteAction practice` shows the bar, no offer).
