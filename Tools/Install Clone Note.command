#!/bin/sh
# Double-click to install the Carbon Copy Cloner note script for AMS Backup Manager.
# macOS asks for your password once, because the script goes into a protected folder.
HERE=$(cd "$(/usr/bin/dirname "$0")" && pwd)
echo "AMS Backup Manager: installing the clone note script."
echo "macOS now asks for your Mac password (nothing shows while you type)."
/usr/bin/sudo /bin/sh "$HERE/install-ccc-note.sh" && echo && echo "Done. You can close this window."
