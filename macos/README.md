# WinBox URL handler for macOS

Registers the `winbox://` scheme, so a link like `winbox://admin@192.168.88.1` starts
WinBox with that address and username. A password is passed only if you allow it.

WinBox 4 for macOS doesn't register `winbox://` itself (its `Info.plist` has no
`CFBundleURLTypes`), so this small helper app does.

## Install

```bash
bash install.sh
```

This builds `~/Applications/WinBox Link.app`, an AppleScript app whose only job is to handle
`winbox://`, adds the scheme to its `Info.plist`, signs it again on this Mac and registers
it with Launch Services. Test:

```bash
open 'winbox://admin@192.168.88.1'
```

Every link opens a new WinBox window, even when WinBox is already running.

To let links carry a password through to WinBox, run `bash install.sh --allow-password`
(read [Passwords in links](../README.md#passwords-in-links) first). Running `install.sh`
again without it turns it off. The setting is the file
`~/Library/Application Support/winbox-helper/allow-password`.

## Requirements

- WinBox 4 (`WinBox.app`).
- WinBox 4 takes positional arguments: `WinBox <connect-to> <username> <password> <workspace>`.
  The handler passes the host and the username, and the password only if you allowed it.

## Gatekeeper

The app is built on your Mac by `install.sh`, so it has no download quarantine. If macOS
blocks it anyway, allow it once in **System Settings → Privacy & Security**.

## Uninstall

```bash
bash uninstall.sh
```
