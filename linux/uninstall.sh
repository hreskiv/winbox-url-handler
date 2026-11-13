#!/usr/bin/env bash
#
# uninstall.sh - removes the Linux winbox:// handler for the current user.
#
set -euo pipefail

BIN_DIR="$HOME/.local/bin"
APP_DIR="$HOME/.local/share/applications"
CFG_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/winbox-helper"

rm -f "$BIN_DIR/winbox-url-handler.sh"
rm -f "$APP_DIR/winbox-url-handler.desktop"
rm -f "$CFG_DIR/winbox-path"
rm -f "$CFG_DIR/allow-password"
# xdg-mime default left the association behind in mimeapps.list; drop ours only.
for f in "${XDG_CONFIG_HOME:-$HOME/.config}/mimeapps.list" "$APP_DIR/mimeapps.list"; do
	[ -f "$f" ] && sed -i '/^x-scheme-handler\/winbox=winbox-url-handler\.desktop;\?$/d' "$f"
done
rmdir "$CFG_DIR" 2>/dev/null || true

update-desktop-database "$APP_DIR" 2>/dev/null || true
echo "Removed Linux winbox:// handler."
