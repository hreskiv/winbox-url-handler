# WinBox URL handler (`winbox://`)

Cross-platform helpers that register a `winbox://` URL scheme on a workstation, so a
browser link (or an **Open in WinBox** button in a web app) can launch WinBox 4 directly.

```
winbox://<user>@<host>          →   winbox.exe <host> <user>
winbox://<user>@<host>:<port>   →   winbox.exe <host>:<port> <user>
```

## Why this is needed

WinBox does **not** register a `winbox://` scheme on any OS by default — not even Windows
(confirmed against WinBox 4.1.102; its macOS bundle has no `CFBundleURLTypes`). It is a
long-standing community request to MikroTik (forum topic 154007), also filed as feature
request **SUP-218113**. Until MikroTik ships it natively, each workstation needs a small,
one-time handler — that is what lives here.

## What a link emits

```
winbox://<user>@<host>
```

- **No password** is ever placed in the URL — only host + username. The technician types the
  password in WinBox.
- The port is omitted by default, so WinBox uses `8291`. A non-default port (`...:port`) is
  honoured if present.

The handler maps that URL to the verified WinBox 4 CLI (positional arguments):

```
winbox.exe <connect-to> <username>
```

## Install

Pick your OS, then run the installer from that folder. Each is a one-time, per-workstation
setup; nothing here runs automatically.

| OS | Folder | Mechanism | Quick start |
|----|--------|-----------|-------------|
| Windows | [`windows/`](windows/) | `HKCU`/`HKLM` registry → PowerShell `[uri]` parser | `powershell -ExecutionPolicy Bypass -File windows\install.ps1` |
| macOS | [`macos/`](macos/) | AppleScript `.app` with `CFBundleURLTypes` + `on open location` | `bash macos/install.sh` |
| Linux | [`linux/`](linux/) | `.desktop` + `x-scheme-handler/winbox` + `xdg-mime` | `bash linux/install.sh` |

> WinBox 4 is portable on Windows and Linux (no installer), so each installer records the
> path to your WinBox binary (auto-detect / prompt / explicit flag) for the handler to use.
> On Windows you can also push the handler fleet-wide via GPO/MDM using
> [`windows/winbox-url.reg`](windows/winbox-url.reg).

Each folder has its own README plus matching `install` / `uninstall` scripts. To remove the
handler later, run the `uninstall` script in the same folder.

## Demo

[`winbox-button-demo.html`](winbox-button-demo.html) — a static mockup of an
**Open in WinBox** button (live `winbox://` link) plus the CLI research notes behind the
chosen invocation. Open it by double-clicking.

## Fallback (for app integrators)

On a machine **without** the handler installed, a `winbox://` link does nothing. A web app
adding an Open-in-WinBox button should therefore fall back to copying the connection details
(`host`, or `winbox.exe <host> <user>`) to the clipboard, so the button is always useful.

## About MikroTik Manager

This handler was extracted from **MikroTik Manager** (`mikr`) — a web-based management
system for MikroTik / RouterOS 7+ devices: multi-device monitoring, CLI command execution,
RouterOS/firmware upgrades, backups, and more, all from the browser. It works with any tool
that emits `winbox://<user>@<host>` links.

- Website: https://mikr.app
- Source / image: https://github.com/hreskiv/mikr

The **Open in WinBox** button in MikroTik Manager emits the `winbox://<user>@<host>` links
this handler resolves.

## Author

Built and maintained by **Ihor Hreskiv**.

- GitHub: [@hreskiv](https://github.com/hreskiv)

## License

[MIT](LICENSE).
