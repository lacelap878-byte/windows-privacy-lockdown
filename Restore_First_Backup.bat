@echo off
:: Check for admin rights, relaunch elevated if not already
net session >nul 2>&1
if %errorLevel% neq 0 (
    echo Requesting administrator privileges...
    powershell -Command "Start-Process -FilePath '%~f0' -Verb RunAs"
    exit /b
)

echo Restoring FIRST (oldest available) privacy backup set...
powershell.exe -ExecutionPolicy Bypass -File "%~dp0privacy_restore.ps1" -Which first
pause
