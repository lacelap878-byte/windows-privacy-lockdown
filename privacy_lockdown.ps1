# Windows 11 Home Privacy Lockdown Script
# Run as Administrator. Right click the .ps1 file and select "Run with PowerShell (Admin)"
# or run: powershell -ExecutionPolicy Bypass -File privacy_lockdown.ps1

$ErrorActionPreference = "Stop"

$backupFolder = "$env:USERPROFILE\Documents\PrivacyBackups"
$timestamp = Get-Date -Format "yyyyMMdd_HHmmss"
$backupFile = "$backupFolder\privacy_backup_$timestamp.reg"

if (!(Test-Path $backupFolder)) {
    New-Item -ItemType Directory -Path $backupFolder | Out-Null
}

Write-Host "Step 1: Backing up current values to $backupFile" -ForegroundColor Cyan

$keysToBackup = @(
    "HKCU\Software\Microsoft\Windows\CurrentVersion\AdvertisingInfo",
    "HKCU\Software\Microsoft\InputPersonalization",
    "HKCU\Software\Microsoft\Personalization\Settings",
    "HKCU\Software\Microsoft\InputPersonalization\TrainedDataStore",
    "HKLM\SOFTWARE\Policies\Microsoft\Windows\DataCollection",
    "HKCU\Software\Microsoft\Windows\CurrentVersion\Privacy"
)

foreach ($key in $keysToBackup) {
    $regPath = $key -replace '^HKCU', 'HKEY_CURRENT_USER' -replace '^HKLM', 'HKEY_LOCAL_MACHINE'
    $testPath = $key -replace '^HKCU', 'HKCU:' -replace '^HKLM', 'HKLM:'
    if (Test-Path $testPath) {
        $safeName = ($key -replace '[\\:]', '_')
        reg export $key "$backupFolder\${safeName}_$timestamp.reg" /y | Out-Null
        Write-Host "  Backed up: $key"
    } else {
        Write-Host "  Skipped (does not exist yet): $key"
    }
}

Write-Host ""
Write-Host "Step 2: Applying preferred privacy settings" -ForegroundColor Cyan

function Set-RegValue($path, $name, $value, $type = "DWord") {
    if (!(Test-Path $path)) {
        New-Item -Path $path -Force | Out-Null
    }
    New-ItemProperty -Path $path -Name $name -Value $value -PropertyType $type -Force | Out-Null
    Write-Host "  Set $path\$name = $value"
}

# Required diagnostic data only (floored at Required on Home edition regardless, this just enforces it)
Set-RegValue "HKLM:\SOFTWARE\Policies\Microsoft\Windows\DataCollection" "AllowTelemetry" 1

# Turn off optional diagnostic data toggle in Settings UI
Set-RegValue "HKCU:\Software\Microsoft\Windows\CurrentVersion\Privacy" "TailoredExperiencesWithDiagnosticDataEnabled" 0

# Turn off advertising ID (personalized ads)
Set-RegValue "HKCU:\Software\Microsoft\Windows\CurrentVersion\AdvertisingInfo" "Enabled" 0

# Turn off inking and typing personalization
Set-RegValue "HKCU:\Software\Microsoft\InputPersonalization" "RestrictImplicitInkCollection" 1
Set-RegValue "HKCU:\Software\Microsoft\InputPersonalization" "RestrictImplicitTextCollection" 1
Set-RegValue "HKCU:\Software\Microsoft\Personalization\Settings" "AcceptedPrivacyPolicy" 0

Write-Host ""
Write-Host "Step 3: Verifying applied values" -ForegroundColor Cyan

$logFile = "$backupFolder\run_log_$timestamp.txt"
$logLines = @()
$allPassed = $true

function Test-RegValue($path, $name, $expected) {
    try {
        $actual = (Get-ItemProperty -Path $path -Name $name -ErrorAction Stop).$name
        if ($actual -eq $expected) {
            return "PASS: $path\$name = $actual"
        } else {
            $script:allPassed = $false
            return "FAIL: $path\$name = $actual (expected $expected)"
        }
    } catch {
        $script:allPassed = $false
        return "FAIL: $path\$name could not be read"
    }
}

$logLines += Test-RegValue "HKLM:\SOFTWARE\Policies\Microsoft\Windows\DataCollection" "AllowTelemetry" 1
$logLines += Test-RegValue "HKCU:\Software\Microsoft\Windows\CurrentVersion\Privacy" "TailoredExperiencesWithDiagnosticDataEnabled" 0
$logLines += Test-RegValue "HKCU:\Software\Microsoft\Windows\CurrentVersion\AdvertisingInfo" "Enabled" 0
$logLines += Test-RegValue "HKCU:\Software\Microsoft\InputPersonalization" "RestrictImplicitInkCollection" 1
$logLines += Test-RegValue "HKCU:\Software\Microsoft\InputPersonalization" "RestrictImplicitTextCollection" 1
$logLines += Test-RegValue "HKCU:\Software\Microsoft\Personalization\Settings" "AcceptedPrivacyPolicy" 0

$logLines | Out-File -FilePath $logFile -Encoding UTF8
$logLines | ForEach-Object {
    if ($_ -like "PASS*") { Write-Host "  $_" -ForegroundColor Green }
    else { Write-Host "  $_" -ForegroundColor Red }
}

Write-Host ""
if ($allPassed) {
    Write-Host "ALL CHECKS PASSED. Log saved to $logFile" -ForegroundColor Green
} else {
    Write-Host "ONE OR MORE CHECKS FAILED. Review $logFile and check manually in Settings." -ForegroundColor Red
}
Write-Host "Backup of previous values saved in $backupFolder" -ForegroundColor Green
Write-Host "To restore old values later, double click the relevant .reg file in that folder." -ForegroundColor Green

Write-Host ""
Write-Host "Step 4: Cleaning up old backups, keeping the 10 most recent runs" -ForegroundColor Cyan

$keepCount = 10

$regBackups = Get-ChildItem -Path $backupFolder -Filter "*.reg" | Sort-Object LastWriteTime -Descending
$logBackups = Get-ChildItem -Path $backupFolder -Filter "run_log_*.txt" | Sort-Object LastWriteTime -Descending

if ($regBackups.Count -gt ($keepCount * $keysToBackup.Count)) {
    $regBackups | Select-Object -Skip ($keepCount * $keysToBackup.Count) | ForEach-Object {
        Remove-Item $_.FullName -Force
        Write-Host "  Deleted old backup: $($_.Name)"
    }
}

if ($logBackups.Count -gt $keepCount) {
    $logBackups | Select-Object -Skip $keepCount | ForEach-Object {
        Remove-Item $_.FullName -Force
        Write-Host "  Deleted old log: $($_.Name)"
    }
}

Write-Host "  Cleanup complete, keeping the $keepCount most recent runs" -ForegroundColor Green
