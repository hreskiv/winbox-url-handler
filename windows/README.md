# WinBox URL handler — Windows

Registers the `winbox://` scheme so a browser link like `winbox://admin@192.168.88.1`
launches WinBox with the host and username pre-filled. **No password is ever passed** —
the technician types it in WinBox.

> WinBox 4 on Windows is **portable** (extracted from a zip, no installer), so there is no
> fixed install path. The installer records where your `winbox.exe` lives.

## Quick install (per-user, no admin)

```powershell
powershell -ExecutionPolicy Bypass -File .\install.ps1
```

The script copies `winbox-url.ps1` to `%LOCALAPPDATA%\winbox-helper\`, registers the scheme
under `HKCU`, and finds your portable `winbox.exe` (auto-detect across Downloads/Desktop/
Documents/Program Files, or it prompts you). To pass the path explicitly:

```powershell
powershell -ExecutionPolicy Bypass -File .\install.ps1 -WinboxPath "C:\Tools\WinBox\winbox.exe"
```

Test:

```powershell
start winbox://admin@192.168.88.1
```

WinBox should open with the address and user filled in.

## Machine-wide / GPO

```powershell
# as Administrator
powershell -ExecutionPolicy Bypass -File .\install.ps1 -AllUsers -WinboxPath "C:\Program Files\WinBox\winbox.exe"
```

Writes to `HKLM` + `%ProgramData%\winbox-helper\`. For pure-GPO deployment you can instead
push `winbox-url.ps1` (and a `winbox-path.txt` containing the exe path) to
`C:\ProgramData\winbox-helper\` and import `winbox-url.reg`.

## How winbox.exe is located at runtime

`winbox-url.ps1` resolves the exe in this order:

1. `WINBOX_PATH` environment variable
2. `winbox-path.txt` next to the script (written by `install.ps1`)
3. a few common locations
4. `PATH`

If links stop opening after you move WinBox, re-run `install.ps1` (or update
`winbox-path.txt` / `WINBOX_PATH`).

## Uninstall

```powershell
powershell -ExecutionPolicy Bypass -File .\uninstall.ps1            # per-user
powershell -ExecutionPolicy Bypass -File .\uninstall.ps1 -AllUsers  # machine-wide (admin)
```

## How it works

`winbox-url.ps1` parses the URL with .NET `[uri]` (`Host`, `UserInfo`, `Port`), keeps only
host + username, drops any password, omits the port unless it is non-default (WinBox default
is `8291`), then launches WinBox positionally: `winbox.exe <connect-to> <username>`.
