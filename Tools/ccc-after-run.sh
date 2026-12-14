#!/bin/sh
# AMS Backup Manager: Carbon Copy Cloner "after the task" (postflight) script.
# CCC runs it as root after every run of the clone task and passes:
#   $1 source path   $2 destination path   $3 exit status of the copy (0 = success)   $4 disk image path (if any)
# It appends ONE line to a note that AMS Backup Manager is allowed to read:
#   2027-03-11T21:04:00Z|<destination volume name>|<exit status>
# The script and the note both live in a folder only an administrator can change, so nothing that
# runs as an ordinary user can alter what root runs or where root writes.
# It never fails the CCC task: every path ends in "exit 0". It keeps only the last 200 lines.

DIR='/Library/Application Support/AMS Backup Manager'
NOTE="$DIR/cloner-note.txt"

DEST="${2:-}"
STATUS="${3:-}"
case "$STATUS" in ''|*[!0-9]*) STATUS=99 ;; esac

# The destination's volume name: /Volumes/<name>/... -> <name>; CCC may pass the "<name> - Data" sibling.
NAME=""
case "$DEST" in
  /Volumes/*) NAME=$(printf '%s' "$DEST" | /usr/bin/cut -d/ -f3) ;;
  /*) NAME=$(/usr/bin/basename "$DEST" 2>/dev/null) ;;
esac
NAME=$(printf '%s' "$NAME" | /usr/bin/sed -e 's/ - Data$//' | /usr/bin/tr '|\n\r' '/  ')
[ -n "$NAME" ] || NAME="Unknown disk"

WHEN=$(/bin/date -u '+%Y-%m-%dT%H:%M:%SZ' 2>/dev/null) || exit 0

# Only ever write inside the protected folder, and never through a link.
[ -d "$DIR" ] && [ ! -L "$DIR" ] || exit 0
[ "$(/usr/bin/stat -f %u "$DIR" 2>/dev/null)" = "0" ] || exit 0
[ ! -L "$NOTE" ] || exit 0

TMP=$(/usr/bin/mktemp "$DIR/.note.XXXXXX" 2>/dev/null) || exit 0
{
  [ -f "$NOTE" ] && /usr/bin/tail -n 199 "$NOTE"
  printf '%s|%s|%s\n' "$WHEN" "$NAME" "$STATUS"
} > "$TMP" 2>/dev/null || { /bin/rm -f "$TMP" 2>/dev/null; exit 0; }

/bin/chmod 644 "$TMP" 2>/dev/null
/bin/mv -f "$TMP" "$NOTE" 2>/dev/null || /bin/rm -f "$TMP" 2>/dev/null
exit 0
