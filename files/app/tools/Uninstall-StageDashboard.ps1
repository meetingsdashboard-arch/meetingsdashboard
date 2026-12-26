# Meeting Dashboard - standalone uninstaller
# Usage: Uninstall-StageDashboard.ps1 -Scope Current|All|LegacyCurrent|LegacyAll [-DeleteData] [-Quiet] [-SkipBackup]
# Exit codes: 0 ok, 1 partly failed, 2 cancelled, 3 app running, 4 UAC cancelled, 5 settings backup failed (nothing removed)
param(
    [ValidateSet('Current', 'All', 'LegacyCurrent', 'LegacyAll')][string]$Scope = 'Current',
    [switch]$DeleteData,
    [switch]$Quiet,
    [switch]$FromTemp,
    [switch]$Elevated,
    [int]$WaitProcessId = 0,
    [switch]$SkipBackup
)
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Windows.Forms
$title = 'Meeting Dashboard - Uninstall'
$common = Join-Path (Split-Path $PSScriptRoot -Parent) 'StageCommon.ps1'
if (-not (Test-Path -LiteralPath $common)) { $common = Join-Path $PSScriptRoot 'StageCommon.ps1' }
. $common
$targets = Get-StageTargets
$t = $targets[$Scope]

# Never run from inside the folder being deleted: copy to TEMP and relaunch.
if (-not $FromTemp -and $PSScriptRoot.StartsWith($t.Dir, [StringComparison]::OrdinalIgnoreCase)) {
    $tmp = Join-Path $env:TEMP ('StageUninstall-' + [guid]::NewGuid().ToString('N'))
    New-Item -ItemType Directory -Force -Path $tmp | Out-Null
    Copy-Item -LiteralPath $PSCommandPath -Destination (Join-Path $tmp 'Uninstall-StageDashboard.ps1')
    Copy-Item -LiteralPath (Join-Path (Split-Path $PSScriptRoot -Parent) 'StageCommon.ps1') -Destination (Join-Path $tmp 'StageCommon.ps1')
    $a = @('-NoProfile', '-STA', '-ExecutionPolicy', 'Bypass', '-WindowStyle', 'Hidden', '-File', (Quote-Arg (Join-Path $tmp 'Uninstall-StageDashboard.ps1')), '-Scope', $Scope, '-FromTemp', '-WaitProcessId', $WaitProcessId)
    if ($DeleteData) { $a += '-DeleteData' }
    if ($Quiet) { $a += '-Quiet' }
    if ($SkipBackup) { $a += '-SkipBackup' }
    Start-Process -FilePath (Get-PowerShellExe) -ArgumentList $a -WindowStyle Hidden | Out-Null
    exit 0
}

if ($WaitProcessId -gt 0) { try { (Get-Process -Id $WaitProcessId -ErrorAction Stop).WaitForExit(15000) | Out-Null } catch {} }

if (-not $Quiet -and -not $Elevated) {
    $installed = Get-StageInstalledVersion $t
    if (-not $installed) { [Windows.Forms.MessageBox]::Show(($t.Name + ': nothing installed.'), $title, 0, 64) | Out-Null; exit 0 }
    $q = 'Uninstall ' + $t.Name + ' (' + $installed + ')?'
    if ([Windows.Forms.MessageBox]::Show($q, $title, 4, 32) -ne 'Yes') { exit 2 }
    if ($t.Data -and (Test-Path -LiteralPath $t.Data)) {
        if ([Windows.Forms.MessageBox]::Show('Also delete your settings and logs?' + "`r`n" + $t.Data, $title, 4, 32, 256) -eq 'Yes') { $DeleteData = $true }
    }
}

if ($Scope -in @('Current', 'All') -and (Test-StageRunning $Scope)) {
    if (-not $Quiet) { [Windows.Forms.MessageBox]::Show('Close Meeting Dashboard first, then try again.', $title, 0, 48) | Out-Null }
    exit 3
}

# Settings backup before uninstall - in the user's own context, before anything is removed.
if (-not $Elevated -and -not $SkipBackup -and $Scope -in @('Current', 'All') -and $t.Data -and (Get-StageBackupOption $t.Data 'BackupBeforeUninstall')) {
    try { $null = New-StageSettingsBackup $t.Data 'BeforeUninstall' $Scope }
    catch {
        if ($Quiet) { exit 5 }
        $q = 'Could not back up your settings before uninstall:' + "`r`n" + $_.Exception.Message + "`r`n`r`nUninstall anyway?"
        if ([Windows.Forms.MessageBox]::Show($q, $title, 4, 48, 256) -ne 'Yes') { exit 5 }
    }
}

# "Start with Windows" entry of this user
if (-not $Elevated -and $Scope -in @('Current', 'All')) {
    Remove-ItemProperty -Path 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run' -Name ('MeetingDashboard_' + $Scope) -ErrorAction SilentlyContinue
}

# Per-user data is removed in the user's own context (before elevation).
if ($DeleteData -and $t.Data -and (Test-Path -LiteralPath $t.Data)) {
    try { Remove-Item -LiteralPath $t.Data -Recurse -Force } catch {}
}

if ($t.Admin -and -not (Test-StageAdmin)) {
    $a = @('-NoProfile', '-STA', '-ExecutionPolicy', 'Bypass', '-WindowStyle', 'Hidden', '-File', (Quote-Arg $PSCommandPath), '-Scope', $Scope, '-FromTemp', '-Elevated', '-Quiet')
    try {
        $p = Start-Process -FilePath (Get-PowerShellExe) -ArgumentList $a -Verb RunAs -Wait -PassThru -WindowStyle Hidden
        $code = $p.ExitCode
    } catch {
        if (-not $Quiet) { [Windows.Forms.MessageBox]::Show('Administrator approval was cancelled. Nothing was removed.', $title, 0, 48) | Out-Null }
        exit 4
    }
    if (-not $Quiet) {
        if ($code -eq 0) { [Windows.Forms.MessageBox]::Show(($t.Name + ' was uninstalled.'), $title, 0, 64) | Out-Null }
        else { [Windows.Forms.MessageBox]::Show(($t.Name + ': uninstall failed (code ' + $code + ').'), $title, 0, 16) | Out-Null }
    }
    exit $code
}

$failed = @()
foreach ($l in @($t.Links) + @($t.OldLinks)) { if (-not $l) { continue }
     if (Test-Path -LiteralPath $l) { try { Remove-Item -LiteralPath $l -Force } catch { $failed += $l } } }
if (Test-Path -LiteralPath $t.Dir) {
    for ($i = 0; $i -lt 5; $i++) {
        try { Remove-Item -LiteralPath $t.Dir -Recurse -Force; break } catch { Start-Sleep -Milliseconds 600 }
    }
    if (Test-Path -LiteralPath $t.Dir) { $failed += $t.Dir }
}
if ($t.Reg -and (Test-Path $t.Reg)) { try { Remove-Item -Path $t.Reg -Recurse -Force } catch { $failed += $t.Reg } }

if ($failed.Count -gt 0) {
    if (-not $Quiet) { [Windows.Forms.MessageBox]::Show(('Some items could not be removed:' + "`r`n" + ($failed -join "`r`n")), $title, 0, 48) | Out-Null }
    exit 1
}
if (-not $Quiet) { [Windows.Forms.MessageBox]::Show(($t.Name + ' was uninstalled.'), $title, 0, 64) | Out-Null }
exit 0
