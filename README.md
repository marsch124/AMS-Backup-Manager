# AMS Backup Manager

A read-only watcher and guide for one person's backups, for Mac and iPhone/iPad (one SwiftUI codebase).
It reads dates, says plainly if each copy is Fresh, Soon, Late or Not known, and guides a monthly session.
It never copies, moves or removes anything on a disk.

## Build
- `xcodegen generate` makes the Xcode project from `project.yml`.
- `swift test --package-path Core` runs the data tests.

## Folders
- `Core/` the BackupCore package: models, rules, readers, tests (no screens).
- `App/Sources/` the screens, theme, store, sample data, guide words.
- `Docs/SPEC.md` the full written specification.

Invented values only in this public repository. Never real names, numbers or disks.
