<#
  winbox-url.ps1 - winbox:// URL scheme handler for Windows.

  Invoked by the registry handler with the full URL as the first argument, e.g.
      winbox://admin@192.168.88.1
  Parses host + username and launches WinBox with them. A password in the link is
  passed on only when the file allow-password sits next to this script
  (install.ps1 -AllowPassword); otherwise it is dropped.

  WinBox 4 on Windows is portable (extracted from a zip, no installer), so there is no
  fixed install path. The exe is located, in order, via:
    1. the WINBOX_PATH environment variable
    2. winbox-path.txt placed next to this script (written by install.ps1)
    3. a few common locations
    4. PATH

  WinBox 4 CLI is positional:  WinBox.exe <connect-to> [<username>] [<password>] [<workspace>]
  We pass host (+ a non-default port), username and, when allowed, the password.
#>
param([Parameter(Position = 0)][string]$Url)

function Fail($msg) {
    # Loaded only when there is something to show: Add-Type on every click costs
    # start-up time and is blocked in Constrained Language Mode.
    try {
        Add-Type -AssemblyName System.Windows.Forms
        [System.Windows.Forms.MessageBox]::Show($msg, 'WinBox Link') | Out-Null
    } catch { }
    exit 1
}

function Resolve-Winbox {
    if ($env:WINBOX_PATH -and (Test-Path -PathType Leaf $env:WINBOX_PATH)) { return $env:WINBOX_PATH }

    $cfg = Join-Path $PSScriptRoot 'winbox-path.txt'
    if (Test-Path -PathType Leaf $cfg) {
        $p = (Get-Content -Path $cfg -Raw).Trim()
        if ($p -and (Test-Path -PathType Leaf $p)) { return $p }
    }

    $candidates = @(
        "$env:LOCALAPPDATA\MikroTik\WinBox\winbox.exe",
        "$env:LOCALAPPDATA\Programs\WinBox\winbox.exe",
        "$env:ProgramFiles\MikroTik\WinBox\winbox.exe",
        "${env:ProgramFiles(x86)}\MikroTik\WinBox\winbox.exe",
        "$env:ProgramFiles\WinBox\winbox.exe"
    )
    foreach ($c in $candidates) { if ($c -and (Test-Path -PathType Leaf $c)) { return $c } }

    $cmd = Get-Command winbox.exe -ErrorAction SilentlyContinue
    if ($cmd) { return $cmd.Source }

    return $null
}

if (-not $Url) { Fail 'No URL provided.' }

# Browsers may hand over "winbox:host" without the slashes; [uri] needs them.
if ($Url -match '^(?i)winbox:(?!//)') { $Url = 'winbox://' + $Url.Substring(7) }

try { $uri = [uri]$Url } catch { Fail "Invalid winbox URL: $Url" }
if ($uri.Scheme -ne 'winbox') { Fail "Not a winbox URL: $Url" }

$mtHost = $uri.Host
# UserInfo comes percent-encoded ("john%20doe"); WinBox needs the real values.
# "user:password": the password is kept only when this install allows it.
$user = ''
$pass = ''
if ($uri.UserInfo) {
    $parts = $uri.UserInfo.Split([char[]]':', 2)
    $user = [uri]::UnescapeDataString($parts[0])
    if ($parts.Count -gt 1) { $pass = [uri]::UnescapeDataString($parts[1]) }
}
if (-not (Test-Path -PathType Leaf (Join-Path $PSScriptRoot 'allow-password'))) { $pass = '' }

# Only a host name or an address, and nothing WinBox could take for an option:
# a value starting with '-' would reach it as a command-line switch.
if (-not $mtHost -or $mtHost.StartsWith('-') -or $mtHost -notmatch '^[A-Za-z0-9.\-:\[\]]+$') {
    Fail "Not a valid host in: $Url"
}
if ($user -and ($user.StartsWith('-') -or $user -match '["\x00-\x1f]')) {
    Fail "Not a valid username in: $Url"
}
# WinBox takes the password as the third argument, so it needs a username before it.
# One starting with '-' could be read as an option: WinBox opens without it then.
if (-not $user -or $pass.StartsWith('-') -or $pass -match '[\x00-\x1f]') { $pass = '' }

# WinBox default port is 8291; only append the port if a non-default one was given.
$target = $mtHost
if ($uri.Port -gt 0 -and $uri.Port -ne 8291) { $target = "${mtHost}:$($uri.Port)" }

$winbox = Resolve-Winbox
if (-not $winbox) {
    Fail "winbox.exe not found. Re-run install.ps1 and point it at your WinBox (it is portable), or set the WINBOX_PATH environment variable to its full path."
}

# Start-Process joins -ArgumentList with spaces and does not quote, so a username
# with a space would split in two. Quote each argument ourselves, by the rules
# Windows programs split a command line with: backslashes are literal unless they
# come before a quote, so those (and any at the end) are doubled and '"' escaped.
function Quote-Arg([string]$s) {
    $s = [regex]::Replace($s, '(\\*)"', { param($m) ($m.Groups[1].Value * 2) + '\"' })
    $s = [regex]::Replace($s, '(\\+)$', { param($m) $m.Groups[1].Value * 2 })
    return '"' + $s + '"'
}

$argLine = Quote-Arg $target
if ($user) { $argLine += ' ' + (Quote-Arg $user) }
if ($pass) { $argLine += ' ' + (Quote-Arg $pass) }
Start-Process -FilePath $winbox -ArgumentList $argLine
