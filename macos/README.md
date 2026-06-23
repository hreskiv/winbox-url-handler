# WinBox URL handler — macOS

Registers the `winbox://` scheme so a browser link like `winbox://admin@192.168.88.1`
launches WinBox with the host and username pre-filled. **No password is ever passed.**

macOS WinBox 4 does not register `winbox://` itself (its `Info.plist` has no
`CFBundleURLTypes`), so this tiny helper app provides the handler.

## Install

```bash
bash install.sh
```

This builds `~/Applications/WinboxURL.app` (an AppleScript app whose only job is to handle
`winbox://`), adds the scheme to its `Info.plist`, and registers it with Launch Services.
Test:

```bash
open 'winbox://admin@192.168.88.1'
```

WinBox should open with the address and user filled in.

## Requirements

- `WinBox.app` installed in `/Applications` (WinBox 4).
- Verified WinBox 4 CLI: `WinBox <connect-to> <username> <password> <workspace>` (positional);
  the handler passes only host + username.

## Gatekeeper

The app is compiled locally by `install.sh`, so it has no download quarantine and should run
without prompts. If macOS ever blocks it, allow it once in
**System Settings → Privacy & Security**.

## Uninstall

```bash
bash uninstall.sh
```
