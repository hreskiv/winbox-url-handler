#!/usr/bin/env bash
#
# winbox-url-handler.sh - winbox:// URL handler for Linux.
#
# Called by the .desktop entry with the full URL, e.g.  winbox://admin@192.168.88.1
# Parses host + username (NEVER a password) and launches WinBox with them.
#
# WinBox 4 for Linux is portable (a binary or AppImage). The binary is located, in order:
#   1. WINBOX_BIN environment variable
#   2. ${XDG_CONFIG_HOME:-~/.config}/winbox-helper/winbox-path  (written by install.sh)
#   3. winbox / WinBox on PATH
#
# WinBox 4 CLI is positional:  WinBox <connect-to> [<username>] [<password>] [<workspace>]
# We pass only host (+ optional non-default port) and username.
#
set -euo pipefail

url="${1:-}"
[ -n "$url" ] || { echo "no URL provided" >&2; exit 1; }

# strip scheme + trailing slash
url="${url#winbox://}"
url="${url#winbox:}"
url="${url%/}"

user=""
hostpart="$url"
if [[ "$url" == *"@"* ]]; then
	user="${url%%@*}"
	hostpart="${url#*@}"
fi
# keep only the username if a password slipped in (user:pass)
user="${user%%:*}"

[ -n "$hostpart" ] || { echo "no host in URL: $1" >&2; exit 1; }

resolve_bin() {
	if [ -n "${WINBOX_BIN:-}" ] && [ -x "${WINBOX_BIN}" ]; then
		printf '%s' "$WINBOX_BIN"; return 0
	fi
	local cfg="${XDG_CONFIG_HOME:-$HOME/.config}/winbox-helper/winbox-path"
	if [ -f "$cfg" ]; then
		local p; p="$(head -n1 "$cfg")"
		if [ -n "$p" ] && [ -x "$p" ]; then printf '%s' "$p"; return 0; fi
	fi
	local c
	for c in winbox WinBox; do
		if command -v "$c" >/dev/null 2>&1; then command -v "$c"; return 0; fi
	done
	return 1
}

bin="$(resolve_bin || true)"
if [ -z "$bin" ]; then
	echo "WinBox binary not found. Set WINBOX_BIN or re-run install.sh." >&2
	exit 1
fi

if [ -n "$user" ]; then
	exec "$bin" "$hostpart" "$user"
else
	exec "$bin" "$hostpart"
fi
