#!/bin/sh
# Double-click to install the Carbon Copy Cloner note script for AMS Backup Manager.
# macOS shows its normal password box once, because the script goes into a protected folder.
HERE=$(cd "$(/usr/bin/dirname "$0")" && pwd)
echo "AMS Backup Manager: installing the clone note script."
echo "macOS now shows its password box."
# The path is handed over as an argument, never pasted into the command text.
if /usr/bin/osascript - "$HERE/install-ccc-note.sh" <<'EOS'
on run argv
    do shell script "/bin/sh " & quoted form of (item 1 of argv) with prompt "AMS Backup Manager installs its clone note script." with administrator privileges
end run
EOS
then
  echo; echo "Done. You can close this window."
else
  echo; echo "Not installed (the password box was closed or the password was wrong). Open this file again to retry."
fi
