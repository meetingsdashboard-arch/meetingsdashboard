# Meeting Dashboard - removes only the Scrcpy/ADB files it installed (manifest based).
param([Parameter(Mandatory = $true)][string]$InstallPath)
$ErrorActionPreference = 'Stop'
$dest = [IO.Path]::GetFullPath($InstallPath)
$manifest = Join-Path $dest '.stage-scrcpy-manifest.txt'
if (-not (Test-Path -LiteralPath $manifest)) { throw 'No Stage-managed Scrcpy installation in this folder. Nothing removed.' }
if (Test-Path -LiteralPath (Join-Path $dest 'adb.exe')) {
    try {
        $psi = New-Object Diagnostics.ProcessStartInfo((Join-Path $dest 'adb.exe'), 'kill-server')
        $psi.CreateNoWindow = $true; $psi.UseShellExecute = $false
        $kp = [Diagnostics.Process]::Start($psi); [void]$kp.WaitForExit(8000)
    } catch {}
}
Get-Process -Name adb, scrcpy -ErrorAction SilentlyContinue | Where-Object { $_.Path -and $_.Path.StartsWith($dest, [StringComparison]::OrdinalIgnoreCase) } | ForEach-Object { try { $_.Kill() } catch {} }
Start-Sleep -Milliseconds 400
$n = 0
foreach ($rel in [IO.File]::ReadAllLines($manifest)) {
    if (-not $rel -or $rel.Contains('..') -or [IO.Path]::IsPathRooted($rel)) { continue }
    $p = Join-Path $dest $rel
    if (Test-Path -LiteralPath $p -PathType Leaf) { Remove-Item -LiteralPath $p -Force; $n++ }
}
Remove-Item -LiteralPath $manifest -Force
Get-ChildItem -LiteralPath $dest -Recurse -Directory | Sort-Object { $_.FullName.Length } -Descending | Where-Object { -not (Get-ChildItem -LiteralPath $_.FullName -Force) } | Remove-Item -Force -ErrorAction SilentlyContinue
$bak = Get-ChildItem -LiteralPath $dest -Filter 'ScrCpy.bat.backup-*' -File -ErrorAction SilentlyContinue | Sort-Object Name -Descending | Select-Object -First 1
if ($bak) { Copy-Item -LiteralPath $bak.FullName -Destination (Join-Path $dest 'ScrCpy.bat') -Force; Write-Output ('Restored your previous ScrCpy.bat from ' + $bak.Name) }
Write-Output ('Removed ' + $n + ' files from ' + $dest)
Write-Output 'OK'
