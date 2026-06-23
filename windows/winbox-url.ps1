<#
  winbox-url.ps1 - winbox:// URL scheme handler for Windows.

  Invoked by the registry handler with the full URL as the first argument, e.g.
      winbox://admin@192.168.88.1
  Parses host + username (NEVER a password) and launches WinBox with them.

  WinBox 4 on Windows is PORTABLE (extracted from a zip, no installer), so there is no
  fixed install path. The exe is located, in order, via:
    1. the WINBOX_PATH environment variable
    2. winbox-path.txt placed next to this script (written by install.ps1)
    3. a few common locations
    4. PATH
  install.ps1 normally records the path in winbox-path.txt for you.

  WinBox 4 CLI is positional:  WinBox.exe <connect-to> [<username>] [<password>] [<workspace>]
  We pass only host (+ optional non-default port) and username.
#>
param([Parameter(Position = 0)][string]$Url)

Add-Type -AssemblyName System.Windows.Forms
function Fail($msg) {
    [System.Windows.Forms.MessageBox]::Show($msg, 'WinBox URL handler') | Out-Null
    exit 1
}

function Resolve-Winbox {
    if ($env:WINBOX_PATH -and (Test-Path $env:WINBOX_PATH)) { return $env:WINBOX_PATH }

    $cfg = Join-Path $PSScriptRoot 'winbox-path.txt'
    if (Test-Path $cfg) {
        $p = (Get-Content -Path $cfg -Raw).Trim()
        if ($p -and (Test-Path $p)) { return $p }
    }

    $candidates = @(
        "$env:LOCALAPPDATA\MikroTik\WinBox\winbox.exe",
        "$env:LOCALAPPDATA\Programs\WinBox\winbox.exe",
        "$env:ProgramFiles\MikroTik\WinBox\winbox.exe",
        "${env:ProgramFiles(x86)}\MikroTik\WinBox\winbox.exe",
        "$env:ProgramFiles\WinBox\winbox.exe"
    )
    foreach ($c in $candidates) { if ($c -and (Test-Path $c)) { return $c } }

    $cmd = Get-Command winbox.exe -ErrorAction SilentlyContinue
    if (-not $cmd) { $cmd = Get-Command WinBox.exe -ErrorAction SilentlyContinue }
    if ($cmd) { return $cmd.Source }

    return $null
}

if (-not $Url) { Fail 'No URL provided.' }

try { $uri = [uri]$Url } catch { Fail "Invalid winbox URL: $Url" }

$mtHost = $uri.Host
if (-not $mtHost) { Fail "Could not parse a host from: $Url" }

# UserInfo may be "user" or (defensively) "user:pass" - keep ONLY the username.
$user = $uri.UserInfo
if ($user -and $user.Contains(':')) { $user = $user.Split(':')[0] }

# Winbox default port is 8291; only append the port if a non-default one was given.
$target = $mtHost
if ($uri.Port -gt 0 -and $uri.Port -ne 8291) { $target = "${mtHost}:$($uri.Port)" }

$winbox = Resolve-Winbox
if (-not $winbox) {
    Fail "winbox.exe not found. Re-run install.ps1 and point it at your WinBox (it is portable), or set the WINBOX_PATH environment variable to its full path."
}

# WinBox CLI is positional: connect-to [username] [password] [workspace]. Host + user only.
$argList = @($target)
if ($user) { $argList += $user }
Start-Process -FilePath $winbox -ArgumentList $argList
