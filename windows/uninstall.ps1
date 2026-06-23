<#
  uninstall.ps1 - removes the winbox:// scheme registration on Windows.
  Pass -AllUsers (as Administrator) if you installed machine-wide.
#>
[CmdletBinding()]
param([switch]$AllUsers)

if ($AllUsers) {
    $root = 'HKLM:\Software\Classes\winbox'
    $dest = Join-Path $env:ProgramData 'winbox-helper'
} else {
    $root = 'HKCU:\Software\Classes\winbox'
    $dest = Join-Path $env:LOCALAPPDATA 'winbox-helper'
}

if (Test-Path $root) { Remove-Item -Path $root -Recurse -Force; Write-Host "Removed $root" }
if (Test-Path $dest) { Remove-Item -Path $dest -Recurse -Force; Write-Host "Removed $dest" }
Write-Host "Done."
