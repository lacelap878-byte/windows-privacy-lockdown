# Privacy Lockdown

A small PowerShell toolkit that applies a fixed set of privacy related registry settings on Windows 11, with automatic backup before any change, automatic verification after, logging of every run, and a separate restore toolkit to undo the changes at any time.

## Disclaimer

This script modifies the Windows registry and is designed to run automatically and unattended at logon. Use it at your own risk. Read through `privacy_lockdown.ps1` before running it so you understand exactly what it changes. The author is not responsible for any system issues that result from using these scripts. A Windows System Restore Point is recommended as an additional safety net before first use.

## What it does

`privacy_lockdown.ps1` performs four steps every time it runs.

1. Backs up the current value of six registry keys to individual `.reg` files in a `PrivacyBackups` folder, timestamped to the second.
2. Applies a fixed set of privacy preferences, including required only diagnostic data, disabling tailored experiences, disabling the advertising ID, and disabling inking and typing personalization.
3. Reads each changed value back and confirms it matches what was set, logging a pass or fail line for each one to a `run_log` text file.
4. Removes old backup and log files automatically, keeping the 10 most recent runs.

Nothing is changed without first being backed up, and nothing is left unverified.

## What it touches

The script only reads and writes the following registry locations.

```
HKCU\Software\Microsoft\Windows\CurrentVersion\AdvertisingInfo
HKCU\Software\Microsoft\InputPersonalization
HKCU\Software\Microsoft\Personalization\Settings
HKCU\Software\Microsoft\InputPersonalization\TrainedDataStore
HKLM\SOFTWARE\Policies\Microsoft\Windows\DataCollection
HKCU\Software\Microsoft\Windows\CurrentVersion\Privacy
```

## Files

| File | Purpose |
|---|---|
| `privacy_lockdown.ps1` | Backs up, applies, verifies, logs, and prunes old backups |
| `privacy_restore.ps1` | Restores the latest or first backup set, run manually with a parameter |
| `Restore_Latest_Backup.bat` | Double click shortcut that self elevates and restores the most recent backup |
| `Restore_First_Backup.bat` | Double click shortcut that self elevates and restores the oldest available backup |

## Requirements

Windows 10 or 11, and PowerShell, included by default. Administrator rights are required since the script writes to `HKLM`.

## Manual usage

Right click `privacy_lockdown.ps1` and choose "Run with PowerShell" as Administrator, or run it from an elevated PowerShell prompt.

```powershell
powershell -ExecutionPolicy Bypass -File privacy_lockdown.ps1
```

## Running automatically at logon (optional)

If you want the lockdown applied every time you sign in, set it up as a scheduled task.

1. Open Task Scheduler and select "Create Task" (not "Create Basic Task", since the basic wizard does not expose the "run with highest privileges" option).
2. On the General tab, give it a name such as Privacy Lockdown, and check "Run with highest privileges" so it can write to `HKLM` without a UAC prompt each time.
3. On the Triggers tab, add a new trigger set to "At log on", for the specific user account.
4. On the Actions tab, add a new action of type "Start a program". Set the program to `powershell.exe` and the arguments to:

```
-ExecutionPolicy Bypass -File "C:\path\to\privacy_lockdown.ps1"
```

5. On the Conditions tab, uncheck "Start the task only if the computer is on AC power" if you are on a laptop and want it to run regardless of power source.
6. Save the task. It will now run silently each time you log in, reapplying the settings, refreshing the backup, and logging the result.

## Restoring previous values

If you ever want to undo the changes, two options are available.

Double click `Restore_Latest_Backup.bat` to restore the most recent backup set, or `Restore_First_Backup.bat` to roll all the way back to the very first backup ever taken. Both self elevate via UAC and ask for a typed confirmation before making any changes.

Alternatively, run `privacy_restore.ps1` directly from an elevated PowerShell prompt.

```powershell
.\privacy_restore.ps1 -Which latest
.\privacy_restore.ps1 -Which first
```

You can also restore an individual `.reg` file from the `PrivacyBackups` folder by double clicking it, if you only want to undo one specific key rather than a full set.

## License

MIT, see `LICENSE`.
