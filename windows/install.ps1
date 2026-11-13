<#
  install.ps1 - registers the winbox:// scheme on Windows.

  Per-user by default (no admin needed): writes to HKCU and %LOCALAPPDATA%.
  Use -AllUsers (run as Administrator) for a machine-wide install (HKLM + %ProgramData%),
  which is what you would push via GPO.

  WinBox 4 on Windows is PORTABLE (no installer). This script records the path to your
  winbox.exe so the handler can find it. Provide it with -WinboxPath, or let the script
  auto-detect / prompt.

  Run:   powershell -ExecutionPolicy Bypass -File .\install.ps1
         powershell -ExecutionPolicy Bypass -File .\install.ps1 -WinboxPath "C:\Tools\WinBox\winbox.exe"
         powershell -ExecutionPolicy Bypass -File .\install.ps1 -AllUsers   (as admin)
         powershell -ExecutionPolicy Bypass -File .\install.ps1 -AllowPassword

  -AllowPassword lets a link carry a password (winbox://user:password@host) through to
  WinBox. Without it a password in a link is dropped. Running the installer again
  without the switch turns it off.
#>
[CmdletBinding()]
param(
    [switch]$AllUsers,
    [switch]$AllowPassword,
    [string]$WinboxPath
)

$src = Join-Path $PSScriptRoot 'winbox-url.ps1'
if (-not (Test-Path $src)) { throw "winbox-url.ps1 not found next to this installer ($src)." }

# WinBox 4 ships as winbox.exe; WinBox 3 was winbox64.exe / winbox.exe 3.x, which this
# handler does not target. Only the exact name is taken.
function Find-Winbox([switch]$MachineWide) {
    # A machine-wide install must not record a path inside the admin's own profile:
    # other users cannot reach it. Only the shared program folders are searched then.
    $dirs = if ($MachineWide) {
        @("$env:ProgramFiles", "${env:ProgramFiles(x86)}")
    } else {
        @("$env:USERPROFILE\Downloads", "$env:USERPROFILE\Desktop", "$env:USERPROFILE\Documents",
          "$env:LOCALAPPDATA", "$env:ProgramFiles", "${env:ProgramFiles(x86)}")
    }
    foreach ($d in ($dirs | Where-Object { $_ -and (Test-Path $_) })) {
        $hit = Get-ChildItem -Path $d -Recurse -Depth 3 -Filter 'winbox.exe' -File -ErrorAction SilentlyContinue |
               Select-Object -First 1
        if ($hit) { return $hit.FullName }
    }
    return $null
}

if ($AllUsers) {
    $dest = Join-Path $env:ProgramData 'winbox-helper'
    $root = 'HKLM:\Software\Classes\winbox'
} else {
    $dest = Join-Path $env:LOCALAPPDATA 'winbox-helper'
    $root = 'HKCU:\Software\Classes\winbox'
}

New-Item -ItemType Directory -Force -Path $dest | Out-Null
if ($AllUsers) {
    # %ProgramData% lets ordinary users create files in its subfolders. The handler
    # reads winbox-path.txt from here and runs the exe it names, so one user could
    # make another (an admin included) start a program of their choosing. Writable
    # by Administrators and SYSTEM only, readable by Users.
    & icacls $dest /inheritance:r /grant:r '*S-1-5-32-544:(OI)(CI)F' '*S-1-5-18:(OI)(CI)F' '*S-1-5-32-545:(OI)(CI)RX' | Out-Null
}
Copy-Item -Force $src (Join-Path $dest 'winbox-url.ps1')
$ps1 = Join-Path $dest 'winbox-url.ps1'

# Resolve the portable winbox.exe path and record it next to the handler script.
if (-not $WinboxPath) { $WinboxPath = Find-Winbox -MachineWide:$AllUsers }
# Ask only when someone can answer: a GPO startup script has no console to read from.
if (-not $WinboxPath -and -not $AllUsers -and [Environment]::UserInteractive) {
    $WinboxPath = Read-Host "Path to winbox.exe (WinBox 4 is portable - enter where you extracted it; leave blank to skip)"
}
if ($WinboxPath -and (Test-Path -PathType Leaf $WinboxPath)) {
    # Stored as a full path: a relative one would mean nothing when a link is clicked.
    $WinboxPath = (Resolve-Path -LiteralPath $WinboxPath).ProviderPath
    Set-Content -Path (Join-Path $dest 'winbox-path.txt') -Value $WinboxPath -NoNewline
    Write-Host "WinBox path recorded: $WinboxPath" -ForegroundColor Green
} else {
    Write-Warning "No valid winbox.exe path recorded. The handler will fall back to PATH / WINBOX_PATH at runtime; re-run with -WinboxPath if links do not open."
}

# The handler passes a password from a link on only while this file exists.
$allow = Join-Path $dest 'allow-password'
if ($AllowPassword) {
    Set-Content -Path $allow -Value '' -NoNewline
} elseif (Test-Path -PathType Leaf $allow) {
    Remove-Item -Force $allow
}

New-Item -Path $root -Force | Out-Null
Set-ItemProperty -Path $root -Name '(default)'    -Value 'URL:WinBox Protocol'
Set-ItemProperty -Path $root -Name 'URL Protocol' -Value ''

# Browsers name the program they are about to start. Without this Edge asks to
# open "Windows PowerShell". The same name is used on macOS and Linux.
$openKey = Join-Path $root 'shell\open'
New-Item -Path $openKey -Force | Out-Null
Set-ItemProperty -Path $openKey -Name 'FriendlyAppName' -Value 'WinBox Link'

$cmdKey = Join-Path $openKey 'command'
New-Item -Path $cmdKey -Force | Out-Null
$command = "powershell.exe -NoProfile -WindowStyle Hidden -ExecutionPolicy Bypass -File `"$ps1`" `"%1`""
# powershell.exe is a console program: Windows opens a console for it and
# -WindowStyle Hidden hides it only afterwards, so it flashes on every click.
# conhost --headless (Windows 10 1809, build 17763, and later) starts it with none.
if ([Environment]::OSVersion.Version.Build -ge 17763) { $command = "conhost.exe --headless $command" }
Set-ItemProperty -Path $cmdKey -Name '(default)' -Value $command

Write-Host ""
Write-Host "Registered winbox:// -> $ps1" -ForegroundColor Green
Write-Host "Scope: $(if ($AllUsers) {'all users (HKLM)'} else {'current user (HKCU)'})"
Write-Host "Password in links: $(if ($AllowPassword) {'passed to WinBox'} else {'dropped'})"
Write-Host ""
Write-Host "Test it:   start winbox://admin@192.168.88.1"
