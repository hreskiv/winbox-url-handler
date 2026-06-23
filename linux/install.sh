#!/usr/bin/env bash
#
# install.sh - registers the winbox:// scheme for the current user on Linux.
# Installs the wrapper to ~/.local/bin, writes a .desktop handler, and points
# xdg-mime at it. WinBox 4 for Linux is portable, so the binary path is recorded
# for the handler. No password is ever handled - only host + username.
#
# Run:   bash install.sh
#        bash install.sh /path/to/winbox            (pass the binary explicitly)
#        WINBOX_BIN=/path/to/winbox bash install.sh
#
set -euo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BIN_DIR="$HOME/.local/bin"
APP_DIR="$HOME/.local/share/applications"
CFG_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/winbox-helper"
WRAPPER="$BIN_DIR/winbox-url-handler.sh"
DESKTOP="$APP_DIR/winbox-url-handler.desktop"

[ -f "$HERE/winbox-url-handler.sh" ] || { echo "winbox-url-handler.sh not found next to this script" >&2; exit 1; }

mkdir -p "$BIN_DIR" "$APP_DIR" "$CFG_DIR"
install -m 0755 "$HERE/winbox-url-handler.sh" "$WRAPPER"

find_winbox() {
	local c d hit
	for c in winbox WinBox; do
		command -v "$c" >/dev/null 2>&1 && { command -v "$c"; return 0; }
	done
	for d in "$HOME/Downloads" "$HOME/Desktop" "$HOME/Applications" "$HOME/bin" "$HOME/.local/bin"; do
		[ -d "$d" ] || continue
		hit="$(find "$d" -maxdepth 2 -iname 'winbox*' -type f \( -perm -u+x -o -iname '*.AppImage' \) 2>/dev/null | head -n1)"
		[ -n "$hit" ] && { printf '%s' "$hit"; return 0; }
	done
	return 1
}

bin="${1:-${WINBOX_BIN:-}}"
[ -z "$bin" ] && bin="$(find_winbox || true)"
if [ -z "$bin" ]; then
	read -r -p "Path to WinBox binary/AppImage (leave blank to skip): " bin
fi
if [ -n "$bin" ] && [ -x "$bin" ]; then
	printf '%s\n' "$bin" > "$CFG_DIR/winbox-path"
	echo "WinBox binary recorded: $bin"
else
	echo "WARN: no valid WinBox binary recorded; handler will rely on PATH / WINBOX_BIN at runtime." >&2
fi

cat > "$DESKTOP" <<EOF
[Desktop Entry]
Type=Application
Name=WinBox URL Handler
Comment=Opens winbox:// links in WinBox
Exec=$WRAPPER %u
Terminal=false
NoDisplay=true
MimeType=x-scheme-handler/winbox;
EOF

xdg-mime default winbox-url-handler.desktop x-scheme-handler/winbox 2>/dev/null || true
update-desktop-database "$APP_DIR" 2>/dev/null || true

echo ""
echo "Installed: $WRAPPER"
echo "           $DESKTOP"
echo "Test:  xdg-open 'winbox://admin@192.168.88.1'"
echo ""
echo "Note: ensure ~/.local/bin is acceptable; the .desktop uses the wrapper's absolute path."
