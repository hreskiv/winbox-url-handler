# WinBox URL handler (`winbox://`)

Small helpers that register a `winbox://` URL scheme on a workstation, so a link in a
browser or a web app can start WinBox 4 with the address and username filled in.

```
winbox://<user>@<host>          →   WinBox <host> <user>
winbox://<user>@<host>:<port>   →   WinBox <host>:<port> <user>
winbox://<user>:<pass>@<host>   →   WinBox <host> <user> <pass>   (only if allowed, see below)
```

## Why this is needed

WinBox does not register a `winbox://` scheme on any OS, Windows included. Its macOS
bundle has no `CFBundleURLTypes`. People have asked MikroTik for one for years (forum
topic 154007) and I've filed a feature request too. Until MikroTik ships it, each
workstation needs a small one-time handler. That is what this repo is.

## What a link carries

```
winbox://<user>@<host>
```

- By default no password. Only the host and the username reach WinBox, and you type the
  password there. If a link contains `user:password@`, the password part is dropped.
- A password is passed on only when you allowed it at install time (`-AllowPassword` on
  Windows, `--allow-password` on macOS and Linux). See [Passwords in links](#passwords-in-links).
- No port means WinBox's default, 8291. A different port (`host:port`) is passed on.
- The username and password may be percent-encoded (`john%20doe`); the handlers decode
  them. A password with `@`, `/`, `#`, `?` or `%` in it must be encoded.

The handler then runs WinBox 4 with positional arguments:

```
WinBox <connect-to> <username> [<password>]
```

A host or username starting with `-` is refused, so a link can't pass WinBox a
command-line option. The host may only contain letters, digits, `.`, `-`, `:` and
`[ ]` (for IPv6). A password starting with `-` is dropped and WinBox opens without it.

## Passwords in links

Some web apps can fill in the password too, so a click logs you straight in. That is off
unless you install with the switch:

```
powershell -ExecutionPolicy Bypass -File windows\install.ps1 -AllowPassword
bash macos/install.sh --allow-password
bash linux/install.sh --allow-password
```

Running the installer again without it turns it off. Know what it costs before you turn
it on:

- WinBox takes the password only as a command-line argument. While WinBox runs, other
  users of the same computer can see it in the process list (`ps` on Linux and macOS,
  the command line column on Windows).
- A link with a password can end up in your browser history, so a page that opens
  one should not show it as a plain link.
- Any page can then open WinBox already logged in to a router it picks, with a login
  it picks. It can't read your password this way, but check which router you are on.

## Install

Pick your OS and run the installer from its folder. It's a one-time setup per
workstation and nothing runs in the background.

| OS | Folder | How it works | Quick start |
|----|--------|--------------|-------------|
| Windows | [`windows/`](windows/) | registry entry that runs a PowerShell script | `powershell -ExecutionPolicy Bypass -File windows\install.ps1` |
| macOS | [`macos/`](macos/) | small AppleScript app that owns the scheme | `bash macos/install.sh` |
| Linux | [`linux/`](linux/) | `.desktop` file for `x-scheme-handler/winbox` | `bash linux/install.sh` |

WinBox 4 is portable on Windows and Linux, so the installers record where your WinBox
binary is. They look for it, ask, or take the path as an argument. On Windows you can
also roll the handler out with GPO, see [`windows/README.md`](windows/README.md).

Each folder has its own README and an `uninstall` script.

## Before you rely on it

- Any web page can open a `winbox://` link. Your browser asks before it starts the
  handler. Only allow it for sites you trust, because a link can point WinBox at any
  address with any username.
- The handlers haven't been tested on every desktop yet. On Linux, a browser installed
  as a snap or Flatpak opens links through the desktop portal, which may behave
  differently.

## Demo

[`winbox-button-demo.html`](winbox-button-demo.html) is a static mockup of an
**Open in WinBox** button with a live `winbox://` link. Open it by double-clicking.

## For app developers

On a machine without the handler a `winbox://` link does nothing. A button that opens
WinBox should also offer to copy the details (`host`, or `WinBox <host> <user>`), so it's
useful everywhere.

## MikroTik Manager

I wrote this for **MikroTik Manager** (mikr), a self-hosted web app for managing RouterOS
7 devices: monitoring, commands, upgrades, backups. An **Open in WinBox** button that uses
these links is planned there. The handler works with any app that emits
`winbox://<user>@<host>`.

- Website: https://mikr.app
- Releases and Docker image: https://github.com/hreskiv/mikr

## Author

Ihor Hreskiv, [@hreskiv](https://github.com/hreskiv)

## License

[MIT](LICENSE)
