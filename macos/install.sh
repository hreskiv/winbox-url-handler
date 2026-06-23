#!/usr/bin/env bash
#
# install.sh - builds WinboxURL.app from winbox-url.applescript, registers the
# winbox:// scheme, and installs it to ~/Applications. Run once per user.
# No password is ever handled - only host + username are passed to WinBox.
#
# Run:   bash install.sh
#
set -euo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SRC="$HERE/winbox-url.applescript"
APP_DIR="$HOME/Applications"
APP="$APP_DIR/WinboxURL.app"
BUNDLE_ID="com.hreskiv.winboxurl"
LSREGISTER="/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister"

[ -f "$SRC" ] || { echo "winbox-url.applescript not found next to this script" >&2; exit 1; }

mkdir -p "$APP_DIR"
rm -rf "$APP"
osacompile -o "$APP" "$SRC"

PLIST="$APP/Contents/Info.plist"
pb() { /usr/libexec/PlistBuddy -c "$1" "$PLIST"; }

pb "Set :CFBundleIdentifier $BUNDLE_ID" 2>/dev/null || pb "Add :CFBundleIdentifier string $BUNDLE_ID"
pb "Add :LSUIElement bool true" 2>/dev/null || pb "Set :LSUIElement true"
pb "Add :CFBundleURLTypes array" 2>/dev/null || true
pb "Add :CFBundleURLTypes:0 dict" 2>/dev/null || true
pb "Add :CFBundleURLTypes:0:CFBundleURLName string WinBox Protocol" 2>/dev/null || true
pb "Add :CFBundleURLTypes:0:CFBundleURLSchemes array" 2>/dev/null || true
pb "Add :CFBundleURLTypes:0:CFBundleURLSchemes:0 string winbox" 2>/dev/null || true

# Register with Launch Services so the winbox:// scheme resolves to this app.
"$LSREGISTER" -f "$APP"

echo ""
echo "Installed: $APP"
echo "Test:      open 'winbox://admin@192.168.88.1'"
echo ""
echo "Requires WinBox.app in /Applications (WinBox 4)."
echo "Built locally, so no Gatekeeper quarantine. If macOS still blocks it, allow it once"
echo "in System Settings > Privacy & Security."
