# WinBox URL handler — Linux

Registers the `winbox://` scheme so a browser link like `winbox://admin@192.168.88.1`
launches WinBox with the host and username pre-filled. **No password is ever passed.**

WinBox 4 for Linux is portable (a binary or AppImage), so the installer records where it
lives.

## Install

```bash
bash install.sh                       # auto-detect / prompt for the WinBox binary
bash install.sh /opt/winbox/WinBox    # pass it explicitly
WINBOX_BIN=/opt/winbox/WinBox bash install.sh
```

This installs `~/.local/bin/winbox-url-handler.sh`, writes
`~/.local/share/applications/winbox-url-handler.desktop`, records the binary path in
`~/.config/winbox-helper/winbox-path`, and runs `xdg-mime` to make it the default
`x-scheme-handler/winbox`. Test:

```bash
xdg-open 'winbox://admin@192.168.88.1'
```

## How the binary is located at runtime

`winbox-url-handler.sh` resolves WinBox in this order:

1. `WINBOX_BIN` environment variable
2. `~/.config/winbox-helper/winbox-path` (written by `install.sh`)
3. `winbox` / `WinBox` on `PATH`

## Uninstall

```bash
bash uninstall.sh
```

## How it works

The wrapper strips the `winbox://` scheme, splits `user@host[:port]`, keeps only host +
username (drops any password), and launches WinBox positionally:
`WinBox <connect-to> <username>`. The port is included only if present in the URL (WinBox
default is `8291`).

## Requirements

- A desktop environment with `xdg-mime` / `xdg-open` (xdg-utils).
- `~/.local/bin` on a path your DE will execute (the `.desktop` uses the wrapper's absolute
  path, so this is just for tidiness).
