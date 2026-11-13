#!/usr/bin/env bash
#
# winbox-url-handler.sh - winbox:// URL handler for Linux.
#
# Called by the .desktop entry with the full URL, e.g.  winbox://admin@192.168.88.1
# Parses host + username and launches WinBox with them. A password in the link is
# passed on only when ${XDG_CONFIG_HOME:-~/.config}/winbox-helper/allow-password exists
# (install.sh --allow-password); otherwise it is dropped.
#
# WinBox 4 for Linux is portable (a binary or AppImage). The binary is located, in order:
#   1. WINBOX_BIN environment variable
#   2. ${XDG_CONFIG_HOME:-~/.config}/winbox-helper/winbox-path  (written by install.sh)
#   3. winbox / WinBox on PATH
#
# WinBox 4 CLI is positional:  WinBox <connect-to> [<username>] [<password>] [<workspace>]
# We pass host (+ port when given), username and, when allowed, the password.
#
set -euo pipefail

# A click in a browser has no terminal: say what went wrong on the desktop too.
fail() {
	echo "winbox-url-handler: $1" >&2
	command -v notify-send >/dev/null 2>&1 && notify-send "WinBox Link" "$1" || true
	exit 1
}

# %XX -> byte. The browser percent-encodes the username ("john%20doe").
urldecode() {
	# a literal "\" must stay one: printf %b would read "\t" as a tab
	local s="${1//\\/%5C}"
	printf '%b' "${s//%/\\x}"
}

url="${1:-}"
[ -n "$url" ] || fail "no URL provided"

# strip the scheme, whatever its case
shopt -s nocasematch
if [[ "$url" == winbox://* ]]; then
	url="${url:9}"
elif [[ "$url" == winbox:* ]]; then
	url="${url:7}"
fi
shopt -u nocasematch

# keep only the authority: drop any path, query or fragment
url="${url%%/*}"
url="${url%%\?*}"
url="${url%%#*}"

user=""
hostpart="$url"
# split at the LAST "@" (an "@" in a username arrives encoded)
if [[ "$url" == *"@"* ]]; then
	user="${url%@*}"
	hostpart="${url##*@}"
fi
# "user:password": the password is kept only when this install allows it
pass=""
if [[ "$user" == *":"* ]]; then
	pass="${user#*:}"
	user="${user%%:*}"
fi
cfg_dir="${XDG_CONFIG_HOME:-$HOME/.config}/winbox-helper"
[ -f "$cfg_dir/allow-password" ] || pass=""

user="$(urldecode "$user")"
pass="$(urldecode "$pass")"
hostpart="$(urldecode "$hostpart")"

# Only a host name or an address, and nothing WinBox could take for an option:
# a value starting with "-" would reach it as a command-line switch.
host_re='^[][A-Za-z0-9.:-]+$'
if [ -z "$hostpart" ] || [[ "$hostpart" == -* ]] || [[ ! "$hostpart" =~ $host_re ]]; then
	fail "not a valid host in: $1"
fi
# WinBox's default port is 8291: leave it out, as the Windows handler does.
# Only "host:8291" or "[v6]:8291"; a bare IPv6 address has more than one ":".
if [[ "$hostpart" == *"]:8291" ]] || { [[ "$hostpart" == *":8291" ]] && [[ "${hostpart%:8291}" != *:* ]]; }; then
	hostpart="${hostpart%:8291}"
fi
if [[ "$user" == -* ]] || [[ "$user" =~ [[:cntrl:]] ]]; then
	fail "not a valid username in: $1"
fi
# WinBox takes the password as the third argument, so it needs a username before it.
# One starting with "-" could be read as an option: WinBox opens without it then.
if [ -z "$user" ] || [[ "$pass" == -* ]] || [[ "$pass" =~ [[:cntrl:]] ]]; then
	pass=""
fi

self="$(readlink -f "$0" 2>/dev/null || printf '%s' "$0")"

resolve_bin() {
	local p c
	for p in "${WINBOX_BIN:-}" "$(head -n1 "$cfg_dir/winbox-path" 2>/dev/null || true)"; do
		[ -n "$p" ] && [ -x "$p" ] && [ "$(readlink -f "$p")" != "$self" ] && { printf '%s' "$p"; return 0; }
	done
	for c in winbox WinBox; do
		p="$(command -v "$c" 2>/dev/null || true)"
		[ -n "$p" ] && [ "$(readlink -f "$p")" != "$self" ] && { printf '%s' "$p"; return 0; }
	done
	return 1
}

bin="$(resolve_bin || true)"
[ -n "$bin" ] || fail "WinBox binary not found. Set WINBOX_BIN or re-run install.sh."

if [ -n "$pass" ]; then
	exec "$bin" "$hostpart" "$user" "$pass"
elif [ -n "$user" ]; then
	exec "$bin" "$hostpart" "$user"
else
	exec "$bin" "$hostpart"
fi
