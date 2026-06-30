# Privacy Lockdown Restore Script
# Restores registry values from a saved backup set (created by privacy_lockdown.ps1)
#
# Usage:
#   .\privacy_restore.ps1 -Which latest    (restores the most recent backup set)
#   .\privacy_restore.ps1 -Which first     (restores the oldest available backup set)
#
# Run as Administrator.

param(
    [Parameter(Mandatory = $true)]
    [ValidateSet("latest", "first")]
    [string]$Which
)

$ErrorActionPreference = "Stop"
$backupFolder = "$env:USERPROFILE\Documents\PrivacyBackups"

if (!(Test-Path $backupFolder)) {
    Write-Host "No backup folder found at $backupFolder" -ForegroundColor Red
    exit 1
}

# Group all .reg files by their timestamp suffix (yyyyMMdd_HHmmss)
$allRegFiles = Get-ChildItem -Path $backupFolder -Filter "*.reg"

if ($allRegFiles.Count -eq 0) {
    Write-Host "No .reg backup files found in $backupFolder" -ForegroundColor Red
    exit 1
}

$grouped = $allRegFiles | ForEach-Object {
    if ($_.Name -match "_(\d{8}_\d{6})\.reg$") {
        [PSCustomObject]@{
            File      = $_
            Timestamp = $matches[1]
        }
    }
} | Group-Object Timestamp | Sort-Object Name

if ($grouped.Count -eq 0) {
    Write-Host "Could not parse any timestamps from backup filenames." -ForegroundColor Red
    exit 1
}

if ($Which -eq "latest") {
    $targetGroup = $grouped[-1]
} else {
    $targetGroup = $grouped[0]
}

Write-Host "Selected backup set timestamp: $($targetGroup.Name)" -ForegroundColor Cyan
Write-Host "Files to restore:" -ForegroundColor Cyan
$targetGroup.Group | ForEach-Object { Write-Host "  $($_.File.Name)" }

Write-Host ""
$confirm = Read-Host "Type YES to restore these values now"
if ($confirm -ne "YES") {
    Write-Host "Cancelled. No changes made." -ForegroundColor Yellow
    exit 0
}

foreach ($item in $targetGroup.Group) {
    Write-Host "Restoring: $($item.File.Name)"
    reg import $item.File.FullName
}

Write-Host ""
Write-Host "Restore complete. Sign out and back in, or restart, for all settings to fully reload." -ForegroundColor Green
