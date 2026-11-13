#!/usr/bin/env bash
#
# install.sh - registers the winbox:// scheme for the current user on Linux.
# Installs the wrapper to ~/.local/bin, writes a .desktop handler, and points
# xdg-mime at it. WinBox 4 for Linux is portable, so the binary path is recorded
# for the handler.
#
# Run:   bash install.sh
#        bash install.sh /path/to/winbox            (pass the binary explicitly)
#        WINBOX_BIN=/path/to/winbox bash install.sh
#        bash install.sh --allow-password [/path/to/winbox]
#
# --allow-password lets a link carry a password (winbox://user:password@host) through
# to WinBox. Without it a password in a link is dropped. Running install.sh again
# without the flag turns it off.
#
set -euo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BIN_DIR="$HOME/.local/bin"
APP_DIR="$HOME/.local/share/applications"
CFG_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/winbox-helper"
WRAPPER="$BIN_DIR/winbox-url-handler.sh"
DESKTOP="$APP_DIR/winbox-url-handler.desktop"

[ -f "$HERE/winbox-url-handler.sh" ] || { echo "winbox-url-handler.sh not found next to this script" >&2; exit 1; }

command -v xdg-mime >/dev/null 2>&1 || {
	echo "xdg-mime not found: install xdg-utils first (it registers the winbox:// scheme)." >&2
	exit 1
}

# Searched BEFORE the handler is copied, and the handler's own name is skipped:
# it starts with "winbox" too, and recording it as WinBox made every click run
# the handler again, for ever.
find_winbox() {
	local c d hit
	for c in winbox WinBox; do
		command -v "$c" >/dev/null 2>&1 && { command -v "$c"; return 0; }
	done
	for d in "$HOME/Downloads" "$HOME/Desktop" "$HOME/Applications" "$HOME/bin" "$HOME/.local/bin" /opt; do
		[ -d "$d" ] || continue
		hit="$(find "$d" -maxdepth 2 -iname 'winbox*' -type f ! -iname 'winbox-url-handler*' \
			\( -perm -u+x -o -iname '*.AppImage' \) 2>/dev/null | head -n1)"
		[ -n "$hit" ] && { printf '%s' "$hit"; return 0; }
	done
	return 1
}

allow_password=0
if [ "${1:-}" = "--allow-password" ]; then
	allow_password=1
	shift
fi

bin="${1:-${WINBOX_BIN:-}}"
[ -z "$bin" ] && bin="$(find_winbox || true)"
if [ -z "$bin" ] && [ -t 0 ]; then
	read -r -p "Path to WinBox binary/AppImage (leave blank to skip): " bin
fi

mkdir -p "$BIN_DIR" "$APP_DIR" "$CFG_DIR"
install -m 0755 "$HERE/winbox-url-handler.sh" "$WRAPPER"

if [ -n "$bin" ] && [ -f "$bin" ] && [ ! -x "$bin" ]; then
	echo "WARN: $bin is not executable. Run: chmod +x '$bin'  (then re-run install.sh)" >&2
	bin=""
fi
if [ -n "$bin" ] && [ -x "$bin" ]; then
	# A full path: a relative one would mean nothing when a link is clicked.
	bin="$(readlink -f "$bin")"
	printf '%s\n' "$bin" > "$CFG_DIR/winbox-path"
	echo "WinBox binary recorded: $bin"
else
	echo "WARN: no valid WinBox binary recorded; handler will rely on PATH / WINBOX_BIN at runtime." >&2
fi

# The handler passes a password from a link on only while this file exists.
if [ "$allow_password" = 1 ]; then
	: > "$CFG_DIR/allow-password"
	echo "Password in links: passed to WinBox"
else
	rm -f "$CFG_DIR/allow-password"
	echo "Password in links: dropped"
fi

cat > "$DESKTOP" <<EOF
[Desktop Entry]
Type=Application
Name=WinBox Link
Comment=Opens winbox:// links in WinBox
Exec="$WRAPPER" %u
Terminal=false
NoDisplay=true
MimeType=x-scheme-handler/winbox;
EOF

xdg-mime default winbox-url-handler.desktop x-scheme-handler/winbox
update-desktop-database "$APP_DIR" 2>/dev/null || true

echo ""
echo "Installed: $WRAPPER"
echo "           $DESKTOP"
echo "Test:  xdg-open 'winbox://admin@192.168.88.1'"
echo ""
echo "Firefox or Chrome installed as a snap or Flatpak opens links through the desktop portal;"
echo "if a link does nothing there, check that the portal is installed (xdg-desktop-portal)."
