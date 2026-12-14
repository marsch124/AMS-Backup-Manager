#!/bin/sh
# Installs the Carbon Copy Cloner note script. Needs an administrator: run with sudo, or open
# "Install Clone Note.command", which asks for the password itself.
# It makes the folder /Library/Application Support/AMS Backup Manager (owned by root, so only an
# administrator can change it) and puts ccc-after-run.sh there. Nothing else on the Mac is touched.
set -eu

if [ "$(/usr/bin/id -u)" != "0" ]; then
  echo "This needs an administrator. Run it with sudo." >&2; exit 1
fi

HERE=$(cd "$(/usr/bin/dirname "$0")" && pwd)
SOURCE="$HERE/ccc-after-run.sh"
[ -f "$SOURCE" ] || { echo "ccc-after-run.sh is missing next to this script." >&2; exit 1; }

DIR='/Library/Application Support/AMS Backup Manager'
[ ! -L "$DIR" ] || { echo "$DIR is a link; not touching it." >&2; exit 1; }
/bin/mkdir -p "$DIR"
/usr/sbin/chown root:wheel "$DIR"
/bin/chmod 755 "$DIR"
/usr/bin/install -o root -g wheel -m 755 "$SOURCE" "$DIR/ccc-after-run.sh"

echo "Installed: $DIR/ccc-after-run.sh"
echo
echo "One step left, in Carbon Copy Cloner:"
echo "  Select the clone task, click Advanced Settings, open the Postflight tab,"
echo "  and choose the file above as the shell script. Save the task and run it once."
