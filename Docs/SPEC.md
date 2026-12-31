# AMS Backup Manager: specification, version 0.6.4 (14 Dec 2026)

## Purpose
A read-only watcher and guide for one person's backups. It never copies, moves or removes anything on a disk. It looks at dates, tells plainly how fresh each copy is, walks through a monthly session, and prepares a message to a partner. One shared codebase for Mac and iPhone/iPad.

## Screens and navigation (0.2)
- **iPhone and iPad**: four tabs: Today, Session, Rescue, More. More holds Copies, Photos, Mirror box and Settings as large rows; each opens as a pushed page with a Back button. Settings is a pushed page (no sheet, no Done button).
- **Mac**: a side list on the left: Today, Session, Copies, Photos, Mirror box, Rescue, Settings; the version number at its foot. The page title stands large in white above each page except Today. On the Mac, How it works, What's new and Signs open in place inside Settings, with a "Settings" back capsule; Escape goes back.
- **Today** (0.6.1): a verdict card on top: Safe, Nearly safe or Needs you, then "N of M copies fresh" and one sentence (the one thing to do); then one main button (start or go on with this month's session, or a quiet "session is done" line). Then the copies as tiles (two columns on iPhone, a grid on the Mac), each with its age. "Also waiting for you" lists the restore test, the photo export and device care, only when they need you. A footer says which Mac last checked and when.
- **A copy's dial** (tap a tile, or the verdict card): an age dial (age since the last backup against the allowed age, the dark notch is the limit), a status pill, the action line, the facts (what it is, where, who says so, last plugged in, free space) and "Change this copy".
- **Session**: one step at a time (see "The session").
- **Rescue**: see "The rescue page".
- **Settings**: a panel with three large rows (How it works, What's new, Signs in this app); a Session panel (session day, session hour, reminders switch); a Names panel (your name, partner's name, phone or Apple address); the main button "Change session and names" opens the edit form (Cancel and Save; Escape = Cancel on the Mac); the version line "AMS Backup Manager · Version X (build)" in white under it.
- **Widget** (iPhone): the headline "N of M copies fresh"; a tap opens Today.

## The look (0.2)
- Every page sits on one colour backdrop (blue to violet to pink by day, deep indigo to plum by night), applied by the frame; pages never set their own background.
- Text straight on the backdrop is white (headings) or white at 85 % (lines); never grey system text on the backdrop.
- Content sits on panels (near white by day, deep violet by night, normal text colours) or glass tiles (see-through, white text).
- Each part has its own colour for headings and icon tiles: Today blue, Session coral, Copies violet, Photos pink, Mirror box blue, Rescue navy ink, Settings slate, partner crimson, care purple, restore indigo. No teal anywhere.
- Green, amber, red and grey mean health only.
- One main button per page: a full-colour capsule. It is the main action, in its part's colour.
- Apple text styles, SF Symbols, no emoji, no glow. Page content is capped at about 600 points and centred on the Mac.
- Lines are one sentence; never paragraphs.

## Signs (one meaning each, listed in the app under Settings, Signs in this app)
| Sign | Meaning |
|---|---|
| Green card, Safe (Today) | Every copy is fresh and proven (headline green) |
| Amber card, Nearly safe | A copy is due soon or can't be checked, or not proven yet |
| Red card, Needs you | A copy is late, or none is fresh |
| Plain card | Not set up yet |
| Age with a tick on a tile | Fresh |
| Age on amber, clock | Soon |
| Age on red, cross | Late |
| Grey, question mark | Not known |
| A brighter tile, red edge | This copy needs you (red edge = late) |
| White step-bar piece | Step done |
| Half-lit outlined piece | The step at hand |
| Faint piece | Still to do |
| Dashed piece | Put off for later |
| Dark notch on a dial | The oldest this backup may get |
| Seal (checkmark.seal) | Checked by the app (replaces 0.1's eye) |
| Raised hand | Your word, not proof |
| House / office building / cloud | At home / at work / on the internet |
| Full-colour capsule | The main action of the page |
| Skip sign (forward.end) | A skipped month (0.6) |
| Dashed ring (year strip) | This month is still open (0.6) |
| Empty ring (year strip) | A missed month (0.6) |
| Speaker | Read aloud (0.6) |
| Sunset | The evening-before notice (0.6) |
| Menu bar mark | The headline's health sign: tick, clock, cross or question mark (0.6) |
| Raised hand on a your-word row | Your word (same meaning as before) |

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
- **0.6.1 rings removed**: Today's hero is a verdict card (`Rules.verdict(fresh:total:anyLate:proven:)`: all fresh and the headline green (restore test passed, swap disks apart, no copy on your word only) = Safe/green; any late or none fresh = Needs you/red; else Nearly safe/amber; copies the app can't check count as not fresh), then "N of M copies fresh" and the story sentence; tap opens the focus copy. Copy tiles: 2 columns on iPhone, symbol disc + age capsule (health symbol; coloured when not fresh), name, and the copy's action when not fresh; late = red 2-pt edge. Session hero is `StepBarCard`: "<Month> session" + count ("N steps" / "Step n of N" / "All N handled"), one capsule per step (done solid, now half + outline, todo faint, later faint with a clock), why line `Rules.sessionWhy` (with a swap step: fire/theft/broken disk; else broken disk/mistake) and a note (time, progress or next date). Finished: "Done for <Month>", "d of t done".
- **0.6.1**: Back a step (button under the step, swipe right over the step panels, ⌘[ on the Mac) takes the handled step just before the step at hand back (`Rules.previousStep`), so it is the step at hand again; its earlier answer is removed, dates it set stay. The end panel says "N of M done, K put off" (or "All M steps done") and lists put-off steps with Do it now. The message sheet is a text box starting with the app's words; "Back to the app's words" resets it. In practice the message is `Rules.practiceMessage` (says it was practice, nothing checked) with the REAL partner name and number (`Store.realSettings`). Photo exports keep an optional note (`PhotoExport.note`). PARAGON's next-session line ends with PARAGON's date mark `>yyyy-MM-ddTHH:mm`.
- **How to do it (0.6)**: under the current step a panel lists 3–6 numbered lines (coral circles) for that step, built by `StepHelpRules.help(step:in:)` from the step id and its copy (Time Machine disk, clone disk, mirror box, internet copy, restore, photos, swap, message), plus one wrench line for when it does not work. Shown in the practice round too. Older saved steps get help the same way.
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
- Four panels, body-size text, each with its own colour: Where the disks are (blue), What to do (violet), Who to call (crimson), Accounts and recovery sheets (navy ink). An empty part shows a grey italic prompt.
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
- **Signs in this app**: the table above, grouped: On Today's card, On a copy's tile, On a copy's dial, Who says so, Where a copy is, Buttons.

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
| Everywhere | ⌘1 … ⌘7 (0.7: ⌘1 … ⌘6, see Keys 0.7) | Today, Session, Copies, Photos, Mirror box, Rescue, Settings |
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
| Session (0.6) | ⌘G, ⌘D, ⌘J, ⌘Y | Say it again (read aloud), Put it in my calendar / Update calendar, Note it in PARAGON (finished page), Year review (Dec, Jan) |
| Rescue (0.6) | ⌘P, ⌘T, ⌘L, ⌘D, ⌘K | Print or save the rescue sheet, Send as text, Make this year's letter, Start the yearly drill, Add a key place |
| Any 0.6 sheet | esc / ⌘S | Cancel / Save (skip sheet, key place sheet) |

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


## Version 0.6 (14 Dec 2026)
New optional fields only; an older file opens, and a 0.6 file opens in an older build without loss of the rest. Practice and sample mode write nothing, send no notice, no calendar entry, no Live Activity and open nothing in PARAGON.

### Evidence per fact (checked by the app, or your word)
| Fact | Who says so |
|---|---|
| Disk plugged in, its free room and size | Checked by the app (Mac) |
| Time Machine ran, silent stop | Checked by the app (Mac) |
| Mac's own SSD wear, spare, warning flag | Checked by the app (NVMe SMART; proven in the sandbox on the dev Mac) |
| Backblaze last finished backup | Checked by the app, UNPROVEN on a real Backblaze (not installed); files remaining stays empty |
| FileVault | Your word. The Mac app's own question says "false" inside the sandbox even when it is on, so only "true" is trusted; "off" is cared about only when you said No |
| Photos library size | Checked by the app (measured by the Mac) |
| Photos keeps the originals on this Mac | Your word, asked yearly |
| Nothing is only on the Mac mini | Your word, asked every 3 months |
| One copy unplugged now; iPhone and iPad backed up to iCloud | Your word, asked monthly |
| Two-step sign-in | Your word, asked yearly |
| Mirror box size limit, update waiting | Checked by the app in principle, UNPROVEN: the reading is tolerant and the box is not here; the card says "Unverified until the box is here" |
| Yearly folder drill | Your word (`compared` is always false); never undoes the monthly one-file proof |
| Letter, key places, retired disk, "I erased the disk" | Your word / what you typed |
| Calendar entry, Live Activity, read aloud | Not proven on a real device |

### Mac checks (`MacChecks`, `MacNotices`, `MacProbe`)
- Plug-in: the disk's mount matches the volume id; a known disk's "last plugged in", free room and whole size are written at once (no 6-hour wait); Time Machine is read again now and 15 minutes later. Notice "Swap disk A is plugged in" with the button "Open Time Machine settings" (the app cannot start Time Machine). Off with Settings, On this Mac, Mac notices. Never in practice or sample.
- Silent stop: the mirror box, or a Time Machine disk plugged in without a break (in memory, Mac only), quiet for more than 3 days while the Mac reported within a day: Today "Time Machine has gone quiet" and one Mac notice a day.
- Filling up: free room under 10 % of the disk, or under 100 GB: Today "Swap disk A is 92 % full" (or "has 80 GB free" when the size is not known).
- Mac's own disk: care only at 80 % worn or more, under 10 % spare, or the drive's warning flag.
- Photos room: the smallest swap disk's free room divided by the library's growth (at least 25 days of samples; 30.44 days a month); under 6 months is a care item. The library is measured at most daily off the main thread (a large one takes about 70 seconds); a sample is stored at most monthly.
- Your word asked again: Mac mini every 3 months, the rest every 12 (Rescue rows: monthly or yearly, see below).
- Menu bar (Mac): the headline's health sign (tick, clock, cross, question mark); its menu has the headline, the subtitle, each copy as "name · age", Open and Quit. Switch "Mark in the menu bar" is per Mac. Colour in the menu bar not yet seen; the shape carries the meaning.
- Debug: `-readSelfTest` runs the Mac readers in the sandbox, prints and quits; nothing is saved.

### Session (`SessionRules`, `SessionExtras`)
- Read aloud: `settings.readAloud` (synced, default off); title and detail are spoken when a step appears (British English voice); stops when leaving the page; "Say it again" ⌘G.
- Day before: 18:00 the day before the session; names the home swap disk and the full clone. None when the month is done or skipped. Switch "The evening before: find your disks" (default on).
- Take the disk: after a finished session whose swap step was done, the next weekday at 07:30 (Saturday and Sunday are skipped); names the swap step's own disk. Switch "Next workday: take the swap disk to work" (default on).
- This year: 12 cells January to December: done, skipped, missed (past, neither), open (this month, dashed ring), future (faint dot); "N of 12 months done". A tap on a skipped cell says the reason.
- Skip: reasons Away, Ill, Disks elsewhere, Other (own text); the month has no reminders and no day-before notice; "Do the session after all" removes the skip (its id goes into removed). Two or more skips in a row give a care line. Today shows "Skipped: Away · next 27 April" instead of Start.
- Calendar: one monthly repeating "Backup session" on the session day and hour, 1 hour, alert at start, link `amsbackup://session`; write-only access; "Update calendar" needs full access to find and move it (refused: it says how to move it by hand; gone: a new one is added). Since 0.6.4 the fact that it is in the calendar is shared (`Library.calendar: CalendarMark` day, hour, device, at; merge keeps the newest; `Rules.calendarState`), so a second device shows "In your calendar, added on X" and refuses to add again. The event id stays per device; Update on another device finds the event by title + link within -40/+70 days. A device that added it before 0.6.4 shares its old mark on first view of the card (dated distant past, so any newer mark wins). The mark is never cleared (the merge would bring it back); "In your calendar" has "Not there any more? Check it" (= Update: finds the event and saves it, or adds a fresh one with a newer mark). Two devices adding before iCloud syncs can still give two events (rare). Unproven on a real device.
- PARAGON note: `amspara://capture?text=…&target=inbox`, "Backup session done 27 Mar 2027 (AMS Backup Manager). 4 of 5 copies fresh. Restore test: passed, compared by the Mac." Not compared: "passed, your word".
- Lock Screen (iPhone, Live Activity): "Backup session · step 3 of 7", title and a bar; Dynamic Island compact "3/7". Updated on each step; ended at Finish and when the page closes. Unproven.
- Year review "2026 in backups": shows in December (this year) and January (last year): sessions done of 12, restore tests passed (how many compared by the Mac), photo exports, months skipped, disks retired, longest time between sessions (the oldest a copy got is not kept); Share as text.
- The partner message adds "The disks: …" when the rescue page says where.

### Rescue (`RescueRules`, `RescuePaper`, `RescueChecklists`, `RescueKeys`)
- Five groups: For Anna, Your word, When something happens, Keys, Drill.
- Rescue sheet: A4 PDF, 2 pages (page 1 the rescue fields and the printed date; page 2 each copy with its last date marked checked by the app or your word, and the key places). Never holds a secret. iPhone and iPad share sheet; Mac opens it in Preview. Practice or sample: nothing is printed.
- Letter: one page from the owner to the partner (what the copies are, where the disks are, who to call, keep it with the rescue sheet). Sets `letterMadeAt`. Due again after 365 days; a care line in December.
- Drill: a whole folder brought back, 6 steps; stored as a RestoreTest with `folder: true, compared: false`. Due when none was done in the last 365 days; care line on Today.
- Key places: what and where, with 5 suggestions; the sheet refuses text that looks like a key (4 or more dashed groups of 4 or more characters, or a run of 20 or more letters and digits that has both). Warning: "Write only WHERE it is, never the key itself."
- Guides (ticks kept only while the page is open): Mac stolen (shows the FileVault line only when the Mac reported it), new Mac, ransomware (asks "At least one copy is unplugged right now", your word), retire a disk (shows the other copies' real status and warns if one is not fresh; "I erased the disk" is your word; "Retire this disk" asks to confirm, adds a RetiredDisk and removes the copy).
- Your-word rows on Rescue: one copy unplugged and iPhone and iPad backup (monthly), two-step sign-in (yearly).
- Siri: `HowAreMyBackupsIntent`, phrases "How are my backups in AMS Backup Manager" and "Check my backups in AMS Backup Manager". It does not open the app and only reads the saved file. Example: "1 of 2 copies are fresh. Swap disk B needs you most: late, 71 days ago."

### Mirror box (0.6)
`SynologyExtrasParser` reads the Time Machine folder's size limit and whether an update waits, after `load_info`, and never fails the reading. Stored as optional `timeMachineShare`, `updateWaiting`, `updateVersion` on `BoxHealth`. Card "Time Machine folder and updates". Response shapes are unproven until a real box answers.

### Stored data (0.6 fields, all optional)
- `Settings`: `readAloud` (false), `dayBeforeNudge` (true), `takeDiskReminder` (true), `macNotices` (true).
- `BackupCopy.totalBytes`; `RestoreTest.folder`.
- `MacReport`: `ssdUsedPercent`, `ssdSparePercent`, `ssdWarning`, `fileVaultOn`, `backblazeLast`, `backblazeRemaining`, `photosLibraryBytes`, `photosOriginalsHere`.
- `Library`: `wordChecks` (id = key: macMiniUnique, iPhoneBackup, iPadBackup, twoStep, photosOriginals, backblaze, fileVault, oneUnplugged; answer, date), `skips`, `keyPlaces`, `retired`, `photoSizes`, `letterMadeAt`.
- Merge: your-word answers the newest wins per key; key places the newest edit wins; skips, retired and sizes join by id (removed ids stay removed); `letterMadeAt` the latest.
- Per device (not synced): the calendar event id, the menu bar switch. Shared: whether the calendar event exists (0.6.4).

### In-app guide (0.6)
New part "On this Mac and where it shows" (picture guide-thismac). Picture names referenced by 0.6 texts: guide-thismac (new); retaken: guide-overview, guide-session, guide-disks, guide-box, guide-photos, guide-rescue, guide-keys.

### Unproven in 0.6
Backblaze reading (not installed), the mirror box size limit and update (box not here), FileVault (the Mac app cannot confirm it), Photos originals, the Mac mini, iPhone and iPad backup and two-step sign-in (your word), the calendar entry and Live Activity (no real device), the printed PDF opening in Preview from the sandbox.


## 0.6.2 — readability (14 Dec 2026)
- Rule: every word and sign reads at WCAG AA or better: normal text ≥ 4.5:1, large/bold text and symbols ≥ 3:1, by day and by night, on iPhone and Mac.
- Day backdrop colours deeper and its soft lights fainter; glass tiles thinner by day, so white text on the backdrop measures 5.1–5.8:1.
- Coloured text goes through one shared helper (darker by day, lighter by night). Fills under white text (main buttons, age chips, numbered circles, verdict and step cards, Lock Screen card) are deepened.
- Sheet bar buttons: white on iOS (coloured bar), the system colour on the Mac (pale/dark bar) — `sheetDoneTint()` and the shared sheet bar style.
- Secondary grey replaced app-wide by a darker grey (~5:1); faded white text raised to 85–100 %; key hints near-white on a dark chip.
- StatusPill adds "Late · " only when the text does not already say late.
- Restore sheet buttons stay full colour; a tap without a chosen copy explains itself.
- DEBUG picture tools: `-sheet <name>` opens a sheet; the Mac self-shot also captures an attached sheet.

## 0.6.3 — Rescue colour (14 Dec 2026)
- `Paint.rescue` is navy ink (0.14, 0.28, 0.50); was brown (0.55, 0.38, 0.20), which by day read almost like amber "Soon" text. Printed rescue paper headings navy (0.12, 0.25, 0.45). Health colours (green, amber, red, grey) keep their one meaning each.

## Version 0.7 (15 Dec 2026) — his 11 picks of 15 Dec (B1–B4, B6, B8–B13; B5 and B7 dropped)

### Stored data: format 2
- `Library.currentFormat = 2`. Every save writes format 2. A 0.6.x build that reads format 2 shows "Another device runs a newer version. Update this one to save changes." and writes nothing, so it can never drop the 0.7 parts. Update iPhone, iPad and Mac together.
- New, all optional: `Library.away: AwayPlan?` (`on`, `until` = the return day at 12:00 local, so another time zone still reads the same day, `updatedAt`), `Library.internetSetup: InternetSetup?` (`signedUpAt`, `installedAt`, `updatedAt`), `AppSettings.lossLimitDays` (default 7, at least 1), `WordCheck.unsure: Bool?` (true = "Not sure"; then `answer` means nothing).
- Unknown top-level keys are read into `Library.extras` (`JSONValue`) and written back unchanged; merge keeps the extras of both sides (this device's wins on a clash) and the higher `formatVersion`. `away` and `internetSetup`: the newer `updatedAt` wins.
- Data test `testUnknownPartsAndFormatSurvive`.

### B3 If the Mac died now
- `Rules.newestCopy`: the set-up copy with the newest `lastBackup` that is not blind (a Time Machine date the Mac can no longer read). Your-word dates count (it is still a copy).
- `Rules.lossLine` / `lossWords(newest:limit:now:)`: "Your newest copy is 64 days old; your limit is 7 days." ("is from today", "is 1 day old"; none: "No copy has a date yet; your limit is 7 days."). `over` = older than the limit or no date.
- Shown on Today's card under "N of M copies fresh" (caption IF THE MAC DIED NOW), in the medium widget (instead of the sentence; `WidgetSnapshot.newest` + `limitDays`, worked out for the day it draws) and in the Mac menu bar menu. The same figure everywhere; no second age beside it.
- `Rules.todayVerdict` is the one verdict rule (Today, menu bar): `verdict(… withinLimit:)` — newest copy older than the limit is never Safe. Data test `testNewestCopyAgainstLimit`.
- Setting: Settings › Session › Most work you can lose (edit sheet picker 1–31 days).

### B2 Away until a date
- `AwaySheet` (Today "I'm away…", Settings › Session "I'm away", Today's away line): switch I'm away (aeroplane, plum `Paint.away`), the return day in Apple's graphical calendar (from today on). No day is guessed: until he taps a day the row says "Pick the day below" and Save explains "Pick the day you are back first." Cancel / Save (esc / ⌘S). Link: Before a trip.
- `Rules.isAway`: on, and now is before the end of the return day. After that the plan is simply over.
- While away: `Rules.plannedReminders` drops every notice before the end of the return day and adds `session-back` at the return day at the session hour (not when that month's session is already done or skipped; Today then shows the done line); a change of `away` from another device re-plans the reminders at once: "Welcome back. Tonight is your first backup session since the trip." Today: an away line (`Rules.awaySentence`: "Away until Saturday 3 April. The home copies wait until you are back." + `awayCounts`: the internet copy counts now, or the newest copy left behind) and, instead of the session button, "First session: <day>, <time>". Session's start page says the same. The verdict is untouched (`testAwayNeverMakesSafe`, `testAwayRestsRemindersAndPlansReturnEvening`).
- The reminder plan moved from the app into `Rules.plannedReminders` (same rules as before plus away).

### B10 Before a trip
- `TripChecklistSheet` from Today ("Before a trip", suitcase) and the Away page. Ticks (not stored): Run Time Machine to the swap disk at home (or the box), Run the clone, Check the internet copy is running — each with its real age pill. Swap disk: Take it with me / Leave it at home (segmented; a line says what each means). While you are away: the away sentence, or Set Away until. One Done (esc): nothing on this page is saved.

### B1 Guided start of the internet copy
- The internet copy that is not set up opens `InternetStartSheet` from its Today tile, and its dial has "Start it, step by step". `Rules` set-up action: "Open it for the guided start: four short steps."
- Four numbered steps (sky blue of the internet copy): 1 Sign up at Backblaze (Open backblaze.com; "I have signed up" = your word with its day), 2 Install it ("It is installed", your word), 3 Photos originals on this Mac (the one `WordCheckRow`), 4 Let the first upload run — watched: Mac `probe.backblaze` found → "Checked by the app: the last backup finished …"; not found → "Not seen yet: Backblaze writes its record after the first finished backup."; unreadable → "Can't check …"; iPhone/iPad: the Mac's report, else "Can't check here: only the Mac can read Backblaze."
- `Rules.headline` no longer lets the internet copy through on your word (0.7): told = "Your word only", never Safe. The menu bar mark uses `todayVerdict`; the widget title says "Older than your limit" instead of "All fresh and proven" when the newest copy is past the limit.
- Count the internet copy (⌘↩): without a finished backup read, the first tap only explains ("Tap again to count it anyway, as your word only"); then it sets `setUp`; with a read date → `lastBackup` = that date, evidence app; without → now, evidence told (your word). Adds an internet copy if none exists. The app never signs up, pays or installs.
- Unproven until Backblaze is installed: the record path and its format (0.6 reader).

### B4 Catch-up session
- `Rules.needsCatchUp`: a set-up copy the session can reach (not the internet copy, not the swap disk at work) whose last backup is more than 45 days old. `sessionSteps` then uses `catchUpOrder`: swap disk(s) at home (Time Machine) first + "Catch-up: this may run all night, so start it in the evening.", then the clone + "Catch-up: this may take 1 to 3 hours.", then the one-file test + "About 10 minutes.", then the rest in the usual order. The start card's title is "Catch-up session" with the reason. Data test `testCatchUpOrderAfter45Days`.

### B6 Restore test from the internet copy
- Restore sheet: segmented From a disk / From the internet copy. Internet: three numbered lines (sign in, View/Restore Files, download one file; compare). On the Mac the compare buttons prove it (evidence compared); on iPhone/iPad only It came back fine / It did not work = your word. Without a set-up internet copy a tap says to start it first.

### B8 N quick questions
- `Rules.dueQuestions`: in order Mac mini, FileVault (left out when the Mac read FileVault), iPhone backup, iPad backup, two-step sign-in, one copy unplugged, Photos originals; due by `MacChecks.wordDue` (Not sure: again after one month). When any is due the session gets the step `questions` "N quick questions" (raised hand) before the message; Later skips it. Its main button "Answer the questions" opens `QuestionsSheet`: each question with its where-to-look line and Yes / No / Not sure; Cancel / Save; unanswered ones stay due. `RescueRules.notSure`. `WordCheckRow` shows "Not sure · said … · asked again next session". Data test `testQuestionsDueSet`.

### B9 Also waiting: three at most
- `Rules.waitingRank` (0 the Mac's own disk wearing out, Time Machine gone quiet; 1 mirror box, a filling disk, FileVault off, the one switch; 2 restore test, both swap disks together, photos running out of room; 3 the Mac not reporting, Apple update, photo export; 4 old disk, yearly drill; 5 the rest e.g. the letter). `waitingSplit` keeps ties in their order and shows three; a line "N more" (chevron) opens the rest in place, "Show the three most urgent" folds them. Data test `testThreeAtMostInUrgencyOrder`.

### B11 Practice tucked away
- Practice is only the last row of Settings (key P there). Gone: the first-start offer (`PracticeOffer`, `practiceOffered`), the Practice button on reminders, the Practice line on Today. Reminders carry one button, Open the session (`open-session`). The "You're ready" card points to Settings.

### B12 Photos joins Copies
- Copies has a row "Photo export · Every 3 months · <quarter>" with `StatusPill(photosStatus)`; key = the number after the copies (6 with five copies). iPhone/iPad: pushes Photos inside More › Copies; Mac: opens Photos in place on Copies with a back capsule "Copies esc". Photos left More and the Mac side list. Mac pages ⌘1–⌘6: Today, Session, Copies, Mirror box, Rescue, Settings. `Nav.go(.photos)` still works (care lines, practice).

### B13 Signs without repeats, step bar of three
- `StepMark` = done, now, todo; a put-off step is drawn as to do. Signs in this app: 24 rows, each sign once: four colours with their marks (green tick, amber clock, red cross, grey question mark, each covering Today's card, tiles, rows, menu bar, widget), the dial notch, seal, hand, house, building, cloud, main button, key sign, three bar pieces, four year-strip marks, speaker, numbered circle, wrench, aeroplane (Away), the practice bar.

### Keys (0.7)
| Where | Key | Does |
|---|---|---|
| Everywhere (Mac) | ⌘1 … ⌘6 | Today, Session, Copies, Mirror box, Rescue, Settings |
| Copies | 6 (number after the copies) / esc | Open Photos / back to Copies |
| Internet start | ⌘↩ / esc | Count the internet copy / Done |
| Away, Questions | ⌘S / esc | Save / Cancel |
| Before a trip | esc | Done |

### Screen tests (0.7)
- `testSevenScreens`: Today's loss line; I'm away… opens `away-switch`; Before a trip opens `screen-trip`; Copies shows `disk-card-photos` and it opens Photos; with `-gap` the internet tile opens `screen-internet-start`; `-sheet questions` opens `screen-questions`.

## 0.7.1 (build 13, 26 Dec 2026) — a tap on the monthly reminder no longer crashes
- The notification delegate uses the forms with a completion handler and calls it on the main thread. The `async` forms answered from a background thread and UIKit stopped the app (seen in AMS Stop Complaining, 24 and 26 Dec 2026). Nothing else changed. No data rule changed, so no new data test.

## 0.7.2 (build 14, 26 Dec 2026) — reminders
- Planned reminders are taken away on a background line, in order, never on the main thread (that call waits for the system's notification service).
- Only reminders no longer planned are removed; the others are replaced by id. An older plan stops when a newer one began.
- Settings › Reminders shows an orange line when notifications are refused on this device.

## 0.7.3 (build 15, 31 Dec 2026) — boxes to type in

Every typed field stands in one box, `SeenBox` (`App/Sources/SeenBox.swift`), the same on Mac, iPhone and iPad and clear by day and night: fields with `.textFieldStyle(.seen)`, the longer texts (rescue page, partner message) with `.modifier(SeenBox())`. On the Mac the name stands left of the box and typing starts at its left edge; on iPhone and iPad the empty box carries its name. Nothing else changed.
