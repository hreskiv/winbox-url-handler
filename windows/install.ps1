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
#>
[CmdletBinding()]
param(
    [switch]$AllUsers,
    [string]$WinboxPath
)

$src = Join-Path $PSScriptRoot 'winbox-url.ps1'
if (-not (Test-Path $src)) { throw "winbox-url.ps1 not found next to this installer ($src)." }

function Find-Winbox {
    $dirs = @(
        "$env:USERPROFILE\Downloads",
        "$env:USERPROFILE\Desktop",
        "$env:USERPROFILE\Documents",
        "$env:LOCALAPPDATA",
        "$env:ProgramFiles",
        "${env:ProgramFiles(x86)}"
    ) | Where-Object { $_ -and (Test-Path $_) }
    foreach ($d in $dirs) {
        $hit = Get-ChildItem -Path $d -Recurse -Depth 3 -Filter 'winbox*.exe' -File -ErrorAction SilentlyContinue |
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
Copy-Item -Force $src (Join-Path $dest 'winbox-url.ps1')
$ps1 = Join-Path $dest 'winbox-url.ps1'

# Resolve the portable winbox.exe path and record it next to the handler script.
if (-not $WinboxPath) { $WinboxPath = Find-Winbox }
if (-not $WinboxPath) {
    $WinboxPath = Read-Host "Path to winbox.exe (WinBox 4 is portable - enter where you extracted it; leave blank to skip)"
}
if ($WinboxPath -and (Test-Path $WinboxPath)) {
    Set-Content -Path (Join-Path $dest 'winbox-path.txt') -Value $WinboxPath -NoNewline
    Write-Host "WinBox path recorded: $WinboxPath" -ForegroundColor Green
} else {
    Write-Warning "No valid winbox.exe path recorded. The handler will fall back to PATH / WINBOX_PATH at runtime; re-run with -WinboxPath if links do not open."
}

New-Item -Path $root -Force | Out-Null
Set-ItemProperty -Path $root -Name '(default)'    -Value 'URL:WinBox Protocol'
Set-ItemProperty -Path $root -Name 'URL Protocol' -Value ''

$cmdKey = Join-Path $root 'shell\open\command'
New-Item -Path $cmdKey -Force | Out-Null
$command = "powershell.exe -NoProfile -WindowStyle Hidden -ExecutionPolicy Bypass -File `"$ps1`" `"%1`""
Set-ItemProperty -Path $cmdKey -Name '(default)' -Value $command

Write-Host ""
Write-Host "Registered winbox:// -> $ps1" -ForegroundColor Green
Write-Host "Scope: $(if ($AllUsers) {'all users (HKLM)'} else {'current user (HKCU)'})"
Write-Host ""
Write-Host "Test it:   start winbox://admin@192.168.88.1"
