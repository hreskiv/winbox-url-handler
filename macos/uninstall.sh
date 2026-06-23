#!/usr/bin/env bash
#
# uninstall.sh - unregisters and removes the macOS winbox:// handler app.
#
set -euo pipefail

APP="$HOME/Applications/WinboxURL.app"
LSREGISTER="/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister"

if [ -d "$APP" ]; then
	"$LSREGISTER" -u "$APP" 2>/dev/null || true
	rm -rf "$APP"
	echo "Removed $APP"
else
	echo "WinboxURL.app not found at $APP - nothing to do."
fi
