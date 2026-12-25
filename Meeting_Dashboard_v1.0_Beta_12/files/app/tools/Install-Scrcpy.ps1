# Meeting Dashboard - Scrcpy + ADB installer (offline)
# Source: a folder or the official scrcpy-win64-vX.Y.zip (https://github.com/Genymobile/scrcpy/releases).
# If -Source is empty, uses ..\payload\scrcpy (zip or extracted files) next to this script.
param(
    [Parameter(Mandatory = $true)][string]$InstallPath,
    [string]$Source = '',
    [string]$TabletHost = 'redmi-pad-2-pro.home',
    [string]$ConnectionPort = '39815'
)
$ErrorActionPreference = 'Stop'
function Out-Line([string]$m) { Write-Output $m }

$dest = [IO.Path]::GetFullPath($InstallPath)
if (-not $Source) { $Source = Join-Path (Split-Path $PSScriptRoot -Parent) 'payload\scrcpy' }
if (-not (Test-Path -LiteralPath $Source)) { throw ('Source not found: ' + $Source) }

# No Scrcpy files in the source but already present in the target: set up the launcher only.
if ((Test-Path -LiteralPath $Source -PathType Container) -and -not (Get-ChildItem -LiteralPath $Source -Recurse -File | Where-Object { $_.Name -eq 'scrcpy.exe' -or $_.Name -like 'scrcpy-win*.zip' })) {
    . (Join-Path (Split-Path $PSScriptRoot -Parent) 'StageCommon.ps1')
    $r = Sync-ScrcpyLauncher $dest (Join-Path $PSScriptRoot 'ScrCpy.template.bat') $TabletHost $ConnectionPort
    if ($r -eq 'MISSING') { throw 'No Scrcpy files found. Use "Download official Scrcpy" or "Install from ZIP...".' }
    if ($r -eq 'INVALID') { throw 'Check the tablet address and the connection port.' }
    Out-Line ('Using the Scrcpy already in ' + $dest + '. Launcher and settings updated (' + $r + ').')
    Out-Line 'OK'
    return
}

$work = $null
$srcDir = $Source
if ((Get-Item -LiteralPath $Source).PSIsContainer) {
    $zip = Get-ChildItem -LiteralPath $Source -Filter 'scrcpy-win*.zip' -File -ErrorAction SilentlyContinue | Sort-Object Name -Descending | Select-Object -First 1
    if (-not (Get-ChildItem -LiteralPath $Source -Recurse -Filter 'scrcpy.exe' -File -ErrorAction SilentlyContinue) -and $zip) { $Source = $zip.FullName }
}
if ($Source -like '*.zip') {
    $hash = (Get-FileHash -LiteralPath $Source -Algorithm SHA256).Hash
    Out-Line ('ZIP: ' + (Split-Path $Source -Leaf))
    Out-Line ('SHA-256: ' + $hash + '  (compare with the GitHub release page)')
    $work = Join-Path $env:TEMP ('stage-scrcpy-' + [guid]::NewGuid().ToString('N'))
    Expand-Archive -LiteralPath $Source -DestinationPath $work -Force
    $srcDir = $work
}
$exe = Get-ChildItem -LiteralPath $srcDir -Recurse -Filter 'scrcpy.exe' -File | Select-Object -First 1
if (-not $exe) { throw 'scrcpy.exe not found in the source.' }
$root = $exe.DirectoryName
if (-not (Test-Path -LiteralPath (Join-Path $root 'adb.exe'))) { throw 'adb.exe not found next to scrcpy.exe.' }

New-Item -ItemType Directory -Force -Path $dest | Out-Null
# Stop adb/scrcpy running from the destination, otherwise files are locked.
if (Test-Path -LiteralPath (Join-Path $dest 'adb.exe')) {
    try {
        $psi = New-Object Diagnostics.ProcessStartInfo((Join-Path $dest 'adb.exe'), 'kill-server')
        $psi.CreateNoWindow = $true; $psi.UseShellExecute = $false
        $kp = [Diagnostics.Process]::Start($psi); [void]$kp.WaitForExit(8000)
    } catch {}
}
Get-Process -Name adb, scrcpy -ErrorAction SilentlyContinue | Where-Object { $_.Path -and $_.Path.StartsWith($dest, [StringComparison]::OrdinalIgnoreCase) } | ForEach-Object { try { $_.Kill() } catch {} }
Start-Sleep -Milliseconds 400

# Keep the user's previous launcher.
$bat = Join-Path $dest 'ScrCpy.bat'
if ((Test-Path -LiteralPath $bat) -and -not ((Get-Content -LiteralPath $bat -Raw) -match 'STAGE-SCRCPY-TEMPLATE')) {
    $bak = Join-Path $dest ('ScrCpy.bat.backup-' + (Get-Date -Format 'yyyyMMdd-HHmmss'))
    Copy-Item -LiteralPath $bat -Destination $bak
    Out-Line ('Existing ScrCpy.bat saved as ' + (Split-Path $bak -Leaf))
}

$manifest = New-Object System.Collections.Generic.List[string]
foreach ($f in (Get-ChildItem -LiteralPath $root -Recurse -File)) {
    $rel = $f.FullName.Substring($root.Length).TrimStart('\')
    $target = Join-Path $dest $rel
    $tdir = Split-Path $target -Parent
    if (-not (Test-Path -LiteralPath $tdir)) { New-Item -ItemType Directory -Force -Path $tdir | Out-Null }
    Copy-Item -LiteralPath $f.FullName -Destination $target -Force
    $manifest.Add($rel)
}
Copy-Item -LiteralPath (Join-Path $PSScriptRoot 'ScrCpy.template.bat') -Destination $bat -Force
$manifest.Add('ScrCpy.bat')
$conf = Join-Path $dest 'ScrCpy.conf.bat'
[IO.File]::WriteAllText($conf, ('@echo off' + "`r`n" + 'set "TABLET_HOST=' + $TabletHost + '"' + "`r`n" + 'set "CONNECTION_PORT=' + $ConnectionPort + '"' + "`r`n"), [Text.Encoding]::ASCII)
$manifest.Add('ScrCpy.conf.bat')
[IO.File]::WriteAllLines((Join-Path $dest '.stage-scrcpy-manifest.txt'), $manifest.ToArray(), [Text.Encoding]::UTF8)
if ($work) { Remove-Item -LiteralPath $work -Recurse -Force -ErrorAction SilentlyContinue }
Out-Line ('Installed ' + $manifest.Count + ' files to ' + $dest)
Out-Line 'OK'
