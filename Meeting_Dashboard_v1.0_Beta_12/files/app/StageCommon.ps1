# Meeting Dashboard - shared helpers (dot-sourced by the app, setup and tools)
# Windows PowerShell 5.1

$script:StageVersion = '1.0 Beta 12'

function Initialize-StageUI {
    param([string]$SourcePath, [string]$AppId)
    Add-Type -AssemblyName System.Windows.Forms, System.Drawing
    if (-not ('StageUI.GlowButton' -as [type])) {
        $src = [IO.File]::ReadAllText($SourcePath, [Text.Encoding]::UTF8)
        $sha = [Security.Cryptography.SHA1]::Create()
        $hash = ([BitConverter]::ToString($sha.ComputeHash([Text.Encoding]::UTF8.GetBytes($src)))).Replace('-', '').Substring(0, 16)
        $cacheDir = Join-Path $env:LOCALAPPDATA 'StageTabletDashboard\cache'
        $dll = Join-Path $cacheDir ('StageUI-' + $hash + '.dll')
        if (-not (Test-Path -LiteralPath $dll)) {
            New-Item -ItemType Directory -Force -Path $cacheDir | Out-Null
            $tmpDll = Join-Path $cacheDir ('build-' + [guid]::NewGuid().ToString('N') + '.dll')
            $provider = New-Object Microsoft.CSharp.CSharpCodeProvider
            $cp = New-Object System.CodeDom.Compiler.CompilerParameters
            $cp.GenerateInMemory = $false
            $cp.GenerateExecutable = $false
            $cp.OutputAssembly = $tmpDll
            $cp.CompilerOptions = '/optimize+'
            foreach ($ref in @('System.dll', 'System.Drawing.dll', 'System.Windows.Forms.dll')) { [void]$cp.ReferencedAssemblies.Add($ref) }
            $res = $provider.CompileAssemblyFromSource($cp, $src)
            if ($res.Errors.HasErrors) {
                $msg = ($res.Errors | Where-Object { -not $_.IsWarning } | ForEach-Object { 'Line ' + $_.Line + ': ' + $_.ErrorText }) -join "`r`n"
                throw ('StageUI.cs compile error:' + "`r`n" + $msg)
            }
            try { Move-Item -LiteralPath $tmpDll -Destination $dll -Force } catch { $dll = $tmpDll }
        }
        [void][Reflection.Assembly]::LoadFrom($dll)
    }
    [System.Windows.Forms.Application]::EnableVisualStyles()
    return [StageUI.Native]::Init($AppId)
}

function Show-StageError([string]$Title, [string]$Message) {
    try {
        $f = Join-Path $env:TEMP 'StageTabletDashboard-error.txt'
        [IO.File]::WriteAllText($f, ((Get-Date -Format 's') + "`r`n" + $Message), [Text.Encoding]::UTF8)
        $Message += "`r`n`r`nDetails saved to: " + $f
    } catch {}
    [System.Windows.Forms.MessageBox]::Show($Message, $Title, 0, 16) | Out-Null
}

