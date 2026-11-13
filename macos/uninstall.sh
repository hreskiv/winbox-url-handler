#!/usr/bin/env bash
#
# uninstall.sh - unregisters and removes the macOS winbox:// handler app.
#
set -euo pipefail

APP="$HOME/Applications/WinBox Link.app"
OLD_APP="$HOME/Applications/WinboxURL.app"   # name used before
CFG_DIR="$HOME/Library/Application Support/winbox-helper"
LSREGISTER="/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister"

if [ -d "$APP" ]; then
	"$LSREGISTER" -u "$APP" 2>/dev/null || true
	rm -rf "$APP"
	echo "Removed $APP"
else
	echo "WinBox Link.app not found at $APP - nothing to do."
fi
if [ -d "$OLD_APP" ]; then
	"$LSREGISTER" -u "$OLD_APP" 2>/dev/null || true
	rm -rf "$OLD_APP"
	echo "Removed $OLD_APP"
fi
rm -f "$CFG_DIR/allow-password"
rmdir "$CFG_DIR" 2>/dev/null || true
