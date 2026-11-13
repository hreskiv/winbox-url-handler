# WinBox URL handler for Windows

Registers the `winbox://` scheme, so a link like `winbox://admin@192.168.88.1` starts
WinBox with that address and username. A password is passed only if you allow it.

WinBox 4 on Windows is portable (a zip, no installer), so there's no fixed install path.
The installer records where your `winbox.exe` is.

## Install for yourself (no admin)

```powershell
powershell -ExecutionPolicy Bypass -File .\install.ps1
```

This copies `winbox-url.ps1` to `%LOCALAPPDATA%\winbox-helper\`, registers the scheme
under `HKCU` and looks for `winbox.exe` in your Downloads, Desktop, Documents, AppData and
Program Files. If it can't find it, it asks. To give the path yourself:

```powershell
powershell -ExecutionPolicy Bypass -File .\install.ps1 -WinboxPath "C:\Tools\WinBox\winbox.exe"
```

Test:

```powershell
start winbox://admin@192.168.88.1
```

To let links carry a password through to WinBox, add `-AllowPassword` (read
[Passwords in links](../README.md#passwords-in-links) first). Running the installer again
without it turns it off.

## Install for every user / GPO

```powershell
# as Administrator
powershell -ExecutionPolicy Bypass -File .\install.ps1 -AllUsers -WinboxPath "C:\Program Files\WinBox\winbox.exe"
```

This writes to `HKLM` and `%ProgramData%\winbox-helper\`. Put WinBox somewhere every user
can read, such as Program Files. Without `-WinboxPath` the installer looks only in Program
Files and never asks, so it also runs as a startup script.

The installer limits `%ProgramData%\winbox-helper\` to Administrators and SYSTEM for
writing. By default any user can create files in a `%ProgramData%` subfolder, and the
handler runs whatever exe `winbox-path.txt` names.

To deploy without the installer: create `C:\ProgramData\winbox-helper\` with the same
permissions (`icacls` as in `install.ps1`), copy `winbox-url.ps1` and a `winbox-path.txt`
holding the full path to `winbox.exe` into it, then import `winbox-url.reg`. An empty
file named `allow-password` in the same folder lets links carry a password.

## Execution policy and security tools

The handler is a PowerShell script started with `-ExecutionPolicy Bypass`. An execution
policy set by Group Policy overrides that switch: under `AllSigned` the unsigned script
won't run. Some endpoint protection products also flag a browser starting a hidden
PowerShell. If links do nothing on a managed machine, check those first.

## How `winbox.exe` is found when a link is clicked

1. `WINBOX_PATH` environment variable
2. `winbox-path.txt` next to the script (written by `install.ps1`)
3. a few common locations
4. `PATH`

If you move WinBox, run `install.ps1` again (or update `winbox-path.txt` / `WINBOX_PATH`).

## Uninstall

```powershell
powershell -ExecutionPolicy Bypass -File .\uninstall.ps1            # per user
powershell -ExecutionPolicy Bypass -File .\uninstall.ps1 -AllUsers  # every user (admin)
```

## How it works

The registry entry runs the script through `conhost.exe --headless`, so no console
window flashes on a click (Windows 10 1809 and later; older builds run `powershell.exe`
directly). It also names the handler `WinBox Link`, which is what the browser shows when it
asks whether to open the link.

`winbox-url.ps1` parses the URL with .NET `[uri]`, decodes the username, drops the
password unless `allow-password` sits next to it, refuses a host or username starting
with `-`, leaves out the port when it's the default 8291, and runs
`winbox.exe <connect-to> <username> [<password>]` with each argument quoted.