function Get-StageTargets {
    $desk = [Environment]::GetFolderPath('DesktopDirectory')
    $cdesk = [Environment]::GetFolderPath('CommonDesktopDirectory')
    $prog = [Environment]::GetFolderPath('Programs')
    $cprog = [Environment]::GetFolderPath('CommonPrograms')
    $pd = [Environment]::GetFolderPath('CommonApplicationData')
    $uninst = 'Software\Microsoft\Windows\CurrentVersion\Uninstall\StageTabletDashboard'
    @{
        Current = @{ Name = 'Current user'; Dir = (Join-Path $env:LOCALAPPDATA 'StageTabletDashboard\App'); Admin = $false
                     Links = @((Join-Path $desk 'Meeting Dashboard.lnk'), (Join-Path $prog 'Meeting Dashboard.lnk'))
                     OldLinks = @((Join-Path $desk 'Stage Tablet Dashboard.lnk'), (Join-Path $prog 'Stage Tablet Dashboard.lnk'))
                     Reg = ('HKCU:\' + $uninst); Data = (Join-Path $env:LOCALAPPDATA 'StageTabletDashboard\Current') }
        All = @{ Name = 'All users'; Dir = (Join-Path $pd 'StageTabletDashboard'); Admin = $true
                 Links = @((Join-Path $cdesk 'Meeting Dashboard.lnk'), (Join-Path $cprog 'Meeting Dashboard.lnk'))
                 OldLinks = @((Join-Path $cdesk 'Stage Tablet Dashboard.lnk'), (Join-Path $cprog 'Stage Tablet Dashboard.lnk'))
                 Reg = ('HKLM:\' + $uninst); Data = (Join-Path $env:LOCALAPPDATA 'StageTabletDashboard\All') }
        LegacyCurrent = @{ Name = 'Old TabletMessages & Stopwatch (current user)'; Dir = (Join-Path $env:LOCALAPPDATA 'TabletMessagesStopwatch\App'); Admin = $false
                           Links = @((Join-Path $desk 'TabletMessages & Stopwatch.lnk')); Reg = $null; Data = $null }
        LegacyAll = @{ Name = 'Old TabletMessages & Stopwatch (all users)'; Dir = (Join-Path $pd 'TabletMessagesStopwatch'); Admin = $true
                       Links = @((Join-Path $cdesk 'TabletMessages & Stopwatch.lnk')); Reg = $null; Data = $null }
    }
}

function Get-StageInstalledVersion($Target) {
    $exists = (Test-Path -LiteralPath $Target.Dir)
    if (-not $exists) { foreach ($l in $Target.Links) { if (Test-Path -LiteralPath $l) { $exists = $true } } }
    if (-not $exists) { return $null }
    $v = Join-Path $Target.Dir 'version.txt'
    if (Test-Path -LiteralPath $v) { return ([IO.File]::ReadAllText($v)).Trim() }
    return 'older version'
}

function Test-StageAdmin {
    ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
}

function Test-StageRunning([string]$Scope) {
    $m = $null
    try {
        if ([Threading.Mutex]::TryOpenExisting(('Local\StageTabletDashboard_' + $Scope), [ref]$m)) { $m.Dispose(); return $true }
    } catch {}
    return $false
}

function Get-PowerShellExe { Join-Path $env:SystemRoot 'System32\WindowsPowerShell\v1.0\powershell.exe' }

function Quote-Arg([string]$s) { '"' + $s.Replace('"', '\"') + '"' }

# ---------------------------------------------------------------- settings backups (shared by app, setup and uninstaller)
# File name: yyyyMMdd-HH.mm_AppSettingBackup.zip  (same name for manual and automatic backups)
# Folder:    %LOCALAPPDATA%\StageTabletDashboard\Backups  (outside App and profile folders - survives upgrade/uninstall)
# Backups are never deleted automatically.
function Get-StageBackupDir { Join-Path $env:LOCALAPPDATA 'StageTabletDashboard\Backups' }

function Get-StageBackupOption([string]$DataDir, [string]$Key) {
    try {
        $f = Join-Path $DataDir 'settings.json'
        if (Test-Path -LiteralPath $f) {
            $j = [IO.File]::ReadAllText($f, [Text.Encoding]::UTF8) | ConvertFrom-Json
            if ($null -ne $j.$Key) { return [bool]$j.$Key }
        }
    } catch {}
    return $true
}

function New-StageSettingsBackup([string]$DataDir, [string]$Reason = 'Manual', [string]$Scope = '') {
    $settings = Join-Path $DataDir 'settings.json'
    if (-not (Test-Path -LiteralPath $settings)) { return $null }
    Add-Type -AssemblyName System.IO.Compression, System.IO.Compression.FileSystem
    $folder = Get-StageBackupDir
    New-Item -ItemType Directory -Force -Path $folder -ErrorAction Stop | Out-Null
    $now = Get-Date
    $base = $now.ToString('yyyyMMdd-HH.mm', [Globalization.CultureInfo]::InvariantCulture) + '_AppSettingBackup'
    $dest = Join-Path $folder ($base + '.zip')
    $n = 2
    while (Test-Path -LiteralPath $dest) { $dest = Join-Path $folder ($base + '_' + $n + '.zip'); $n++ }
    $tmp = Join-Path $env:TEMP ('stage-backup-' + [guid]::NewGuid().ToString('N'))
    New-Item -ItemType Directory -Path $tmp -ErrorAction Stop | Out-Null
    try {
        Copy-Item -LiteralPath $settings -Destination (Join-Path $tmp 'settings.json') -ErrorAction Stop
        $info = [ordered]@{ App = 'Meeting Dashboard'; Version = $script:StageVersion; Scope = $Scope; Reason = $Reason
                            Created = $now.ToString('yyyy-MM-dd HH:mm:ss'); Computer = $env:COMPUTERNAME; User = $env:USERNAME }
        [IO.File]::WriteAllText((Join-Path $tmp 'backup-info.json'), ($info | ConvertTo-Json), (New-Object Text.UTF8Encoding($false)))
        [IO.Compression.ZipFile]::CreateFromDirectory($tmp, $dest)
    } finally { Remove-Item -LiteralPath $tmp -Recurse -Force -ErrorAction SilentlyContinue }
    # verify the new file before reporting success
    $null = Read-StageSettingsBackup $dest
    return $dest
}

function Read-StageSettingsBackup([string]$ZipPath) {
    Add-Type -AssemblyName System.IO.Compression, System.IO.Compression.FileSystem
    $zip = [IO.Compression.ZipFile]::OpenRead($ZipPath)
    try {
        $entry = $zip.Entries | Where-Object { $_.FullName -eq 'settings.json' } | Select-Object -First 1
        if (-not $entry) { throw 'This file is not a Meeting Dashboard settings backup (settings.json missing).' }
        $rd = New-Object IO.StreamReader($entry.Open(), [Text.Encoding]::UTF8)
        try { $text = $rd.ReadToEnd() } finally { $rd.Close() }
        if (-not $text -or -not $text.Trim()) { throw 'The settings file inside this backup is empty.' }
        $null = $text | ConvertFrom-Json   # throws if the JSON is damaged
        $info = $null
        $ie = $zip.Entries | Where-Object { $_.FullName -eq 'backup-info.json' } | Select-Object -First 1
        if ($ie) { try { $r2 = New-Object IO.StreamReader($ie.Open(), [Text.Encoding]::UTF8); $info = $r2.ReadToEnd() | ConvertFrom-Json; $r2.Close() } catch {} }
        return [pscustomobject]@{ Json = $text; Info = $info }
    } finally { $zip.Dispose() }
}

function Restore-StageSettingsBackup([string]$ZipPath, [string]$DataDir) {
    $b = Read-StageSettingsBackup $ZipPath
    New-Item -ItemType Directory -Force -Path $DataDir -ErrorAction Stop | Out-Null
    $dest = Join-Path $DataDir 'settings.json'
    $tmp = $dest + '.restore-tmp'
    [IO.File]::WriteAllText($tmp, $b.Json, (New-Object Text.UTF8Encoding($true)))
    Move-Item -LiteralPath $tmp -Destination $dest -Force -ErrorAction Stop
    return $dest
}

function Get-StageSettingsBackups {
    $folder = Get-StageBackupDir
    if (-not (Test-Path -LiteralPath $folder)) { return @() }
    @(Get-ChildItem -LiteralPath $folder -Filter '*_AppSettingBackup*.zip' -File -ErrorAction SilentlyContinue | Sort-Object LastWriteTime -Descending)
}

# ---------------------------------------------------------------- Scrcpy launcher
# Keeps <ScrcpyDir>\ScrCpy.bat (ours) and ScrCpy.conf.bat in step with the saved settings.
# Returns: OK, REPLACED <backup>, INVALID (address/port), MISSING (no adb.exe/scrcpy.exe)
function Sync-ScrcpyLauncher([string]$Dir, [string]$Template, [string]$TabletHost, [string]$Port) {
    if ($TabletHost -notmatch '^[A-Za-z0-9.\-]+$' -or $Port -notmatch '^\d+$') { return 'INVALID' }
    if (-not $Dir -or -not (Test-Path -LiteralPath (Join-Path $Dir 'adb.exe')) -or -not (Test-Path -LiteralPath (Join-Path $Dir 'scrcpy.exe'))) { return 'MISSING' }
    $bat = Join-Path $Dir 'ScrCpy.bat'
    $result = 'OK'
    $exists = Test-Path -LiteralPath $bat
    if (-not $exists -or -not ((Get-Content -LiteralPath $bat -Raw) -match 'STAGE-SCRCPY-TEMPLATE')) {
        if ($exists) {
            $name = 'ScrCpy.bat.backup-' + (Get-Date -Format 'yyyyMMdd-HHmmss')
            Copy-Item -LiteralPath $bat -Destination (Join-Path $Dir $name) -Force -ErrorAction Stop
            $result = 'REPLACED ' + $name
        }
        Copy-Item -LiteralPath $Template -Destination $bat -Force -ErrorAction Stop
    }
    $text = '@echo off' + "`r`n" + 'set "TABLET_HOST=' + $TabletHost + '"' + "`r`n" + 'set "CONNECTION_PORT=' + $Port + '"' + "`r`n"
    [IO.File]::WriteAllText((Join-Path $Dir 'ScrCpy.conf.bat'), $text, [Text.Encoding]::ASCII)
    $manifest = Join-Path $Dir '.stage-scrcpy-manifest.txt'
    $list = @()
    if (Test-Path -LiteralPath $manifest) { $list = @([IO.File]::ReadAllLines($manifest)) }
    foreach ($n in @('ScrCpy.bat', 'ScrCpy.conf.bat')) { if ($list -notcontains $n) { $list += $n } }
    [IO.File]::WriteAllLines($manifest, [string[]]$list, [Text.Encoding]::UTF8)
    return $result
}

# ---------------------------------------------------------------- versions: "1.0 Beta 08" < "1.0 Beta 10" < "1.0.0" (stable)
function ConvertTo-StageVersionKey([string]$v) {
    $v = ([string]$v).Trim()
    if ($v -match '^v?(\d+)\.(\d+)(?:\.(\d+))?\s*(?:Beta\s*(\d+))?$') {
        $patch = $(if ($Matches[3]) { [int]$Matches[3] } else { 0 })
        $beta = $(if ($Matches[4]) { [int]$Matches[4] } else { 999 })
        return ('{0:D4}.{1:D4}.{2:D4}.{3:D4}' -f [int]$Matches[1], [int]$Matches[2], $patch, $beta)
    }
    return $null
}
