# Lane 6 — Rescue (branch lane6/rescue)

The Rescue page is now in five groups: "For Anna", "Your word", "When something happens", "Keys" and "Drill".
- 20 Rescue sheet: the main button "Print or save the rescue sheet" (⌘P) makes an A4 PDF of 2 pages (RescuePaper.swift). Page 1 has "If Martin is not here", the 4 rescue fields and the printed date. Page 2 has each copy with its last date marked "checked by the app" or "your word", plus the key places. It never holds a secret. On iPhone/iPad it opens the share sheet; on the Mac it opens in Preview, where it can be printed or saved. The old text share is now "Send as text" (⌘T) and also lists the key places.
- 21 Yearly drill: the "Drill" panel shows the last drill, "Your word" and "Due now" or "Next one by …". "Start the yearly drill" (⌘D) opens 6 steps, the item counts and "Did the whole folder come back?". Save stores RestoreTest(folder: true, compared: false). It is due when no folder drill was done in the last 365 days, and then a care line shows on Today and opens Rescue.
- 22 Key places: a list with "Add a key place" (⌘K) and a sheet with Cancel/Save, 5 suggestions, "Remove", and the warning "Write only WHERE it is, never the key itself." The sheet refuses to save text that looks like a key: 4 or more dashed groups of 4+, or a run of 20+ letters and digits that has both.
- 23, 24, 27, 25: the "When something happens" panel opens 4 guide pages (RescueChecklists.swift). The tick boxes on them are kept only while the page is open.
  - 23 Mac stolen: also shows the FileVault line, marked "Checked by the app", when the Mac reported it.
  - 25 Ransomware: answers "At least one copy is unplugged right now" (Cancel/Save), stored as WordCheck oneUnplugged.
  - 27 Retire a disk: shows the other copies with their real status and warns if any is not fresh. "I erased the disk" is your word. "Retire this disk" asks to confirm, then adds a RetiredDisk record and removes the copy (library.removed).
- 25, 26, 36 "Your word" panel: 4 RescueWordRow rows with Yes/No and "Your word · yes · said 3 Dec". Each row says where to look and that the app cannot read it.
  - oneUnplugged: asked monthly, with "The swap disk at work is that copy."
  - twoStep: asked yearly, look in Settings › your name › Sign-In & Security.
  - iPhoneBackup and iPadBackup: asked monthly, look in Settings › your name › iCloud › iCloud Backup.
- 50 Letter: "Make this year's letter" (⌘L) makes a 1-page PDF from settings.ownerName to partnerName: what the copies are, where the disks are, who to call, and to keep it with the rescue sheet. Making it sets letterMadeAt. It is due again after 365 days, with a care line in December.
- 32 Siri: HowAreMyBackupsIntent with the phrases "How are my backups in <app>" and "Check my backups in <app>". It does not open the app and only reads the local library.json. Example answer: "1 of 2 copies are fresh. Swap disk B needs you most: late, 71 days ago."
- Sample values: 2 key places, 1 drill (95 days ago, your word), last letter 3 Dec 2026, and 3 your-word answers.
- Practice/sample: the PDF buttons only show "Practice: nothing is printed or shared".

Unproven: no screens or Siri runs were seen (no simulators, as the rules say). The Mac PDF opening in Preview from the sandbox temp folder was not tried. No screen test was added.

Files changed outside my own new files:
- Rules.swift: lastRestore now ignores folder drills, so a drill (your word) never undoes the monthly compared proof. careItems also adds RescueRules.careItems.
- OverviewView.swift: the drill and letter care lines open Rescue.
- SampleData.swift: one call to rescueSamples.
- BackupCoreTests.testCareItems: now skips the drill and letter lines.
- No changes to project.yml or entitlements.

Build: Mac and iOS both BUILD SUCCEEDED. Data tests: 53 run, 0 failures (6 new in RescueRulesTests).
