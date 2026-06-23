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
rmdir "$CFG_DIR" 2>/dev/null || true

update-desktop-database "$APP_DIR" 2>/dev/null || true
echo "Removed Linux winbox:// handler."
