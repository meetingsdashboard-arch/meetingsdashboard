# Meeting Dashboard - Setup (offline). Started by "Meeting Dashboard - SETUP.vbs".
param(
    [ValidateSet('UI', 'Elevated')][string]$Mode = 'UI',
    [ValidateSet('Current', 'All')][string]$Scope = 'All'
)
$ErrorActionPreference = 'Continue'
$PkgRoot = Split-Path $PSScriptRoot -Parent            # ...\files
$PkgApp = Join-Path $PkgRoot 'app'
. (Join-Path $PkgApp 'StageCommon.ps1')
$Version = $script:StageVersion

# Locate only this app's PowerShell process; do not stop unrelated PowerShell sessions.
function Stop-StageForUpgrade([string]$Scope) {
    $target = (Get-StageTargets)[$Scope]
    $needlePath = (Join-Path $target.Dir 'StageDashboard.ps1').ToLowerInvariant()
    $matches = @(Get-CimInstance Win32_Process -Filter "Name = 'powershell.exe'" -ErrorAction SilentlyContinue | Where-Object {
        $_.CommandLine -and $_.CommandLine.ToLowerInvariant().Contains($needlePath)
    })
    foreach ($proc in $matches) {
        try {
            $live = Get-Process -Id $proc.ProcessId -ErrorAction Stop
            [void]$live.CloseMainWindow()
            if (-not $live.WaitForExit(3500)) { Stop-Process -Id $proc.ProcessId -Force -ErrorAction Stop }
        } catch { throw ('Could not close the running Meeting Dashboard (PID ' + $proc.ProcessId + '): ' + $_.Exception.Message) }
    }
    Start-Sleep -Milliseconds 350
    if (Test-StageRunning $Scope) { throw 'The dashboard is still running. Close it before upgrading.' }
}
function Assert-StageFiles([string]$Source, [string]$Destination) {
    $critical = @('StageDashboard.ps1','StageCommon.ps1','StageUI.cs','Guides.ps1','Launch Meeting Dashboard.vbs')
    foreach ($name in $critical) {
        $a = Join-Path $Source $name; $b = Join-Path $Destination $name
        if (-not (Test-Path -LiteralPath $a) -or -not (Test-Path -LiteralPath $b)) { throw ('Missing installed file: ' + $name) }
        $expected = (Get-FileHash -LiteralPath $a -Algorithm SHA256).Hash
        $actual = (Get-FileHash -LiteralPath $b -Algorithm SHA256).Hash
        if ($expected -ne $actual) { throw ('Upgrade verification failed: ' + $name) }
    }
}
# Copies every file of a folder over another one. The destination folder itself is never moved or
# deleted: Windows keeps it locked while any process (for example the updater) is running "inside" it.
function Copy-StageTree([string]$Source, [string]$Destination, [string[]]$SkipExtensions = @()) {
    $root = (Get-Item -LiteralPath $Source -ErrorAction Stop).FullName.TrimEnd('\')
    foreach ($file in @(Get-ChildItem -LiteralPath $root -Recurse -File -Force -ErrorAction Stop)) {
        if ($SkipExtensions -contains $file.Extension.ToLowerInvariant()) { continue }
        $target = Join-Path $Destination $file.FullName.Substring($root.Length + 1)
        New-Item -ItemType Directory -Force -Path (Split-Path $target -Parent) -ErrorAction Stop | Out-Null
        for ($try = 1; ; $try++) {
            try { [IO.File]::Copy($file.FullName, $target, $true); break }
            catch {
                if ($try -ge 6) { throw ('Cannot write ' + $target + ' - ' + $_.Exception.Message) }
                Start-Sleep -Milliseconds 700
            }
        }
    }
}
function Install-StageCore([string]$Scope) {
    $t = (Get-StageTargets)[$Scope]
    Stop-StageForUpgrade $Scope
    $parent = Split-Path $t.Dir -Parent
    New-Item -ItemType Directory -Force -Path $parent -ErrorAction Stop | Out-Null
    $stage = Join-Path $parent ('StageDashboard-stage-' + [guid]::NewGuid().ToString('N'))
    $backup = Join-Path $parent ('StageDashboard-backup-' + [guid]::NewGuid().ToString('N'))
    $hadOld = Test-Path -LiteralPath $t.Dir
    try {
        New-Item -ItemType Directory -Path $stage -ErrorAction Stop | Out-Null
        Copy-Item -Path (Join-Path $PkgApp '*') -Destination $stage -Recurse -Force -ErrorAction Stop
        Assert-StageFiles $PkgApp $stage
        # Upgrade in place. MP3 files in the Music folder are never touched.
        if ($hadOld) { Copy-StageTree $t.Dir $backup @('.mp3') }
        Copy-StageTree $stage $t.Dir
        Assert-StageFiles $PkgApp $t.Dir
        [IO.File]::WriteAllText((Join-Path $t.Dir 'version.txt'), $Version, [Text.Encoding]::ASCII)
    } catch {
        $reason = $_.Exception.Message
        # put the previous files back; nothing that existed before is deleted
        if ($hadOld -and (Test-Path -LiteralPath $backup)) { try { Copy-StageTree $backup $t.Dir } catch { $reason += "`r`nPrevious version kept in: " + $backup; $backup = $null } }
        elseif (-not $hadOld -and (Test-Path -LiteralPath $t.Dir)) { Remove-Item -LiteralPath $t.Dir -Recurse -Force -ErrorAction SilentlyContinue }
        throw $reason
    } finally {
        if (Test-Path -LiteralPath $stage) { Remove-Item -LiteralPath $stage -Recurse -Force -ErrorAction SilentlyContinue }
    }
    if (Test-Path -LiteralPath $backup) { Remove-Item -LiteralPath $backup -Recurse -Force -ErrorAction SilentlyContinue }
    $launcher = Join-Path $t.Dir 'Launch Meeting Dashboard.vbs'
    $icon = Join-Path $t.Dir 'StageTablet.ico'
    foreach ($link in $t.Links) {
        $tmp = Join-Path ([IO.Path]::GetTempPath()) ('stage-' + [guid]::NewGuid().ToString('N') + '.lnk')
        $sh = New-Object -ComObject WScript.Shell
        $l = $sh.CreateShortcut($tmp)
        $l.TargetPath = Join-Path $env:SystemRoot 'System32\wscript.exe'
        $l.Arguments = '"' + $launcher + '"'
        $l.WorkingDirectory = $t.Dir
        $l.IconLocation = $icon + ',0'
        $l.Description = 'Meeting Dashboard v' + $Version
        $l.Save()
        [void][Runtime.InteropServices.Marshal]::ReleaseComObject($sh)
        $parent = Split-Path $link -Parent
        if (-not (Test-Path -LiteralPath $parent)) { New-Item -ItemType Directory -Force -Path $parent | Out-Null }
        try { [IO.File]::Copy($tmp, $link, $true) } catch { Write-Warning ('Shortcut not created: ' + $link + ': ' + $_.Exception.Message) }
        Remove-Item -LiteralPath $tmp -Force -ErrorAction SilentlyContinue
    }
    foreach ($old in @($t.OldLinks)) { if ($old -and (Test-Path -LiteralPath $old)) { Remove-Item -LiteralPath $old -Force -ErrorAction SilentlyContinue } }
    # Windows "Apps & features" entry
    $scopeArg = $Scope
    New-Item -Path $t.Reg -Force | Out-Null
    $vals = @{
        DisplayName = 'Meeting Dashboard' + $(if ($Scope -eq 'All') { ' (All users)' } else { '' })
        DisplayVersion = $Version; Publisher = 'Meeting Dashboard'; DisplayIcon = $icon; InstallLocation = $t.Dir
        UninstallString = ('"' + (Join-Path $env:SystemRoot 'System32\wscript.exe') + '" "' + (Join-Path $t.Dir 'tools\Uninstall-StageDashboard.vbs') + '" ' + $scopeArg)
    }
    foreach ($k in $vals.Keys) { Set-ItemProperty -Path $t.Reg -Name $k -Value $vals[$k] }
    Set-ItemProperty -Path $t.Reg -Name NoModify -Value 1 -Type DWord
    Set-ItemProperty -Path $t.Reg -Name NoRepair -Value 1 -Type DWord
    $kb = [int]((Get-ChildItem -LiteralPath $t.Dir -Recurse -File | Measure-Object Length -Sum).Sum / 1KB)
    Set-ItemProperty -Path $t.Reg -Name EstimatedSize -Value $kb -Type DWord
}

if ($Mode -eq 'Elevated') {
    try { Install-StageCore $Scope; exit 0 } catch {
        Add-Type -AssemblyName System.Windows.Forms
        Show-StageError 'Meeting Dashboard - Setup' ('Installation failed: ' + $_.Exception.Message); exit 1
    }
}

# ---------------------------------------------------------------- UI mode
try { $script:UiScale = Initialize-StageUI -SourcePath (Join-Path $PkgApp 'StageUI.cs') -AppId 'StageTablet.Setup' }
catch { Add-Type -AssemblyName System.Windows.Forms; Show-StageError 'Meeting Dashboard - Setup' ('Setup UI could not be loaded.' + "`r`n`r`n" + $_.Exception.Message); exit 1 }
try { Get-ChildItem -LiteralPath $PkgRoot -Recurse -File | Unblock-File -ErrorAction SilentlyContinue } catch {}
try { Get-ChildItem -LiteralPath (Split-Path $PkgRoot -Parent) -File | Unblock-File -ErrorAction SilentlyContinue } catch {}

$Thm = [StageUI.Theme]
function P([double]$v) { [int][Math]::Round($v * $script:UiScale) }
function G([int]$cp) { [StageUI.Theme]::Glyph($cp) }
function Place($c, $x, $y, $w, $h) { $c.SetBounds((P $x), (P $y), (P $w), (P $h)) }
function New-Btn($parent, [string]$text, [int]$icon, [string]$kind, $color, $x, $y, $w, $h, [scriptblock]$onClick) {
    $b = New-Object StageUI.GlowButton
    $b.Text = $text; if ($icon) { $b.Icon = G $icon }
    $b.Kind = [StageUI.BtnKind]$kind; $b.BaseColor = $color
    Place $b $x $y $w $h
    if ($onClick) { $b.Add_Click($onClick) }
    $parent.Controls.Add($b); $b
}
function New-Label($parent, [string]$text, $x, $y, $w, $h, [float]$size = 10, [string]$style = 'Regular', $color = $null) {
    $l = New-Object Windows.Forms.Label
    $l.AutoSize = $false; $l.BackColor = [Drawing.Color]::Transparent; $l.TextAlign = 'MiddleLeft'
    $l.Text = $text; $l.Font = $Thm::F('Segoe UI', $size, [Drawing.FontStyle]$style)
    if ($color) { $l.ForeColor = $color } else { $l.ForeColor = $Thm::Text }
    Place $l $x $y $w $h; $parent.Controls.Add($l); $l
}
function New-IconLabel($parent, [int]$icon, $x, $y, $w, $h, [float]$size, $color) {
    $l = New-Label $parent (G $icon) $x $y $w $h 10
    $l.Font = $Thm::IconFont($size); $l.ForeColor = $color; $l.TextAlign = 'MiddleCenter'; $l
}
function New-Card($parent, [string]$title, [int]$icon, $c1, $c2, $x, $y, $w, $h) {
    $p = New-Object StageUI.RoundPanel
    $p.Title = $title; if ($icon) { $p.Icon = G $icon }
    $p.Color1 = $c1; $p.Color2 = $c2
    Place $p $x $y $w $h; $parent.Controls.Add($p); $p
}
$IconPath = Join-Path $PkgApp 'StageTablet.ico'

function Show-Success([string]$Scope, [string]$Extra) {
    $d = New-Object StageUI.StageForm
    $d.Text = 'Installation complete'
    $d.ClientSize = New-Object Drawing.Size((P 520), (P 338))
    $d.FormBorderStyle = 'FixedDialog'; $d.MaximizeBox = $false; $d.MinimizeBox = $false; $d.StartPosition = 'CenterScreen'
    if (Test-Path $IconPath) { $d.Icon = New-Object Drawing.Icon($IconPath) }
    $card = New-Card $d '' 0 $Thm::Green $Thm::Green 12 12 496 222
    $card.HeaderHeight = 0
    $null = New-IconLabel $card 0x2705 14 14 50 50 26 $Thm::Green
    $null = New-Label $card 'Installation Successful' 70 14 400 34 16 'Bold'
    $null = New-Label $card ('Meeting Dashboard v' + $Version + ' - ' + $Scope) 70 46 410 24 10 'Regular' $Thm::Muted
    $box = New-Card $card '' 0 $Thm::Blue $Thm::Blue 14 80 466 70
    $box.HeaderHeight = 0; $box.BodyColor = [Drawing.Color]::FromArgb(240, 246, 255)
    $pic = New-Object Windows.Forms.PictureBox
    $pic.SizeMode = 'Zoom'; $pic.BackColor = [Drawing.Color]::Transparent
    if (Test-Path $IconPath) { $pic.Image = [Drawing.Image]::FromFile((Join-Path $PkgApp 'StageTablet.png')) }
    Place $pic 10 10 48 48; $box.Controls.Add($pic)
    $null = New-Label $box 'A shortcut was created on your Desktop:' 66 8 390 24 9.5 'Regular' $Thm::Muted
    $null = New-Label $box 'Meeting Dashboard' 66 30 390 28 12 'Bold'
    $null = New-Label $card $Extra 14 156 466 26 9 'Regular' $Thm::Muted
    $null = New-Label $card 'Would you like to start the application now?' 14 184 466 28 10.5 'Bold'
    $script:StartNow = $false; $script:ConfigureNow = $false
    $null = New-Label $d 'Setup wizard later: Settings > General > Setup wizard' 26 238 470 24 9 'Regular' $Thm::Muted
    $null = New-Btn $d 'Start Now' 0x25B6 'Filled' $Thm::Blue 16 272 148 44 { $script:StartNow = $true; $this.FindForm().Close() }
    $null = New-Btn $d 'Configure Now' 0x2699 'Filled' $Thm::Green 172 272 174 44 { $script:ConfigureNow = $true; $script:StartNow = $true; $this.FindForm().Close() }
    $null = New-Btn $d 'Close' 0x2716 'Light' $Thm::Red 354 272 150 44 { $this.FindForm().Close() }
    [void]$d.ShowDialog()
    $d.Dispose()
    return $script:StartNow
}

function Set-UserSetting([string]$Scope, [string]$Key, $Value) {
    try {
        $dir = Join-Path $env:LOCALAPPDATA ('StageTabletDashboard\' + $Scope)
        New-Item -ItemType Directory -Force -Path $dir | Out-Null
        $file = Join-Path $dir 'settings.json'
        $obj = [ordered]@{}
        if (Test-Path -LiteralPath $file) {
            $j = [IO.File]::ReadAllText($file, [Text.Encoding]::UTF8) | ConvertFrom-Json
            foreach ($p in $j.PSObject.Properties) { $obj[$p.Name] = $p.Value }
        }
        $obj[$Key] = $Value
        [IO.File]::WriteAllText($file, ($obj | ConvertTo-Json -Depth 5), (New-Object Text.UTF8Encoding($true)))
    } catch {}
}


# ---------------------------------------------------------------- backups (run in the user's own context, never in the elevated process)
function Invoke-SetupBackup([string]$Scope, [string]$Reason) {
    $tg = (Get-StageTargets)[$Scope]
    if (-not $tg.Data -or -not (Test-Path -LiteralPath (Join-Path $tg.Data 'settings.json'))) { return $true }
    if (-not (Get-StageBackupOption $tg.Data 'BackupBeforeUpgrade')) { return $true }
    try {
        $f = New-StageSettingsBackup $tg.Data $Reason $Scope
        $script:LastSetupBackup = $f
        return $true
    } catch {
        $q = 'Could not back up your settings before ' + $(if ($Reason -eq 'BeforeUpgrade') { 'the upgrade' } else { 'continuing' }) + ':' + "`r`n" + $_.Exception.Message + "`r`n`r`nContinue anyway? (Your settings file itself is not changed by the upgrade.)"
        return ([Windows.Forms.MessageBox]::Show($q, 'Setup - Backup', 4, 48, 256) -eq 'Yes')
    }
}

function Show-RestorePrompt([string]$Scope) {
    $tg = (Get-StageTargets)[$Scope]
    $list = @(Get-StageSettingsBackups)
    $latest = $(if ($list.Count) { $list[0] } else { $null })
    $script:RestoreResult = ''
    $d = New-Object StageUI.StageForm
    $d.Text = 'Restore settings? - Meeting Dashboard Setup'
    $d.ClientSize = New-Object Drawing.Size((P 560), (P 280))
    $d.FormBorderStyle = 'FixedDialog'; $d.MaximizeBox = $false; $d.MinimizeBox = $false; $d.StartPosition = 'CenterScreen'
    if (Test-Path $IconPath) { $d.Icon = New-Object Drawing.Icon($IconPath) }
    $card = New-Card $d '' 0 $Thm::Blue $Thm::Blue 12 12 536 196
    $card.HeaderHeight = 0
    $null = New-IconLabel $card 0x1F4BE 14 14 50 50 24 $Thm::Blue
    if ($latest) {
        $null = New-Label $card 'Settings backups were found' 70 14 450 32 15 'Bold'
        $null = New-Label $card 'This is a new installation. Do you want to restore your previous settings?' 70 46 450 40 9.5 'Regular' $Thm::Muted
        $null = New-Label $card 'Latest backup:' 70 92 120 24 9.5 'Bold'
        $null = New-Label $card ($latest.Name) 70 116 450 24 10 'Bold' $Thm::Blue
        $null = New-Label $card ($latest.LastWriteTime.ToString('dd/MM/yyyy HH:mm') + '     ' + $list.Count + ' backup(s) in ' + (Get-StageBackupDir)) 70 140 456 40 8.5 'Regular' $Thm::Muted
    } else {
        $null = New-Label $card 'Restore your settings?' 70 14 450 32 15 'Bold'
        $null = New-Label $card 'This is a new installation. If you have a settings backup (for example on a USB stick), choose it now.' 70 50 450 48 9.5 'Regular' $Thm::Muted
        $null = New-Label $card 'No backup? Press "Start with Defaults".' 70 112 450 24 9.5 'Bold'
    }
    $doRestore = {
        param([string]$file)
        try {
            $null = Restore-StageSettingsBackup $file $tg.Data
            $script:RestoreResult = 'Settings restored from ' + (Split-Path $file -Leaf) + '.'
            $d.Close()
        } catch {
            [Windows.Forms.MessageBox]::Show(('Restore failed:' + "`r`n" + $_.Exception.Message), 'Setup', 0, 16) | Out-Null
        }
    }
    if ($latest) { $null = New-Btn $d 'Restore Latest' 0x21BA 'Filled' $Thm::Green 12 222 176 44 { & $doRestore $latest.FullName } }
    $null = New-Btn $d 'Browse...' 0x1F4C2 'Light' $Thm::Blue 196 222 140 44 {
        $of = New-Object Windows.Forms.OpenFileDialog
        $of.Filter = 'Settings backups (*.zip)|*.zip'; $of.InitialDirectory = (Get-StageBackupDir)
        if ($of.ShowDialog() -eq 'OK') { & $doRestore $of.FileName }
    }
    $null = New-Btn $d 'Start with Defaults' 0x2716 'Light' $Thm::Gray 344 222 204 44 { $script:RestoreResult = ''; $d.Close() }
    [void]$d.ShowDialog()
    $d.Dispose()
    return $script:RestoreResult
}

# ---------------------------------------------------------------- window
$form = New-Object StageUI.StageForm
$script:Form = $form
$form.Text = 'Meeting Dashboard - Setup v' + $Version
$form.FormBorderStyle = 'FixedSingle'; $form.MaximizeBox = $false; $form.StartPosition = 'CenterScreen'
if (Test-Path $IconPath) { $form.Icon = New-Object Drawing.Icon($IconPath) }
$logo = New-Object Windows.Forms.PictureBox
$logo.SizeMode = 'Zoom'; $logo.BackColor = [Drawing.Color]::Transparent
if (Test-Path $IconPath) { $logo.Image = [Drawing.Image]::FromFile((Join-Path $PkgApp 'StageTablet.png')) }
Place $logo 20 14 66 66; $form.Controls.Add($logo)
$null = New-Label $form 'Meeting Dashboard' 98 14 420 40 19 'Bold'
$vb = New-Btn $form ('Setup v' + $Version) 0 'Filled' $Thm::Blue 100 56 112 26 $null
$vb.TabStop = $false; $vb.Cursor = [Windows.Forms.Cursors]::Default; $vb.TextSize = 9; $vb.Radius = 13
$null = New-Label $form 'GitHub release package - verified local installation' 222 56 330 26 9.5 'Regular' $Thm::Muted

$targets = Get-StageTargets
$rows = @(
    @{ Key = 'Current'; Icon = 0x1F464; Legacy = $false },
    @{ Key = 'All'; Icon = 0x1F465; Legacy = $false },
    @{ Key = 'LegacyCurrent'; Icon = 0x1F570; Legacy = $true },
    @{ Key = 'LegacyAll'; Icon = 0x1F570; Legacy = $true }
)
$visibleRows = @($rows | Where-Object { -not $_.Legacy -or (Get-StageInstalledVersion $targets[$_.Key]) })
$cardH = 50 + $visibleRows.Count * 60
$det = New-Card $form 'Detected installations' 0x1F50D $Thm::Blue ([Drawing.Color]::FromArgb(20, 84, 196)) 16 96 628 $cardH
$script:RowUI = @{}
$y = 46
foreach ($r in $visibleRows) {
    $k = $r.Key
    $t = $targets[$k]
    $ui = @{}
    $null = New-IconLabel $det $r.Icon 12 $y 32 40 16 $(if ($r.Legacy) { $Thm::Gray } else { $Thm::Blue })
    $ui.Name = New-Label $det $t.Name 48 ($y - 2) 250 36 9.5 'Bold'
    $ui.State = New-Label $det '' 48 ($y + 32) 250 18 8.5 'Regular' $Thm::Muted
    $uac = $(if ($t.Admin) { ' (UAC)' } else { '' })
    if (-not $r.Legacy) {
        $ui.Main = New-Btn $det ('Install' + $uac) 0x2B07 'Filled' $Thm::Blue 300 ($y + 1) 180 40 { Do-Install $this.Payload }
        $ui.Main.Payload = $k; $ui.Main.TextSize = 9.5
    }
    $ui.Remove = New-Btn $det $(if ($r.Legacy) { 'Remove old version' + $uac } else { 'Uninstall' + $uac }) 0x1F5D1 'Filled' $Thm::Red 488 ($y + 1) 128 40 { Do-Uninstall $this.Payload }
    $ui.Remove.Payload = $k; $ui.Remove.TextSize = 9
    if ($r.Legacy) { Place $ui.Remove 300 ($y + 1) 316 40 }
    $script:RowUI[$k] = $ui
    $y += 60
}

$optY = 96 + $cardH + 10
$opt = New-Card $form 'Scrcpy + ADB (Remote Tablet)' 0x1F5A5 $Thm::Teal ([Drawing.Color]::FromArgb(12, 112, 92)) 16 $optY 628 152
$script:ScrSource = ''
$payload = Join-Path $PkgApp 'payload\scrcpy'
$payloadItem = Get-ChildItem -LiteralPath $payload -Recurse -File -ErrorAction SilentlyContinue | Where-Object { $_.Name -eq 'scrcpy.exe' -or $_.Name -like 'scrcpy-win*.zip' } | Select-Object -First 1
$chk = New-Object Windows.Forms.CheckBox
$chk.Text = 'Install Scrcpy + ADB to this folder'; $chk.BackColor = [Drawing.Color]::White
$chk.Font = $Thm::F('Segoe UI', 10, [Drawing.FontStyle]::Bold)
Place $chk 14 44 400 26; $opt.Controls.Add($chk)
$dirBox = New-Object Windows.Forms.TextBox
$dirBox.Text = 'C:\ADB'; $dirBox.Font = $Thm::F('Segoe UI', 10, [Drawing.FontStyle]::Regular); $dirBox.BorderStyle = 'FixedSingle'
Place $dirBox 14 76 404 28; $opt.Controls.Add($dirBox)
$null = New-Btn $opt '' 0x1F4C2 'Light' $Thm::Blue 426 74 44 32 {
    $fb = New-Object Windows.Forms.FolderBrowserDialog; $fb.SelectedPath = $dirBox.Text
    if ($fb.ShowDialog() -eq 'OK') { $dirBox.Text = $fb.SelectedPath }
}
$null = New-Btn $opt 'Choose ZIP...' 0x1F4E6 'Light' $Thm::Teal 478 74 138 32 {
    $of = New-Object Windows.Forms.OpenFileDialog; $of.Filter = 'Scrcpy release (scrcpy-win64-*.zip)|*.zip'
    if ($of.ShowDialog() -eq 'OK') { $script:ScrSource = $of.FileName; $chk.Checked = $true; Update-ScrLabel }
}
$scrLabel = New-Label $opt '' 14 110 600 34 9 'Regular' $Thm::Muted
function Update-ScrLabel {
    $existing = Test-Path -LiteralPath (Join-Path $dirBox.Text 'scrcpy.exe')
    if ($script:ScrSource) { $scrLabel.Text = 'Source: ' + (Split-Path $script:ScrSource -Leaf) }
    elseif ($payloadItem) { $scrLabel.Text = 'Source: included in this package (' + $payloadItem.Name + ')' }
    else { $scrLabel.Text = 'This package has no Scrcpy files. Use "Choose ZIP..." with the official scrcpy-win64 ZIP, or copy it into files\app\payload\scrcpy.' }
    if ($existing -and -not $script:ScrSource) { $scrLabel.Text = 'Scrcpy already found in ' + $dirBox.Text + ' - leave unchecked to keep it.  ' + $scrLabel.Text }
}
$chk.Checked = ([bool]$payloadItem -and -not (Test-Path -LiteralPath (Join-Path $dirBox.Text 'scrcpy.exe')))
$dirBox.Add_TextChanged({ Update-ScrLabel })
Update-ScrLabel

$botY = $optY + 152 + 10
$null = New-Label $form ((G 0x2139) + '  Upgrade keeps your settings and logs and makes a settings backup first. A running dashboard is closed automatically.') 18 $botY 480 40 9 'Regular' $Thm::Muted
$null = New-Btn $form 'Close' 0x2716 'Light' $Thm::Red 516 ($botY + 2) 128 40 { $script:Form.Close() }
$form.ClientSize = New-Object Drawing.Size((P 660), (P ($botY + 54)))

function Refresh-Rows {
    $tg = Get-StageTargets
    foreach ($k in @($script:RowUI.Keys)) {
        $ui = $script:RowUI[$k]
        $v = Get-StageInstalledVersion $tg[$k]
        $uac = $(if ($tg[$k].Admin) { ' (UAC)' } else { '' })
        if ($v) {
            $ui.State.Text = 'Installed: ' + $v + $(if ($v -ne $Version) { '   >  new: ' + $Version } else { '' })
            $ui.State.ForeColor = $Thm::Green
            $ui.Remove.Visible = $true
            if ($ui.Main) { $ui.Main.Text = $(if ($v -eq $Version) { 'Reinstall' } else { 'Upgrade' }) + $uac; $ui.Main.Icon = G 0x1F504 }
        } else {
            $ui.State.Text = 'Not installed'; $ui.State.ForeColor = $Thm::Muted
            $ui.Remove.Visible = $false
            if ($ui.Main) { $ui.Main.Text = 'Install' + $uac; $ui.Main.Icon = G 0x2B07 }
        }
    }
}

function Install-ScrcpyStep([string]$Scope) {
    if (-not $chk.Checked) { return 'Scrcpy: not changed.' }
    $src = $script:ScrSource
    if (-not $src -and -not $payloadItem) {
        $of = New-Object Windows.Forms.OpenFileDialog; $of.Filter = 'Scrcpy release (scrcpy-win64-*.zip)|*.zip'
        $of.Title = 'Select the official scrcpy-win64 ZIP'
        if ($of.ShowDialog() -ne 'OK') { return 'Scrcpy: skipped (no ZIP selected).' }
        $src = $of.FileName
    }
    $prm = @{ InstallPath = $dirBox.Text.Trim() }
    if ($src) { $prm.Source = $src } else { $prm.Source = $payload }
    try {
        $out = & (Join-Path $PkgApp 'tools\Install-Scrcpy.ps1') @prm 2>&1 | ForEach-Object { [string]$_ }
        Set-UserSetting $Scope 'ScrcpyDir' $dirBox.Text.Trim()
        $h = ($out | Where-Object { $_ -like 'SHA-256*' } | Select-Object -First 1)
        return ('Scrcpy installed to ' + $dirBox.Text.Trim() + $(if ($h) { '.  ' + $h.Substring(0, [Math]::Min(30, $h.Length)) + '...' } else { '.' }))
    } catch { return ('Scrcpy: NOT installed - ' + $_.Exception.Message) }
}

function Do-Install([string]$Scope) {
    if (Test-StageRunning $Scope) { if ([Windows.Forms.MessageBox]::Show('Meeting Dashboard is running. Close it automatically and continue upgrading?', 'Setup', 4, 32) -ne 'Yes') { return } }
    $tg = (Get-StageTargets)[$Scope]
    $v = Get-StageInstalledVersion $tg
    if ($v) {
        if ([Windows.Forms.MessageBox]::Show(('Installed: ' + $v + "`r`nNew: " + $Version + "`r`n`r`nVerify and replace application files? The running dashboard will close. Your settings and logs are kept."), 'Setup', 4, 32) -ne 'Yes') { return }
    }
    $script:LastSetupBackup = $null
    $isClean = (-not $v) -and -not (Test-Path -LiteralPath (Join-Path $tg.Data 'settings.json'))
    if ($v) { if (-not (Invoke-SetupBackup $Scope 'BeforeUpgrade')) { return } }
    $script:Form.Cursor = [Windows.Forms.Cursors]::WaitCursor
    try {
        if ($Scope -eq 'All' -and -not (Test-StageAdmin)) {
            $a = @('-NoProfile', '-STA', '-ExecutionPolicy', 'Bypass', '-WindowStyle', 'Hidden', '-File', (Quote-Arg $PSCommandPath), '-Mode', 'Elevated', '-Scope', 'All')
            try { $p = Start-Process -FilePath (Get-PowerShellExe) -ArgumentList $a -Verb RunAs -Wait -PassThru -WindowStyle Hidden }
            catch { [Windows.Forms.MessageBox]::Show('Administrator approval was cancelled. Nothing was installed.', 'Setup', 0, 48) | Out-Null; return }
            if ($p.ExitCode -ne 0 -or (Get-StageInstalledVersion $tg) -ne $Version) { [Windows.Forms.MessageBox]::Show('All users installation failed.', 'Setup', 0, 16) | Out-Null; Refresh-Rows; return }
        } else {
            Install-StageCore $Scope
        }
        $extra = Install-ScrcpyStep $Scope
    } catch {
        Show-StageError 'Setup' ('Installation failed: ' + $_.Exception.Message); Refresh-Rows; return
    } finally { $script:Form.Cursor = [Windows.Forms.Cursors]::Default }
    Refresh-Rows
    if ($script:LastSetupBackup) { $extra = 'Settings backed up.  ' + $extra }
    if ($isClean) {
        $restored = Show-RestorePrompt $Scope
        if ($restored) { $extra = $restored + '   ' + $extra }
    }
    $name = $(if ($Scope -eq 'All') { 'All users' } else { 'Current user' })
    if (Show-Success $name $extra) {
        if ($script:ConfigureNow) { $env:STAGE_FIRST_RUN = '1' }
        Start-Process -FilePath (Join-Path $env:SystemRoot 'System32\wscript.exe') -ArgumentList ('"' + (Join-Path $tg.Dir 'Launch Meeting Dashboard.vbs') + '"') | Out-Null
        Remove-Item Env:STAGE_FIRST_RUN -ErrorAction SilentlyContinue
    }
    $script:Form.Close()
}

function Do-Uninstall([string]$Key) {
    $tg = (Get-StageTargets)[$Key]
    $v = Get-StageInstalledVersion $tg
    if (-not $v) { Refresh-Rows; return }
    if ([Windows.Forms.MessageBox]::Show(('Uninstall ' + $tg.Name + ' (' + $v + ')?'), 'Setup', 4, 48, 256) -ne 'Yes') { return }
    $a = @('-NoProfile', '-STA', '-ExecutionPolicy', 'Bypass', '-WindowStyle', 'Hidden', '-File', (Quote-Arg (Join-Path $PkgApp 'tools\Uninstall-StageDashboard.ps1')), '-Scope', $Key, '-Quiet')
    if ($tg.Data -and (Test-Path -LiteralPath $tg.Data)) {
        if ([Windows.Forms.MessageBox]::Show(('Also delete settings and logs?' + "`r`n" + $tg.Data), 'Setup', 4, 32, 256) -eq 'Yes') { $a += '-DeleteData' }
    }
    $script:Form.Cursor = [Windows.Forms.Cursors]::WaitCursor
    try { $p = Start-Process -FilePath (Get-PowerShellExe) -ArgumentList $a -Wait -PassThru -WindowStyle Hidden; $code = $p.ExitCode } catch { $code = -1 }
    if ($code -eq 5) {
        $script:Form.Cursor = [Windows.Forms.Cursors]::Default
        if ([Windows.Forms.MessageBox]::Show('The settings backup before uninstall failed. Nothing was removed.' + "`r`n`r`nUninstall without a backup?", 'Setup', 4, 48, 256) -ne 'Yes') { Refresh-Rows; return }
        $script:Form.Cursor = [Windows.Forms.Cursors]::WaitCursor
        try { $p = Start-Process -FilePath (Get-PowerShellExe) -ArgumentList ($a + '-SkipBackup') -Wait -PassThru -WindowStyle Hidden; $code = $p.ExitCode } catch { $code = -1 }
    }
    $script:Form.Cursor = [Windows.Forms.Cursors]::Default
    Refresh-Rows
    switch ($code) {
        0 { [Windows.Forms.MessageBox]::Show(($tg.Name + ' was uninstalled.'), 'Setup', 0, 64) | Out-Null }
        3 { [Windows.Forms.MessageBox]::Show('Meeting Dashboard is running. Close it first.', 'Setup', 0, 48) | Out-Null }
        4 { [Windows.Forms.MessageBox]::Show('Administrator approval was cancelled. Nothing was removed.', 'Setup', 0, 48) | Out-Null }
        default { [Windows.Forms.MessageBox]::Show(('Uninstall did not complete (code ' + $code + ').'), 'Setup', 0, 16) | Out-Null }
    }
}

Refresh-Rows
[void]$form.ShowDialog()
[Environment]::Exit(0)
