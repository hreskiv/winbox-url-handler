#!/usr/bin/env bash
#
# install.sh - builds "WinBox Link.app" from winbox-url.applescript, registers the
# winbox:// scheme, and installs it to ~/Applications. Run once per user.
#
# Run:   bash install.sh
#        bash install.sh --allow-password
#
# --allow-password lets a link carry a password (winbox://user:password@host) through
# to WinBox. Without it a password in a link is dropped. Running install.sh again
# without the flag turns it off.
#
set -euo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SRC="$HERE/winbox-url.applescript"
APP_DIR="$HOME/Applications"
# Not just "WinBox": the handler starts WinBox with "open -a WinBox", which goes by
# the app's name, and must not find itself.
APP="$APP_DIR/WinBox Link.app"
OLD_APP="$APP_DIR/WinboxURL.app"   # name used before; removed so only one app claims winbox://
BUNDLE_ID="com.hreskiv.winboxurl"
CFG_DIR="$HOME/Library/Application Support/winbox-helper"
LSREGISTER="/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister"

allow_password=0
[ "${1:-}" = "--allow-password" ] && allow_password=1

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

# osacompile signs the applet ad hoc; editing Info.plist above broke that
# signature. Sign it again so the bundle verifies.
codesign --force --sign - "$APP"

# Register with Launch Services so the winbox:// scheme resolves to this app.
if [ -d "$OLD_APP" ]; then
	"$LSREGISTER" -u "$OLD_APP" 2>/dev/null || true
	rm -rf "$OLD_APP"
fi
"$LSREGISTER" -f "$APP"

# The handler passes a password from a link on only while this file exists.
if [ "$allow_password" = 1 ]; then
	mkdir -p "$CFG_DIR"
	: > "$CFG_DIR/allow-password"
else
	rm -f "$CFG_DIR/allow-password"
fi

echo ""
echo "Installed: $APP"
echo "Test:      open 'winbox://admin@192.168.88.1'"
echo "Password in links: $([ "$allow_password" = 1 ] && echo 'passed to WinBox' || echo 'dropped')"
echo ""
echo "Requires WinBox 4 (WinBox.app)."
echo "The app is built on this Mac, so it carries no download quarantine. If macOS still"
echo "blocks it, allow it once in System Settings > Privacy & Security."
