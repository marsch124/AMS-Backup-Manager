#!/bin/sh
# Installs the Carbon Copy Cloner note script for the person running this (not as root).
# Puts it at ~/Library/Application Support/AMS Backup Manager/ccc-after-run.sh with this person's
# note path and owner filled in, then says the one step left to do in Carbon Copy Cloner.
set -eu

if [ "$(/usr/bin/id -u)" = "0" ]; then
  echo "Run this as yourself, not with sudo." >&2; exit 1
fi

HERE=$(cd "$(/usr/bin/dirname "$0")" && pwd)
TEMPLATE="$HERE/ccc-after-run.sh"
[ -f "$TEMPLATE" ] || { echo "ccc-after-run.sh is missing next to this script." >&2; exit 1; }

APP_ID="com.schabbauer.AMSBackupManager"
CONTAINER="$HOME/Library/Containers/$APP_ID"
NOTE_DIR="$CONTAINER/Data/Library/Application Support"
NOTE="$NOTE_DIR/cloner-note.txt"
TARGET_DIR="$HOME/Library/Application Support/AMS Backup Manager"
TARGET="$TARGET_DIR/ccc-after-run.sh"
OWNER="$(/usr/bin/id -u):$(/usr/bin/id -g)"

# macOS makes the app's container the first time the app opens. Never fake one: it would confuse macOS.
if [ ! -d "$CONTAINER/Data" ]; then
  echo "Open AMS Backup Manager on this Mac once, then run this again." >&2; exit 1
fi
/bin/mkdir -p "$NOTE_DIR"

case "$NOTE$OWNER" in *"'"*|*"|"*|*"&"*|*"\\"*) echo "Your home folder's name has a character this script cannot handle." >&2; exit 1 ;; esac

/bin/mkdir -p "$TARGET_DIR"
/usr/bin/sed -e "s|__NOTE_PATH__|$NOTE|" -e "s|__OWNER__|$OWNER|" "$TEMPLATE" > "$TARGET.new"
/bin/chmod 755 "$TARGET.new"
/bin/mv -f "$TARGET.new" "$TARGET"

echo "Installed: $TARGET"
echo "The note will be written to: $NOTE"
echo
echo "One step left, in Carbon Copy Cloner:"
echo "  Select the clone task, click Advanced Settings (bottom of the window), open the Postflight tab,"
echo "  and choose the file above as the shell script. Save the task and run it once:"
echo "  AMS Backup Manager finds the note by itself."
