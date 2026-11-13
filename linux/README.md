# WinBox URL handler for Linux

Registers the `winbox://` scheme, so a link like `winbox://admin@192.168.88.1` starts
WinBox with that address and username. A password is passed only if you allow it.

WinBox 4 for Linux is portable (a binary or an AppImage), so the installer records where
it is. An AppImage has to be executable (`chmod +x`) and on recent distributions needs
FUSE to start.

## Install

```bash
bash install.sh                       # auto-detect / prompt for the WinBox binary
bash install.sh /opt/winbox/WinBox    # pass it explicitly
WINBOX_BIN=/opt/winbox/WinBox bash install.sh
```

This needs `xdg-utils`. It installs `~/.local/bin/winbox-url-handler.sh`, writes
`~/.local/share/applications/winbox-url-handler.desktop`, records the full path of
WinBox in `~/.config/winbox-helper/winbox-path`, and makes the handler the default for
`x-scheme-handler/winbox`. Test:

```bash
xdg-open 'winbox://admin@192.168.88.1'
```

To let links carry a password through to WinBox, put `--allow-password` first
(`bash install.sh --allow-password [path]`, and read
[Passwords in links](../README.md#passwords-in-links) before you do). Running `install.sh`
again without it turns it off. The setting is the file
`~/.config/winbox-helper/allow-password`.

## How the binary is located at runtime

`winbox-url-handler.sh` resolves WinBox in this order:

1. `WINBOX_BIN` environment variable
2. `~/.config/winbox-helper/winbox-path` (written by `install.sh`)
3. `winbox` / `WinBox` on `PATH`

## Uninstall

```bash
bash uninstall.sh
```

## Browsers in a snap or Flatpak

Firefox on Ubuntu is a snap, and many browsers come as Flatpaks. They open links through
the desktop portal (`xdg-desktop-portal`) instead of calling `xdg-open` directly. If a
link does nothing there, check that the portal is installed.

## How it works

The handler strips the scheme, drops any path or query, splits `user@host[:port]` at the
last `@`, decodes the username, drops the password unless `allow-password` exists,
refuses a host or username starting with `-`, and runs
`WinBox <connect-to> <username> [<password>]`. A port is passed only when the link has
one. If something goes wrong it says so with
`notify-send` when that's available.
