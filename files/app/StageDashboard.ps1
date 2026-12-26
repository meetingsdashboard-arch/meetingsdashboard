# Meeting Dashboard - main application (Windows PowerShell 5.1, WinForms)
$ErrorActionPreference = 'Continue'
. (Join-Path $PSScriptRoot 'StageCommon.ps1')
. (Join-Path $PSScriptRoot 'Guides.ps1')

try {
    $script:UiScale = Initialize-StageUI -SourcePath (Join-Path $PSScriptRoot 'StageUI.cs') -AppId 'StageTablet.Dashboard'
} catch {
    Add-Type -AssemblyName System.Windows.Forms
    Show-StageError 'Meeting Dashboard' ('The user interface could not be loaded.' + "`r`n`r`n" + $_.Exception.Message)
    exit 1
}

# ---------------------------------------------------------------- scope, single instance
$pd = [Environment]::GetFolderPath('CommonApplicationData')
$script:Scope = 'Current'
if ($PSScriptRoot.StartsWith($pd, [StringComparison]::OrdinalIgnoreCase)) { $script:Scope = 'All' }
$created = $false
$script:Mutex = [Threading.Mutex]::new($true, ('Local\StageTabletDashboard_' + $script:Scope), [ref]$created)
if (-not $created) {
    [Windows.Forms.MessageBox]::Show('Meeting Dashboard is already running.', 'Meeting Dashboard', 0, 64) | Out-Null
    exit 0
}
$script:DataDir = Join-Path $env:LOCALAPPDATA ('StageTabletDashboard\' + $script:Scope)
$script:SettingsFile = Join-Path $script:DataDir 'settings.json'
$script:IconPath = Join-Path $PSScriptRoot 'StageTablet.ico'
$script:Tools = Join-Path $PSScriptRoot 'tools'
New-Item -ItemType Directory -Force -Path $script:DataDir | Out-Null

# ---------------------------------------------------------------- settings
$script:Defaults = [ordered]@{
    Host = 'redmi-pad-2-pro.home'; Port = 8080; Timeout = 4000; RefreshSeconds = 3
    ShowPath = '/speakermessage'; HidePath = '/hide'
    StartPath = '/startstopwatch'; StopPath = '/stopstopwatch'; ResetPath = '/resetstopwatch'; StopwatchStatusPath = '/stopwatchstatus'
    ScreenOnPath = '/screenon'; ScreenOffPath = '/screenoff'; ScreenStatusPath = '/screenstatus'
    BatteryPath = '/battery'; ChargingPath = '/charging'; MsgStatusPath = '/msgstatus'
    Congregation = ''; SongLang = ''; ConfigVersion = 12
    TZJoinPath = '/zoomconnect'; TZLeavePath = '/zoomleave'; TZMutePath = '/zoommute'; TZUnmutePath = '/zoomunmute'; TZAudioOffPath = '/zoomaudiooff'
    TabletZoomEnabled = $false; ZoomLink = ''
    PcZoomEnabled = $true; PcZoomLink = ''; PcZoomGlobalKeys = $false
    PZStartVisible = $true; PZLeaveVisible = $false; PZEndVisible = $false; PZMuteAllVisible = $false; PZHandsVisible = $false; PZCameraVisible = $false; PZAudioVisible = $false; PZRightVisible = $true; PZLeftVisible = $true; TZConnectVisible = $true; TZDisconnectVisible = $false; TZMuteVisible = $false; TZUnmuteVisible = $false; TZAudioOffVisible = $false
    HkAudio = '%a'; HkCamera = '%v'; HkMuteAll = '%m'; HkLeave = '%q'
    Presets = @('Απάντηση Zoom', 'Αλλαγή ομιλητή ...', 'Τελική προσευχή ...'); DefaultSeconds = 60
    ScrcpyDir = 'C:\ADB'; AdbAddress = 'redmi-pad-2-pro.home'; ScrcpyUseMainAddress = $true; PairPort = ''; ConnectPort = '39815'
    CustomLabel = 'Custom Action'; CustomPath = ''; UpdateSource = ''; AdminHash = ''
    Logging = $true; LogDir = ''
    SWClockVisible = $true; SWStartVisible = $true; SWPauseVisible = $true; SWResetVisible = $true
    MSGSendVisible = $true; MSGHideVisible = $true; MSGQ1Visible = $true; MSGQ2Visible = $true; MSGQ3Visible = $true; MSGScheduledVisible = $true; MSGEditVisible = $true
    TCOnVisible = $true; TCOffVisible = $true; TCShowVisible = $true; TCCheckVisible = $true; TCBatteryVisible = $true; TCChargeVisible = $true; MSGStatusVisible = $true
    MPPlayVisible = $true; MPPauseVisible = $false; MPStopVisible = $true
    SecStopwatchVisible = $true; SecMessagesVisible = $true; SecTabletVisible = $true; SecTabletZoomVisible = $true; SecPcZoomVisible = $true; SecMediaVisible = $true; SecCustomVisible = $true
    AutoStartEnabled = $false; AutoStartMinutes = 15
    StartWithWindows = $true; KeepAwake = $true; CheckUpdates = $true
    UsageReport = $true; UsageId = ''; UsageDate = ''; UsageVersion = ''; GuideLang = ''
    TitleStopwatch = 'Stopwatch'; TitleMessages = 'Messages'; TitleTablet = 'Tablet Control'; TitleTabletZoom = 'Tablet Zoom Control'; TitlePcZoom = 'PC Zoom Control'; TitleMedia = 'Sing Out Joyfully—Meetings'; TitleCustom = 'Custom Actions'
    SWStartName = 'Start'; SWPauseName = 'Pause'; SWResetName = 'Reset'
    MSGSendName = 'Send Message'; MSGHideName = 'Hide Message'; MSGScheduledName = 'Scheduled'; MSGEditName = 'Edit'
    TCOnName = 'Screen ON'; TCOffName = 'Screen OFF'; TCShowName = 'Remote Tablet'; TCCheckName = 'Check Screen'
    TZConnectName = 'Connect'; TZDisconnectName = 'Disconnect'; TZMuteName = 'Mute'; TZUnmuteName = 'Unmute'; TZAudioOffName = 'Audio Off'
    PZStartName = 'Join Meeting'; PZRightName = '2nd Screen Right'; PZLeftName = '2nd Screen Left'; PZLeaveName = 'Leave'; PZEndName = 'End for All'; PZMuteAllName = 'Mute All'; PZHandsName = 'Lower Hands'; PZCameraName = 'Camera'; PZAudioName = 'Audio'
    MPPlayName = 'Play All'; MPPauseName = 'Pause/Resume'; MPStopName = 'Stop'
    AutoStopEnabled = $false; MidweekDay = 'Monday - Friday'; MidweekTime = ''; WeekendDay = 'Saturday - Sunday'; WeekendTime = ''
    BackupBeforeSave = $true; BackupBeforeUpgrade = $true; BackupBeforeUninstall = $true
    ShowStopwatch = $true; ShowMessages = $true; ShowTablet = $true; ShowMedia = $true; MusicDir = ''; ShowCustom = $false
    CA1Enabled = $true; CA1Label = '2nd Zoom Window to Right Screen'; CA1Type = 'Keys'; CA1Target = 'WIN+SHIFT+RIGHT'; CA1Args = 'Zoom'; CA1Dir = ''
    CA2Enabled = $true; CA2Label = '2nd Zoom Window to Left Screen'; CA2Type = 'Keys'; CA2Target = 'WIN+SHIFT+LEFT'; CA2Args = 'Zoom'; CA2Dir = ''
    CA3Enabled = $true; CA3Label = 'Custom Action 1'; CA3Type = 'Application'; CA3Target = ''; CA3Args = ''; CA3Dir = ''
    CA4Enabled = $true; CA4Label = 'Custom Action 2'; CA4Type = 'Application'; CA4Target = ''; CA4Args = ''; CA4Dir = ''
    CA5Enabled = $false; CA5Label = 'Custom Action 3'; CA5Type = 'Application'; CA5Target = ''; CA5Args = ''; CA5Dir = ''
}
# true only for a brand new installation (no settings saved yet)
$script:FreshInstall = -not (Test-Path -LiteralPath $script:SettingsFile)
function Import-AppSettings {
    $script:Cfg = [ordered]@{}
    $loaded = $null
    foreach ($k in $script:Defaults.Keys) { $script:Cfg[$k] = $script:Defaults[$k] }
    $script:Cfg.LogDir = Join-Path $script:DataDir 'Logs'
    if (Test-Path -LiteralPath $script:SettingsFile) {
        try {
            $loaded = [IO.File]::ReadAllText($script:SettingsFile, [Text.Encoding]::UTF8) | ConvertFrom-Json
            foreach ($prop in $loaded.PSObject.Properties) { if ($script:Cfg.Contains($prop.Name) -and $null -ne $prop.Value) { $script:Cfg[$prop.Name] = $prop.Value } }
            if ($loaded.ScrcpyPath -and -not $loaded.ScrcpyDir) { $script:Cfg.ScrcpyDir = Split-Path ([string]$loaded.ScrcpyPath) -Parent }
            if (-not $loaded.ConfigVersion) {
                # settings saved by 1.0: move the old default values to the new ones
                if ([string]$script:Cfg.DefaultSeconds -eq '10') { $script:Cfg.DefaultSeconds = 60 }
                if ($script:Cfg.TCShowName -eq 'Tablet Screen') { $script:Cfg.TCShowName = 'Remote Tablet' }
                if ($script:Cfg.PZRightName -eq 'Zoom to Right') { $script:Cfg.PZRightName = '2nd Screen Right' }
                if ($script:Cfg.PZLeftName -eq 'Zoom to Left') { $script:Cfg.PZLeftName = '2nd Screen Left' }
                # never switch the usage report on for somebody who already uses the program
                if ($loaded.Host -and $null -eq $loaded.UsageReport) { $script:Cfg.UsageReport = $false }
            }
        } catch {}
    }
    # "Check Screen" became the status in the bar: show it once after an upgrade
    if ($loaded -and [int]$loaded.ConfigVersion -lt 12) { $script:Cfg.TCCheckVisible = $true }
    $script:Cfg.ConfigVersion = 12
    # the meeting days are fixed: only the time is chosen
    $script:Cfg.MidweekDay = 'Monday - Friday'; $script:Cfg.WeekendDay = 'Saturday - Sunday'
    $script:Cfg.CA1Enabled = $true; $script:Cfg.CA2Enabled = $true
    foreach ($n in 3..5) { if ($script:Cfg['CA' + $n + 'Label'] -eq ('Custom Action ' + $n)) { $script:Cfg['CA' + $n + 'Label'] = 'Custom Action ' + ($n - 2) } }
    $pre = @($script:Cfg.Presets)
    while ($pre.Count -lt 3) { $pre += '' }
    $script:Cfg.Presets = @([string]$pre[0], [string]$pre[1], [string]$pre[2])
    $oldPresets = @('2 minutes remaining','Please wrap up your talk','Please pause for a moment')
    for ($i=0; $i -lt 3; $i++) { if ($script:Cfg.Presets[$i] -eq $oldPresets[$i]) { $script:Cfg.Presets[$i] = $script:Defaults.Presets[$i] } }
    if ($script:Cfg.CustomPath -and -not $script:Cfg.CA3Target) { $script:Cfg.CA3Enabled = $true; $script:Cfg.CA3Label = $(if ($script:Cfg.CustomLabel) { [string]$script:Cfg.CustomLabel } else { 'Custom Action 1' }); $script:Cfg.CA3Type = 'Application'; $script:Cfg.CA3Target = [string]$script:Cfg.CustomPath; $script:Cfg.CustomPath = '' }
}
Import-AppSettings
$script:ConfigGeneration = 0
$script:LastSuccess = [DateTime]::MinValue
$script:StartedAt = Get-Date

function Save-Settings([switch]$Backup) {
    if ($Backup -and $script:Cfg.BackupBeforeSave) {
        try { $bf = New-StageSettingsBackup $script:DataDir 'BeforeSave' $script:Scope; if ($bf) { Write-Log 'BACKUP' 'BEFORE-SAVE' (Split-Path $bf -Leaf) } }
        catch { Write-Log 'BACKUP' 'ERROR' $_.Exception.Message; Set-Status ('Backup before save failed: ' + $_.Exception.Message) 'warn' }
    }
    try {
        New-Item -ItemType Directory -Force -Path $script:DataDir | Out-Null
        $json = $script:Cfg | ConvertTo-Json -Depth 5
        [IO.File]::WriteAllText($script:SettingsFile, $json, (New-Object Text.UTF8Encoding($true)))
    } catch { Set-Status ('Settings not saved: ' + $_.Exception.Message) 'error' }
}

function Write-Log([string]$Action, [string]$Result, [string]$Details) {
    if (-not $script:Cfg.Logging) { return }
    try {
        $dir = [Environment]::ExpandEnvironmentVariables([string]$script:Cfg.LogDir)
        if (-not (Test-Path -LiteralPath $dir)) { New-Item -ItemType Directory -Force -Path $dir | Out-Null }
        $file = Join-Path $dir ('stage-' + (Get-Date -Format 'yyyyMMdd') + '.csv')
        $esc = { param($v) '"' + ([string]$v).Replace('"', '""').Replace("`r", ' ').Replace("`n", ' ') + '"' }
        $line = (& $esc (Get-Date -Format 'yyyy-MM-dd HH:mm:ss')) + ',' + (& $esc $Action) + ',' + (& $esc $Result) + ',' + (& $esc $Details) + "`r`n"
        if (-not (Test-Path -LiteralPath $file)) { $line = '"Time","Action","Result","Details"' + "`r`n" + $line }
        [IO.File]::AppendAllText($file, $line, (New-Object Text.UTF8Encoding($true)))
        # Mirror essential activity to OneDrive, but never block the dashboard on sync errors.
        try {
            $od = $env:OneDrive
            if (-not $od) { $od = $env:OneDriveConsumer }
            if (-not $od) { $od = $env:OneDriveCommercial }
            if ($od -and (Test-Path -LiteralPath $od)) {
                $odlog = Join-Path $od ('MeetingDashboard\Logs\' + $env:COMPUTERNAME)
                if (-not (Test-Path -LiteralPath $odlog)) { New-Item -ItemType Directory -Path $odlog -Force | Out-Null }
                $odfile = Join-Path $odlog ((Get-Date -Format 'yyyyMMdd') + '_MeetingDashboard.csv')
                if (-not (Test-Path -LiteralPath $odfile)) { [IO.File]::AppendAllText($odfile, '"Time","Action","Result","Details"' + "`r`n", (New-Object Text.UTF8Encoding($true))) }
                [IO.File]::AppendAllText($odfile, ((& $esc (Get-Date -Format 'yyyy-MM-dd HH:mm:ss')) + ',' + (& $esc $Action) + ',' + (& $esc $Result) + ',' + (& $esc $Details) + "`r`n"), (New-Object Text.UTF8Encoding($true)))
            }
        } catch {}
    } catch {}
}

# Custom name of a button / section; empty = the original name.
function Get-Name([string]$Key) { $v = ([string]$script:Cfg[$Key]).Trim(); if ($v) { $v } else { [string]$script:Defaults[$Key] } }
function Get-Url([string]$Key) { 'http://' + $script:Cfg.Host + ':' + $script:Cfg.Port + [string]$script:Cfg[$Key] }
function G([int]$cp) { [StageUI.Theme]::Glyph($cp) }
function P([double]$v) { [int][Math]::Round($v * $script:UiScale) }

# ---------------------------------------------------------------- background work (keeps UI responsive)
$script:Pool = [runspacefactory]::CreateRunspacePool(4, 12)
$script:Pool.Open()
$script:Jobs = New-Object System.Collections.ArrayList

function Start-Bg([string]$Code, [object[]]$ArgList, [scriptblock]$Done, $Ctx) {
    $ps = [powershell]::Create()
    $ps.RunspacePool = $script:Pool
    [void]$ps.AddScript($Code)
    if ($ArgList) { foreach ($a in $ArgList) { [void]$ps.AddArgument($a) } }
    $h = $ps.BeginInvoke()
    [void]$script:Jobs.Add([pscustomobject]@{ PS = $ps; Handle = $h; Done = $Done; Ctx = $Ctx })
}

$script:HttpFunc = @'
function Invoke-StageHttp($Url, $Method, $Body, $TimeoutMs) {
    [Net.ServicePointManager]::DefaultConnectionLimit = 32
    $r = [pscustomobject]@{ Ok = $false; Code = 0; Body = ''; Error = ''; Ms = 0 }
    $sw = [Diagnostics.Stopwatch]::StartNew()
    try {
        $req = [Net.HttpWebRequest]::Create($Url)
        $req.Method = $Method; $req.Timeout = $TimeoutMs; $req.ReadWriteTimeout = $TimeoutMs
        $req.KeepAlive = $false; $req.Proxy = $null; $req.UserAgent = 'StageTabletDashboard'
        if ($Method -eq 'POST') {
            $bytes = [Text.Encoding]::UTF8.GetBytes([string]$Body)
            $req.ContentType = 'text/plain; charset=utf-8'; $req.ContentLength = $bytes.Length
            $st = $req.GetRequestStream(); try { $st.Write($bytes, 0, $bytes.Length) } finally { $st.Close() }
        }
        $resp = $req.GetResponse()
        try {
            $r.Code = [int]$resp.StatusCode
            $rd = New-Object IO.StreamReader($resp.GetResponseStream(), [Text.Encoding]::UTF8)
            $r.Body = $rd.ReadToEnd(); $rd.Close()
        } finally { $resp.Close() }
        $r.Ok = ($r.Code -ge 200 -and $r.Code -lt 300)
    } catch {
        $ex = $_.Exception
        while ($ex.InnerException) { $ex = $ex.InnerException }
        $r.Error = $ex.Message
    }
    $r.Ms = $sw.ElapsedMilliseconds
    $r
}
'@
$script:CmdCode = 'param($Url, $Method, $Body, $TimeoutMs)' + "`n" + $script:HttpFunc + "`nInvoke-StageHttp `$Url `$Method `$Body `$TimeoutMs"
$script:PollCode = 'param($Url, $TimeoutMs)' + "`n" + $script:HttpFunc + "`nInvoke-StageHttp `$Url 'GET' `$null `$TimeoutMs"
$script:TcpCode = 'param($HostName, $Port, $Url, $TimeoutMs)' + "`n" + $script:HttpFunc + @'

$t = [pscustomobject]@{ Tcp = $false; TcpMs = 0; Http = $null; Error = '' }
$sw = [Diagnostics.Stopwatch]::StartNew()
try {
    $c = New-Object Net.Sockets.TcpClient
    $ar = $c.BeginConnect($HostName, [int]$Port, $null, $null)
    if ($ar.AsyncWaitHandle.WaitOne(2500)) { $c.EndConnect($ar); $t.Tcp = $true }
    $c.Close()
} catch { $t.Error = $_.Exception.Message }
$t.TcpMs = $sw.ElapsedMilliseconds
if ($t.Tcp) { $t.Http = Invoke-StageHttp $Url 'GET' $null $TimeoutMs }
$t
'@
$script:ProcCode = @'
param([string]$Exe, [string]$Arguments, [string]$WorkDir, [int]$TimeoutMs)
$r = [pscustomobject]@{ Ok = $false; Output = ''; Code = -1 }
try {
    if (-not (Test-Path -LiteralPath $Exe)) { $r.Output = 'Not found: ' + $Exe; return $r }
    if ($Exe -like '*adb.exe') {
        # start the adb server without redirection (it would keep our pipes open)
        $si = New-Object Diagnostics.ProcessStartInfo($Exe, 'start-server')
        $si.CreateNoWindow = $true; $si.UseShellExecute = $false; $si.WorkingDirectory = $WorkDir
        $sp = [Diagnostics.Process]::Start($si); [void]$sp.WaitForExit(10000)
    }
    $psi = New-Object Diagnostics.ProcessStartInfo($Exe, $Arguments)
    $psi.WorkingDirectory = $WorkDir; $psi.UseShellExecute = $false; $psi.CreateNoWindow = $true
    $psi.RedirectStandardOutput = $true; $psi.RedirectStandardError = $true
    $p = [Diagnostics.Process]::Start($psi)
    $o = $p.StandardOutput.ReadToEndAsync(); $e = $p.StandardError.ReadToEndAsync()
    if (-not $p.WaitForExit($TimeoutMs)) { try { $p.Kill() } catch {}; $r.Output = 'Timeout'; return $r }
    $txt = ''
    if ($o.Wait(2000)) { $txt += $o.Result }
    if ($e.Wait(2000)) { $txt += $e.Result }
    $r.Output = $txt.Trim(); $r.Code = $p.ExitCode; $r.Ok = ($p.ExitCode -eq 0)
} catch { $r.Output = $_.Exception.Message }
$r
'@
$script:ScriptCode = @'
param([string]$ScriptPath, [hashtable]$Params)
$r = [pscustomobject]@{ Ok = $false; Output = '' }
try {
    $lines = New-Object System.Collections.Generic.List[string]
    try { & $ScriptPath @Params 2>&1 | ForEach-Object { $lines.Add([string]$_) } } catch { $lines.Add('ERROR: ' + $_.Exception.Message) }
    $r.Output = ($lines -join "`r`n")
    $r.Ok = ($r.Output -match '(?m)^OK\s*$')
} catch { $r.Output = $_.Exception.Message }
$r
'@
$script:ZoomProbeCode = @'
param([long]$Hwnd)
$r = [pscustomobject]@{ Muted = $null; VideoOn = $null; Error = '' }
try {
    Add-Type -AssemblyName UIAutomationClient, UIAutomationTypes
    $A = [System.Windows.Automation.AutomationElement]
    $root = $A::FromHandle([IntPtr]$Hwnd)
    $cond = New-Object System.Windows.Automation.PropertyCondition($A::ControlTypeProperty, [System.Windows.Automation.ControlType]::Button)
    foreach ($el in $root.FindAll([System.Windows.Automation.TreeScope]::Descendants, $cond)) {
        $n = [string]$el.Current.Name
        if ($n -match '(?i)\ball\b|everyone') { continue }
        if ($n -match '(?i)^unmute') { $r.Muted = $true } elseif ($n -match '(?i)^mute' -and $null -eq $r.Muted) { $r.Muted = $false }
        if ($n -match '(?i)^start (my )?video') { $r.VideoOn = $false } elseif ($n -match '(?i)^stop (my )?video') { $r.VideoOn = $true }
    }
} catch { $r.Error = $_.Exception.Message }
$r
'@
$script:ZoomClickCode = @'
param([int[]]$Ids, [string]$Pattern, [int]$Tries)
$r = [pscustomobject]@{ Ok = $false; Name = ''; Error = '' }
try {
    Add-Type -AssemblyName UIAutomationClient, UIAutomationTypes
    $A = [System.Windows.Automation.AutomationElement]
    $btnCond = New-Object System.Windows.Automation.PropertyCondition($A::ControlTypeProperty, [System.Windows.Automation.ControlType]::Button)
    for ($i = 0; $i -lt $Tries -and -not $r.Ok; $i++) {
        Start-Sleep -Milliseconds 250
        foreach ($id in $Ids) {
            $pc = New-Object System.Windows.Automation.PropertyCondition($A::ProcessIdProperty, $id)
            foreach ($w in $A::RootElement.FindAll([System.Windows.Automation.TreeScope]::Children, $pc)) {
                foreach ($b in $w.FindAll([System.Windows.Automation.TreeScope]::Descendants, $btnCond)) {
                    $n = [string]$b.Current.Name
                    if ($n -match $Pattern) {
                        $ip = $null
                        if ($b.TryGetCurrentPattern([System.Windows.Automation.InvokePattern]::Pattern, [ref]$ip)) { $ip.Invoke(); $r.Ok = $true; $r.Name = $n; break }
                    }
                }
                if ($r.Ok) { break }
            }
            if ($r.Ok) { break }
        }
    }
} catch { $r.Error = $_.Exception.Message }
$r
'@

# ---------------------------------------------------------------- UI helpers
$Thm = [StageUI.Theme]
function Place($c, $x, $y, $w, $h) { $c.SetBounds((P $x), (P $y), (P $w), (P $h)) }
function New-Card($parent, [string]$title, [int]$icon, $c1, $c2, $x, $y, $w, $h) {
    $p = New-Object StageUI.RoundPanel
    $p.Title = $title
    if ($icon) { $p.Icon = G $icon }
    $p.Color1 = $c1; $p.Color2 = $c2
    if (-not $title) { $p.HeaderHeight = 0 }
    Place $p $x $y $w $h
    $parent.Controls.Add($p)
    $p
}
function New-Btn($parent, [string]$text, [int]$icon, [string]$kind, $color, $x, $y, $w, $h, [scriptblock]$onClick) {
    $b = New-Object StageUI.GlowButton
    $b.Text = $text
    if ($icon) { $b.Icon = G $icon }
    $b.Kind = [StageUI.BtnKind]$kind
    $b.BaseColor = $color
    Place $b $x $y $w $h
    if ($onClick) { $b.Add_Click($onClick) }
    $parent.Controls.Add($b)
    $b
}
function New-Label($parent, [string]$text, $x, $y, $w, $h, [float]$size = 9.5, [string]$style = 'Regular', $color = $null, [string]$align = 'MiddleLeft') {
    $l = New-Object Windows.Forms.Label
    $l.AutoSize = $false; $l.BackColor = [Drawing.Color]::Transparent
    $l.Text = $text; $l.TextAlign = $align
    $l.Font = $Thm::F('Segoe UI', $size, [Drawing.FontStyle]$style)
    if ($color) { $l.ForeColor = $color } else { $l.ForeColor = $Thm::Text }
    Place $l $x $y $w $h
    $parent.Controls.Add($l)
    $l
}
function New-IconLabel($parent, [int]$icon, $x, $y, $w, $h, [float]$size, $color) {
    $l = New-Object Windows.Forms.Label
    $l.AutoSize = $false; $l.BackColor = [Drawing.Color]::Transparent; $l.TextAlign = 'MiddleCenter'
    $l.Text = (G $icon); $l.Font = $Thm::IconFont($size); $l.ForeColor = $color
    Place $l $x $y $w $h
    $parent.Controls.Add($l)
    $l
}
function New-Text($parent, [string]$value, $x, $y, $w, $h, [bool]$multi = $false) {
    $t = New-Object Windows.Forms.TextBox
    $t.Font = $Thm::F('Segoe UI', 10, [Drawing.FontStyle]::Regular)
    $t.BorderStyle = 'FixedSingle'
    if ($multi) { $t.Multiline = $true; $t.ScrollBars = 'Vertical'; $t.AcceptsReturn = $true }
    $t.Text = $value
    Place $t $x $y $w $h
    $parent.Controls.Add($t)
    $t
}
function New-Line($parent, $x, $y, $w) {
    $l = New-Object Windows.Forms.Label
    $l.BackColor = [Drawing.Color]::FromArgb(224, 231, 242)
    $l.SetBounds((P $x), (P $y), (P $w), 1)
    $parent.Controls.Add($l)
}

$script:StatusLabel = $null
function Set-Status([string]$Text, [string]$Kind = 'info') {
    if (-not $script:StatusLabel) { return }
    $script:StatusLabel.Text = (Get-Date -Format 'HH:mm:ss') + '   ' + $Text
    switch ($Kind) {
        'error' { $script:StatusLabel.ForeColor = $Thm::Red }
        'ok' { $script:StatusLabel.ForeColor = $Thm::Green }
        'warn' { $script:StatusLabel.ForeColor = $Thm::Orange }
        default { $script:StatusLabel.ForeColor = $Thm::Muted }
    }
}

# ---------------------------------------------------------------- tablet commands
$script:PendingHide = 0
$script:PendingCommands = 0
$script:PollNow = $false
function Invoke-Tablet([string]$PathKey, $Body, $Button, [scriptblock]$After, [scriptblock]$Failed) {
    $url = Get-Url $PathKey
    $method = 'GET'
    if ($null -ne $Body) { $method = 'POST' }
    Set-Status ('Sending ' + $script:Cfg[$PathKey] + ' ...')
    $ctx = @{ Button = $Button; Path = [string]$script:Cfg[$PathKey]; Body = $Body; After = $After; Failed = $Failed }
    $script:PendingCommands++
    Start-Bg $script:CmdCode @($url, $method, $Body, [int]$script:Cfg.Timeout) {
        param($r, $ctx)
        $script:PendingCommands = [Math]::Max(0, $script:PendingCommands - 1)
        $ok = ($null -ne $r -and $r.Ok)
        if ($ctx.Button) { $ctx.Button.Flash($ok) }
        if ($ok) {
            Set-Status ('OK  ' + $ctx.Path + '  (' + $r.Ms + ' ms)') 'ok'
            Write-Log $ctx.Path 'OK' ([string]$ctx.Body)
            if ($ctx.After) { & $ctx.After $r }
        } else {
            $err = 'no response'
            if ($r) { $err = $r.Error; if ($r.Code) { $err = 'HTTP ' + $r.Code } }
            if (-not $err) { $err = 'no response' }
            Set-Status ('FAILED  ' + $ctx.Path + '  ' + $err) 'error'
            Write-Log $ctx.Path 'ERROR' $err
            if ($ctx.Failed) { & $ctx.Failed $err }
        }
        if ($ctx.Path -match 'stopwatch|screen') { $script:PollNow = $true; $script:LastPoll = [DateTime]::MinValue }
    } $ctx
}

# ---------------------------------------------------------------- stopwatch / connection state
$script:SwSec = -1; $script:SwState = 'unknown'; $script:SwSync = [DateTime]::UtcNow; $script:Fails = 0
$script:PollBusy = $false; $script:ScreenPollBusy = $false; $script:LastPoll = [DateTime]::MinValue; $script:LastScreenPoll = [DateTime]::MinValue; $script:PollGeneration = -1

function Parse-Elapsed([string]$t) {
    if (-not $t) { return -1 }
    $sec = 0
    foreach ($part in $t.Trim().Split(':')) {
        $n = 0
        if (-not [int]::TryParse($part, [ref]$n)) { return -1 }
        $sec = $sec * 60 + $n
    }
    return $sec
}
function Format-Elapsed([int]$sec) {
    if ($sec -lt 0) { return '--:--' }
    $h = [int][Math]::Floor($sec / 3600); $m = [int][Math]::Floor(($sec % 3600) / 60); $s2 = $sec % 60
    if ($h -gt 0) { return ('{0}:{1:00}:{2:00}' -f $h, $m, $s2) }
    return ('{0:00}:{1:00}' -f $m, $s2)
}
function Set-SwPill([string]$state) {
    $p = $script:UI.SwPill
    switch ($state) {
        'running' { $p.SetState([Drawing.Color]::FromArgb(214, 245, 224), [Drawing.Color]::FromArgb(18, 120, 56), $Thm::Green, 'Running', ''); $p.Icon = G 0x25B6 }
        'paused' { $p.SetState([Drawing.Color]::FromArgb(255, 236, 214), [Drawing.Color]::FromArgb(170, 84, 0), $Thm::Orange, 'Paused', ''); $p.Icon = G 0x23F8 }
        'stopped' { $p.SetState([Drawing.Color]::FromArgb(232, 236, 243), [Drawing.Color]::FromArgb(70, 82, 104), $Thm::Gray, 'Stopped', ''); $p.Icon = G 0x23F9 }
        default { $p.SetState([Drawing.Color]::FromArgb(236, 238, 242), [Drawing.Color]::FromArgb(110, 118, 132), $Thm::Gray, 'Unknown', ''); $p.Icon = '' }
    }
}
function Set-Connection([string]$state, [string]$detail) {
    $p = $script:UI.Conn
    $sub = $script:Cfg.Host + ':' + $script:Cfg.Port
    switch ($state) {
        'ok' { $p.SetState([Drawing.Color]::FromArgb(214, 245, 224), [Drawing.Color]::FromArgb(18, 120, 56), $Thm::Green, 'Connected', $sub) }
        'checking' { $p.SetState([Drawing.Color]::FromArgb(255, 241, 214), [Drawing.Color]::FromArgb(160, 92, 0), $Thm::Orange, 'Checking...', $sub) }
        default { $p.SetState([Drawing.Color]::FromArgb(253, 222, 222), [Drawing.Color]::FromArgb(170, 30, 36), $Thm::Red, 'Offline', $sub) }
    }
}
# ---------------------------------------------------------------- tablet header: battery, charging, screen
$script:ScreenCheckBusy = $false; $script:BatteryBusy = $false
$script:ScreenState = 'unknown'; $script:Battery = -1; $script:Charging = -1
$script:LastBattery = [DateTime]::MinValue; $script:ScreenDue = $null
function Set-ScreenTag([string]$state) {
    $t = $script:UI.ScrTag
    if (-not $t) { return }
    switch ($state) {
        'on'       { $t.SetState($Thm::Green, 'Screen ON') }
        'off'      { $t.SetState($Thm::Red, 'Screen OFF') }
        'checking' { $t.SetState($Thm::Orange, 'Checking...') }
        default    { $t.SetState($Thm::Gray, [string][char]0x2014) }
    }
}
function Get-ScreenStateFromBody([string]$body) {
    if (-not $body) { return '' }
    $d = $null
    try { $d = $body | ConvertFrom-Json } catch {}
    if ($d) {
        foreach ($k in @('screen', 'status', 'state')) {
            $v = $null
            try { $v = [string]$d.$k } catch {}
            if ($v) { $v = $v.Trim().ToLowerInvariant(); if ($v -match '^(on|true|1|awake|unlocked)$') { return 'on' }; if ($v -match '^(off|false|0|asleep|locked)$') { return 'off' } }
        }
    }
    $t = $body.Trim().ToLowerInvariant()
    if ($t -match '\boff(ok)?\b') { return 'off' }
    if ($t -match '\bon(ok)?\b') { return 'on' }
    return ''
}
# $manual = the refresh button or a click on the status: then the result is also shown in the status bar
function Check-Screen([bool]$manual) {
    if ($script:ScreenCheckBusy -or -not $script:Cfg.TCCheckVisible) { return }
    $script:ScreenCheckBusy = $true
    $script:LastScreenPoll = [DateTime]::UtcNow; $script:ScreenDue = $null
    if ($manual) { Set-ScreenTag 'checking' }
    Start-Bg $script:PollCode @((Get-Url 'ScreenStatusPath'), [int]$script:Cfg.Timeout) {
        param($r, $ctx)
        $script:ScreenCheckBusy = $false
        if ($ctx.Generation -ne $script:ConfigGeneration) { return }
        $state = ''
        if ($r -and $r.Ok) { $state = Get-ScreenStateFromBody ([string]$r.Body) }
        if (-not $state) { $state = 'unknown' }
        $changed = ($state -ne $script:ScreenState)
        $script:ScreenState = $state
        Set-ScreenTag $state
        $err = ''
        if ($state -eq 'unknown') { $err = Get-ReplyError $r }
        if ($script:Tips) { $script:Tips.SetToolTip($script:UI.ScrTag, ('Last check ' + (Get-Date -Format 'HH:mm') + $(if ($err) { ' - ' + $err } else { '' }) + "`r`nClick to check now.")) }
        if ($changed) { Write-Log 'SCREEN' $state.ToUpperInvariant() $err }
        if ($ctx.Manual) {
            if ($err) { Set-Status ('Screen status unknown - ' + $err) 'error' }
            else { Set-Status ('Screen ' + $state.ToUpperInvariant()) 'ok' }
        }
    } @{ Manual = $manual; Generation = $script:ConfigGeneration }
}
function Get-ReplyError($r) {
    $err = 'no response'
    if ($r) {
        if ($r.Ok) { $err = 'unexpected reply: ' + ([string]$r.Body).Trim() }
        elseif ($r.Code) { $err = 'HTTP ' + $r.Code }
        elseif ($r.Error) { $err = $r.Error }
    }
    if ($err.Length -gt 90) { $err = $err.Substring(0, 87) + '...' }
    return $err
}
# Battery replies: "47", "47%", "47OK". Returns -1 when the reply is something else.
function Get-BatteryFromBody([string]$body) {
    if ($body -match '^\s*(\d{1,3})\s*%?\s*(ok)?\s*$') { $n = [int]$Matches[1]; if ($n -le 100) { return $n } }
    return -1
}
# Charging replies: on / off (also Charging, Discharging, Full, with or without OK). -1 = unknown.
function Get-ChargingFromBody([string]$body) {
    $t = ([string]$body).Trim().ToLowerInvariant() -replace '\s*ok$', ''
    if ($t -match '^(off|discharging|not[ _]?charging)$') { return 0 }
    if ($t -match '^(on|charging|full)$') { return 1 }
    return -1
}
function Set-BatteryTag {
    $t = $script:UI.BattTag
    if (-not $t) { return }
    $t.SetState($script:Battery, $script:Charging)
}
function Check-Battery([bool]$manual) {
    if ($script:BatteryBusy -or -not $script:Cfg.TCBatteryVisible) { return }
    $script:BatteryBusy = $true
    $script:LastBattery = [DateTime]::UtcNow
    Start-Bg $script:PollCode @((Get-Url 'BatteryPath'), [int]$script:Cfg.Timeout) {
        param($r, $ctx)
        if ($ctx.Generation -ne $script:ConfigGeneration) { $script:BatteryBusy = $false; return }
        $level = -1
        if ($r -and $r.Ok) { $level = Get-BatteryFromBody ([string]$r.Body) }
        $err = ''
        if ($level -lt 0) { $err = Get-ReplyError $r }
        if ($script:Tips) { $script:Tips.SetToolTip($script:UI.BattTag, ('Tablet battery - last check ' + (Get-Date -Format 'HH:mm') + $(if ($err) { ' - ' + $err } else { '' }))) }
        if ($level -lt 0) {
            if ($script:Battery -ge 0) { Write-Log 'BATTERY' 'UNKNOWN' $err }
            $script:Battery = -1; $script:Charging = -1; $script:BatteryBusy = $false
            Set-BatteryTag
            if ($ctx.Manual) { Set-Status ('Battery unknown - ' + $err) 'error' }
            return
        }
        $script:Battery = $level
        $ctx.Level = $level
        if (-not $script:Cfg.TCChargeVisible) {
            $script:Charging = -1; $script:BatteryBusy = $false
            Set-BatteryTag
            if ($ctx.Manual) { Set-Status ('Tablet battery ' + $level + '%') 'ok' }
            return
        }
        # charging is asked after the battery, so the tablet gets one request at a time
        Start-Bg $script:PollCode @((Get-Url 'ChargingPath'), [int]$script:Cfg.Timeout) {
            param($r, $ctx)
            $script:BatteryBusy = $false
            if ($ctx.Generation -ne $script:ConfigGeneration) { return }
            $ch = -1
            if ($r -and $r.Ok) { $ch = Get-ChargingFromBody ([string]$r.Body) }
            $wasWarning = $script:UI.BattTag.Warning
            $script:Charging = $ch
            Set-BatteryTag
            if ($script:UI.BattTag.Warning -and -not $wasWarning) { Write-Log 'BATTERY' 'LOW' ([string]$ctx.Level + '% not charging') }
            if ($ctx.Manual) { Set-Status ('Tablet battery ' + $ctx.Level + '%' + $(if ($ch -eq 1) { ', charging' } elseif ($ch -eq 0) { ', not charging' } else { '' })) 'ok' }
        } $ctx
    } @{ Manual = $manual; Generation = $script:ConfigGeneration; Level = -1 }
}
# Called every second: battery every 2 minutes (30 s while "please charge" shows), screen every 5 minutes.
function Step-TabletChecks {
    if (-not $script:Cfg.SecTabletVisible) { return }
    $now = [DateTime]::UtcNow
    $every = $(if ($script:UI.BattTag.Warning) { 30 } else { 120 })
    if (($now - $script:LastBattery).TotalSeconds -ge $every) { Check-Battery $false }
    if (($now - $script:LastScreenPoll).TotalSeconds -ge 300 -or ($null -ne $script:ScreenDue -and $now -ge $script:ScreenDue)) { Check-Screen $false }
}
function Reset-TabletChecks {
    $script:ScreenState = 'unknown'; $script:Battery = -1; $script:Charging = -1
    $script:ScreenCheckBusy = $false; $script:BatteryBusy = $false
    $script:LastBattery = [DateTime]::MinValue; $script:LastScreenPoll = [DateTime]::MinValue
    Set-ScreenTag 'unknown'; Set-BatteryTag
}

# ---------------------------------------------------------------- "read" confirmation of a speaker message
# The tablet answers MsgStatusPath with "read" or "unread".
$script:ReadGen = 0; $script:ReadState = ''; $script:ReadBusy = $false; $script:ReadFails = 0
$script:ReadLast = [DateTime]::MinValue; $script:ReadStarted = [DateTime]::MinValue
function Update-ReadTag {
    $t = $script:UI.ReadTag
    if (-not $t) { return }
    if ($script:ReadState -eq 'unread') { $t.Icon = G 0x231B; $t.SetState($Thm::Orange, 'Not read yet') }
    elseif ($script:ReadState -like 'read *') { $t.Icon = G 0x2714; $t.SetState($Thm::Green, ('Read ' + $script:ReadState.Substring(5))) }
    $t.Blink = ($script:ReadState -eq 'unread')
    $t.Visible = ([bool]$script:ReadState -and $script:Cfg.MSGStatusVisible)
}
function Clear-ReadWatch { $script:ReadGen++; $script:ReadState = ''; $script:ReadBusy = $false; Update-ReadTag }
function Start-ReadWatch {
    if (-not $script:Cfg.MSGStatusVisible) { return }
    $script:ReadGen++; $script:ReadState = 'unread'; $script:ReadBusy = $false; $script:ReadFails = 0
    $script:ReadStarted = [DateTime]::UtcNow; $script:ReadLast = [DateTime]::UtcNow
    Update-ReadTag
}
# $final = the message is being hidden: ask once more, then stop asking.
function Check-Read([bool]$final) {
    if ($script:ReadState -ne 'unread') { return }
    if ($script:ReadBusy -and -not $final) { return }
    if ($final) { $script:ReadGen++ }
    $script:ReadBusy = $true; $script:ReadLast = [DateTime]::UtcNow
    Start-Bg $script:PollCode @((Get-Url 'MsgStatusPath'), [int]$script:Cfg.Timeout) {
        param($r, $ctx)
        if ($ctx.Gen -ne $script:ReadGen) { return }
        $script:ReadBusy = $false
        $reply = ''
        if ($r -and $r.Ok) { $reply = ([string]$r.Body).Trim().ToLowerInvariant() }
        if ($reply -match '^read') {
            $script:ReadState = 'read ' + (Get-Date -Format 'HH:mm')
            Write-Log 'MESSAGE' 'READ' ''
        } elseif ($ctx.Final) { $script:ReadState = '' }
        elseif ($reply -match '^unread') { $script:ReadFails = 0 }
        else {
            # no /msgstatus macro on the tablet: give up quietly
            $script:ReadFails++
            if ($script:ReadFails -ge 3) { $script:ReadState = ''; Write-Log 'MESSAGE' 'NO-STATUS' (Get-ReplyError $r) }
        }
        Update-ReadTag
    } @{ Gen = $script:ReadGen; Final = $final }
}
function Step-ReadWatch {
    if ($script:ReadState -ne 'unread') { return }
    $now = [DateTime]::UtcNow
    if (($now - $script:ReadStarted).TotalMinutes -ge 30) { Clear-ReadWatch; return }
    if (($now - $script:ReadLast).TotalSeconds -ge 3) { Check-Read $false }
}

function Set-TestResult([string]$state, [string]$sub) {
    $p = $script:UI.TestResult
    if (-not $p) { return }
    switch ($state) {
        'ok'      { $p.Icon = G 0x2714; $p.SetState([Drawing.Color]::FromArgb(214, 245, 224), [Drawing.Color]::FromArgb(18, 120, 56), $Thm::Green, 'Succeeded', $sub) }
        'warn'    { $p.Icon = G 0x26A0; $p.SetState([Drawing.Color]::FromArgb(255, 236, 214), [Drawing.Color]::FromArgb(170, 84, 0), $Thm::Orange, 'Partial', $sub) }
        'fail'    { $p.Icon = G 0x2716; $p.SetState([Drawing.Color]::FromArgb(253, 222, 222), [Drawing.Color]::FromArgb(170, 30, 36), $Thm::Red, 'Failed', $sub) }
        'testing' { $p.Icon = ''; $p.SetState([Drawing.Color]::FromArgb(255, 241, 214), [Drawing.Color]::FromArgb(160, 92, 0), $Thm::Orange, 'Testing...', $sub) }
        default   { $p.Icon = ''; $p.SetState([Drawing.Color]::FromArgb(236, 238, 242), [Drawing.Color]::FromArgb(110, 118, 132), $Thm::Gray, 'Not tested', '') }
    }
}

$script:PollBusy = $false
$script:ScreenPollBusy = $false
$script:LastScreenPoll = [DateTime]::MinValue
$script:OnPoll = {
    param($sw,$ctx)
    if ($ctx -ne $script:ConfigGeneration) { return }
    $script:PollBusy = $false
    if ($sw -and $sw.Ok) {
        $data = $null
        try { $data = $sw.Body | ConvertFrom-Json } catch {}
        if ($data -and $data.status -and $data.elapsed) {
            $script:Fails = 0; $script:LastSuccess = Get-Date
            $script:SwState = ([string]$data.status).Trim().ToLowerInvariant()
            $script:SwSec = Parse-Elapsed ([string]$data.elapsed)
            $script:SwSync = [DateTime]::UtcNow
            $script:UI.Clock.Text = Format-Elapsed $script:SwSec
            $script:UI.Clock.Dim = $false
            Set-SwPill $script:SwState
            Set-Connection 'ok' ''
        }
    } else {
        $script:Fails++
        # A stopwatch timeout is not proof that the tablet is offline.
        if ($script:LastSuccess -eq [DateTime]::MinValue) { Set-Connection 'checking' '' }
        Write-Log 'POLL' 'STALE' 'Stopwatch status did not respond'
    }
}
function Start-Poll {
    if ($script:PollBusy) { return }
    $script:PollBusy = $true
    $script:LastPoll = [DateTime]::UtcNow
    if ($script:PendingCommands -gt 0) { $script:PollBusy = $false; return }
    Start-Bg $script:PollCode @((Get-Url 'StopwatchStatusPath'), [int]$script:Cfg.Timeout) $script:OnPoll $script:ConfigGeneration
}
# ---------------------------------------------------------------- PC Zoom
$script:Zoom = @{ Muted = $null; VideoOn = $null; MuteAll = $null; Found = $false; ProbeBusy = $false; LastProbe = [DateTime]::MinValue }
function Update-ZoomLeds {
    $u = $script:UI
    $u.ZStart.Led = $(if ($script:Zoom.Found) { 1 } else { 3 })
    $u.ZMuteAll.Led = $(if ($null -eq $script:Zoom.MuteAll) { 3 } elseif ($script:Zoom.MuteAll) { 2 } else { 1 })
    $u.ZCamera.Led = $(if ($null -eq $script:Zoom.VideoOn) { 3 } elseif ($script:Zoom.VideoOn) { 1 } else { 2 })
    $u.ZAudio.Led = $(if ($null -eq $script:Zoom.Muted) { 3 } elseif ($script:Zoom.Muted) { 2 } else { 1 })
}
function Start-ZoomProbe {
    if ($script:Zoom.ProbeBusy -or -not $script:Cfg.PcZoomEnabled) { return }
    $h = [StageUI.ZoomWin]::FindMeeting()
    $script:Zoom.LastProbe = [DateTime]::UtcNow
    $script:Zoom.Found = ($h -ne [IntPtr]::Zero)
    if (-not $script:Zoom.Found) { $script:Zoom.Muted = $null; $script:Zoom.VideoOn = $null; Update-ZoomLeds; return }
    $script:Zoom.ProbeBusy = $true
    Start-Bg $script:ZoomProbeCode @($h.ToInt64()) {
        param($r, $ctx)
        $script:Zoom.ProbeBusy = $false
        if ($r) {
            if ($null -ne $r.Muted) { $script:Zoom.Muted = [bool]$r.Muted }
            if ($null -ne $r.VideoOn) { $script:Zoom.VideoOn = [bool]$r.VideoOn }
        }
        Update-ZoomLeds
    } $null
}
function Send-ZoomKeys([string]$Keys, $Button) {
    if (-not $Keys) { $Button.Flash($false); Set-Status 'No shortcut configured (Settings > PC Zoom).' 'warn'; return $false }
    if ($script:Cfg.PcZoomGlobalKeys) {
        [StageUI.ZoomWin]::SendGlobal($Keys); $Button.Flash($true); return $true
    }
    $h = [StageUI.ZoomWin]::FindMeeting()
    if ($h -eq [IntPtr]::Zero) { $Button.Flash($false); Set-Status 'Zoom meeting window not found on this PC.' 'error'; return $false }
    $ok = [StageUI.ZoomWin]::SendTo($h, $Keys, $script:Form.Handle)
    $Button.Flash($ok)
    if (-not $ok) { Set-Status 'Windows blocked switching to Zoom. Enable Zoom global shortcuts (see Settings > PC Zoom).' 'warn' }
    return $ok
}
function Invoke-ZoomButton([string]$Pattern, [string]$Label, $Button, [bool]$OpenPanel) {
    $ids = [StageUI.ZoomWin]::ZoomPids()
    if ($ids.Count -eq 0) { $Button.Flash($false); Set-Status 'Zoom is not running.' 'error'; return }
    Set-Status ('Zoom: looking for "' + $Label + '" ...')
    Start-Bg $script:ZoomClickCode @($ids, $Pattern, 10) {
        param($r, $ctx)
        if ($r -and $r.Ok) { $ctx.Button.Flash($true); Set-Status ('Zoom: ' + $r.Name) 'ok'; Write-Log 'PCZOOM' 'OK' $r.Name }
        elseif ($ctx.OpenPanel) {
            $ctx.OpenPanel = $false
            if (Send-ZoomKeys '%u' $ctx.Button) {
                Start-Bg $script:ZoomClickCode @([StageUI.ZoomWin]::ZoomPids(), $ctx.Pattern, 8) $script:ZoomClickDone $ctx
            }
        } else {
            $ctx.Button.FlashWith($Thm::Orange)
            Set-Status ('Zoom: "' + $ctx.Label + '" not found - finish it in the Zoom window.') 'warn'
            Write-Log 'PCZOOM' 'NOTFOUND' $ctx.Label
        }
    } @{ Button = $Button; Pattern = $Pattern; Label = $Label; OpenPanel = $OpenPanel }
}
$script:ZoomClickDone = {
    param($r, $ctx)
    if ($r -and $r.Ok) { $ctx.Button.Flash($true); Set-Status ('Zoom: ' + $r.Name) 'ok' }
    else { $ctx.Button.FlashWith($Thm::Orange); Set-Status ('Zoom: "' + $ctx.Label + '" not found (host only / no raised hands?).') 'warn' }
}
function Get-ZoomLaunchUrl([string]$link) {
    if ($link -match '^https?://([a-z0-9-]+\.)?zoom\.us/(j|w)/(\d+)(\?pwd=([^&#]+))?') {
        $u = 'zoommtg://zoom.us/join?action=join&confno=' + $Matches[3]
        if ($Matches[5]) { $u += '&pwd=' + $Matches[5] }
        return $u
    }
    return $link
}

# ================================================================ MAIN WINDOW (v1.1.7 - rebuilt to match the approved layout)
$script:UI = @{}
$U = $script:UI
$form = New-Object StageUI.StageForm
$script:Form = $form
function Set-FormTitle {
    $name = ([string]$script:Cfg.Congregation).Trim()
    $t = $(if ($name) { 'Meeting Dashboard ' + [char]0x2014 + ' ' + $name } else { 'Meeting Dashboard v' + $script:StageVersion })
    $script:Form.Text = $t + $(if ($script:Scope -eq 'All') { '  (All users)' } else { '' })
}
Set-FormTitle
$form.ClientSize = New-Object Drawing.Size((P 520), (P 760))
$form.FormBorderStyle = 'FixedSingle'; $form.MaximizeBox = $false; $form.StartPosition = 'CenterScreen'
$form.KeyPreview = $true
if (Test-Path -LiteralPath $script:IconPath) { $form.Icon = New-Object Drawing.Icon($script:IconPath) }
$tips = New-Object Windows.Forms.ToolTip
$script:Tips = $tips

# ---- header: logo + version (About) | Info | Logs | Settings
$ver = New-Btn $form ('v' + $script:StageVersion + ' · About') 0 'Filled' $Thm::Blue 48 5 112 34 { Show-About }
$ver.TextSize = 9; $ver.Radius = 17
$pngPath = Join-Path $PSScriptRoot 'StageTablet.png'
$script:LogoImage = $null
if (Test-Path -LiteralPath $pngPath) { $script:LogoImage = [Drawing.Image]::FromFile($pngPath)
    $logo = New-Object Windows.Forms.PictureBox
    $logo.SizeMode = 'Zoom'; $logo.BackColor = [Drawing.Color]::Transparent; $logo.Image = $script:LogoImage; $logo.Cursor = [Windows.Forms.Cursors]::Hand
    Place $logo 10 6 32 32; $form.Controls.Add($logo)
    $logo.Add_Click({ Show-About })
}
$U.Version = $ver
$tips.SetToolTip($ver, 'About, updates, feedback')
$U.Help = New-Btn $form 'Info' 0x2139 'Light' $Thm::Blue 170 6 80 30 { Show-Help }
$U.Help.IconSize = 14; $U.Help.TextSize = 9.5
$U.Logs = New-Btn $form 'Logs' 0x1F4C2 'Light' $Thm::Orange 256 6 84 30 { Open-Logs }
$U.Logs.IconSize = 12; $U.Logs.TextSize = 9.5
$U.Power = New-Btn $form '' 0 'Filled' $Thm::Red 473 5 33 34 { $script:Form.Close() }
$U.Power.Power = $true
$tips.SetToolTip($U.Power, 'Close Meeting Dashboard')
$U.Gear = New-Btn $form 'Settings' 0x2699 'Light' $Thm::Blue 346 6 118 30 { if (((Get-Date) - $script:GearRight).TotalMilliseconds -lt 800) { return }; Open-Settings 'General' }
$script:GearRight = [DateTime]::MinValue
$U.Gear.Add_MouseDown({ if ($_.Button -eq [Windows.Forms.MouseButtons]::Right) { $script:GearRight = Get-Date } })
$U.Gear.IconSize = 12; $U.Gear.TextSize = 9.5
$tips.SetToolTip($U.Gear, 'Settings (right-click: Advanced, Backup & Restore)')

# ---- connection row: status | Test Connection | result
$U.Conn = New-Object StageUI.Pill
$U.Conn.Icon = G 0x1F4F6
Place $U.Conn 10 40 186 40
$form.Controls.Add($U.Conn)
$U.Test = New-Btn $form 'Test Connection' 0x1F4F6 'Light' $Thm::Teal 202 44 138 32 { Test-Tablet $this $null }
$U.Test.IconSize = 11; $U.Test.TextSize = 8.5
$U.TestResult = New-Object StageUI.Pill
Place $U.TestResult 346 40 164 40
$form.Controls.Add($U.TestResult)

# ---- STOPWATCH
$c = New-Card $form 'Stopwatch' 0x23F1 $Thm::Purple ([Drawing.Color]::FromArgb(84, 40, 180)) 10 112 500 144
$U.SwCard = $c
$U.Clock = New-Object StageUI.BigClock
$U.Clock.Text = '--:--'; $U.Clock.Dim = $true
Place $U.Clock 12 44 196 50; $c.Controls.Add($U.Clock)
$U.SwPill = New-Object StageUI.Pill
Place $U.SwPill 218 48 184 42; $c.Controls.Add($U.SwPill)
$U.SwRefresh = New-Btn $c '' 0x1F504 'Light' $Thm::Purple 446 48 42 42 { $script:PollNow = $true; $this.Flash($true) }
$U.SwRefresh.IconSize = 14
$tips.SetToolTip($U.SwRefresh, 'Read the stopwatch from the tablet now')
$U.SwStart = New-Btn $c 'Start' 0x25B6 'Filled' $Thm::Green 12 98 153 36 { Invoke-Tablet 'StartPath' $null $this $null }
$U.SwPause = New-Btn $c 'Pause' 0x23F8 'Filled' $Thm::Orange 174 98 153 36 { Invoke-Tablet 'StopPath' $null $this $null }
$U.SwReset = New-Btn $c 'Reset' 0x1F504 'Filled' $Thm::Purple 336 98 152 36 { Invoke-Tablet 'ResetPath' $null $this $null }

# ---- MESSAGES
$m = New-Card $form 'Messages' 0x1F4AC $Thm::Blue ([Drawing.Color]::FromArgb(20, 84, 196)) 10 264 500 160
$U.MsgCard = $m
$U.Msg = New-Text $m '' 12 44 208 26 $false
$U.Msg.Font = $Thm::F('Segoe UI', 10, [Drawing.FontStyle]::Regular)
$U.Timed = New-Object Windows.Forms.RadioButton
$U.Timed.Text = 'Timed'; $U.Timed.Checked = $true; $U.Timed.BackColor = [Drawing.Color]::White; $U.Timed.Font = $Thm::F('Segoe UI', 9, [Drawing.FontStyle]::Regular)
Place $U.Timed 226 44 62 26; $m.Controls.Add($U.Timed)
$U.Until = New-Object Windows.Forms.RadioButton
$U.Until.Text = 'Until dismissed'; $U.Until.BackColor = [Drawing.Color]::White; $U.Until.Font = $U.Timed.Font
Place $U.Until 366 44 122 26; $m.Controls.Add($U.Until)
$U.Secs = New-Object Windows.Forms.ComboBox
$U.Secs.DropDownStyle = 'DropDownList'; $U.Secs.Font = $U.Timed.Font
foreach ($v in @('5 s', '10 s', '15 s', '20 s', '30 s', '45 s', '60 s', '90 s', '120 s')) { [void]$U.Secs.Items.Add($v) }
$U.Secs.SelectedItem = ([string]$script:Cfg.DefaultSeconds + ' s')
if ($U.Secs.SelectedIndex -lt 0) { $U.Secs.SelectedItem = '60 s' }
Place $U.Secs 290 45 68 24; $m.Controls.Add($U.Secs)
$U.ReadTag = New-Object StageUI.HeaderTag
$U.ReadTag.ShowDot = $false
Place $U.ReadTag 185 3 130 20; $U.ReadTag.Visible = $false; $m.Controls.Add($U.ReadTag)
$U.Until.Add_CheckedChanged({ $script:UI.Secs.Enabled = -not $script:UI.Until.Checked })
function Get-DisplaySeconds { if ($script:UI.Until.Checked) { return 0 } return [int](([string]$script:UI.Secs.SelectedItem) -replace '\D', '') }

# quick messages (above Send / Hide)
$U.Quick = @()
for ($i = 0; $i -lt 3; $i++) {
    $qb = New-Btn $m '' 0x1F5E8 'Light' $Thm::Blue (12 + $i * 161) 78 154 32 {
        $script:UI.Msg.Text = [string]$script:Cfg.Presets[[int]$this.Payload]
        $script:UI.Msg.Focus(); $script:UI.Msg.SelectionStart = $script:UI.Msg.TextLength
    }
    $qb.Payload = [string]$i
    $qb.TextSize = 9; $qb.IconSize = 10
    $U.Quick += $qb
}

function Send-Now($btn) {
    $txt = $script:UI.Msg.Text.Trim()
    if (-not $txt) { $btn.Flash($false); Set-Status 'Type a message first.' 'warn'; return }
    $script:HideTimer.Stop()
    Clear-ReadWatch
    $script:PendingHide = Get-DisplaySeconds
    Invoke-Tablet 'ShowPath' $txt $btn { if ($script:PendingHide -gt 0) { $script:HideTimer.Interval = $script:PendingHide * 1000; $script:HideTimer.Start() }; Start-ReadWatch }
}
$U.Send = New-Btn $m 'Send Message' 0x2709 'Filled' $Thm::Blue 12 116 136 34 { Send-Now $this }
$U.Hide = New-Btn $m 'Hide Message' 0x2716 'Filled' $Thm::Red 154 116 136 34 { $script:HideTimer.Stop(); Check-Read $true; Invoke-Tablet 'HidePath' $null $this $null }
$U.ScheduleOpen = New-Btn $m 'Scheduled' 0x1F4C5 'Light' $Thm::Blue 296 116 118 34 { Open-Schedules }
$U.EditQuick = New-Btn $m 'Edit' 0x270F 'Light' $Thm::Blue 420 116 68 34 { Open-Settings 'Quick' }
foreach ($b in @($U.Send, $U.Hide, $U.ScheduleOpen, $U.EditQuick)) { $b.TextSize = 9; $b.IconSize = 10 }
$tips.SetToolTip($U.ScheduleOpen, 'Scheduled Messages (today)')
$tips.SetToolTip($U.Msg, 'Message for the speaker (Ctrl+Enter = Send)')
$tips.SetToolTip($U.EditQuick, 'Edit Quick Messages')

# ---- Scheduled Messages (separate window)
$script:Schedules = New-Object System.Collections.ArrayList
$sd = New-Object StageUI.StageForm
$sd.Text = 'Scheduled Messages (Today) - Meeting Dashboard'
$sd.ClientSize = New-Object Drawing.Size((P 470), (P 268))
$sd.FormBorderStyle = 'FixedSingle'; $sd.MaximizeBox = $false; $sd.MinimizeBox = $false; $sd.StartPosition = 'CenterParent'
$sd.ShowInTaskbar = $false
if ($form.Icon) { $sd.Icon = $form.Icon }
$sd.Add_FormClosing({ if ($_.CloseReason -eq [Windows.Forms.CloseReason]::UserClosing) { $_.Cancel = $true; $this.Hide() } })
$script:ScheduleDialog = $sd
$sc = New-Card $sd 'Scheduled Messages (today)' 0x1F4C5 $Thm::Blue ([Drawing.Color]::FromArgb(20, 84, 196)) 10 10 450 206
$U.SchTime = New-Object Windows.Forms.DateTimePicker
$U.SchTime.Format = 'Custom'; $U.SchTime.CustomFormat = 'HH:mm'; $U.SchTime.ShowUpDown = $true
$U.SchTime.Font = $Thm::F('Segoe UI', 11, [Drawing.FontStyle]::Regular)
$U.SchTime.Value = (Get-Date).AddMinutes(10)
Place $U.SchTime 12 46 80 30; $sc.Controls.Add($U.SchTime)
$U.SchText = New-Text $sc '' 100 46 292 30
$U.SchAdd = New-Btn $sc '' 0x2795 'Filled' $Thm::Blue 400 44 38 34 { Add-Schedule $this }
$U.SchAdd.IconSize = 12
$tips.SetToolTip($U.SchAdd, 'Add (empty text = use the text of the main message box)')
$U.SchList = New-Object Windows.Forms.ListBox
$U.SchList.Font = $Thm::F('Segoe UI', 9.5, [Drawing.FontStyle]::Regular)
$U.SchList.BorderStyle = 'FixedSingle'; $U.SchList.IntegralHeight = $false
Place $U.SchList 12 86 380 108; $sc.Controls.Add($U.SchList)
$U.SchDel = New-Btn $sc '' 0x1F5D1 'Light' $Thm::Red 400 86 38 34 {
    $i = $script:UI.SchList.SelectedIndex
    if ($i -ge 0) { $script:Schedules.RemoveAt($i); Refresh-Schedules; Set-Status 'Scheduled message removed.' }
}
$U.SchDel.IconSize = 12
$tips.SetToolTip($U.SchDel, 'Remove the selected scheduled message')
$null = New-Label $sd 'Scheduled messages are sent only while the dashboard is open. Display time = Timed / Until dismissed in the main window.' 12 220 330 40 8.5 'Regular' $Thm::Muted
$null = New-Btn $sd 'Close' 0x2716 'Light' $Thm::Red 350 222 110 38 { $script:ScheduleDialog.Hide() }
function Open-Schedules {
    if ($script:ScheduleDialog.Visible) { $script:ScheduleDialog.Activate(); return }
    [void]$script:ScheduleDialog.ShowDialog($script:Form)
}
function Refresh-Schedules {
    $script:UI.SchList.Items.Clear()
    foreach ($it in $script:Schedules) {
        $d = $(if ($it.Secs -gt 0) { [string]$it.Secs + 's' } else { 'until dismissed' })
        [void]$script:UI.SchList.Items.Add(($it.Due.ToString('HH:mm') + '   ' + $it.Text + '   (' + $d + ')'))
    }
    $n = $script:Schedules.Count
    $script:UI.ScheduleOpen.Text = $(if ($n -gt 0) { (Get-Name 'MSGScheduledName') + ' (' + $n + ')' } else { Get-Name 'MSGScheduledName' })
}
function Add-Schedule($btn) {
    $txt = $script:UI.SchText.Text.Trim()
    if (-not $txt) { $txt = $script:UI.Msg.Text.Trim() }
    if (-not $txt) { $btn.Flash($false); Set-Status 'Type the scheduled message.' 'warn'; return }
    $tm = $script:UI.SchTime.Value
    $due = (Get-Date).Date.AddHours($tm.Hour).AddMinutes($tm.Minute)
    if ($due -le (Get-Date)) { $btn.Flash($false); Set-Status 'Choose a time later today.' 'warn'; return }
    [void]$script:Schedules.Add([pscustomobject]@{ Due = $due; Text = $txt; Secs = (Get-DisplaySeconds) })
    $sorted = @($script:Schedules | Sort-Object Due)
    $script:Schedules.Clear(); foreach ($x in $sorted) { [void]$script:Schedules.Add($x) }
    Refresh-Schedules
    $script:UI.SchText.Text = ''
    $btn.Flash($true)
    Set-Status ('Scheduled for ' + $due.ToString('HH:mm') + ' (runs while this app is open).') 'ok'
    Write-Log 'SCHEDULE' 'ADDED' ($due.ToString('HH:mm') + ' ' + $txt)
}

# ---- TABLET CONTROL (before the Zoom panels)
$tc = New-Card $form 'Tablet Control' 0x1F4F1 ([Drawing.Color]::FromArgb(22, 150, 104)) ([Drawing.Color]::FromArgb(12, 112, 80)) 10 534 500 106
$U.TCCard = $tc
$U.ScrOn = New-Btn $tc 'Screen ON' 0x2600 'Light' $Thm::Green 12 46 154 48 { Invoke-Tablet 'ScreenOnPath' $null $this { $script:ScreenDue = [DateTime]::UtcNow.AddSeconds(2) } }
$U.ScrOff = New-Btn $tc 'Screen OFF' 0x1F512 'Light' $Thm::Red 172 46 154 48 {
    $a = [Windows.Forms.MessageBox]::Show('Turn off and lock the tablet screen?', 'Tablet Control', 4, 32)
    if ($a -eq 'Yes') { Invoke-Tablet 'ScreenOffPath' $null $this { $script:ScreenDue = [DateTime]::UtcNow.AddSeconds(2) } }
}
$U.ShowScreen = New-Btn $tc 'Remote Tablet' 0x1F5A5 'Light' $Thm::Blue 332 46 156 48 {
    if (-not (Test-ScrcpyReady)) { Set-Status 'Remote Tablet is not configured yet (Settings > Scrcpy).' 'warn'; Open-Settings 'Scrcpy'; return }
    Start-ScrcpyBat $this
}
foreach ($b in @($U.ScrOn, $U.ScrOff, $U.ShowScreen)) { $b.TextSize = 9; $b.IconSize = 11 }
$tips.SetToolTip($U.ScrOff, 'Screen OFF + Lock')
# header: battery | screen status | refresh
$U.BattTag = New-Object StageUI.BatteryTag
Place $U.BattTag 159 3 112 20; $tc.Controls.Add($U.BattTag)
$U.ScrTag = New-Object StageUI.HeaderTag
Place $U.ScrTag 277 3 100 20; $tc.Controls.Add($U.ScrTag)
$U.ScrTag.Cursor = [Windows.Forms.Cursors]::Hand
$U.ScrTag.Add_Click({ Check-Screen $true })
$U.TCRefresh = New-Btn $tc '' 0x1F504 'Light' $Thm::Blue 383 2 28 24 { $this.Flash($true); Check-Battery $true; Check-Screen $true }
$U.TCRefresh.IconSize = 8.5; $U.TCRefresh.Radius = 12
$tips.SetToolTip($U.TCRefresh, 'Check battery, charging and screen now')
$tips.SetToolTip($U.ScrTag, 'Tablet screen - click to check now')

# ---- TABLET ZOOM
$tz = New-Card $form 'Tablet Zoom Control' 0x1F4F9 ([Drawing.Color]::FromArgb(26, 120, 230)) ([Drawing.Color]::FromArgb(16, 82, 190)) 10 648 500 106
$U.TZCard = $tz
$U.TZToggle = New-Object StageUI.ToggleSwitch
Place $U.TZToggle 428 7 60 24; $tz.Controls.Add($U.TZToggle)
$U.TZ = @()
$U.TZ += New-Btn $tz 'Connect' 0x1F517 'Filled' $Thm::Green 12 44 90 30 {
    if (-not $script:Cfg.ZoomLink) { $this.Flash($false); Set-Status 'Set the meeting link in Settings > Tablet Zoom.' 'warn'; return }
    Invoke-Tablet 'TZJoinPath' ([string]$script:Cfg.ZoomLink) $this $null }
$U.TZ += New-Btn $tz 'Disconnect' 0x1F50C 'Filled' $Thm::Red 108 44 90 30 { Invoke-Tablet 'TZLeavePath' $null $this $null }
$U.TZ += New-Btn $tz 'Mute' 0x1F507 'Light' $Thm::Red 204 44 90 30 { Invoke-Tablet 'TZMutePath' $null $this $null }
$U.TZ += New-Btn $tz 'Unmute' 0x1F3A4 'Light' $Thm::Blue 300 44 90 30 { Invoke-Tablet 'TZUnmutePath' $null $this $null }
$U.TZ += New-Btn $tz 'Audio Off' 0x1F3A7 'Light' $Thm::Red 396 44 92 52 { Invoke-Tablet 'TZAudioOffPath' $null $this $null }
foreach ($b in $U.TZ) { $b.TextSize = 9; $b.IconSize = 11 }

# ---- PC ZOOM
$pz = New-Card $form 'PC Zoom Control' 0x1F5A5 ([Drawing.Color]::FromArgb(16, 132, 196)) ([Drawing.Color]::FromArgb(12, 92, 170)) 10 762 500 106
$U.PZCard = $pz
$U.PZToggle = New-Object StageUI.ToggleSwitch
Place $U.PZToggle 428 7 60 24; $pz.Controls.Add($U.PZToggle)
$U.ZStart = New-Btn $pz 'Join Meeting' 0x1F4F9 'Filled' ([Drawing.Color]::FromArgb(45, 140, 255)) 12 44 64 52 {
    $link = [string]$script:Cfg.PcZoomLink
    if (-not $link) { $this.Flash($false); Set-Status 'Set the PC meeting link in Settings > PC Zoom.' 'warn'; return }
    try { Start-Process (Get-ZoomLaunchUrl $link); $this.Flash($true); Write-Log 'PCZOOM' 'START' $link; $script:Zoom.LastProbe = [DateTime]::MinValue }
    catch { $this.Flash($false); Set-Status ('Could not open Zoom: ' + $_.Exception.Message) 'error' }
}
$U.ZLeave = New-Btn $pz 'Leave' 0x21AA 'Light' $Thm::Blue 81 44 64 52 {
    if (Send-ZoomKeys ([string]$script:Cfg.HkLeave) $this) { Invoke-ZoomButton '(?i)^leave( meeting)?$' 'Leave Meeting' $this $false }
}
$U.ZEnd = New-Btn $pz 'End for All' 0x23F9 'Light' $Thm::Red 150 44 64 52 {
    $a = [Windows.Forms.MessageBox]::Show('End the meeting for ALL participants?', 'PC Zoom', 4, 48, 256)
    if ($a -ne 'Yes') { return }
    if (Send-ZoomKeys ([string]$script:Cfg.HkLeave) $this) { Invoke-ZoomButton '(?i)end (the )?meeting for all|end for all' 'End Meeting for All' $this $false }
}
$U.ZMuteAll = New-Btn $pz 'Mute All' 0x1F507 'Light' $Thm::Red 219 44 64 52 {
    if (Send-ZoomKeys ([string]$script:Cfg.HkMuteAll) $this) {
        if ($null -eq $script:Zoom.MuteAll) { $script:Zoom.MuteAll = $true } else { $script:Zoom.MuteAll = -not $script:Zoom.MuteAll }
        Update-ZoomLeds; Write-Log 'PCZOOM' 'MUTEALL' ([string]$script:Zoom.MuteAll)
    }
}
$U.ZHands = New-Btn $pz 'Lower Hands' 0x270B 'Light' $Thm::Orange 288 44 64 52 {
    Invoke-ZoomButton '(?i)lower all hands' 'Lower All Hands' $this $true
}
$U.ZCamera = New-Btn $pz 'Camera' 0x1F4F7 'Light' $Thm::Green 357 44 64 52 {
    if (Send-ZoomKeys ([string]$script:Cfg.HkCamera) $this) {
        if ($null -ne $script:Zoom.VideoOn) { $script:Zoom.VideoOn = -not $script:Zoom.VideoOn }
        Update-ZoomLeds; $script:Zoom.LastProbe = [DateTime]::UtcNow.AddSeconds(-3)
    }
}
$U.ZAudio = New-Btn $pz 'Audio' 0x1F3A4 'Light' $Thm::Red 426 44 62 52 {
    if (Send-ZoomKeys ([string]$script:Cfg.HkAudio) $this) {
        if ($null -ne $script:Zoom.Muted) { $script:Zoom.Muted = -not $script:Zoom.Muted }
        Update-ZoomLeds; $script:Zoom.LastProbe = [DateTime]::UtcNow.AddSeconds(-3)
    }
}
$U.ZLeft = New-Btn $pz '2nd Screen Left' 0x2B05 'Light' $Thm::Blue 12 44 92 52 { Invoke-CustomAction 2 $this }
$U.ZRight = New-Btn $pz '2nd Screen Right' 0x27A1 'Light' $Thm::Blue 110 44 92 52 { Invoke-CustomAction 1 $this }
$U.PZ = @($U.ZStart, $U.ZLeave, $U.ZEnd, $U.ZMuteAll, $U.ZHands, $U.ZCamera, $U.ZAudio, $U.ZRight, $U.ZLeft)
foreach ($b in $U.PZ) { $b.TextSize = 9; $b.IconSize = 11 }
$tips.SetToolTip($U.ZRight, ('Moves the Zoom window to the right screen: ' + [string]$script:Cfg.CA1Target + "`r`nClick the Zoom window first, then this button."))
$tips.SetToolTip($U.ZLeft, ('Moves the Zoom window to the left screen: ' + [string]$script:Cfg.CA2Target + "`r`nClick the Zoom window first, then this button."))
$tips.SetToolTip($U.ZStart, 'Opens the PC meeting link in the Zoom app. LED: green = meeting window found.')
$tips.SetToolTip($U.ZLeave, 'Alt+Q, then clicks "Leave Meeting".')
$tips.SetToolTip($U.ZEnd, 'Alt+Q, then clicks "End Meeting for All" (host).')
$tips.SetToolTip($U.ZMuteAll, 'Alt+M - mute/unmute everyone except host (host only). LED = last command.')
$tips.SetToolTip($U.ZHands, 'Clicks "Lower All Hands" in the Participants panel (host).')
$tips.SetToolTip($U.ZCamera, 'Alt+V. LED: green = video on, red = off (read from Zoom when possible).')
$tips.SetToolTip($U.ZAudio, 'Alt+A. LED: green = unmuted, red = muted (read from Zoom when possible).')

# ---- PC Media Player (local MP3 files; volume controlled by external amplifier)
function Get-MusicDir {
    $d = [string]$script:Cfg.MusicDir
    if (-not $d) { $d = Join-Path $PSScriptRoot 'Music' }
    return [Environment]::ExpandEnvironmentVariables($d)
}
$script:MusicDir = Get-MusicDir
try { New-Item -ItemType Directory -Force -Path $script:MusicDir -ErrorAction Stop | Out-Null } catch {}
try { $script:Media = New-Object -ComObject WMPlayer.OCX; $script:Media.settings.autoStart = $false } catch { $script:Media = $null }
$script:MediaStarted = [DateTime]::MinValue
$script:MediaIndex = 0
$script:MediaTracks = @()
$script:MediaWasPlaying = $false
$music = New-Card $form 'PC Media Player' 0x266B $Thm::Orange ([Drawing.Color]::FromArgb(195, 91, 14)) 10 876 500 110
$U.MediaCard = $music
$U.MediaToggle = New-Object StageUI.ToggleSwitch
Place $U.MediaToggle 428 7 60 24; $music.Controls.Add($U.MediaToggle)
$U.MediaToggle.SetSilently([bool]$script:Cfg.ShowMedia)
$U.MediaStatus = New-Label $music 'No MP3 playing' 14 40 470 24 9 'Regular' $Thm::Muted
$U.MediaAll = New-Btn $music 'Play All' 0x25B6 'Light' $Thm::Green 12 68 150 30 { Start-Media }
$U.MediaPause = New-Btn $music 'Pause/Resume' 0x23F8 'Light' $Thm::Orange 170 68 150 30 { Toggle-MediaPause }
$U.MediaStop = New-Btn $music 'Stop' 0x23F9 'Light' $Thm::Red 328 68 150 30 { Stop-Media }
$U.MediaButtons = @($U.MediaAll,$U.MediaPause,$U.MediaStop)
$script:MediaTitle = ''
# Title from the MP3 tags (ID3); falls back to the file name without .mp3
function Get-TrackTitle($track) {
    $t = ''
    try { $t = [string]$script:Media.newMedia($track.FullName).getItemInfo('Title') } catch {}
    if (-not $t -or -not $t.Trim() -or $t -eq $track.BaseName -or $t -eq $track.Name) { return $track.BaseName }
    return $t.Trim()
}
# Play All: every song in random order, round after round, until Stop.
function Get-ShuffledTracks([string]$notFirst) {
    $t = @(Get-ChildItem -LiteralPath $script:MusicDir -Filter '*.mp3' -File -ErrorAction SilentlyContinue)
    if ($t.Count -gt 1) {
        $t = @($t | Get-Random -Count $t.Count)
        if ($t[0].FullName -eq $notFirst) { $t = @($t[1..($t.Count - 1)]) + @($t[0]) }
    }
    return $t
}
function Start-Media {
    if (-not $script:Media) { $script:UI.MediaStatus.Text = 'Windows Media Player unavailable'; Write-Log 'MEDIA' 'ERROR' 'Windows Media Player COM not available'; return }
    End-Fade
    $script:MusicDir = Get-MusicDir
    $tracks = @(Get-ShuffledTracks '')
    if (-not $tracks.Count) { $script:UI.MediaStatus.Text = 'No MP3 files - Settings > Media > Open Music Folder'; Write-Log 'MEDIA' 'EMPTY' $script:MusicDir; return }
    $script:MediaTracks = $tracks; $script:MediaIndex = 0
    # always start at full player volume (the hall volume is set on the amplifier)
    try { $script:Media.settings.volume = 100 } catch {}
    Play-MediaTrack
    Write-Log 'MEDIA' 'PLAY-ALL' ('Tracks: ' + $tracks.Count)
}
function Play-MediaTrack {
    if ($script:MediaIndex -ge $script:MediaTracks.Count) {
        $last = ''
        if ($script:MediaTracks.Count) { $last = $script:MediaTracks[-1].FullName }
        $script:MediaTracks = @(Get-ShuffledTracks $last); $script:MediaIndex = 0
        if (-not $script:MediaTracks.Count) { Stop-Media; return }
    }
    $track = $script:MediaTracks[$script:MediaIndex]
    $script:MediaStarted = [DateTime]::UtcNow
    $script:MediaWasPlaying = $true
    try { $script:Media.URL = $track.FullName; $script:Media.controls.play(); $script:MediaTitle = Get-TrackTitle $track; $script:UI.MediaStatus.Text = $script:MediaTitle; Write-Log 'MEDIA' 'PLAY' ($script:MediaTitle + '  [' + $track.Name + ']') }
    catch { $script:UI.MediaStatus.Text = 'Playback error'; Write-Log 'MEDIA' 'ERROR' $_.Exception.Message }
}
function Toggle-MediaPause {
    try {
        if ($script:Media.playState -eq 3) { $script:Media.controls.pause(); $script:UI.MediaStatus.Text = 'Paused: ' + $script:MediaTitle; Write-Log 'MEDIA' 'PAUSE' '' }
        elseif ($script:MediaTracks.Count) { $script:Media.controls.play(); $script:MediaStarted = [DateTime]::UtcNow; $script:MediaWasPlaying = $true; $script:UI.MediaStatus.Text = $script:MediaTitle; Write-Log 'MEDIA' 'RESUME' '' }
    } catch { Write-Log 'MEDIA' 'ERROR' $_.Exception.Message }
}
function Stop-Media {
    try { $script:Media.controls.stop() } catch {}
    $script:MediaWasPlaying = $false
    End-Fade
    $script:UI.MediaStatus.Text = 'Stopped'
    Write-Log 'MEDIA' 'STOP' ''
}

# ---- automatic stop before the meeting: 30 s fade out + countdown popup
$script:FadeSeconds = 30
$script:FadeDue = $null; $script:FadeVolume = 100; $script:SkipDue = $null; $script:PlusDue = $null; $script:Popup = $null
$script:AutoStartDone = $null
# First meeting start after now, looking at most $Days days ahead (0 = today only), or $null.
function Get-NextMeeting([int]$Days = 0) {
    $now = Get-Date
    for ($d = 0; $d -le $Days; $d++) {
        $date = $now.Date.AddDays($d); $best = $null
        $dayName = [string]$date.DayOfWeek
        $weekend = ($dayName -eq 'Saturday' -or $dayName -eq 'Sunday')
        foreach ($kind in @('Midweek', 'Weekend')) {
            $day = [string]$script:Cfg[$kind + 'Day']
            if ($day -eq 'Monday - Friday') { $match = -not $weekend }
            elseif ($day -eq 'Saturday - Sunday') { $match = $weekend }
            else { $match = ($day -eq $dayName) }
            if (-not $match) { continue }
            if (([string]$script:Cfg[$kind + 'Time']) -notmatch '^\s*([01]?\d|2[0-3])[:.]([0-5]\d)\s*$') { continue }
            $due = $date.AddHours([int]$Matches[1]).AddMinutes([int]$Matches[2])
            if ($due -gt $now -and ($null -eq $best -or $due -lt $best)) { $best = $due }
        }
        if ($null -ne $best) { return $best }
    }
    return $null
}
# Auto stop is usable: turned on and at least one meeting time entered.
function Test-AutoStopReady { [bool]($script:Cfg.AutoStopEnabled -and (([string]$script:Cfg.MidweekTime).Trim() -or ([string]$script:Cfg.WeekendTime).Trim())) }
# Next stop time of today (a "+1 min" delay wins), or $null.
function Get-NextStop {
    if (-not (Test-AutoStopReady)) { return $null }
    if ($null -ne $script:PlusDue -and $script:PlusDue -gt (Get-Date)) { return $script:PlusDue }
    return (Get-NextMeeting 0)
}
# While music plays and an automatic stop is coming, the Stop button says when.
function Update-StopText {
    $u = $script:UI
    if (-not $u.MediaStop) { return }
    $text = Get-Name 'MPStopName'
    if ($script:MediaWasPlaying) {
        $due = Get-NextStop
        if ($null -ne $due -and $due -ne $script:SkipDue) { $text = $text + ' ' + [char]0x00B7 + ' auto stop at ' + $due.ToString('HH:mm') }
    }
    if ($u.MediaStop.Text -ne $text) { $u.MediaStop.Text = $text }
}
# Starts the music AutoStartMinutes before a meeting, once per meeting.
function Step-AutoStart {
    if (-not $script:Cfg.AutoStartEnabled -or -not $script:Cfg.SecMediaVisible -or -not $script:Cfg.ShowMedia) { return }
    $due = Get-NextMeeting 0
    if ($null -eq $due -or $due -eq $script:AutoStartDone) { return }
    $left = ($due - (Get-Date)).TotalSeconds
    if ($left -gt ([int]$script:Cfg.AutoStartMinutes * 60) -or $left -le $script:FadeSeconds) { return }
    $script:AutoStartDone = $due
    if ($script:MediaWasPlaying) { return }
    Write-Log 'MEDIA' 'AUTOSTART' ('Meeting at ' + $due.ToString('HH:mm'))
    Start-Media
}
function Close-Countdown {
    if ($script:Popup -and -not $script:Popup.IsDisposed) { $script:Popup.Hide() }
}
# Ends a running fade and puts the volume back.
function End-Fade {
    if ($null -ne $script:FadeDue) {
        $script:FadeDue = $null
        try { $script:Media.settings.volume = $script:FadeVolume } catch {}
    }
    Close-Countdown
}
function Update-Countdown([double]$left) {
    if (-not $script:Popup -or $script:Popup.IsDisposed) { return }
    $color = $(if ($left -le 10) { $Thm::Red } else { $Thm::Orange })
    $script:PopupCount.Text = [string][int][Math]::Ceiling($left)
    $script:PopupCount.ForeColor = $color
    $script:PopupBar.BackColor = $color
    $script:PopupBar.Width = P (296 * [Math]::Max(0.0, [Math]::Min(1.0, $left / $script:FadeSeconds)))
}
function Show-Countdown {
    $title = 'Meeting at ' + $script:FadeDue.ToString('HH:mm') + ' - music stops in'
    if ($script:FadeDue -eq $script:PlusDue) { $title = 'Delayed start - music stops in' }
    if ($script:Popup -and -not $script:Popup.IsDisposed) { $script:PopupTitle.Text = $title; $script:Popup.Show(); return }
    $p = New-Object StageUI.PopupForm
    $p.Text = 'Meeting starts soon'
    $p.FormBorderStyle = 'FixedToolWindow'; $p.ControlBox = $false; $p.ShowInTaskbar = $false; $p.TopMost = $true
    $p.ClientSize = New-Object Drawing.Size((P 324), (P 190))
    $p.StartPosition = 'Manual'
    $area = [Windows.Forms.Screen]::FromControl($script:Form).WorkingArea
    $p.Location = New-Object Drawing.Point(($area.Left + [int](($area.Width - $p.Width) / 2)), ($area.Top + [int](($area.Height - $p.Height) / 2)))
    $script:PopupTitle = New-Label $p $title 0 8 324 24 11 'Bold' $null 'MiddleCenter'
    $script:PopupCount = New-Label $p '30' 0 34 324 72 44 'Bold' $Thm::Orange 'MiddleCenter'
    $track = New-Object Windows.Forms.Panel
    $track.BackColor = [Drawing.Color]::FromArgb(232, 236, 243)
    Place $track 14 112 296 9; $p.Controls.Add($track)
    $script:PopupBar = New-Object Windows.Forms.Panel
    $script:PopupBar.BackColor = $Thm::Orange
    Place $script:PopupBar 0 0 296 9; $track.Controls.Add($script:PopupBar)
    $null = New-Btn $p 'Keep playing' 0x25B6 'Light' $Thm::Green 10 134 134 44 { $script:SkipDue = $script:FadeDue; Write-Log 'MEDIA' 'AUTOSTOP-CANCELLED' ''; End-Fade }
    $null = New-Btn $p '+1 min' 0 'Light' $Thm::Blue 147 134 68 44 {
        if ($null -eq $script:FadeDue) { return }
        $script:PlusDue = $script:FadeDue.AddMinutes(1)
        Write-Log 'MEDIA' 'AUTOSTOP-DELAYED' $script:PlusDue.ToString('HH:mm')
        End-Fade
    }
    $null = New-Btn $p 'Stop now' 0x23F9 'Filled' $Thm::Red 218 134 96 44 { $script:SkipDue = $script:FadeDue; Stop-Media }
    $script:Popup = $p
    $p.Show()
}
function Step-AutoStop {
    if ($null -eq $script:FadeDue) {
        Step-AutoStart
        if (-not $script:MediaWasPlaying) { return }
        $due = Get-NextStop
        if ($null -eq $due -or $due -eq $script:SkipDue -or ($due - (Get-Date)).TotalSeconds -gt $script:FadeSeconds) { return }
        $script:FadeDue = $due
        try { $script:FadeVolume = [int]$script:Media.settings.volume } catch { $script:FadeVolume = 100 }
        Write-Log 'MEDIA' 'FADE-OUT' ('Stop at ' + $due.ToString('HH:mm'))
        Show-Countdown
    }
    $left = ($script:FadeDue - (Get-Date)).TotalSeconds
    if ($left -le 0) { Stop-Media; Write-Log 'MEDIA' 'AUTOSTOP' ''; Set-Status 'Music stopped automatically for the meeting.' 'ok'; return }
    try { $script:Media.settings.volume = [int][Math]::Ceiling($script:FadeVolume * [Math]::Min(1.0, $left / $script:FadeSeconds)) } catch {}
    Update-Countdown $left
}
$script:FadeTimer = New-Object Windows.Forms.Timer
$script:FadeTimer.Interval = 250
$script:FadeTimer.Add_Tick({ Step-AutoStop })
$U.MediaToggle.Add_CheckedChanged({ $script:Cfg.ShowMedia = $script:UI.MediaToggle.Checked; Save-Settings; Update-MainLayout })

# Collapsible sections: OFF hides controls, not the underlying MacroDroid stopwatch.
$script:SectionToggles = @{}
foreach ($entry in @(@('Stopwatch',$U.SwCard,'ShowStopwatch'),@('Messages',$U.MsgCard,'ShowMessages'),@('Tablet',$U.TCCard,'ShowTablet'))) {
    $toggle = New-Object StageUI.ToggleSwitch
    Place $toggle 428 7 60 24
    $entry[1].Controls.Add($toggle)
    $toggle.SetSilently([bool]$script:Cfg[$entry[2]])
    $toggle.Add_CheckedChanged({ $script:Cfg[[string]$this.Tag] = [bool]$this.Checked; Save-Settings; Update-MainLayout; Write-Log 'SETTINGS' ([string]$this.Tag) ([string]$this.Checked) })
    $toggle.Tag = $entry[2]
    $script:SectionToggles[$entry[0]] = $toggle
}

# ---- CUSTOM ACTIONS (CA1/CA2 = PC Zoom right/left, CA3-CA5 = the 3 custom buttons)
$ca = New-Card $form 'Custom Actions' 0x2328 ([Drawing.Color]::FromArgb(92, 100, 116)) ([Drawing.Color]::FromArgb(56, 62, 76)) 10 900 500 146
$U.CACard = $ca
$caToggle = New-Object StageUI.ToggleSwitch
$caToggle.SetBounds((P 428), (P 3), (P 60), (P 24)); $ca.Controls.Add($caToggle)
$caToggle.SetSilently([bool]$script:Cfg.ShowCustom)
$caToggle.Tag = 'ShowCustom'
$caToggle.Add_CheckedChanged({ $script:Cfg[[string]$this.Tag] = [bool]$this.Checked; Save-Settings; Update-MainLayout; Write-Log 'SETTINGS' ([string]$this.Tag) ([string]$this.Checked) })
$script:SectionToggles['Custom'] = $caToggle
$U.CA = @()
for ($i = 0; $i -lt 5; $i++) {
    $cx = $(if ($i % 2 -eq 0) { 12 } else { 254 }); $cy = 36 + [int][Math]::Floor($i / 2) * 36
    $cb = New-Btn $ca ('Custom Action ' + ($i + 1)) 0x25B6 'Light' ([Drawing.Color]::FromArgb(70, 80, 100)) $cx $cy 234 32 {
        if ($this.Muted) { Set-Status ($this.Text + ' is not configured yet (Settings > Custom Actions).') 'warn'; Open-Settings 'Custom'; return }
        Invoke-CustomAction ([int]$this.Payload) $this }
    $cb.Payload = [string]($i + 1); $cb.TextSize = 9; $cb.IconSize = 11
    $U.CA += $cb
}
$U.CAAdd = New-Btn $ca 'Add Custom Action' 0x2795 'Light' ([Drawing.Color]::FromArgb(70, 80, 100)) 12 31 476 30 { Open-Settings 'Custom' }
$U.CAAdd.TextSize = 9; $U.CAAdd.IconSize = 11
# Remember the last window that was active before the dashboard (used by "Keys" actions)
$script:FocusTimer = New-Object Windows.Forms.Timer
$script:FocusTimer.Interval = 200
$script:FocusTimer.Add_Tick({ try { [StageUI.WinKeys]::Track() } catch {} })
function Update-CustomButtons {
    for ($i = 1; $i -le 5; $i++) {
        $b = $script:UI.CA[$i - 1]; $p = 'CA' + $i
        $lbl = [string]$script:Cfg[$p + 'Label']; if (-not $lbl) { $lbl = 'Custom Action ' + [Math]::Max(1, $i - 2) }
        $b.Text = $lbl
        $ic = switch ([string]$script:Cfg[$p + 'Type']) { 'Keys' { 0x2328 } 'URL' { 0x1F310 } 'Folder' { 0x1F4C2 } 'Script' { 0x1F4DC } default { 0x25B6 } }
        $b.Icon = G $ic
        # not configured yet: grey, a click opens the settings page
        $b.Muted = ($i -ge 3 -and -not $script:Cfg[$p + 'Target'])
        $tip = $lbl + "`r`n" + [string]$script:Cfg[$p + 'Type'] + ': ' + [string]$script:Cfg[$p + 'Target']
        if ([string]$script:Cfg[$p + 'Type'] -eq 'Keys') { $tip += "`r`nClick the " + $(if ($script:Cfg[$p + 'Args']) { [string]$script:Cfg[$p + 'Args'] } else { 'target' }) + ' window first, then this button.' }
        if ($b.Muted) { $tip = $lbl + "`r`nNot configured - click to set it up" }
        $script:Tips.SetToolTip($b, $tip)
    }
}
function Invoke-CustomAction([int]$n, $btn) {
    $p = 'CA' + $n
    $label = [string]$script:Cfg[$p + 'Label']; $type = [string]$script:Cfg[$p + 'Type']
    $target = [Environment]::ExpandEnvironmentVariables([string]$script:Cfg[$p + 'Target'])
    $arg = [string]$script:Cfg[$p + 'Args']; $dir = [Environment]::ExpandEnvironmentVariables([string]$script:Cfg[$p + 'Dir'])
    $fail = { param($m) $btn.Flash($false); Set-Status ($label + ': ' + $m) 'error'; Write-Log 'CUSTOM' 'ERROR' ($label + ' - ' + $m) }
    if (-not $script:Cfg[$p + 'Enabled'] -or -not $target) { & $fail 'not configured (Settings > Custom Actions / PC Zoom)'; return }
    try {
        switch ($type) {
            'Keys' {
                $pn = [StageUI.WinKeys]::LastProcessName()
                if (-not $pn) { & $fail 'click the window you want to move first, then this button.'; return }
                if ($arg -and $pn -notlike ('*' + $arg + '*')) { & $fail ('the last active window is "' + $pn + '", not ' + $arg + '. Click the ' + $arg + ' window first.'); return }
                if (-not [StageUI.WinKeys]::ActivateLast()) { & $fail 'could not activate the target window.'; return }
                Start-Sleep -Milliseconds 150
                if (-not [StageUI.WinKeys]::SendCombo($target)) { & $fail ('invalid key combination: ' + $target); return }
            }
            'URL' { Start-Process $target | Out-Null }
            'Folder' { if (-not (Test-Path -LiteralPath $target -PathType Container)) { & $fail ('folder not found: ' + $target); return }; Start-Process explorer.exe ('"' + $target + '"') | Out-Null }
            'Script' {
                if (-not (Test-Path -LiteralPath $target -PathType Leaf)) { & $fail ('not found: ' + $target); return }
                if ([Windows.Forms.MessageBox]::Show(('Run this script?' + "`r`n`r`n" + $target), $label, 4, 32) -ne 'Yes') { return }
                $wd = $(if ($dir) { $dir } else { Split-Path $target -Parent })
                $ext = [IO.Path]::GetExtension($target).ToLowerInvariant()
                if ($ext -eq '.ps1') { $a = @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', (Quote-Arg $target)); if ($arg) { $a += $arg }; Start-Process -FilePath (Get-PowerShellExe) -ArgumentList $a -WorkingDirectory $wd | Out-Null }
                else { Start-Process -FilePath $env:ComSpec -ArgumentList ('/c ""' + $target + '" ' + $arg + '"') -WorkingDirectory $wd | Out-Null }
            }
            default {
                if (-not (Test-Path -LiteralPath $target)) { & $fail ('not found: ' + $target); return }
                $wd = $(if ($dir) { $dir } else { Split-Path $target -Parent })
                if ($arg) { Start-Process -FilePath $target -ArgumentList $arg -WorkingDirectory $wd | Out-Null } else { Start-Process -FilePath $target -WorkingDirectory $wd | Out-Null }
            }
        }
        $btn.Flash($true); Set-Status ($label + ' - done') 'ok'; Write-Log 'CUSTOM' 'OK' ($label + ' [' + $type + '] ' + $target)
    } catch { & $fail $_.Exception.Message }
}

# ---- status bar
$script:StatusLabel = New-Label $form 'Ready' 14 876 492 22 9 'Regular' $Thm::Muted
$script:UpdateText = ''

# ---- Settings right-click menu
$advancedMenu = New-Object Windows.Forms.ContextMenuStrip
$null = $advancedMenu.Items.Add('Admin Settings', $null, { Open-Settings 'Advanced' })
$null = $advancedMenu.Items.Add('Backup && Restore', $null, { Open-Settings 'Backup' })
$null = $advancedMenu.Items.Add('Media (Music Folder)', $null, { Open-Settings 'Media' })
$null = $advancedMenu.Items.Add('System Information', $null, { Show-SystemInfo })
$U.CustomItem = $advancedMenu.Items.Add('Run custom action', $null, { Start-Custom $script:UI.Gear })
$U.Gear.Add_MouseUp({ if ($_.Button -eq [Windows.Forms.MouseButtons]::Right) { $advancedMenu.Show($script:UI.Gear, 0, $script:UI.Gear.Height) } })

# ---- layout: only enabled features are shown; a section with no enabled feature is hidden
function Test-Feature([string]$Key) { [bool]$script:Cfg[($Key + 'Visible')] }
# Places the buttons that are on, side by side, using the full card width.
function Set-Row([object[]]$Items, [int]$y, [int]$h) {
    if (-not $Items.Count) { return }
    $gap = 6; $sum = 0
    foreach ($it in $Items) { $sum += $it[1] }
    $avail = 476 - $gap * ($Items.Count - 1); $x = 12.0
    foreach ($it in $Items) {
        $w = $avail * $it[1] / $sum
        Place $it[0] ([int][Math]::Round($x)) $y ([int][Math]::Round($w)) $h
        $it[0].Visible = $true
        $x += $w + $gap
    }
}
# Buttons of equal width, wrapped to as many rows as needed. Returns the new y.
function Set-Flow([object[]]$Buttons, [int]$y, [int]$maxPerRow) {
    $n = $Buttons.Count
    if (-not $n) { return $y }
    $rows = [int][Math]::Ceiling($n / $maxPerRow); $per = [int][Math]::Ceiling($n / $rows)
    for ($r = 0; $r -lt $rows; $r++) {
        $items = @()
        for ($i = $r * $per; $i -lt [Math]::Min($n, ($r + 1) * $per); $i++) { $items += ,@($Buttons[$i], 1) }
        Set-Row $items $y 30
        $y += 33
    }
    return $y
}
# Each function returns the list of rows of a section: empty list = nothing enabled.
function Get-SectionParts([string]$Name) {
    $u = $script:UI
    # every button is shown; the ones switched off in Settings are grey
    $pick = { param($pairs) @($pairs | ForEach-Object { $_[0].Off = -not (Test-Feature $_[1]); $_[0] }) }
    switch ($Name) {
        'Stopwatch' { return @{ Clock = (Test-Feature 'SWClock'); Buttons = @(& $pick @(@($u.SwStart,'SWStart'), @($u.SwPause,'SWPause'), @($u.SwReset,'SWReset'))) } }
        'Messages' { return @{ Quick = @(& $pick @(@($u.Quick[0],'MSGQ1'), @($u.Quick[1],'MSGQ2'), @($u.Quick[2],'MSGQ3'))); Send = [bool]@(& $pick @(,@($u.Send,'MSGSend'))); Hide = [bool]@(& $pick @(,@($u.Hide,'MSGHide'))); Sched = [bool]@(& $pick @(,@($u.ScheduleOpen,'MSGScheduled'))); Edit = [bool]@(& $pick @(,@($u.EditQuick,'MSGEdit'))) } }
        'Tablet' { return @{ Buttons = @(& $pick @(@($u.ScrOn,'TCOn'), @($u.ScrOff,'TCOff'), @($u.ShowScreen,'TCShow'))) } }
        'TabletZoom' { return @{ Buttons = @(& $pick @(@($u.TZ[0],'TZConnect'), @($u.TZ[1],'TZDisconnect'), @($u.TZ[2],'TZMute'), @($u.TZ[3],'TZUnmute'), @($u.TZ[4],'TZAudioOff'))) } }
        'PcZoom' { return @{ Buttons = @(& $pick @(@($u.ZLeft,'PZLeft'), @($u.ZStart,'PZStart'), @($u.ZRight,'PZRight'), @($u.ZLeave,'PZLeave'), @($u.ZEnd,'PZEnd'), @($u.ZMuteAll,'PZMuteAll'), @($u.ZHands,'PZHands'), @($u.ZCamera,'PZCamera'), @($u.ZAudio,'PZAudio'))) } }
        'Media' { return @{ Buttons = @(& $pick @(@($u.MediaAll,'MPPlay'), @($u.MediaPause,'MPPause'), @($u.MediaStop,'MPStop'))) } }
        'Custom' { return @{ Buttons = @(3..5 | ForEach-Object { $u.CA[$_ - 1].Off = -not $script:Cfg['CA' + $_ + 'Enabled']; $u.CA[$_ - 1] }) } }
    }
}
# Play All | Pause/Resume | Stop (Stop gets the rest of the row: it also shows the auto stop time)
function Set-MediaRow([int]$y) {
    $u = $script:UI
    $u.MediaAll.Off = -not (Test-Feature 'MPPlay'); $u.MediaPause.Off = -not (Test-Feature 'MPPause'); $u.MediaStop.Off = -not (Test-Feature 'MPStop')
    $play = $true; $pause = $true; $stop = $true
    $items = @()
    if ($play) { $items += ,@($u.MediaAll, $(if ($pause -and $stop) { 26 } elseif ($stop) { 32 } else { 50 })) }
    if ($pause) { $items += ,@($u.MediaPause, $(if ($stop) { 26 } else { 50 })) }
    if ($stop) { $items += ,@($u.MediaStop, $(if ($play -and $pause) { 48 } elseif ($items.Count) { 68 } else { 100 })) }
    Set-Row $items $y 30
    Update-StopText
}
# Positions the controls of one open section and returns the card height.
function Set-SectionContent([string]$Name, $parts) {
    $u = $script:UI
    $y = 31
    switch ($Name) {
        'Stopwatch' {
            if ($parts.Clock) {
                Place $u.Clock 12 $y 196 36; Place $u.SwPill 216 ($y + 2) 222 32; Place $u.SwRefresh 446 ($y + 1) 42 34
                foreach ($c in @($u.Clock, $u.SwPill, $u.SwRefresh)) { $c.Visible = $true }
                $y += 39
            }
            $y = Set-Flow $parts.Buttons $y 3
        }
        'Messages' {
            if ($parts.Send -or $parts.Sched) {
                Place $u.Msg 12 $y 208 26; Place $u.Timed 226 $y 62 26; Place $u.Secs 290 ($y + 1) 68 24; Place $u.Until 366 $y 122 26
                foreach ($c in @($u.Msg, $u.Timed, $u.Until, $u.Secs)) { $c.Visible = $true }
                $y += 30
                $y = Set-Flow $parts.Quick $y 3
            }
            $items = @()
            if ($parts.Send) { $items += ,@($u.Send, 130) }
            if ($parts.Hide) { $items += ,@($u.Hide, 130) }
            if ($parts.Sched) { $items += ,@($u.ScheduleOpen, 120) }
            if ($parts.Edit) { $items += ,@($u.EditQuick, 80) }
            if ($items.Count) { Set-Row $items $y 30; $y += 33 }
        }
        'Media' {
            Place $u.MediaStatus 14 ($y + 1) 474 18; $u.MediaStatus.Visible = $true
            $y += 22
            Set-MediaRow $y
            $y += 33
        }
        'Tablet' { $y = Set-Flow $parts.Buttons $y 4 }
        'Custom' { if ($parts.Buttons.Count) { $y = Set-Flow $parts.Buttons $y 3 } else { $y = Set-Flow @($u.CAAdd) $y 1 } }
        'PcZoom' { $y = Set-Flow $parts.Buttons $y 3 }
        'TabletZoom' {
            # "Disconnect" gets more room, so its text is as large as "Connect"
            $w = @(92, 112, 76, 88, 92); $items = @()
            for ($i = 0; $i -lt $parts.Buttons.Count; $i++) { $items += ,@($parts.Buttons[$i], $w[$i]) }
            Set-Row $items $y 30; $y += 33
        }
        default { $y = Set-Flow $parts.Buttons $y 5 }
    }
    return ($y + 6)
}
function Test-SectionHasContent([string]$Name, $parts) {
    switch ($Name) {
        'Stopwatch' { return ($parts.Clock -or $parts.Buttons.Count) }
        'Messages' { return ($parts.Send -or $parts.Hide -or $parts.Sched -or $parts.Edit) }
        'Custom' { return $true }
        default { return ($parts.Buttons.Count -gt 0) }
    }
}
# Items drawn inside a card header (shown also when the section is closed).
function Set-HeaderItems([string]$Name) {
    $u = $script:UI
    if ($Name -eq 'Messages') { Update-ReadTag }
    if ($Name -ne 'Tablet') { return }
    $items = @()
    if (Test-Feature 'TCBattery') { $items += ,@($u.BattTag, 112, 3, 20) }
    if (Test-Feature 'TCCheck') { $items += ,@($u.ScrTag, 100, 3, 20) }
    if ($items.Count) { $items += ,@($u.TCRefresh, 28, 2, 24) }
    $total = 6 * [Math]::Max(0, $items.Count - 1)
    foreach ($it in $items) { $total += $it[1] }
    $x = [int](285 - $total / 2)
    foreach ($it in $items) { Place $it[0] $x $it[2] $it[1] $it[3]; $it[0].Visible = $true; $x += $it[1] + 6 }
}
function Update-MainLayout {
    $f = $script:Form
    $f.SuspendLayout()
    try {
        $f.AutoScrollPosition = New-Object Drawing.Point(0, 0)
        $top = 84
        foreach ($entry in @(
            @('Stopwatch', $script:UI.SwCard, $script:SectionToggles['Stopwatch']),
            @('Messages', $script:UI.MsgCard, $script:SectionToggles['Messages']),
            @('Tablet', $script:UI.TCCard, $script:SectionToggles['Tablet']),
            @('TabletZoom', $script:UI.TZCard, $script:UI.TZToggle),
            @('PcZoom', $script:UI.PZCard, $script:UI.PZToggle),
            @('Media', $script:UI.MediaCard, $script:UI.MediaToggle),
            @('Custom', $script:UI.CACard, $script:SectionToggles['Custom']))) {
            $name = $entry[0]; $card = $entry[1]; $toggle = $entry[2]
            $parts = Get-SectionParts $name
            if (-not $script:Cfg['Sec' + $name + 'Visible'] -or -not (Test-SectionHasContent $name $parts)) { $card.Visible = $false; continue }
            $card.Visible = $true
            $card.HeaderHeight = 26
            foreach ($child in @($card.Controls)) { if ($child -ne $toggle) { $child.Visible = $false } }
            Place $toggle 428 3 56 20
            $height = 31
            if ($toggle.Checked) { $height = Set-SectionContent $name $parts }
            Set-HeaderItems $name
            Place $card 10 $top 500 $height
            $top += $height + 3
        }
        Place $script:StatusLabel 14 $top 492 20
        $need = P ($top + 23)
        $area = [Windows.Forms.Screen]::FromControl($f).WorkingArea
        $max = $area.Height - (P 40)
        if ($need -le $max) {
            $f.AutoScroll = $false
            $f.ClientSize = New-Object Drawing.Size((P 520), $need)
        } else {
            $f.AutoScroll = $true
            $f.AutoScrollMinSize = New-Object Drawing.Size(0, $need)
            $f.ClientSize = New-Object Drawing.Size(((P 520) + [Windows.Forms.SystemInformation]::VerticalScrollBarWidth), $max)
        }
        if ($f.Visible -and $f.Bottom -gt $area.Bottom) { $f.Top = [Math]::Max($area.Top, $area.Bottom - $f.Height) }
    } finally { $f.ResumeLayout() }
}
function Apply-Settings {
    $u = $script:UI
    for ($i = 0; $i -lt 3; $i++) {
        $full = ([string]$script:Cfg.Presets[$i]).Replace("`r", ' ').Replace("`n", ' ')
        $t = $full
        if (-not $t) { $t = '(empty)' }
        if ($t.Length -gt 40) { $t = $t.Substring(0, 38) + '...' }
        $u.Quick[$i].Text = $t
        $script:Tips.SetToolTip($u.Quick[$i], $(if ($full) { $full } else { 'Empty - edit in Settings > Messages' }))
    }
    Update-CustomButtons
    Set-FormTitle
    $u.ShowScreen.Muted = -not (Test-ScrcpyReady)
    $script:Tips.SetToolTip($u.ShowScreen, $(if ($u.ShowScreen.Muted) { 'Not configured - click to set it up (Settings > Scrcpy)' } else { 'Opens the tablet screen on this PC (Scrcpy).' }))
    foreach ($pair in @(@($u.SwCard,'TitleStopwatch'), @($u.MsgCard,'TitleMessages'), @($u.TCCard,'TitleTablet'), @($u.TZCard,'TitleTabletZoom'), @($u.PZCard,'TitlePcZoom'), @($u.MediaCard,'TitleMedia'), @($u.CACard,'TitleCustom'))) { $pair[0].Title = Get-Name $pair[1] }
    foreach ($pair in @(@($u.SwStart,'SWStartName'), @($u.SwPause,'SWPauseName'), @($u.SwReset,'SWResetName'), @($u.Send,'MSGSendName'), @($u.Hide,'MSGHideName'), @($u.EditQuick,'MSGEditName'),
        @($u.ScrOn,'TCOnName'), @($u.ScrOff,'TCOffName'), @($u.ShowScreen,'TCShowName'), @($u.TZ[0],'TZConnectName'), @($u.TZ[1],'TZDisconnectName'), @($u.TZ[2],'TZMuteName'), @($u.TZ[3],'TZUnmuteName'), @($u.TZ[4],'TZAudioOffName'),
        @($u.ZStart,'PZStartName'), @($u.ZRight,'PZRightName'), @($u.ZLeft,'PZLeftName'), @($u.ZLeave,'PZLeaveName'), @($u.ZEnd,'PZEndName'), @($u.ZMuteAll,'PZMuteAllName'), @($u.ZHands,'PZHandsName'), @($u.ZCamera,'PZCameraName'), @($u.ZAudio,'PZAudioName'),
        @($u.MediaAll,'MPPlayName'), @($u.MediaPause,'MPPauseName'), @($u.MediaStop,'MPStopName'))) { $pair[0].Text = Get-Name $pair[1] }
    Refresh-Schedules
    foreach ($k in @('Stopwatch','Messages','Tablet','Custom')) { if ($script:SectionToggles -and $script:SectionToggles[$k]) { $script:SectionToggles[$k].SetSilently([bool]$script:Cfg['Show' + $k]) } }
    if ($u.MediaToggle) { $u.MediaToggle.SetSilently([bool]$script:Cfg.ShowMedia) }
    $script:MusicDir = Get-MusicDir
    $u.TZToggle.SetSilently([bool]$script:Cfg.TabletZoomEnabled); $u.TZCard.Dimmed = $false
    foreach ($b in $u.TZ) { $b.Enabled = $true }
    $u.PZToggle.SetSilently([bool]$script:Cfg.PcZoomEnabled); $u.PZCard.Dimmed = $false
    foreach ($b in $u.PZ) { $b.Enabled = $true }
    $u.CustomItem.Visible = $false
    $u.CustomItem.Text = 'Run: ' + $(if ($script:Cfg.CustomLabel) { [string]$script:Cfg.CustomLabel } else { 'Custom action' })
    $script:Clock.Interval = 1000
    Update-ZoomLeds
    Update-MainLayout
}
$U.TZToggle.Add_CheckedChanged({ $script:Cfg.TabletZoomEnabled = $script:UI.TZToggle.Checked; Save-Settings; Apply-Settings; Write-Log 'SETTINGS' 'TABLETZOOM' ([string]$script:Cfg.TabletZoomEnabled) })
$U.PZToggle.Add_CheckedChanged({ $script:Cfg.PcZoomEnabled = $script:UI.PZToggle.Checked; Save-Settings; Apply-Settings; Write-Log 'SETTINGS' 'PCZOOM' ([string]$script:Cfg.PcZoomEnabled) })


# ================================================================ ACTIONS
function Test-ScrcpyReady {
    $dir = [string]$script:Cfg.ScrcpyDir
    if (-not $dir) { return $false }
    [bool]((Test-Path -LiteralPath (Join-Path $dir 'ScrCpy.bat')) -or (Test-Path -LiteralPath (Join-Path $dir 'scrcpy.exe')))
}
function Update-ScrcpyLauncher {
    $h = $(if ($script:Cfg.ScrcpyUseMainAddress) { [string]$script:Cfg.Host } else { [string]$script:Cfg.AdbAddress })
    try {
        $r = Sync-ScrcpyLauncher ([string]$script:Cfg.ScrcpyDir) (Join-Path $script:Tools 'ScrCpy.template.bat') $h.Trim() ([string]$script:Cfg.ConnectPort).Trim()
    } catch { $r = 'ERROR ' + $_.Exception.Message }
    if ($r -ne 'OK') { Write-Log 'SCRCPY' 'SYNC' $r }
    return $r
}
function Start-ScrcpyBat($btn) {
    $sync = Update-ScrcpyLauncher
    $dir = [string]$script:Cfg.ScrcpyDir
    $bat = Join-Path $dir 'ScrCpy.bat'
    if (-not (Test-Path -LiteralPath $bat)) {
        $btn.Flash($false); Set-Status ('ScrCpy.bat not found in ' + $dir + ' - install it in Settings > Scrcpy.') 'error'; return
    }
    try {
        Start-Process -FilePath $env:ComSpec -ArgumentList ('/c "' + $bat + '"') -WorkingDirectory $dir | Out-Null
        $btn.Flash($true); Write-Log 'SCRCPY' 'START' $bat
        if ($sync -eq 'OK' -or $sync -like 'REPLACED*') { Set-Status 'Starting tablet screen (Scrcpy)...' 'ok' }
        else { Set-Status ('Starting Scrcpy, but saved settings were NOT applied: ' + $sync) 'warn' }
    } catch { $btn.Flash($false); Set-Status ('Scrcpy: ' + $_.Exception.Message) 'error' }
}
function Start-Custom($btn) {
    $path = [string]$script:Cfg.CustomPath
    if (-not (Test-Path -LiteralPath $path -PathType Leaf)) { $btn.Flash($false); Set-Status ('Not found: ' + $path) 'error'; return }
    try {
        $ext = [IO.Path]::GetExtension($path).ToLowerInvariant()
        $wd = Split-Path $path -Parent
        switch ($ext) {
            '.ps1' { Start-Process -FilePath (Get-PowerShellExe) -ArgumentList @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', (Quote-Arg $path)) -WorkingDirectory $wd | Out-Null }
            '.bat' { Start-Process -FilePath $env:ComSpec -ArgumentList ('/c "' + $path + '"') -WorkingDirectory $wd | Out-Null }
            '.cmd' { Start-Process -FilePath $env:ComSpec -ArgumentList ('/c "' + $path + '"') -WorkingDirectory $wd | Out-Null }
            default { Start-Process -FilePath $path -WorkingDirectory $wd | Out-Null }
        }
        $btn.Flash($true); Write-Log 'CUSTOM' 'START' $path
    } catch { $btn.Flash($false); Set-Status $_.Exception.Message 'error' }
}
function Test-Tablet($btn, $label) {
    Set-Status ('Testing ' + $script:Cfg.Host + ':' + $script:Cfg.Port + ' ...')
    Set-TestResult 'testing' ''
    if ($label) { $label.Text = 'Testing...'; $label.ForeColor = $Thm::Orange }
    Start-Bg $script:TcpCode @([string]$script:Cfg.Host, [int]$script:Cfg.Port, (Get-Url 'StopwatchStatusPath'), [int]$script:Cfg.Timeout) {
        param($r, $ctx)
        $state = 'fail'; $line = ''; $sub = ''
        if ($r -and $r.Tcp -and $r.Http -and $r.Http.Ok) {
            $state = 'ok'; $sub = 'HTTP ' + $r.Http.Code + '  ' + $r.Http.Ms + ' ms'
            $line = 'Succeeded - MacroDroid answered HTTP ' + $r.Http.Code + ' in ' + $r.Http.Ms + ' ms'
            Set-Status ('Tablet OK - TCP ' + $r.TcpMs + ' ms, MacroDroid HTTP ' + $r.Http.Code + ' in ' + $r.Http.Ms + ' ms') 'ok'
            $script:LastSuccess = Get-Date; Set-Connection 'ok' ''
        } elseif ($r -and $r.Tcp) {
            $state = 'warn'; $e = 'no reply'; if ($r.Http) { $e = $r.Http.Error; if ($r.Http.Code) { $e = 'HTTP ' + $r.Http.Code } }
            if (-not $e) { $e = 'no reply' }
            $sub = $e
            $line = 'Failed - port open, but MacroDroid did not answer ' + $script:Cfg.StopwatchStatusPath + ' (' + $e + ')'
            Set-Status ('Port open, but MacroDroid did not answer ' + $script:Cfg.StopwatchStatusPath + ': ' + $e) 'warn'
        } else {
            $e = 'timeout'; if ($r -and $r.Error) { $e = $r.Error }
            $sub = 'unreachable'
            $line = 'Failed - tablet unreachable (' + $e + ')'
            Set-Status ('Tablet unreachable (' + $e + '). Check Wi-Fi / hostname / MacroDroid HTTP server.') 'error'
        }
        Set-TestResult $state $sub
        if ($ctx.Btn) { if ($state -eq 'ok') { $ctx.Btn.Flash($true) } elseif ($state -eq 'warn') { $ctx.Btn.FlashWith($Thm::Orange) } else { $ctx.Btn.Flash($false) } }
        if ($ctx.Label) { try { $ctx.Label.Text = $line; $ctx.Label.ForeColor = $(if ($state -eq 'ok') { $Thm::Green } else { $Thm::Red }) } catch {} }
        Write-Log 'TEST' $(if ($state -eq 'ok') { 'OK' } elseif ($state -eq 'warn') { 'TCP-ONLY' } else { 'FAIL' }) $line
    } @{ Btn = $btn; Label = $label }
}
function Show-About {
    $m = 'Meeting Dashboard v' + $script:StageVersion + "`r`n`r`n" +
        'Profile: ' + $script:Scope + "`r`n" +
        'Program: ' + $PSScriptRoot + "`r`n" +
        'Settings & logs: ' + $script:DataDir + "`r`n" +
        'Tablet: http://' + $script:Cfg.Host + ':' + $script:Cfg.Port + "`r`n" +
        'Scrcpy folder: ' + $script:Cfg.ScrcpyDir
    [Windows.Forms.MessageBox]::Show($m, 'About', 0, 64) | Out-Null
}

# ---------------------------------------------------------------- Logs viewer
# Zips the latest log files and opens an e-mail. Nothing is sent without the user.
function Send-Logs {
    $dir = [Environment]::ExpandEnvironmentVariables([string]$script:Cfg.LogDir)
    $files = @()
    if (Test-Path -LiteralPath $dir) { $files = @(Get-ChildItem -LiteralPath $dir -Filter 'stage-*.csv' | Sort-Object Name -Descending | Select-Object -First 14) }
    if (-not $files.Count) { [Windows.Forms.MessageBox]::Show('There are no log files yet.', 'Send logs', 0, 64) | Out-Null; return }
    $warn = "The log files can contain the messages you sent, computer names and network addresses.`r`n`r`nPrepare them to send by e-mail?"
    if ([Windows.Forms.MessageBox]::Show($warn, 'Send logs', 4, 48) -ne 'Yes') { return }
    try {
        $destDir = Join-Path $env:USERPROFILE 'Downloads'
        if (-not (Test-Path -LiteralPath $destDir)) { $destDir = [IO.Path]::GetTempPath() }
        $zip = Join-Path $destDir ('MeetingDashboard_Logs_' + (Get-Date).ToString('yyyyMMdd-HHmm') + '.zip')
        Compress-Archive -LiteralPath @($files | ForEach-Object { $_.FullName }) -DestinationPath $zip -Force -ErrorAction Stop
    } catch {
        Write-Log 'LOGS' 'ERROR' $_.Exception.Message
        [Windows.Forms.MessageBox]::Show(("The log files could not be zipped:`r`n" + $_.Exception.Message), 'Send logs', 0, 48) | Out-Null
        return
    }
    Write-Log 'LOGS' 'PREPARED' $zip
    [Windows.Forms.MessageBox]::Show(("An e-mail to " + $script:ContactMail + " will open.`r`n`r`nAttach this file to it (drag it into the e-mail):`r`n" + $zip), 'Send logs', 0, 64) | Out-Null
    Start-Process explorer.exe ('/select,"' + $zip + '"')
    $mail = 'mailto:' + $script:ContactMail + '?subject=' + [uri]::EscapeDataString('Meeting Dashboard ' + $script:StageVersion + ' - logs') + '&body=' + [uri]::EscapeDataString("Please attach the zip file.`r`nWhat happened: ")
    Open-Link $mail
}
function Open-Logs {
    $d = New-Object StageUI.StageForm
    $d.Text = 'Meeting Dashboard - Logs'
    $d.ClientSize = New-Object Drawing.Size((P 900), (P 540))
    $d.StartPosition = 'CenterParent'
    if ($script:Form.Icon) { $d.Icon = $script:Form.Icon }
    $card = New-Card $d 'Activity log' 0x1F4CB $Thm::Blue ([Drawing.Color]::FromArgb(20, 84, 196)) 10 10 880 470
    $grid = New-Object Windows.Forms.DataGridView
    $grid.ReadOnly = $true; $grid.AllowUserToAddRows = $false; $grid.RowHeadersVisible = $false
    $grid.SelectionMode = 'FullRowSelect'; $grid.AutoSizeColumnsMode = 'Fill'; $grid.BorderStyle = 'None'
    $grid.BackgroundColor = [Drawing.Color]::White
    $grid.AlternatingRowsDefaultCellStyle.BackColor = [Drawing.Color]::FromArgb(243, 247, 253)
    $grid.ColumnHeadersDefaultCellStyle.Font = $Thm::F('Segoe UI', 9.5, [Drawing.FontStyle]::Bold)
    $grid.EnableHeadersVisualStyles = $false
    Place $grid 12 44 852 414
    $card.Controls.Add($grid)
    $load = {
        $tb = New-Object Data.DataTable
        foreach ($n in @('Time', 'Action', 'Result', 'Details')) { [void]$tb.Columns.Add($n) }
        $dir = [Environment]::ExpandEnvironmentVariables([string]$script:Cfg.LogDir)
        if (Test-Path -LiteralPath $dir) {
            $rows = @()
            foreach ($f in (Get-ChildItem -LiteralPath $dir -Filter 'stage-*.csv' | Sort-Object Name -Descending | Select-Object -First 7)) {
                try { $rows += @(Import-Csv -LiteralPath $f.FullName -Encoding UTF8) } catch {}
            }
            foreach ($r in ($rows | Sort-Object Time -Descending | Select-Object -First 2000)) { [void]$tb.Rows.Add($r.Time, $r.Action, $r.Result, $r.Details) }
        }
        $grid.DataSource = $tb
        if ($grid.Columns.Count -ge 4) { $grid.Columns[0].FillWeight = 22; $grid.Columns[1].FillWeight = 22; $grid.Columns[2].FillWeight = 12; $grid.Columns[3].FillWeight = 60 }
    }
    $null = New-Btn $d 'Refresh' 0x1F504 'Filled' $Thm::Blue 12 488 130 40 $load
    $null = New-Btn $d 'Open folder' 0x1F4C2 'Light' $Thm::Blue 150 488 150 40 {
        $dir = [Environment]::ExpandEnvironmentVariables([string]$script:Cfg.LogDir)
        if (Test-Path -LiteralPath $dir) { Start-Process explorer.exe $dir }
    }
    $null = New-Btn $d 'Send logs' 0x2709 'Filled' $Thm::Green 308 488 150 40 { Send-Logs }
    $null = New-Btn $d 'Close' 0x2716 'Light' $Thm::Red 760 488 128 40 { $this.FindForm().Close() }
    & $load
    [void]$d.ShowDialog($script:Form)
    $d.Dispose()
}

# ================================================================ SETTINGS
function Get-AdminHash([string]$Password, [byte[]]$Salt) {
    $k = New-Object Security.Cryptography.Rfc2898DeriveBytes($Password, $Salt, 100000)
    [Convert]::ToBase64String($k.GetBytes(32))
}
function Read-AdminPassword([string]$Title, [bool]$Confirm) {
    $d = New-Object StageUI.StageForm; $d.Text = $Title; $d.StartPosition = 'CenterParent'
    $d.ClientSize = New-Object Drawing.Size((P 340), (P 170)); $d.FormBorderStyle = 'FixedDialog'; $d.MaximizeBox = $false; $d.MinimizeBox = $false
    $null = New-Label $d 'Password' 16 12 300 22
    $a = New-Text $d '' 16 36 308 28; $a.UseSystemPasswordChar = $true
    $b = $null
    if ($Confirm) { $null = New-Label $d 'Repeat password' 16 68 300 22; $b = New-Text $d '' 16 92 308 28; $b.UseSystemPasswordChar = $true }
    $null = New-Btn $d 'OK' 0x2714 'Filled' $Thm::Blue 76 126 118 34 { $f = $this.FindForm(); $f.DialogResult = 'OK' }
    $null = New-Btn $d 'Cancel' 0x2716 'Light' $Thm::Red 206 126 118 34 { $f = $this.FindForm(); $f.DialogResult = 'Cancel' }
    $result = $null
    if ($d.ShowDialog() -eq 'OK') {
        if ($Confirm -and ($a.Text.Length -lt 4 -or $a.Text -cne $b.Text)) { [Windows.Forms.MessageBox]::Show('Use at least 4 characters and type the same password twice.', $Title, 0, 48) | Out-Null }
        else { $result = $a.Text }
    }
    $d.Dispose(); return $result
}
function Set-AdminPassword {
    $pw = Read-AdminPassword 'Set Admin password' $true
    if (-not $pw) { return $false }
    $salt = New-Object byte[] 16
    [Security.Cryptography.RandomNumberGenerator]::Create().GetBytes($salt)
    $script:Cfg.AdminHash = [Convert]::ToBase64String($salt) + ':' + (Get-AdminHash $pw $salt)
    Save-Settings; Write-Log 'ADMIN' 'PASSWORD-SET' ''
    return $true
}
function Unlock-Admin {
    $stored = [string]$script:Cfg.AdminHash
    if (-not $stored) { return (Set-AdminPassword) }
    $pw = Read-AdminPassword 'Admin' $false
    if (-not $pw) { return $false }
    $parts = $stored.Split(':')
    if ($parts.Count -eq 2 -and (Get-AdminHash $pw ([Convert]::FromBase64String($parts[0]))) -ceq $parts[1]) { return $true }
    Write-Log 'ADMIN' 'WRONG-PASSWORD' ''
    [Windows.Forms.MessageBox]::Show('Wrong password.', 'Admin', 0, 48) | Out-Null
    return $false
}
# Header switch of a section ON
function Set-SectionOpen([string]$name) {
    switch ($name) {
        'TabletZoom' { $script:Cfg.TabletZoomEnabled = $true }
        'PcZoom' { $script:Cfg.PcZoomEnabled = $true }
        default { $script:Cfg['Show' + $name] = $true }
    }
}
# ================================================================ MEETING TIMES & SONG DOWNLOAD
# Time chosen from two drop-down lists (hour : minutes), stored as "HH:mm" or empty.
function New-TimePick($parent, [string]$value, $x, $y) {
    $h = New-Object Windows.Forms.ComboBox; $mm = New-Object Windows.Forms.ComboBox
    foreach ($c in @($h, $mm)) { $c.DropDownStyle = 'DropDownList'; $c.Font = $Thm::F('Segoe UI', 9.5, [Drawing.FontStyle]::Regular) }
    [void]$h.Items.Add('--'); foreach ($n in 0..23) { [void]$h.Items.Add($n.ToString('00')) }
    foreach ($n in 0..11) { [void]$mm.Items.Add(($n * 5).ToString('00')) }
    $h.SelectedIndex = 0; $mm.SelectedIndex = 0
    if ($value -match '^\s*([01]?\d|2[0-3])[:.]([0-5]\d)\s*$') {
        $h.SelectedItem = ([int]$Matches[1]).ToString('00')
        $min = $Matches[2]
        if (-not $mm.Items.Contains($min)) { [void]$mm.Items.Add($min) }
        $mm.SelectedItem = $min
    }
    Place $h $x $y 62 28; $parent.Controls.Add($h)
    $null = New-Label $parent ':' ($x + 64) $y 10 28 11 'Bold'
    Place $mm ($x + 76) $y 62 28; $parent.Controls.Add($mm)
    @{ H = $h; M = $mm }
}
function Get-TimePick($pick) {
    if ($pick.H.SelectedIndex -le 0) { return '' }
    return ([string]$pick.H.SelectedItem + ':' + [string]$pick.M.SelectedItem)
}
function New-MinutesCombo($parent, [int]$value, $x, $y) {
    $c = New-Object Windows.Forms.ComboBox
    $c.DropDownStyle = 'DropDownList'; $c.Font = $Thm::F('Segoe UI', 9.5, [Drawing.FontStyle]::Regular)
    $list = @(5, 10, 15, 20, 30, 45, 60)
    if ($list -notcontains $value -and $value -ge 1 -and $value -le 120) { $list = @(($list + $value) | Sort-Object) }
    foreach ($n in $list) { [void]$c.Items.Add([string]$n) }
    $c.SelectedItem = [string]$value
    if ($c.SelectedIndex -lt 0) { $c.SelectedItem = '15' }
    Place $c $x $y 62 26; $parent.Controls.Add($c)
    $c
}

# jw.org language codes of the song book "Sing Out Joyfully"
$script:SongLangs = @(@('E', 'English'), @('G', 'Greek'), @('F', 'French'), @('M', 'Romanian'), @('AL', 'Albanian'))
function Get-DefaultSongLang {
    if ($script:Cfg.SongLang) { return [string]$script:Cfg.SongLang }
    switch ((Get-UICulture).TwoLetterISOLanguageName) { 'el' { 'G' } 'fr' { 'F' } 'ro' { 'M' } 'sq' { 'AL' } default { 'E' } }
}
function Get-SongLangName([string]$code) {
    foreach ($l in $script:SongLangs) { if ($l[0] -eq $code) { return $l[1] } }
    return ('Language code ' + $code)
}
function Get-SongFolder([string]$code) {
    $base = $env:PUBLIC
    if (-not $base) { $base = 'C:\Users\Public' }
    Join-Path $base ('Music\sjjm_' + $code)
}
# Upper-case code, or '' when it cannot be a jw.org language code.
function Format-SongCode([string]$text) {
    $c = ([string]$text).Trim().ToUpperInvariant()
    if ($c -match '^[A-Z]{1,6}(-[A-Z]{1,4})?$') { return $c }
    return ''
}
function Get-Mp3Count([string]$dir) { @(Get-ChildItem -LiteralPath $dir -Filter '*.mp3' -File -ErrorAction SilentlyContinue).Count }

$script:SongCheckCode = @'
param($Code)
try {
    [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
    $ProgressPreference = 'SilentlyContinue'
    $m = Invoke-RestMethod ('https://b.jw-cdn.org/apis/pub-media/GETPUBMEDIALINKS?output=json&pub=sjjm&fileformat=MP3&langwritten=' + $Code) -TimeoutSec 20
    $n = @($m.files.$Code.MP3 | Where-Object { $_.track -ge 1 -and $_.track -le 166 }).Count
    [pscustomobject]@{ Count = $n; Name = [string]$m.languages.$Code.name; Error = '' }
} catch { [pscustomobject]@{ Count = 0; Name = ''; Error = $_.Exception.Message } }
'@
# "Check" next to the code box of "Other": the answer is written into $label.
function Test-SongCode([string]$text, $label) {
    $code = Format-SongCode $text
    if (-not $code) { $label.ForeColor = $Thm::Red; $label.Text = 'Type the jw.org language code first (e.g. I = Italian).'; return }
    $label.ForeColor = $Thm::Muted; $label.Text = 'Checking jw.org ...'
    Start-Bg $script:SongCheckCode @($code) {
        param($r, $ctx)
        try {
            if ($r -and $r.Count -gt 0) {
                $ctx.Label.ForeColor = $Thm::Green
                $ctx.Label.Text = [string][char]0x2714 + ' ' + $(if ($r.Name) { $r.Name } else { $ctx.Code }) + ' - ' + $r.Count + ' songs'
            } else {
                $ctx.Label.ForeColor = $Thm::Red
                $ctx.Label.Text = 'No songs found for code ' + $ctx.Code + ' (or no internet).'
                if ($r -and $r.Error) { Write-Log 'SONGS' 'CHECK-ERROR' $r.Error }
            }
        } catch {}
    } @{ Label = $label; Code = $code }
}

# Runs in the background; $State is shared with the progress window.
$script:SongDownloadCode = @'
param($Code, $Out, $State)
try {
    [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
    $ProgressPreference = 'SilentlyContinue'
    New-Item -ItemType Directory -Force -Path $Out -ErrorAction Stop | Out-Null
    $media = Invoke-RestMethod ('https://b.jw-cdn.org/apis/pub-media/GETPUBMEDIALINKS?output=json&pub=sjjm&fileformat=MP3&langwritten=' + $Code) -TimeoutSec 30
    $list = @($media.files.$Code.MP3 | Where-Object { $_.track -ge 1 -and $_.track -le 166 } | Sort-Object track)
    if (-not $list.Count) { throw 'No songs found for this language.' }
    $State.Total = $list.Count
    $inRow = 0
    foreach ($item in $list) {
        if ($State.Cancel) { break }
        $part = ''
        try {
            $url = [uri][string]$item.file.url
            if ($url.Scheme -ne 'https') { throw 'Unexpected download address.' }
            $name = [IO.Path]::GetFileName($url.LocalPath)
            if ($name -notmatch '\.mp3$') { throw 'Unexpected file name.' }
            $file = Join-Path $Out $name
            if (-not (Test-Path -LiteralPath $file)) {
                $part = $file + '.part'
                Invoke-WebRequest -Uri $url.AbsoluteUri -OutFile $part -UseBasicParsing -TimeoutSec 120
                Move-Item -LiteralPath $part -Destination $file -Force -ErrorAction Stop
                $State.Added++
            }
            $inRow = 0
        } catch {
            $State.Failed++; $State.LastError = $_.Exception.Message; $inRow++
            if ($part) { Remove-Item -LiteralPath $part -Force -ErrorAction SilentlyContinue }
            if ($inRow -ge 5) { throw ('Download stopped: ' + $State.LastError) }
        }
        $State.Done++
    }
} catch { $State.Error = $_.Exception.Message }
$State.Finished = $true
'@

# Asks, downloads with a progress window, and returns the folder ('' = nothing to use).
function Invoke-SongDownload([string]$code) {
    $out = Get-SongFolder $code
    $ask = New-Object StageUI.StageForm; $ask.Text = 'Download songs'; $ask.ClientSize = New-Object Drawing.Size((P 460), (P 196)); $ask.StartPosition = 'CenterScreen'
    $ask.FormBorderStyle = 'FixedDialog'; $ask.MaximizeBox = $false; $ask.MinimizeBox = $false
    $null = New-Label $ask 'The songs will be downloaded from the official website jw.org' 10 14 440 30 10.5 'Bold' $null 'MiddleCenter'
    $null = New-Label $ask ('Language: ' + (Get-SongLangName $code)) 10 50 440 22 9.5 'Regular' $null 'MiddleCenter'
    $null = New-Label $ask ('Folder: ' + $out) 10 74 440 22 9 'Regular' $Thm::Muted 'MiddleCenter'
    $null = New-Label $ask 'Songs you already have are skipped.' 10 96 440 22 9 'Regular' $Thm::Muted 'MiddleCenter'
    $null = New-Btn $ask 'Download' 0x2B07 'Filled' $Thm::Green 72 138 156 40 { $this.FindForm().DialogResult = 'OK' }
    $null = New-Btn $ask 'Cancel' 0x2716 'Light' $Thm::Red 250 138 138 40 { $this.FindForm().DialogResult = 'Cancel' }
    $answer = $ask.ShowDialog(); $ask.Dispose()
    if ($answer -ne 'OK') { return '' }

    $script:SongState = [hashtable]::Synchronized(@{ Total = 0; Done = 0; Added = 0; Failed = 0; Cancel = $false; Finished = $false; Error = ''; LastError = '' })
    Write-Log 'SONGS' 'DOWNLOAD-STARTED' ($code + ' -> ' + $out)
    Start-Bg $script:SongDownloadCode @($code, $out, $script:SongState) $null $null
    $pd = New-Object StageUI.StageForm; $pd.Text = 'Download songs'; $pd.ClientSize = New-Object Drawing.Size((P 520), (P 196)); $pd.StartPosition = 'CenterScreen'
    $pd.FormBorderStyle = 'FixedDialog'; $pd.MaximizeBox = $false; $pd.MinimizeBox = $false
    $null = New-Label $pd 'Downloading from jw.org ...' 10 14 500 26 10.5 'Bold' $null 'MiddleCenter'
    $script:SongCount = New-Label $pd '...' 10 46 500 40 18 'Bold' $Thm::Green 'MiddleCenter'
    $track = New-Object Windows.Forms.Panel; $track.BackColor = [Drawing.Color]::FromArgb(214, 220, 232)
    Place $track 30 100 460 10; $pd.Controls.Add($track)
    $script:SongBar = New-Object Windows.Forms.Panel; $script:SongBar.BackColor = $Thm::Green
    Place $script:SongBar 0 0 0 10; $track.Controls.Add($script:SongBar)
    $null = New-Btn $pd 'Cancel' 0x2716 'Light' $Thm::Red 196 138 128 40 { $this.FindForm().Close() }
    $script:SongDialog = $pd
    $script:SongTimer = New-Object Windows.Forms.Timer
    $script:SongTimer.Interval = 200
    $script:SongTimer.Add_Tick({
        $s = $script:SongState
        if ($s.Total -gt 0) {
            $script:SongCount.Text = [string]$s.Done + ' / ' + $s.Total
            $script:SongBar.Width = P (460 * $s.Done / $s.Total)
        }
        if ($s.Finished) { $script:SongTimer.Stop(); $script:SongDialog.Close() }
    })
    $script:SongTimer.Start()
    [void]$pd.ShowDialog()
    $script:SongTimer.Stop(); $script:SongTimer.Dispose(); $pd.Dispose()
    $s = $script:SongState
    $cancelled = -not $s.Finished
    $s.Cancel = $true
    $count = Get-Mp3Count $out
    Write-Log 'SONGS' $(if ($s.Error) { 'ERROR' } elseif ($cancelled) { 'CANCELLED' } else { 'DOWNLOADED' }) ('new=' + $s.Added + ' failed=' + $s.Failed + ' total=' + $count + ' ' + $s.Error)
    $msg = 'New songs: ' + $s.Added + "`r`nSongs in the folder: " + $count + "`r`n`r`n" + $out
    if ($s.Error) { [Windows.Forms.MessageBox]::Show(($s.Error + "`r`n`r`n" + $msg), 'Download songs', 0, 48) | Out-Null }
    elseif (-not $cancelled) {
        if ($s.Failed) { $msg = 'Could not download: ' + $s.Failed + ' (press Download again to retry).' + "`r`n" + $msg }
        [Windows.Forms.MessageBox]::Show($msg, 'Download songs', 0, $(if ($s.Failed) { 48 } else { 64 })) | Out-Null
    }
    if ($count -gt 0) { return $out }
    return ''
}

function Open-Settings([string]$StartTab = 'General') {
    $d = New-Object StageUI.StageForm
    $d.Text = 'Settings - Meeting Dashboard (' + $script:Scope + ' profile)'
    $d.ClientSize = New-Object Drawing.Size((P 900), (P 636))
    $d.FormBorderStyle = 'FixedSingle'; $d.MaximizeBox = $false; $d.MinimizeBox = $false; $d.StartPosition = 'CenterParent'
    if ($script:Form.Icon) { $d.Icon = $script:Form.Icon }
    $F = @{}
    $pages = [ordered]@{}
    $tabsDef = @(@('General', 'General', 0x2699), @('Commands', 'Commands', 0x1F517), @('Quick', 'Messages', 0x26A1), @('Scrcpy', 'Scrcpy', 0x1F5A5), @('Media', 'Media', 0x266B),
                 @('TabletZoom', 'Tablet Zoom', 0x1F4F9), @('PcZoom', 'PC Zoom', 0x1F5A5), @('Custom', 'Custom Actions', 0x2328), @('Advanced', 'Admin', 0x1F39B), @('Backup', 'Backup & Restore', 0x1F4BE))
    $tabButtons = @()
    for ($ti = 0; $ti -lt $tabsDef.Count; $ti++) {
        $td = $tabsDef[$ti]
        $tx = 12 + ($ti % 5) * 176; $ty = 10 + [int][Math]::Floor($ti / 5) * 38
        $tb = New-Btn $d $td[1] $td[2] 'Tab' $Thm::Blue $tx $ty 170 34 {
            if ($this.Payload -eq 'Advanced' -and -not $F.Unlocked) { if (-not (Unlock-Admin)) { return }; $F.Unlocked = $true }
            foreach ($k in @($pages.Keys)) { $pages[$k].Visible = ($k -eq $this.Payload) }
            foreach ($o in $tabButtons) { $o.Selected = ($o.Payload -eq $this.Payload) }
        }
        $tb.Payload = $td[0]; $tb.TextSize = 9.5; $tb.IconSize = 11
        $tabButtons += $tb
    }
    $card = New-Card $d '' 0 $Thm::Blue $Thm::Blue 12 90 876 486
    foreach ($td in $tabsDef) {
        $pg = New-Object Windows.Forms.Panel
        $pg.BackColor = [Drawing.Color]::White
        Place $pg 10 8 854 466
        $pg.Visible = $false
        $card.Controls.Add($pg)
        $pages[$td[0]] = $pg
    }
    function Sec($pg, [int]$icon, [string]$title, $y) {
        $null = New-IconLabel $pg $icon 0 $y 28 28 13 $Thm::Blue
        $null = New-Label $pg $title 30 $y 600 28 12 'Bold'
    }
    $F.Feat = @{}
    function Chk($pg, [string]$key, [string]$text, $x, $y, $w) {
        $c = New-Object Windows.Forms.CheckBox
        $c.Text = $text; $c.Checked = [bool]$script:Cfg[($key + 'Visible')]; $c.BackColor = [Drawing.Color]::White
        $c.Font = $Thm::F('Segoe UI', 9.5, [Drawing.FontStyle]::Regular)
        Place $c $x $y $w 26; $pg.Controls.Add($c)
        $F.Feat[$key] = $c
    }

    $F.Sec = @{}
    function SecChk($pg, [string]$name, $x, $y, $w) {
        $c = New-Object Windows.Forms.CheckBox
        $c.Text = 'Show on main window'; $c.Checked = [bool]$script:Cfg['Sec' + $name + 'Visible']; $c.BackColor = [Drawing.Color]::White
        $c.Font = $Thm::F('Segoe UI', 9.5, [Drawing.FontStyle]::Bold)
        Place $c $x $y $w 24; $pg.Controls.Add($c); $c.BringToFront()
        $F.Sec[$name] = $c
    }

    $F.Name = @{}
    function Nam($pg, [string]$key, $x, $y, $w) { $F.Name[$key] = New-Text $pg (Get-Name $key) $x $y $w 26 }

    # ---- General
    $pg = $pages['General']
    Sec $pg 0x1F4F6 'Tablet (MacroDroid HTTP server)' 4
    $null = New-Label $pg 'Hostname or IP' 10 44 160 28
    $F.Host = New-Text $pg ([string]$script:Cfg.Host) 180 44 300 28
    $null = New-Label $pg 'Port' 500 44 50 28
    $F.Port = New-Text $pg ([string]$script:Cfg.Port) 550 44 90 28
    $null = New-Label $pg 'Status refresh (s)' 10 84 160 28
    $F.Refresh = New-Text $pg ([string]$script:Cfg.RefreshSeconds) 180 84 90 28
    $null = New-Label $pg 'HTTP timeout (ms)' 300 84 175 28
    $F.Timeout = New-Text $pg ([string]$script:Cfg.Timeout) 488 84 130 28
    $null = New-Btn $pg 'Setup wizard' 0x2139 'Light' $Thm::Blue 180 124 240 34 { $this.FindForm().Close(); Show-FirstRun }
    New-Line $pg 10 169 730
    Sec $pg 0x1F4CB 'Logs' 178
    $F.Logging = New-Object Windows.Forms.CheckBox
    $F.Logging.Text = 'Keep activity logs'; $F.Logging.Checked = [bool]$script:Cfg.Logging; $F.Logging.BackColor = [Drawing.Color]::White
    $F.Logging.Font = $Thm::F('Segoe UI', 10, [Drawing.FontStyle]::Regular)
    Place $F.Logging 10 216 300 28; $pg.Controls.Add($F.Logging)
    $null = New-Label $pg 'Log folder' 10 252 160 28
    $F.LogDir = New-Text $pg ([string]$script:Cfg.LogDir) 180 252 470 28
    $null = New-Btn $pg '' 0x1F4C2 'Light' $Thm::Blue 660 250 44 32 {
        $fb = New-Object Windows.Forms.FolderBrowserDialog
        if ($fb.ShowDialog() -eq 'OK') { $F.LogDir.Text = $fb.SelectedPath }
    }
    New-Line $pg 10 290 730
    Sec $pg 0x1F464 'Profile' 298
    $null = New-Label $pg 'Congregation name' 210 300 160 28
    $F.Congregation = New-Text $pg ([string]$script:Cfg.Congregation) 380 300 360 28
    $null = New-Label $pg ('This window edits the ' + $script:Scope + ' profile. Settings and logs are stored per Windows user in:') 10 332 730 26 9.5 'Regular' $Thm::Muted
    $null = New-Label $pg $script:DataDir 10 356 730 26 9.5 'Bold'
    New-Line $pg 10 384 730
    Sec $pg 0x2699 'Startup' 388
    $F.Start = @{}
    $startDef = @(@('StartWithWindows', 'Start Meeting Dashboard when Windows starts', 10, 418, 370), @('KeepAwake', 'Keep the PC awake while the Dashboard is running', 400, 418, 420), @('CheckUpdates', 'Check for a new version at startup (never installs by itself)', 10, 442, 500), @('UsageReport', 'Send anonymous usage report', 520, 442, 320))
    foreach ($sd in $startDef) {
        $cb = New-Object Windows.Forms.CheckBox
        $cb.Text = $sd[1]; $cb.Checked = [bool]$script:Cfg[$sd[0]]; $cb.BackColor = [Drawing.Color]::White
        $cb.Font = $Thm::F('Segoe UI', 9.5, [Drawing.FontStyle]::Regular)
        Place $cb $sd[2] $sd[3] $sd[4] 22; $pg.Controls.Add($cb)
        $F.Start[$sd[0]] = $cb
    }

    # ---- Commands: button name + path + Enable
    $pg = $pages['Commands']
    $F.Cmd = @{}
    $groups = @(
        @(0x23F1, 'Stopwatch', 'TitleStopwatch', @(@('StartPath','SWStart',''), @('StopPath','SWPause',''), @('ResetPath','SWReset',''), @('StopwatchStatusPath','SWClock','Clock / status'))),
        @(0x1F4AC, 'Messages', 'TitleMessages', @(@('ShowPath','MSGSend',''), @('HidePath','MSGHide',''), @('MsgStatusPath','MSGStatus','Read status'))),
        @(0x1F4F1, 'Tablet Control', 'TitleTablet', @(@('ScreenOnPath','TCOn',''), @('ScreenOffPath','TCOff',''), @('ScreenStatusPath','TCCheck','Screen status'), @('BatteryPath','TCBattery','Battery'), @('ChargingPath','TCCharge','Charging'))))
    $y = 0
    foreach ($g in $groups) {
        $null = New-IconLabel $pg $g[0] 0 $y 28 28 13 $Thm::Blue
        $null = New-Label $pg $g[1] 30 $y 180 28 12 'Bold'
        SecChk $pg ($g[2] -replace '^Title', '') 230 ($y + 1) 180
        $null = New-Label $pg 'Section name' 420 $y 100 28 9 'Regular' $Thm::Muted
        Nam $pg $g[2] 524 ($y + 1) 230
        $y += 28
        foreach ($c in $g[3]) {
            if ($c[2]) { $null = New-Label $pg $c[2] 30 $y 200 26 9 } else { Nam $pg ($c[1] + 'Name') 30 $y 200 }
            $F.Cmd[$c[0]] = New-Text $pg ([string]$script:Cfg[$c[0]]) 244 $y 330 25
            Chk $pg $c[1] 'Enable' 592 $y 66
            $y += 27
        }
        $y += 3
    }
    $null = New-Label $pg 'Left box = name on the button. Right box = MacroDroid path.' 30 $y 380 22 9 'Regular' $Thm::Muted
    $null = New-Btn $pg 'Restore default paths' 0x1F504 'Light' $Thm::Purple 660 ($y - 34) 190 32 {
        foreach ($k in @($F.Cmd.Keys)) { $F.Cmd[$k].Text = [string]$script:Defaults[$k] }
    }
    $null = New-Label $pg ('Base URL: http://' + $script:Cfg.Host + ':' + $script:Cfg.Port) 420 $y 420 22 9 'Regular' $Thm::Muted

    # ---- Quick messages
    $pg = $pages['Quick']
    Sec $pg 0x26A1 'Quick Messages (saved in your user settings)' 4
    $F.Q = @()
    for ($i = 0; $i -lt 3; $i++) {
        $null = New-Label $pg ('Quick message ' + ($i + 1)) 10 (44 + $i * 96) 200 24 10 'Bold'
        $F.Q += New-Text $pg ([string]$script:Cfg.Presets[$i]) 10 (70 + $i * 96) 730 60 $true
        Chk $pg ('MSGQ' + ($i + 1)) 'Show button' 620 (44 + $i * 96) 130
    }
    $null = New-Label $pg 'Main window buttons' 10 384 200 26 10 'Bold'
    Nam $pg 'MSGScheduledName' 214 384 150
    Chk $pg 'MSGScheduled' 'Enable' 372 384 80
    Nam $pg 'MSGEditName' 480 384 150
    Chk $pg 'MSGEdit' 'Enable' 638 384 80
    $null = New-Label $pg 'Section name, Send and Hide are in the Commands tab.' 10 418 700 24 9 'Regular' $Thm::Muted
    $null = New-Btn $pg 'Restore Default Messages' 0x21BA 'Light' $Thm::Blue 445 334 295 34 {
        $defaults = @('Απάντηση Zoom','Αλλαγή ομιλητή ...','Τελική προσευχή ...')
        for ($j=0; $j -lt 3; $j++) { $F.Q[$j].Text = $defaults[$j] }
        $F.DefSecs.Text = '60'
    }
    $null = New-Label $pg 'Default display time (s)' 10 334 200 28
    $F.DefSecs = New-Text $pg ([string]$script:Cfg.DefaultSeconds) 214 334 80 28

    # ---- Scrcpy
    $pg = $pages['Scrcpy']
    Sec $pg 0x1F5A5 'Scrcpy - Wireless debugging (one-time setup per PC)' 0
    Nam $pg 'TCShowName' 634 2 128
    Chk $pg 'TCShow' 'Enable' 772 2 80
    $guide = New-Card $pg 'Setup guide on the tablet' 0x1F4F1 ([Drawing.Color]::FromArgb(52, 132, 230)) ([Drawing.Color]::FromArgb(30, 100, 200)) 0 30 754 148
    $steps = @(
        '1  Settings > About tablet: tap "OS version" 7 times.',
        '2  Developer options: turn ON "Wireless debugging" and "USB debugging (Security settings)" (for control).',
        '3  First time only: "Pair device with pairing code". Type the pairing port and code, press PAIR.',
        '4  Type the CONNECTION port from the main Wireless debugging screen. Press CONNECT, then TEST.',
        '5  Press SAVE.',
        '6  After a tablet restart, check the connection port again.')
    for ($i = 0; $i -lt $steps.Count; $i++) { $null = New-Label $guide $steps[$i] 12 (34 + $i * 18) 730 19 9 }
    $null = New-Label $pg 'Tablet address' 0 210 200 18 8.5 'Bold'
    $null = New-Label $pg 'Pairing port' 268 210 110 20 9 'Bold'
    $null = New-Label $pg 'Pairing code (not saved)' 378 210 170 20 9 'Bold'
    $null = New-Label $pg 'Connection port' 560 210 140 20 9 'Bold'
    $F.AdbAddr = New-Text $pg $(if ($script:Cfg.ScrcpyUseMainAddress) { [string]$script:Cfg.Host } else { [string]$script:Cfg.AdbAddress }) 0 232 258 28
    $F.ScrUseMain = New-Object Windows.Forms.CheckBox
    $F.ScrUseMain.Text = 'Use main tablet address'; $F.ScrUseMain.Checked = [bool]$script:Cfg.ScrcpyUseMainAddress
    $F.ScrUseMain.BackColor = [Drawing.Color]::White
    Place $F.ScrUseMain 0 188 250 18; $pg.Controls.Add($F.ScrUseMain)
    $F.AdbAddr.Enabled = -not $F.ScrUseMain.Checked
    $F.ScrUseMain.Add_CheckedChanged({
        if ($F.ScrUseMain.Checked) { $F.AdbAddr.Text = $F.Host.Text.Trim() }
        $F.AdbAddr.Enabled = -not $F.ScrUseMain.Checked
    })
    $F.Host.Add_TextChanged({ if ($F.ScrUseMain.Checked) { $F.AdbAddr.Text = $F.Host.Text.Trim() } })
    $F.PairPort = New-Text $pg ([string]$script:Cfg.PairPort) 268 232 100 28
    $F.PairCode = New-Text $pg '' 378 232 170 28
    $F.ConnPort = New-Text $pg ([string]$script:Cfg.ConnectPort) 560 232 110 28
    $F.AdbOut = New-Text $pg '' 0 310 754 62 $true
    $F.AdbOut.ReadOnly = $true; $F.AdbOut.BackColor = [Drawing.Color]::FromArgb(246, 248, 252)
    $F.AdbOut.Font = New-Object Drawing.Font('Consolas', 9)
    $adbRun = {
        param([string]$argsLine, $btn, [string]$okPattern)
        $exe = Join-Path $F.ScrDir.Text.Trim() 'adb.exe'
        $F.AdbOut.Text = '> adb ' + ($argsLine -replace '\s\d{6}$', ' ******')
        Start-Bg $script:ProcCode @($exe, $argsLine, (Split-Path $exe -Parent), 20000) {
            param($r, $ctx)
            $out = $(if ($r) { [string]$r.Output } else { 'no result' })
            $ctx.Box.AppendText("`r`n" + $out)
            if ($ctx.Ok -eq '(?m)^device') {
                $msg = 'TEST OK - tablet connected.'
                if ($out -notmatch '(?m)^device') {
                    $why = 'No answer. Check Wi-Fi and Wireless debugging.'
                    if ($out -match 'not found') { $why = 'Not connected. Check the connection port and press CONNECT.' }
                    if ($out -match 'offline') { $why = 'Tablet is offline. Turn Wireless debugging off and on.' }
                    if ($out -match 'unauthorized') { $why = 'This PC is not authorised. PAIR again.' }
                    $msg = 'TEST FAILED - ' + $why
                }
                $ctx.Box.AppendText("`r`n`r`n" + $msg)
            }
            $good = ($r -and $out -match $ctx.Ok -and $out -notmatch '(?i)fail|unable|error|cannot')
            $ctx.Btn.Flash([bool]$good)
            Write-Log 'ADB' $(if ($good) { 'OK' } else { 'ERROR' }) ($out -replace '\s+', ' ')
        } @{ Box = $F.AdbOut; Btn = $btn; Ok = $okPattern }
    }
    $null = New-Btn $pg 'Pair' 0x1F511 'Filled' $Thm::Blue 0 270 130 34 {
        $code = $F.PairCode.Text.Trim()
        if ($code -notmatch '^\d{6}$' -or -not $F.PairPort.Text.Trim() -or -not $F.AdbAddr.Text.Trim()) { $this.Flash($false); $F.AdbOut.Text = 'Enter tablet address, pairing port and the 6-digit pairing code.'; return }
        & $adbRun ('pair ' + $F.AdbAddr.Text.Trim() + ':' + $F.PairPort.Text.Trim() + ' ' + $code) $this '(?i)successfully paired'
        $F.PairCode.Text = ''
    }
    $null = New-Btn $pg 'Connect' 0x1F517 'Filled' $Thm::Green 138 270 140 34 {
        & $adbRun ('connect ' + $F.AdbAddr.Text.Trim() + ':' + $F.ConnPort.Text.Trim()) $this '(?i)connected to'
    }
    $null = New-Btn $pg 'Test' 0x2714 'Light' $Thm::Teal 286 270 110 34 {
        & $adbRun ('-s ' + $F.AdbAddr.Text.Trim() + ':' + $F.ConnPort.Text.Trim() + ' get-state') $this '(?m)^device'
    }
    $null = New-Btn $pg 'Disconnect' 0x1F50C 'Light' $Thm::Red 404 270 140 34 { & $adbRun 'disconnect' $this '(?i)disconnected' }
    $null = New-Btn $pg 'Devices' 0x1F4CB 'Light' $Thm::Blue 552 270 120 34 { & $adbRun 'devices -l' $this '(?i)list of devices' }
    $null = New-Label $pg 'Scrcpy folder' 0 384 110 30 9.5 'Bold'
    $F.ScrDir = New-Text $pg ([string]$script:Cfg.ScrcpyDir) 112 386 460 28
    $null = New-Btn $pg '' 0x1F4C2 'Light' $Thm::Blue 580 384 44 32 {
        $fb = New-Object Windows.Forms.FolderBrowserDialog
        $fb.SelectedPath = $F.ScrDir.Text
        if ($fb.ShowDialog() -eq 'OK') { $F.ScrDir.Text = $fb.SelectedPath }
    }
    $F.ScrState = New-Label $pg '' 632 384 122 32 9 'Bold' $Thm::Muted
    $scrInstall = {
        param($btn, [string]$source)
        $dir = $F.ScrDir.Text.Trim()
        if (-not $dir) { $btn.Flash($false); return }
        $prm = @{ InstallPath = $dir; TabletHost = $F.AdbAddr.Text.Trim(); ConnectionPort = $F.ConnPort.Text.Trim() }
        if ($source) { $prm.Source = $source }
        $F.AdbOut.Text = 'Installing Scrcpy to ' + $dir + ' ...'
        Start-Bg $script:ScriptCode @((Join-Path $script:Tools 'Install-Scrcpy.ps1'), $prm) {
            param($r, $ctx)
            $ctx.Box.Text = $(if ($r) { [string]$r.Output } else { 'no result' })
            $ctx.Btn.Flash([bool]($r -and $r.Ok)); & $ctx.Refresh
            Write-Log 'SCRCPY' $(if ($r -and $r.Ok) { 'INSTALLED' } else { 'INSTALL-FAILED' }) (([string]$ctx.Box.Text) -replace '\s+', ' ')
        } @{ Box = $F.AdbOut; Btn = $btn; Refresh = $scrRefresh }
    }
    $scrRefresh = {
        $dir = $F.ScrDir.Text.Trim()
        if ($dir -and (Test-Path -LiteralPath (Join-Path $dir 'scrcpy.exe'))) { $F.ScrState.Text = 'Installed'; $F.ScrState.ForeColor = $Thm::Green }
        else { $F.ScrState.Text = 'Not installed'; $F.ScrState.ForeColor = $Thm::Red }
    }
    $payload = Join-Path $PSScriptRoot 'payload\scrcpy'
    $hasPayload = [bool](Get-ChildItem -LiteralPath $payload -Recurse -Include 'scrcpy.exe', 'scrcpy-win*.zip' -ErrorAction SilentlyContinue | Select-Object -First 1)
    $instBtn = New-Btn $pg 'Install Scrcpy' 0x2B07 'Filled' $Thm::Green 0 424 180 40 { & $scrInstall $this '' }
    $instBtn.Enabled = $hasPayload -or (Test-Path -LiteralPath (Join-Path ([string]$script:Cfg.ScrcpyDir) 'scrcpy.exe'))
    
    $null = New-Btn $pg 'Install from ZIP...' 0x1F4E6 'Light' $Thm::Green 188 424 190 40 {
        $of = New-Object Windows.Forms.OpenFileDialog
        $of.Filter = 'Scrcpy release (scrcpy-win64-*.zip)|*.zip'
        if ($of.ShowDialog() -eq 'OK') { & $scrInstall $this $of.FileName }
    }
    $null = New-Btn $pg 'Download official Scrcpy' 0x2B07 'Light' $Thm::Blue 386 424 368 40 {
        $dir=$F.ScrDir.Text.Trim()
        if(-not $dir){return}
        if([Windows.Forms.MessageBox]::Show('Download official Scrcpy v5.2 from GitHub and install into '+$dir+'?', 'Scrcpy download', 4, 32) -ne 'Yes'){return}
        $F.AdbOut.Text='Downloading official Scrcpy v5.2 (SHA256 verified)...'
        Start-Bg $script:ScriptCode @((Join-Path $script:Tools 'Download-Install-Scrcpy.ps1'), @{InstallPath=$dir;TabletHost=$F.AdbAddr.Text.Trim();ConnectionPort=$F.ConnPort.Text.Trim()}) {
            param($r,$ctx)
            $ctx.Box.Text=$(if($r){[string]$r.Output}else{'No result'})
            $ctx.Btn.Flash([bool]($r -and $r.Ok))
            Write-Log 'SCRCPY' $(if ($r -and $r.Ok) { 'INSTALLED' } else { 'DOWNLOAD-FAILED' }) (([string]$ctx.Box.Text) -replace '\s+', ' ')
            & $ctx.Refresh
        } @{Box=$F.AdbOut;Btn=$this;Refresh=$scrRefresh}
    }
    & $scrRefresh

    # ---- Tablet Zoom
    $pg = $pages['TabletZoom']
    Sec $pg 0x1F4F9 'Tablet Zoom Control' 0
    SecChk $pg 'TabletZoom' 640 2 210
    $null = New-Label $pg 'Section name' 10 36 120 26
    Nam $pg 'TitleTabletZoom' 170 36 300
    $null = New-Label $pg 'Meeting link' 10 68 120 28
    $F.ZoomLink = New-Text $pg ([string]$script:Cfg.ZoomLink) 170 68 570 28
    $null = New-Label $pg 'Button name' 10 102 150 20 9 'Regular' $Thm::Muted
    $null = New-Label $pg 'MacroDroid path' 170 102 200 20 9 'Regular' $Thm::Muted
    $F.TZPath = @{}
    $specs = @(@('TZConnect','Connect','TZJoinPath'), @('TZDisconnect','Disconnect','TZLeavePath'), @('TZMute','Mute','TZMutePath'), @('TZUnmute','Unmute','TZUnmutePath'), @('TZAudioOff','Audio Off','TZAudioOffPath'))
    for ($i = 0; $i -lt $specs.Count; $i++) {
        $sp = $specs[$i]; $y = 124 + $i * 36
        Nam $pg ($sp[0] + 'Name') 10 $y 150
        $F.TZPath[$sp[2]] = New-Text $pg ([string]$script:Cfg[$sp[2]]) 170 $y 390 28
        Chk $pg $sp[0] 'Enable' 576 ($y + 1) 90
    }
    $null = New-Label $pg 'Buttons that are not enabled are grey in the main window. Test your MacroDroid macro first, then enable it.' 10 310 830 24 9.5 'Regular' $Thm::Muted

    # ---- PC Zoom
    $pg = $pages['PcZoom']
    Sec $pg 0x1F5A5 'PC Zoom Control' 0
    SecChk $pg 'PcZoom' 640 2 210
    $null = New-Label $pg 'Section name' 10 26 120 24
    Nam $pg 'TitlePcZoom' 140 26 300
    $null = New-Label $pg 'Meeting link' 10 54 120 24
    $F.PcZoomLink = New-Text $pg ([string]$script:Cfg.PcZoomLink) 140 54 600 24
    $null = New-Label $pg 'Button name' 140 80 200 18 9 'Regular' $Thm::Muted
    $null = New-Label $pg 'Keyboard shortcut' 354 80 200 18 9 'Regular' $Thm::Muted
    $F.PcKey = @{}
    # key, label, settings key of the shortcut ('' = none), note shown instead of a text box
    $pcSpecs = @(
        @('PZStart','Join Meeting','','Uses the meeting link above'),
        @('PZLeft','2nd Screen Left','CA2Target',''),
        @('PZRight','2nd Screen Right','CA1Target',''),
        @('PZLeave','Leave Meeting','HkLeave',''),
        @('PZEnd','End for All','','Same shortcut as Leave Meeting'),
        @('PZMuteAll','Mute All','HkMuteAll',''),
        @('PZHands','Lower Hands','','No shortcut - clicks the button inside Zoom'),
        @('PZCamera','Camera','HkCamera',''),
        @('PZAudio','Audio','HkAudio',''))
    for ($i = 0; $i -lt $pcSpecs.Count; $i++) {
        $sp = $pcSpecs[$i]; $y = 100 + $i * 33
        Nam $pg ($sp[0] + 'Name') 140 $y 200
        if ($sp[2]) { $F.PcKey[$sp[2]] = New-Text $pg ([string]$script:Cfg[$sp[2]]) 354 $y 330 26 }
        else { $null = New-Label $pg $sp[3] 354 $y 330 26 9 'Regular' $Thm::Muted }
        Chk $pg $sp[0] 'Enable' 700 $y 90
    }
    $null = New-Label $pg 'Buttons that are not enabled are grey in the main window. Test the shortcut in Zoom first, then enable it.' 10 402 830 24 9.5 'Regular' $Thm::Muted
    $F.Global = New-Object Windows.Forms.CheckBox; $F.Global.Checked = [bool]$script:Cfg.PcZoomGlobalKeys

    # ---- Media
    $pg = $pages['Media']
    Sec $pg 0x266B 'Music - songs' 0
    SecChk $pg 'Media' 660 4 190
    $null = New-Label $pg 'Section name' 10 34 110 26
    Nam $pg 'TitleMedia' 122 34 420
    $null = New-Label $pg 'Songs language' 10 68 110 28
    $F.SongLang = New-Object Windows.Forms.ComboBox
    $F.SongLang.DropDownStyle = 'DropDownList'; $F.SongLang.Font = $Thm::F('Segoe UI', 9.5, [Drawing.FontStyle]::Regular)
    foreach ($l in $script:SongLangs) { [void]$F.SongLang.Items.Add($l[1]) }
    [void]$F.SongLang.Items.Add('Other')
    Place $F.SongLang 122 68 190 28; $pg.Controls.Add($F.SongLang)
    $F.SongCode = New-Text $pg '' 320 68 56 28
    $F.SongCheck = New-Btn $pg 'Check' 0x2714 'Light' $Thm::Teal 384 66 90 32 { Test-SongCode $F.SongCode.Text $F.SongNote }
    $F.SongNote = New-Label $pg '' 122 98 620 22 8.5 'Regular' $Thm::Muted
    $F.SongShow = {
        $other = ($F.SongLang.SelectedIndex -eq $script:SongLangs.Count)
        $F.SongCode.Visible = $other; $F.SongCheck.Visible = $other
        $F.SongNote.ForeColor = $Thm::Muted
        $F.SongNote.Text = $(if ($other) { 'Type the jw.org language code (e.g. I = Italian) and press Check.' } else { 'Choose: English, Greek, French, Romanian, Albanian, Other' })
    }
    $start = Get-DefaultSongLang
    $F.SongLang.SelectedIndex = $script:SongLangs.Count
    for ($i = 0; $i -lt $script:SongLangs.Count; $i++) { if ($script:SongLangs[$i][0] -eq $start) { $F.SongLang.SelectedIndex = $i } }
    if ($F.SongLang.SelectedIndex -eq $script:SongLangs.Count) { $F.SongCode.Text = $start }
    & $F.SongShow
    $F.SongLang.Add_SelectedIndexChanged({ & $F.SongShow })
    $F.GetSongCode = {
        if ($F.SongLang.SelectedIndex -lt $script:SongLangs.Count) { return $script:SongLangs[$F.SongLang.SelectedIndex][0] }
        return (Format-SongCode $F.SongCode.Text)
    }
    $null = New-Btn $pg 'Download songs from jw.org' 0x2B07 'Filled' $Thm::Green 482 66 270 32 {
        $code = [string](& $F.GetSongCode)
        if (-not $code) { [Windows.Forms.MessageBox]::Show('Type the jw.org language code first (e.g. I = Italian).', 'Download songs', 0, 48) | Out-Null; return }
        $folder = Invoke-SongDownload $code
        if ($folder) {
            $F.MusicDir.Text = $folder; $F.MusicCustom = $folder
            # the download is kept even if Settings is closed with Cancel
            $script:Cfg.MusicDir = $folder; $script:Cfg.SongLang = $code; Save-Settings; $script:MusicDir = Get-MusicDir
        }
        & $F.MusicRefresh
    }
    $null = New-Label $pg 'Music folder' 10 126 110 28
    $F.MusicDir = New-Text $pg (Get-MusicDir) 122 126 520 28
    $F.MusicDir.ReadOnly = $true; $F.MusicDir.BackColor = [Drawing.Color]::FromArgb(246, 248, 252)
    $F.MusicCustom = [string]$script:Cfg.MusicDir
    $F.MusicCount = New-Label $pg '' 650 128 200 24 9 'Bold'
    $F.MusicRefresh = {
        $dir = [Environment]::ExpandEnvironmentVariables($F.MusicDir.Text)
        $n = Get-Mp3Count $dir
        if (-not (Test-Path -LiteralPath $dir)) { $F.MusicCount.Text = 'Folder not found.'; $F.MusicCount.ForeColor = $Thm::Orange }
        elseif ($n -eq 0) { $F.MusicCount.Text = 'No MP3 files yet.'; $F.MusicCount.ForeColor = $Thm::Orange }
        else { $F.MusicCount.Text = ([string]$n + ' MP3 file(s) found.'); $F.MusicCount.ForeColor = $Thm::Green }
    }
    $null = New-Btn $pg 'Open Folder' 0x1F4C2 'Filled' $Thm::Blue 10 162 160 34 {
        $dir = [Environment]::ExpandEnvironmentVariables($F.MusicDir.Text)
        try { New-Item -ItemType Directory -Force -Path $dir -ErrorAction Stop | Out-Null; Start-Process explorer.exe ('"' + $dir + '"'); Write-Log 'MEDIA' 'OPEN-FOLDER' $dir }
        catch { $this.Flash($false); [Windows.Forms.MessageBox]::Show(('Cannot open the folder:' + "`r`n" + $_.Exception.Message), 'Media', 0, 48) | Out-Null }
        & $F.MusicRefresh
    }
    $null = New-Btn $pg 'Add MP3 Files...' 0x2795 'Filled' $Thm::Orange 178 162 180 34 {
        $dir = [Environment]::ExpandEnvironmentVariables($F.MusicDir.Text)
        $of = New-Object Windows.Forms.OpenFileDialog
        $of.Filter = 'MP3 files (*.mp3)|*.mp3'; $of.Multiselect = $true; $of.Title = 'Select the MP3 files to add'
        if ($of.ShowDialog() -ne 'OK') { return }
        try { New-Item -ItemType Directory -Force -Path $dir -ErrorAction Stop | Out-Null }
        catch { [Windows.Forms.MessageBox]::Show(('Cannot create the music folder:' + "`r`n" + $_.Exception.Message), 'Media', 0, 48) | Out-Null; return }
        $added = 0; $skipped = 0; $failed = 0
        foreach ($src in $of.FileNames) {
            if ((Split-Path $src -Parent).TrimEnd('\') -ieq $dir.TrimEnd('\')) { $skipped++; continue }
            $dst = Join-Path $dir ([IO.Path]::GetFileName($src))
            if (Test-Path -LiteralPath $dst) {
                $a = [Windows.Forms.MessageBox]::Show(('"' + [IO.Path]::GetFileName($src) + '" already exists in the music folder.' + "`r`n`r`nYes = Replace     No = Skip     Cancel = Stop"), 'Add MP3 Files', 3, 32, 256)
                if ($a -eq 'Cancel') { break }
                if ($a -ne 'Yes') { $skipped++; continue }
            }
            try { Copy-Item -LiteralPath $src -Destination $dst -Force -ErrorAction Stop; $added++ }
            catch { $failed++; Write-Log 'MEDIA' 'ADD-ERROR' ($src + ' - ' + $_.Exception.Message) }
        }
        & $F.MusicRefresh
        Write-Log 'MEDIA' 'ADD-FILES' ('added=' + $added + ' skipped=' + $skipped + ' failed=' + $failed + ' -> ' + $dir)
        $this.Flash($failed -eq 0)
        [Windows.Forms.MessageBox]::Show(('Added: ' + $added + "`r`nSkipped: " + $skipped + "`r`nFailed: " + $failed + "`r`n`r`nFolder: " + $dir), 'Add MP3 Files', 0, $(if ($failed) { 48 } else { 64 })) | Out-Null
    }
    $null = New-Btn $pg 'Refresh' 0x1F504 'Light' $Thm::Blue 366 162 110 34 { & $F.MusicRefresh }
    $null = New-Btn $pg 'Change...' 0x270F 'Light' $Thm::Purple 484 162 130 34 {
        $fb = New-Object Windows.Forms.FolderBrowserDialog
        $fb.Description = 'Select the folder with the MP3 files'
        $fb.SelectedPath = $F.MusicDir.Text
        if ($fb.ShowDialog() -eq 'OK') { $F.MusicDir.Text = $fb.SelectedPath; $F.MusicCustom = $fb.SelectedPath; & $F.MusicRefresh }
    }
    & $F.MusicRefresh

    $null = New-Label $pg 'Buttons on main window' 10 206 300 22 10 'Bold'
    $col = 0
    foreach ($k in @('MPPlay', 'MPPause', 'MPStop')) {
        Nam $pg ($k + 'Name') (10 + $col * 280) 230 170
        Chk $pg $k 'Enable' (188 + $col * 280) 230 80
        $col++
    }
    $null = New-Label $pg 'Play All: random order, non-stop, until Stop.' 10 258 600 22 9 'Regular' $Thm::Muted

    $null = New-Label $pg 'Meeting times' 10 288 300 22 10 'Bold'
    $null = New-Label $pg 'When does your meeting start? The music stops by itself at that time (30 s fade out).' 10 312 700 22 9 'Regular' $Thm::Muted
    $F.Time = @{}
    $null = New-Label $pg 'Midweek meeting' 10 340 150 28 9.5
    $F.Time['Midweek'] = New-TimePick $pg ([string]$script:Cfg.MidweekTime) 170 340
    $null = New-Label $pg 'Weekend meeting' 10 374 150 28 9.5
    $F.Time['Weekend'] = New-TimePick $pg ([string]$script:Cfg.WeekendTime) 170 374
    $F.AutoStop = New-Object Windows.Forms.CheckBox
    $F.AutoStop.Text = 'Stop the music automatically'; $F.AutoStop.Checked = [bool]$script:Cfg.AutoStopEnabled; $F.AutoStop.BackColor = [Drawing.Color]::White
    $F.AutoStop.Font = $Thm::F('Segoe UI', 9.5, [Drawing.FontStyle]::Regular)
    Place $F.AutoStop 360 340 400 26; $pg.Controls.Add($F.AutoStop)
    $F.AutoStart = New-Object Windows.Forms.CheckBox
    $F.AutoStart.Text = 'Start the music automatically'; $F.AutoStart.Checked = [bool]$script:Cfg.AutoStartEnabled; $F.AutoStart.BackColor = [Drawing.Color]::White
    $F.AutoStart.Font = $Thm::F('Segoe UI', 9.5, [Drawing.FontStyle]::Regular)
    Place $F.AutoStart 360 374 230 26; $pg.Controls.Add($F.AutoStart)
    $F.AutoMinutes = New-MinutesCombo $pg ([int]$script:Cfg.AutoStartMinutes) 594 374
    $null = New-Label $pg 'minutes before' 664 374 160 26 9.5

    # ---- Custom Actions
    $pg = $pages['Custom']
    $null = New-IconLabel $pg 0x2328 0 4 28 28 13 $Thm::Blue
    $null = New-Label $pg 'Custom Actions - 3 buttons' 30 4 380 28 12 'Bold'
    $null = New-Label $pg 'Section name' 420 4 100 28 9 'Regular' $Thm::Muted
    Nam $pg 'TitleCustom' 524 5 230
    SecChk $pg 'Custom' 768 7 86
    $F.Sec['Custom'].Text = 'Show'
    $null = New-Label $pg 'A ticked button appears on the main window; without a Target it is grey and opens this page. Keys: e.g. CTRL+ALT+M, Window = process name (e.g. Zoom).' 10 30 840 22 8.5 'Regular' $Thm::Muted
    $F.CA = @()
    $types = @('Keys', 'Application', 'File', 'Folder', 'URL', 'Script')
    for ($i = 3; $i -le 5; $i++) {
        $p = 'CA' + $i; $y = 58 + ($i - 3) * 82; $row = @{}
        $row.En = New-Object Windows.Forms.CheckBox
        $row.En.Text = ('#' + ($i - 2)); $row.En.Checked = [bool]$script:Cfg[$p + 'Enabled']; $row.En.BackColor = [Drawing.Color]::White
        $row.En.Font = $Thm::F('Segoe UI', 10, [Drawing.FontStyle]::Bold)
        Place $row.En 10 $y 54 28; $pg.Controls.Add($row.En)
        $row.Label = New-Text $pg ([string]$script:Cfg[$p + 'Label']) 66 $y 300 28
        $row.Type = New-Object Windows.Forms.ComboBox
        $row.Type.DropDownStyle = 'DropDownList'; $row.Type.Font = $Thm::F('Segoe UI', 9.5, [Drawing.FontStyle]::Regular)
        foreach ($t in $types) { [void]$row.Type.Items.Add($t) }
        $row.Type.SelectedItem = [string]$script:Cfg[$p + 'Type']; if ($row.Type.SelectedIndex -lt 0) { $row.Type.SelectedIndex = 1 }
        Place $row.Type 374 $y 130 28; $pg.Controls.Add($row.Type)
        $null = New-Label $pg 'Target' 10 ($y + 34) 54 28 9
        $row.Target = New-Text $pg ([string]$script:Cfg[$p + 'Target']) 66 ($y + 34) 300 28
        $bb = New-Btn $pg '' 0x1F4C2 'Light' $Thm::Blue 370 ($y + 32) 36 32 {
            $r = $F.CA[[int]$this.Payload]
            switch ([string]$r.Type.SelectedItem) {
                'Folder' { $fb = New-Object Windows.Forms.FolderBrowserDialog; if ($fb.ShowDialog() -eq 'OK') { $r.Target.Text = $fb.SelectedPath } }
                'Keys' { [Windows.Forms.MessageBox]::Show('Type the key combination, e.g. WIN+SHIFT+RIGHT, CTRL+ALT+M, F5.', 'Custom Actions', 0, 64) | Out-Null }
                'URL' { [Windows.Forms.MessageBox]::Show('Type the web address, e.g. https://example.com', 'Custom Actions', 0, 64) | Out-Null }
                default { $of = New-Object Windows.Forms.OpenFileDialog; $of.Filter = 'Programs and scripts|*.exe;*.ps1;*.bat;*.cmd;*.vbs;*.lnk|All files|*.*'; if ($of.ShowDialog() -eq 'OK') { $r.Target.Text = $of.FileName } }
            }
        }
        $bb.Payload = [string]($i - 3); $bb.IconSize = 11
        $null = New-Label $pg 'Window / Args' 412 ($y + 34) 90 28 9
        $row.Args = New-Text $pg ([string]$script:Cfg[$p + 'Args']) 504 ($y + 34) 150 28
        $null = New-Label $pg 'Start in' 660 ($y + 34) 54 28 9
        $row.Dir = New-Text $pg ([string]$script:Cfg[$p + 'Dir']) 714 ($y + 34) 138 28
        New-Line $pg 10 ($y + 72) 840
        $F.CA += $row
    }

    # ---- Admin (password protected)
    $pg = $pages['Advanced']
    Sec $pg 0x1F39B ('Admin  -  v' + $script:StageVersion + '  (' + $script:Scope + ' profile)') 0
    $null = New-Btn $pg 'Change password' 0x1F511 'Light' $Thm::Blue 10 34 200 36 { if (Set-AdminPassword) { $this.Flash($true) } }
    Sec $pg 0x1F4C2 'Folders' 84
    $null = New-Btn $pg 'Program' 0x1F4C2 'Light' $Thm::Blue 10 118 150 36 { Start-Process explorer.exe $PSScriptRoot }
    $null = New-Btn $pg 'Data' 0x1F4C2 'Light' $Thm::Blue 168 118 150 36 { Start-Process explorer.exe $script:DataDir }
    $null = New-Btn $pg 'Backups' 0x1F4C2 'Light' $Thm::Blue 326 118 150 36 { $x = Get-StageBackupDir; New-Item -ItemType Directory -Force -Path $x | Out-Null; Start-Process explorer.exe $x }
    $null = New-Btn $pg 'Scrcpy' 0x1F4C2 'Light' $Thm::Blue 484 118 150 36 { Start-Process explorer.exe ([string]$script:Cfg.ScrcpyDir) }
    $null = New-Btn $pg 'Music' 0x1F4C2 'Light' $Thm::Blue 642 118 150 36 { Start-Process explorer.exe (Get-MusicDir) }
    Sec $pg 0x2699 'Settings and logs' 170
    $null = New-Btn $pg 'Open settings.json' 0x2699 'Light' $Thm::Teal 10 204 200 36 { Start-Process notepad.exe ('"' + $script:SettingsFile + '"') }
    $null = New-Btn $pg 'Export settings...' 0x1F4BE 'Light' $Thm::Teal 218 204 200 36 {
        $sf = New-Object Windows.Forms.SaveFileDialog; $sf.Filter = 'Settings (*.json)|*.json'; $sf.FileName = 'settings.json'
        if ($sf.ShowDialog() -eq 'OK') { Copy-Item -LiteralPath $script:SettingsFile -Destination $sf.FileName -Force; $this.Flash($true) }
    }
    $null = New-Btn $pg 'Open logs' 0x1F4C2 'Light' $Thm::Teal 426 204 170 36 { Open-Logs }
    $null = New-Btn $pg 'Delete logs > 30 days' 0x1F5D1 'Light' $Thm::Red 604 204 220 36 {
        if ([Windows.Forms.MessageBox]::Show('Delete log files older than 30 days?', 'Admin', 4, 32, 256) -ne 'Yes') { return }
        $x = [Environment]::ExpandEnvironmentVariables([string]$script:Cfg.LogDir)
        Get-ChildItem -LiteralPath $x -Filter 'stage-*.csv' -File -ErrorAction SilentlyContinue | Where-Object { $_.LastWriteTime -lt (Get-Date).AddDays(-30) } | Remove-Item -Force
        $this.Flash($true)
    }
    Sec $pg 0x1F5D1 'Uninstall' 262
    $null = New-Btn $pg 'Uninstall Scrcpy' 0x1F5D1 'Light' $Thm::Red 10 296 250 42 {
        $dir = [string]$script:Cfg.ScrcpyDir
        if ([Windows.Forms.MessageBox]::Show(('Remove the Scrcpy files installed by Meeting Dashboard from ' + $dir + '?'), 'Uninstall Scrcpy', 4, 48, 256) -ne 'Yes') { return }
        try { $out = & (Join-Path $script:Tools 'Uninstall-Scrcpy.ps1') -InstallPath $dir } catch { $out = $_.Exception.Message }
        [Windows.Forms.MessageBox]::Show(($out -join "`r`n"), 'Uninstall Scrcpy', 0, 64) | Out-Null
    }
    $null = New-Btn $pg 'Uninstall Meeting Dashboard...' 0x1F5D1 'Filled' $Thm::Red 268 296 330 42 {
        $q = [Windows.Forms.MessageBox]::Show(('Uninstall Meeting Dashboard (' + $script:Scope + ' installation)?' + "`r`n`r`nThe application will close."), 'Uninstall', 4, 48, 256)
        if ($q -ne 'Yes') { return }
        $del = ([Windows.Forms.MessageBox]::Show('Also delete your settings and logs?', 'Uninstall', 4, 32, 256) -eq 'Yes')
        $a = @('-NoProfile', '-STA', '-ExecutionPolicy', 'Bypass', '-WindowStyle', 'Hidden', '-File', (Quote-Arg (Join-Path $script:Tools 'Uninstall-StageDashboard.ps1')), '-Scope', $script:Scope, '-WaitProcessId', $PID)
        if ($del) { $a += '-DeleteData' }
        Start-Process -FilePath (Get-PowerShellExe) -ArgumentList $a -WindowStyle Hidden | Out-Null
        $script:Exiting = $true
        $this.FindForm().Close()
        $script:Form.Close()
    }

    # ---- Backup & Restore
    $pg = $pages['Backup']
    $null = New-IconLabel $pg 0x1F4BE 0 0 44 44 22 $Thm::Blue
    $null = New-Label $pg 'Backup & Restore Settings' 50 0 600 28 14 'Bold'
    $null = New-Label $pg 'Create a backup of your settings or restore them from a previous backup.' 50 26 700 22 9.5 'Regular' $Thm::Muted
    # backup card
    $bk1 = New-Card $pg '' 0 $Thm::Green $Thm::Green 0 54 420 108
    $bk1.HeaderHeight = 0; $bk1.BodyColor = [Drawing.Color]::FromArgb(236, 249, 240)
    $null = New-IconLabel $bk1 0x1F4BE 8 10 44 44 22 $Thm::Green
    $null = New-Label $bk1 'Backup Settings' 58 8 240 26 12 'Bold'
    $null = New-Label $bk1 'Create a new backup of all application settings (recommended before changes, upgrade or uninstall).' 58 32 350 36 8.5 'Regular' $Thm::Muted
    $F.BkNow = New-Btn $bk1 'Backup Now' 0x2795 'Filled' $Thm::Green 268 68 140 32 {
        try {
            $file = New-StageSettingsBackup $script:DataDir 'Manual' $script:Scope
            if (-not $file) { [void](Save-Settings); $file = New-StageSettingsBackup $script:DataDir 'Manual' $script:Scope }
            Write-Log 'BACKUP' 'MANUAL' $file
            & $F.BkRefresh
            $this.Flash($true)
            Set-Status ('Backup created: ' + (Split-Path $file -Leaf)) 'ok'
        } catch {
            $this.Flash($false)
            Write-Log 'BACKUP' 'ERROR' $_.Exception.Message
            [Windows.Forms.MessageBox]::Show(('Backup failed:' + "`r`n" + $_.Exception.Message), 'Backup', 0, 16) | Out-Null
        }
    }
    # restore card
    $bk2 = New-Card $pg '' 0 $Thm::Blue $Thm::Blue 434 54 420 108
    $bk2.HeaderHeight = 0; $bk2.BodyColor = [Drawing.Color]::FromArgb(236, 243, 253)
    $null = New-IconLabel $bk2 0x21BA 8 10 44 44 22 $Thm::Blue
    $null = New-Label $bk2 'Restore Settings' 58 8 240 26 12 'Bold'
    $null = New-Label $bk2 'Restore settings from a previous backup. (Current settings will be backed up first.)' 58 32 350 36 8.5 'Regular' $Thm::Muted
    $F.BkRestoreSel = New-Btn $bk2 'Restore Selected' 0x21BA 'Filled' $Thm::Blue 150 68 160 32 {
        if ($F.BkList.SelectedItems.Count -lt 1) { $this.Flash($false); [Windows.Forms.MessageBox]::Show('Select a backup in the list first.', 'Restore', 0, 64) | Out-Null; return }
        & $F.BkRestore ([string]$F.BkList.SelectedItems[0].Tag) $this
    }
    $null = New-Btn $bk2 'Browse...' 0x1F4C2 'Light' $Thm::Blue 316 68 92 32 {
        $of = New-Object Windows.Forms.OpenFileDialog
        $of.Filter = 'Settings backups (*.zip)|*.zip'; $of.InitialDirectory = (Get-StageBackupDir)
        if ($of.ShowDialog() -eq 'OK') { & $F.BkRestore $of.FileName $this }
    }
    # info strip
    $strip = New-Card $pg '' 0 $Thm::Blue $Thm::Blue 0 170 854 44
    $strip.HeaderHeight = 0
    $null = New-IconLabel $strip 0x1F4C5 6 6 30 30 14 $Thm::Green
    $null = New-Label $strip 'Last Backup:' 38 3 120 18 8.5 'Bold'
    $F.BkLast = New-Label $strip '-' 38 20 160 20 9.5
    $null = New-IconLabel $strip 0x1F4C1 206 6 30 30 14 $Thm::Orange
    $null = New-Label $strip 'Backup Location:' 238 3 200 18 8.5 'Bold'
    $null = New-Label $strip (Get-StageBackupDir) 238 20 420 20 8.5 'Regular' $Thm::Muted
    $null = New-Btn $strip 'Open Backup Folder' 0x1F4C2 'Light' $Thm::Orange 666 5 180 34 {
        $dir = Get-StageBackupDir
        New-Item -ItemType Directory -Force -Path $dir | Out-Null
        Start-Process explorer.exe $dir
    }
    # list
    $lc = New-Card $pg 'Available Backups (Newest First)' 0x1F552 $Thm::Blue ([Drawing.Color]::FromArgb(20, 84, 196)) 0 222 854 140
    $F.BkList = New-Object Windows.Forms.ListView
    $F.BkList.View = 'Details'; $F.BkList.FullRowSelect = $true; $F.BkList.MultiSelect = $false; $F.BkList.HideSelection = $false
    $F.BkList.BorderStyle = 'None'; $F.BkList.Font = $Thm::F('Segoe UI', 9.5, [Drawing.FontStyle]::Regular)
    $F.BkList.HeaderStyle = 'Nonclickable'
    [void]$F.BkList.Columns.Add('Backup File', (P 420))
    [void]$F.BkList.Columns.Add('Date & Time', (P 220))
    [void]$F.BkList.Columns.Add('Size', (P 150))
    Place $F.BkList 8 40 836 92
    $lc.Controls.Add($F.BkList)
    $F.BkList.Add_DoubleClick({ if ($F.BkList.SelectedItems.Count -gt 0) { & $F.BkRestore ([string]$F.BkList.SelectedItems[0].Tag) $F.BkRestoreSel } })
    $F.BkRefresh = {
        $F.BkList.BeginUpdate()
        try {
            $F.BkList.Items.Clear()
            $all = @(Get-StageSettingsBackups)
            foreach ($fi in $all) {
                $it = New-Object Windows.Forms.ListViewItem($fi.Name)
                [void]$it.SubItems.Add($fi.LastWriteTime.ToString('dd/MM/yyyy HH:mm'))
                [void]$it.SubItems.Add(([string]([Math]::Max(1, [int][Math]::Ceiling($fi.Length / 1KB))) + ' KB'))
                $it.Tag = $fi.FullName
                [void]$F.BkList.Items.Add($it)
            }
            if ($F.BkList.Items.Count -gt 0) { $F.BkList.Items[0].Selected = $true }
            $F.BkLast.Text = $(if ($all.Count -gt 0) { $all[0].LastWriteTime.ToString('yyyy-MM-dd HH:mm') } else { 'No backups yet' })
        } finally { $F.BkList.EndUpdate() }
    }
    $F.BkRestore = {
        param([string]$file, $btn)
        $q = 'Restore settings from:' + "`r`n" + (Split-Path $file -Leaf) + "`r`n`r`n" + 'Your current settings will be backed up first.'
        if ([Windows.Forms.MessageBox]::Show($q, 'Restore Settings', 4, 32, 256) -ne 'Yes') { return }
        try {
            $null = Read-StageSettingsBackup $file
            $safety = New-StageSettingsBackup $script:DataDir 'BeforeRestore' $script:Scope
            $null = Restore-StageSettingsBackup $file $script:DataDir
            Import-AppSettings
            Apply-Startup
            $script:UI.Secs.SelectedItem = ([string]$script:Cfg.DefaultSeconds + ' s')
            Apply-Settings
            $script:ConfigGeneration++; $script:PollBusy = $false; $script:LastPoll = [DateTime]::MinValue; $script:Fails = 0; $script:PollNow = $true
            Reset-TabletChecks; Set-TestResult 'none' ''
            Write-Log 'BACKUP' 'RESTORED' ((Split-Path $file -Leaf) + $(if ($safety) { '  (previous settings: ' + (Split-Path $safety -Leaf) + ')' } else { '' }))
            Set-Status ('Settings restored from ' + (Split-Path $file -Leaf)) 'ok'
            $msg = 'Settings restored and loaded.'
            if ($safety) { $msg += "`r`n`r`nYour previous settings were saved as:`r`n" + (Split-Path $safety -Leaf) }
            [Windows.Forms.MessageBox]::Show($msg, 'Restore Settings', 0, 64) | Out-Null
            $script:ReopenSettings = 'Backup'
            $d.Close()
        } catch {
            if ($btn) { $btn.Flash($false) }
            Write-Log 'BACKUP' 'RESTORE-ERROR' $_.Exception.Message
            [Windows.Forms.MessageBox]::Show(('Restore failed - your current settings were not changed.' + "`r`n`r`n" + $_.Exception.Message), 'Restore Settings', 0, 16) | Out-Null
        }
    }
    # options
    $oc = New-Card $pg 'Backup Options' 0x2699 $Thm::Blue ([Drawing.Color]::FromArgb(20, 84, 196)) 0 370 854 96
    $null = New-Label $oc 'Create a backup automatically:' 14 40 260 22 9.5 'Bold'
    $F.BkOpt = @{}
    $optDef = @(@('BackupBeforeSave', 'Before saving settings', 14, 64), @('BackupBeforeUpgrade', 'Before upgrade / reinstall', 214, 64), @('BackupBeforeUninstall', 'Before uninstall', 444, 64))
    foreach ($od in $optDef) {
        $cb = New-Object Windows.Forms.CheckBox
        $cb.Text = $od[1]; $cb.Checked = [bool]$script:Cfg[$od[0]]; $cb.BackColor = [Drawing.Color]::White
        $cb.Font = $Thm::F('Segoe UI', 9.5, [Drawing.FontStyle]::Regular)
        Place $cb $od[2] $od[3] 220 24; $oc.Controls.Add($cb)
        $F.BkOpt[$od[0]] = $cb
    }
    $null = New-Label $oc 'Backups are kept until you delete them (Open Backup Folder).' 284 40 560 22 9 'Regular' $Thm::Muted
    & $F.BkRefresh

    # ---- buttons
    $null = New-Btn $d 'Save' 0x1F4BE 'Filled' $Thm::Blue 630 586 128 42 {
        $errs = @()
        $h = $F.Host.Text.Trim()
        if ($h -notmatch '^[A-Za-z0-9]([A-Za-z0-9.-]*[A-Za-z0-9])?$') { $errs += 'Hostname is not valid.' }
        $port = 0; if (-not [int]::TryParse($F.Port.Text.Trim(), [ref]$port) -or $port -lt 1 -or $port -gt 65535) { $errs += 'Port must be 1-65535.' }
        $ref = 0; if (-not [int]::TryParse($F.Refresh.Text.Trim(), [ref]$ref) -or $ref -lt 1 -or $ref -gt 30) { $errs += 'Refresh must be 1-30 seconds.' }
        $to = 0; if (-not [int]::TryParse($F.Timeout.Text.Trim(), [ref]$to) -or $to -lt 500 -or $to -gt 20000) { $errs += 'Timeout must be 500-20000 ms.' }
        $ds = 0; if (-not [int]::TryParse($F.DefSecs.Text.Trim(), [ref]$ds) -or $ds -lt 1 -or $ds -gt 600) { $errs += 'Default display time must be 1-600 s.' }
        foreach ($box in @(@($F.Cmd.Values) + @($F.TZPath.Values))) { if ($box.Text.Trim() -notmatch '^/[A-Za-z0-9/_.\-]*$') { $errs += ('Invalid path: ' + $box.Text) } }
        $am = [int]$F.AutoMinutes.SelectedItem
        if ($errs.Count) { [Windows.Forms.MessageBox]::Show(($errs -join "`r`n"), 'Settings', 0, 48) | Out-Null; return }
        $script:Cfg.AutoStartEnabled = [bool]$F.AutoStart.Checked; $script:Cfg.AutoStartMinutes = $am
        foreach ($k in @($F.Start.Keys)) { $script:Cfg[$k] = [bool]$F.Start[$k].Checked }
        foreach ($k in @($F.Sec.Keys)) {
            $on = [bool]$F.Sec[$k].Checked
            # a section that is switched back on opens expanded
            if ($on -and -not $script:Cfg['Sec' + $k + 'Visible']) { Set-SectionOpen $k }
            $script:Cfg['Sec' + $k + 'Visible'] = $on
        }
        $script:PlusDue = $null; $script:SkipDue = $null
        $oldHost = [string]$script:Cfg.Host; $oldPort = [int]$script:Cfg.Port
        $script:Cfg.Host = $h; $script:Cfg.Port = $port; $script:Cfg.RefreshSeconds = $ref; $script:Cfg.Timeout = $to; $script:Cfg.DefaultSeconds = $ds
        $script:Cfg.Logging = $F.Logging.Checked; $script:Cfg.LogDir = $F.LogDir.Text.Trim()
        foreach ($k in @($F.Cmd.Keys)) { $script:Cfg[$k] = $F.Cmd[$k].Text.Trim() }
        $script:Cfg.Presets = @($F.Q[0].Text, $F.Q[1].Text, $F.Q[2].Text)
        $script:Cfg.ScrcpyUseMainAddress = $F.ScrUseMain.Checked; $script:Cfg.AdbAddress = $F.AdbAddr.Text.Trim(); $script:Cfg.PairPort = $F.PairPort.Text.Trim(); $script:Cfg.ConnectPort = $F.ConnPort.Text.Trim()
        $script:Cfg.ScrcpyDir = $F.ScrDir.Text.Trim()
        $script:Cfg.ZoomLink = $F.ZoomLink.Text.Trim()
        $script:Cfg.PcZoomLink = $F.PcZoomLink.Text.Trim(); $script:Cfg.PcZoomGlobalKeys = $F.Global.Checked
        foreach ($k in @($F.TZPath.Keys)) { $script:Cfg[$k] = $F.TZPath[$k].Text.Trim() }
        foreach ($k in @($F.PcKey.Keys)) { $script:Cfg[$k] = $F.PcKey[$k].Text.Trim() }
        foreach ($k in @($F.Feat.Keys)) { $script:Cfg[$k + 'Visible'] = [bool]$F.Feat[$k].Checked }
        # CA1 / CA2 are the Zoom right / left buttons: visibility is controlled in the PC Zoom tab
        foreach ($k in @('CA1', 'CA2')) { $script:Cfg[$k + 'Enabled'] = $true; $script:Cfg[$k + 'Type'] = 'Keys' }
        foreach ($k in @($F.Name.Keys)) { $v = $F.Name[$k].Text.Trim(); if (-not $v) { $v = [string]$script:Defaults[$k] }; $script:Cfg[$k] = $v }
        $script:Cfg.AutoStopEnabled = [bool]$F.AutoStop.Checked
        foreach ($k in @('Midweek', 'Weekend')) { $script:Cfg[$k + 'Time'] = Get-TimePick $F.Time[$k] }
        $script:Cfg.Congregation = $F.Congregation.Text.Trim()
        $songCode = [string](& $F.GetSongCode); if ($songCode) { $script:Cfg.SongLang = $songCode }
        $script:Cfg.CustomPath = ''
        foreach ($k in @($F.BkOpt.Keys)) { $script:Cfg[$k] = [bool]$F.BkOpt[$k].Checked }
        $script:Cfg.MusicDir = [string]$F.MusicCustom
        for ($i = 3; $i -le 5; $i++) { $r = $F.CA[$i - 3]; $p = 'CA' + $i; $script:Cfg[$p + 'Enabled'] = [bool]$r.En.Checked; $script:Cfg[$p + 'Label'] = $r.Label.Text.Trim(); $script:Cfg[$p + 'Type'] = [string]$r.Type.SelectedItem; $script:Cfg[$p + 'Target'] = $r.Target.Text.Trim().Trim('"'); $script:Cfg[$p + 'Args'] = $r.Args.Text.Trim(); $script:Cfg[$p + 'Dir'] = $r.Dir.Text.Trim().Trim('"') }
        End-Fade
        Save-Settings -Backup
        # keep the Scrcpy launcher in sync with what was just saved
        $sync = Update-ScrcpyLauncher
        Apply-Settings
        Apply-Startup
        Reset-TabletChecks
        $script:UI.Secs.SelectedItem = ([string]$ds + ' s')
        $script:Tips.SetToolTip($script:UI.ZRight, ('Moves the Zoom window to the right screen: ' + [string]$script:Cfg.CA1Target))
        $script:Tips.SetToolTip($script:UI.ZLeft, ('Moves the Zoom window to the left screen: ' + [string]$script:Cfg.CA2Target))
        if ($oldHost -ne $h -or $oldPort -ne $port) { $script:ConfigGeneration++; $script:PollBusy = $false; $script:ScreenPollBusy = $false; $script:LastPoll = [DateTime]::MinValue; $script:LastScreenPoll = [DateTime]::MinValue }
        $script:Fails = 0; $script:PollNow = $true; Start-Poll
        Write-Log 'SETTINGS' 'SAVED' ''
        if ($sync -eq 'OK') { Set-Status 'Settings saved.' 'ok' }
        elseif ($sync -like 'REPLACED*') { Set-Status ('Settings saved. Old ScrCpy.bat kept as ' + $sync.Substring(9)) 'ok' }
        elseif ($sync -eq 'MISSING') { Set-Status 'Settings saved. Scrcpy is not installed in the Scrcpy folder.' 'warn' }
        else { Set-Status ('Settings saved, but Scrcpy was NOT updated: ' + $sync) 'warn' }
        $this.FindForm().Close()
    }
    $null = New-Btn $d 'Cancel' 0x2716 'Light' $Thm::Red 766 586 122 42 { $this.FindForm().Close() }

    $sel = $StartTab
    if ($sel -eq 'Advanced') { if (Unlock-Admin) { $F.Unlocked = $true } else { $sel = 'General' } }
    if (-not $pages.Contains($sel)) { $sel = 'General' }
    $pages[$sel].Visible = $true
    foreach ($o in $tabButtons) { $o.Selected = ($o.Payload -eq $sel) }
    $script:ReopenSettings = $null
    [void]$d.ShowDialog($script:Form)
    $d.Dispose()
    if ($script:ReopenSettings) { $next = $script:ReopenSettings; $script:ReopenSettings = $null; Open-Settings $next }
}


# ================================================================ STARTUP (autostart, keep awake, update notice)
function Set-Autostart {
    $key = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run'
    $name = 'MeetingDashboard_' + $script:Scope
    try {
        $vbs = Join-Path $PSScriptRoot 'Launch Meeting Dashboard.vbs'
        if ($script:Cfg.StartWithWindows -and (Test-Path -LiteralPath $vbs)) {
            if (-not (Test-Path -LiteralPath $key)) { New-Item -Path $key -Force | Out-Null }
            # //B: no error popup if the program was removed
            $cmd = '"' + (Join-Path $env:SystemRoot 'System32\wscript.exe') + '" //B "' + $vbs + '"'
            $null = New-ItemProperty -LiteralPath $key -Name $name -Value $cmd -PropertyType String -Force -ErrorAction Stop
        } elseif ($null -ne (Get-ItemProperty -LiteralPath $key -Name $name -ErrorAction SilentlyContinue)) {
            Remove-ItemProperty -LiteralPath $key -Name $name -ErrorAction Stop
        }
    } catch { Write-Log 'STARTUP' 'ERROR' $_.Exception.Message; Set-Status ('Start with Windows could not be changed: ' + $_.Exception.Message) 'warn' }
}
function Apply-Startup {
    Set-Autostart
    try { [StageUI.Native]::KeepAwake([bool]$script:Cfg.KeepAwake) } catch { Write-Log 'STARTUP' 'ERROR' $_.Exception.Message }
    try { Send-UsageReport } catch { Write-Log 'USAGE' 'ERROR' $_.Exception.Message }
}
# Anonymous usage report (can be unticked). Sends only a random number,
# the version and the event (install / update / start), at most once a day.
$script:UsageUrl = 'https://script.google.com/macros/s/AKfycbxCV3CH5L-DGfqNK_E2T4cb_GwZMKqSq0cLggrtNclme0XuBAn-PopI6njRQS8FL326yA/exec'
$script:UsageCode = @'
param($url, $body)
try {
    [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
    ([string](Invoke-RestMethod -Uri $url -Method Post -Body $body -ContentType 'text/plain' -TimeoutSec 20)).Trim()
} catch { '' }
'@
function Send-UsageReport {
    if (-not $script:Cfg.UsageReport) { return }
    $current = [string]$script:StageVersion
    $today = (Get-Date).ToString('yyyy-MM-dd')
    if ($script:Cfg.UsageDate -eq $today -and $script:Cfg.UsageVersion -eq $current) { return }
    if ([string]$script:Cfg.UsageId -notmatch '^[0-9a-f]{32}$') { $script:Cfg.UsageId = [guid]::NewGuid().ToString('N'); Save-Settings }
    $kind = 'start'
    if (-not $script:Cfg.UsageVersion) { $kind = 'install' } elseif ($script:Cfg.UsageVersion -ne $current) { $kind = 'update' }
    $body = @{ id = [string]$script:Cfg.UsageId; version = $current; event = $kind } | ConvertTo-Json -Compress
    Start-Bg $script:UsageCode @($script:UsageUrl, $body) {
        param($r, $ctx)
        if ([string]$r -eq 'ok') { $script:Cfg.UsageDate = $ctx.Date; $script:Cfg.UsageVersion = $ctx.Version; Save-Settings }
    } @{ Date = $today; Version = $current }
}
# Quiet check once at startup. Only shows a notice, never downloads or installs.
$script:UpdateCheckCode = @'
try {
    [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
    $h = @{ 'User-Agent'='MeetingDashboard-VersionCheck'; 'Accept'='application/vnd.github+json' }
    $r = @(Invoke-RestMethod -Uri 'https://api.github.com/repos/meetingsdashboard-arch/meetingsdashboard/releases?per_page=30' -Headers $h -TimeoutSec 15)
    (@($r | ForEach-Object { $_ } | Where-Object { -not $_.draft } | ForEach-Object { [string]$_.tag_name }) -join '|')
} catch { '' }
'@
function Start-UpdateCheck {
    if (-not $script:Cfg.CheckUpdates) { return }
    # not around a meeting: from 30 minutes before until 2 hours after the start
    foreach ($kind in @('Midweek', 'Weekend')) {
        if (([string]$script:Cfg[$kind + 'Time']) -notmatch '^\s*([01]?\d|2[0-3])[:.]([0-5]\d)\s*$') { continue }
        $t = (Get-Date).Date.AddHours([int]$Matches[1]).AddMinutes([int]$Matches[2])
        $weekend = ((Get-Date).DayOfWeek -eq 'Saturday' -or (Get-Date).DayOfWeek -eq 'Sunday')
        $day = [string]$script:Cfg[$kind + 'Day']
        if (($day -eq 'Monday - Friday' -and $weekend) -or ($day -eq 'Saturday - Sunday' -and -not $weekend)) { continue }
        if ($day -notlike '* - *' -and $day -ne [string](Get-Date).DayOfWeek) { continue }
        if ((Get-Date) -ge $t.AddMinutes(-30) -and (Get-Date) -le $t.AddHours(2)) { return }
    }
    Start-Bg $script:UpdateCheckCode @() {
        param($r, $ctx)
        $bestKey = [string](ConvertTo-StageVersionKey $script:StageVersion); $latest = ''
        foreach ($tag in ([string]$r).Split('|')) {
            $v = $tag -replace '^v','' -replace '-beta0*',' Beta '
            $k = [string](ConvertTo-StageVersionKey $v)
            if ($k -and [string]::CompareOrdinal($k, $bestKey) -gt 0) { $bestKey = $k; $latest = $v }
        }
        if (-not $latest) { return }
        Write-Log 'VERSION' 'UPDATE-NOTICE' $latest
        $script:UpdateText = 'Update ' + $latest
        $script:UI.Version.Text = $script:UpdateText
        $script:UI.Version.BaseColor = $Thm::Orange
        $script:UI.Version.FlashWith($Thm::Orange)
    } $null
}

# ================================================================ HELP & FIRST RUN
# Online manifest is requested only from About > Check for updates.
# Public GitHub Releases API: includes prereleases, unlike /releases/latest.
function Check-MeetingVersion($btn) {
    $current = [string]$script:StageVersion
    Write-Log 'VERSION' 'CHECK-STARTED' $current
    Set-Status 'Checking GitHub releases...'
    try {
        $headers = @{ 'User-Agent'='MeetingDashboard-VersionCheck'; 'Accept'='application/vnd.github+json' }
        $response = Invoke-RestMethod -Uri 'https://api.github.com/repos/meetingsdashboard-arch/meetingsdashboard/releases?per_page=30' -Headers $headers -TimeoutSec 15
        $releases = @($response)
        $best = $null; $bestKey = ''; $latest = ''
        foreach ($release in $releases) {
            if ($release.draft) { continue }
            $v = ([string]$release.tag_name) -replace '^v','' -replace '-beta0*',' Beta '
            $k = ConvertTo-StageVersionKey $v
            if ($k -and ([string]::CompareOrdinal([string]$k,[string]$bestKey) -gt 0)) { $best=$release; $bestKey=$k; $latest=$v }
        }
        if (-not $best) { throw 'No published GitHub release found.' }
        $installedKey = ConvertTo-StageVersionKey $current
        if ([string]::CompareOrdinal([string]$bestKey,[string]$installedKey) -le 0) {
            $btn.Flash($true)
            Write-Log 'VERSION' 'UP-TO-DATE' ('Installed='+$current+'; Latest='+$latest)
            Set-Status ('You are up to date (v'+$current+')') 'ok'
            [Windows.Forms.MessageBox]::Show(('You are up to date.'+"`r`n`r`nInstalled: v"+$current+"`r`nLatest: v"+$latest),'Meeting Dashboard - Version Check',0,64) | Out-Null
            return
        }
        $btn.FlashWith($Thm::Orange)
        Write-Log 'VERSION' 'UPDATE-AVAILABLE' ('Installed='+$current+'; Latest='+$latest)
        Set-Status ('New version available: v'+$latest) 'warn'
        $asset = @($best.assets | Where-Object { $_.name -match '^Meeting_Dashboard_v.*_Setup\.exe$' } | Select-Object -First 1)
        if (-not $asset) { $asset = @($best.assets | Where-Object { $_.name -match '^Meeting_Dashboard_v.*\.zip$' } | Select-Object -First 1) }
        if (-not $asset -or -not $asset[0]) { throw 'Release has no Meeting Dashboard setup ZIP asset.' }
        $asset = $asset[0]
        $msg = 'A newer version is available.'+"`r`n`r`nInstalled: v"+$current+"`r`nAvailable: v"+$latest+"`r`n`r`nDownload the verified installer from GitHub?"
        if ([Windows.Forms.MessageBox]::Show($msg,'Meeting Dashboard - Update Available',4,64) -ne 'Yes') { Write-Log 'VERSION' 'DOWNLOAD-DECLINED' $latest; return }
        $destDir = Join-Path $env:USERPROFILE 'Downloads'
        if (-not (Test-Path $destDir)) { $destDir = [IO.Path]::GetTempPath() }
        $dest = Join-Path $destDir ([string]$asset.name)
        $partial = $dest+'.download'
        try {
            Write-Log 'VERSION' 'DOWNLOAD-STARTED' ([string]$asset.name)
            Invoke-WebRequest -Uri ([string]$asset.browser_download_url) -Headers $headers -OutFile $partial -UseBasicParsing -TimeoutSec 120
            if (-not (Test-Path $partial)) { throw 'Download did not create a file.' }
            if ([int64]$asset.size -gt 0 -and (Get-Item $partial).Length -ne [int64]$asset.size) { throw 'Downloaded file size does not match GitHub asset.' }
            $digest = [string]$asset.digest
            if ($digest -notmatch '^sha256:[0-9a-fA-F]{64}$') { throw 'GitHub did not provide a SHA-256 digest. Installation blocked.' }
            $expected = $digest.Substring(7)
            $actual = (Get-FileHash -LiteralPath $partial -Algorithm SHA256).Hash
            if ($actual -ine $expected) { throw 'SHA-256 mismatch. Installation blocked.' }
            if ($asset.name -like '*.exe') {
                Move-Item -LiteralPath $partial -Destination $dest -Force
                Write-Log 'VERSION' 'DOWNLOAD-VERIFIED' ($dest+'; SHA256='+$actual)
                if ([Windows.Forms.MessageBox]::Show(("Verified download (SHA-256).`r`n`r`n"+$dest+"`r`n`r`nInstall now?"),'Meeting Dashboard - Ready to Install',4,64) -eq 'Yes') {
                    Start-Process -FilePath $dest -WorkingDirectory $destDir -ErrorAction Stop
                    $script:Exiting = $true; $script:Form.Close()
                }
                return
            }
            Add-Type -AssemblyName System.IO.Compression, System.IO.Compression.FileSystem
            $zip = [IO.Compression.ZipFile]::OpenRead($partial)
            try {
                $entries = @($zip.Entries | ForEach-Object { $_.FullName })
                if ($entries -notcontains 'Meeting Dashboard - SETUP.vbs' -or -not (@($entries | Where-Object { $_ -like 'files/*' }).Count -gt 0)) { throw 'ZIP does not contain the expected setup structure.' }
            } finally { $zip.Dispose() }
            Move-Item -LiteralPath $partial -Destination $dest -Force
            Write-Log 'VERSION' 'DOWNLOAD-VERIFIED' ($dest+'; SHA256='+$actual)
            $text = 'Verified GitHub download (SHA-256).'+"`r`n`r`n"+$dest+"`r`n`r`nExtract and launch Setup now? Settings will be backed up by Setup before upgrade."
            if ([Windows.Forms.MessageBox]::Show($text,'Meeting Dashboard - Ready to Install',4,64) -eq 'Yes') {
                $unpack = Join-Path $env:TEMP ('MeetingDashboard-Update-'+[guid]::NewGuid().ToString('N'))
                New-Item -ItemType Directory -Force -Path $unpack -ErrorAction Stop | Out-Null
                Expand-Archive -LiteralPath $dest -DestinationPath $unpack -ErrorAction Stop
                $installer = Join-Path $unpack 'Meeting Dashboard - SETUP.vbs'
                if (-not (Test-Path -LiteralPath $installer)) { throw 'Extracted Setup launcher is missing.' }
                Write-Log 'VERSION' 'SETUP-LAUNCH' $installer
                Start-Process -FilePath (Join-Path $env:SystemRoot 'System32\wscript.exe') -ArgumentList ('"'+$installer+'"') -WorkingDirectory $unpack -ErrorAction Stop
                $script:Exiting = $true; $script:Form.Close()
            } else { Write-Log 'VERSION' 'SETUP-DEFERRED' $dest }

        } catch { Remove-Item -LiteralPath $partial -Force -ErrorAction SilentlyContinue; throw }
    } catch {
        $btn.Flash($false)
        Write-Log 'VERSION' 'CHECK-FAILED' $_.Exception.Message
        Set-Status ('Version check failed: '+$_.Exception.Message) 'error'
        [Windows.Forms.MessageBox]::Show(('Version check failed:'+"`r`n`r`n"+$_.Exception.Message),'Meeting Dashboard - Version Check',0,48) | Out-Null
    }
}

function Show-SystemInfo {
    $age = (Get-Date) - $script:StartedAt
    $last = $(if ($script:LastSuccess -eq [DateTime]::MinValue) { 'Never' } else { $script:LastSuccess.ToString('yyyy-MM-dd HH:mm:ss') })
    $dir = [string]$script:Cfg.ScrcpyDir
    $adbVersion = 'not installed'
    $exe = Join-Path $dir 'adb.exe'
    if (Test-Path -LiteralPath $exe) { try { $adbVersion = (Get-Item $exe).VersionInfo.FileVersion } catch {} }
    $details = "Meeting Dashboard v" + $script:StageVersion + "`r`nProfile: " + $script:Scope + "`r`nTablet: " + $script:Cfg.Host + ':' + $script:Cfg.Port + "`r`nStopwatch: " + $script:SwState + "`r`nLast successful HTTP: " + $last + "`r`nApplication uptime: " + [int]$age.TotalMinutes + " minutes`r`nScrcpy: " + $dir + "`r`nADB version: " + $adbVersion + "`r`nSettings: " + $script:SettingsFile
    $d = New-Object StageUI.StageForm; $d.Text = 'Version & System Information'; $d.ClientSize = New-Object Drawing.Size((P 550),(P 365)); $d.StartPosition='CenterParent'
    if ($script:Form.Icon) { $d.Icon = $script:Form.Icon }
    $null = New-Label $d 'System Information' 18 12 510 38 15 'Bold'
    $t = New-Text $d $details 18 58 510 230 $true; $t.ReadOnly=$true
    $null = New-Btn $d 'Copy System Info' 0x1F4CB 'Filled' $Thm::Blue 18 300 190 42 { [Windows.Forms.Clipboard]::SetText($t.Text); $this.Flash($true) }
    $null = New-Btn $d 'Open Logs' 0x1F4C2 'Light' $Thm::Blue 220 300 150 42 { Open-Logs }
    $null = New-Btn $d 'Close' 0x2716 'Light' $Thm::Red 382 300 150 42 { $this.FindForm().Close() }
    [void]$d.ShowDialog($script:Form); $d.Dispose()
}
$script:ReleaseDate = '26 December 2026'
$script:Author = 'D.A'
$script:FeedbackUrl = 'https://forms.gle/5N6EFUhxDwhXtwUC9'
$script:ContactMail = 'meetingsdashboard@gmail.com'
$script:RepoUrl = 'https://github.com/meetingsdashboard-arch/meetingsdashboard'

function Open-Link([string]$Url) {
    try { Start-Process $Url -ErrorAction Stop }
    catch { [Windows.Forms.MessageBox]::Show(("Could not open:`r`n" + $Url), 'Meeting Dashboard', 0, 48) | Out-Null }
}
function Get-GuideLang {
    $code = ([string]$script:Cfg.GuideLang).ToUpperInvariant()
    if (-not $code) { $code = (Get-UICulture).TwoLetterISOLanguageName.ToUpperInvariant() }
    if (-not $script:Guides.ContainsKey($code)) { $code = 'EN' }
    $code
}
# The PDFs live in the docs folder of the GitHub page, so they can be improved without a new version.
# Kind: Setup, PC or Tablet. The file name always carries the program version.
function Open-GuidePdf([string]$Lang, [string]$Kind = 'Setup') {
    $name = { param($l) 'Guide_' + $Kind + '_' + $l + '_v' + $script:StageVersion + '.pdf' }
    if ($Lang -ne 'EL') {
        try {
            [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
            $raw = 'https://raw.githubusercontent.com/meetingsdashboard-arch/meetingsdashboard/main/docs/' + (& $name $Lang)
            $null = Invoke-WebRequest -Uri $raw -Method Head -UseBasicParsing -TimeoutSec 5
        } catch { $Lang = 'EL' }   # not translated yet (or offline): open the Greek one
    }
    Open-Link ($script:RepoUrl + '/blob/main/docs/' + (& $name $Lang))
}
function Show-Guide([string]$Kind) {
    $d = New-Object StageUI.StageForm; $d.ClientSize = New-Object Drawing.Size((P 670), (P 476)); $d.StartPosition = 'CenterParent'
    if ($script:Form.Icon) { $d.Icon = $script:Form.Icon }
    $script:GuideKind = $Kind; $script:GuideCode = Get-GuideLang; $script:HelpIndex = 0
    $title = New-Label $d '' 24 14 396 36 15 'Bold'
    $head = New-Label $d '' 24 70 620 34 13 'Bold' $Thm::Blue
    $body = New-Label $d '' 24 112 620 220 11 'Regular' $null 'TopLeft'
    $counter = New-Label $d '' 24 338 260 24 9 'Regular' $Thm::Muted
    $langButtons = @()
    $show = {
        $g = $script:Guides[$script:GuideCode]
        $topics = $g[$script:GuideKind]
        $last = ($script:HelpIndex -ge ($topics.Count - 1))
        $d.Text = $g[$script:GuideKind + 'Title']; $title.Text = $d.Text
        $head.Text = $topics[$script:HelpIndex][0]; $body.Text = $topics[$script:HelpIndex][1]
        $counter.Text = ([string]($script:HelpIndex + 1)) + ' / ' + $topics.Count
        $prev.Text = $g.Prev; $close.Text = $g.Close
        # setup: one guide; user guide: one for the PC operator and one for the speaker
        $isUser = ($script:GuideKind -eq 'User')
        $pdf.Text = $(if ($isUser) { 'PC (PDF)' } else { $g.Pdf })
        $pdf.Width = P $(if ($isUser) { 186 } else { 380 })
        $pdfTablet.Visible = $isUser
        # on the last page the Next button suggests the other guide
        $other = $(if ($script:GuideKind -eq 'Setup') { 'User' } else { 'Setup' })
        $next.Text = $(if ($last) { $g[$other + 'Title'] } else { $g.Next })
        $next.BaseColor = $(if ($last) { $Thm::Green } else { $Thm::Blue })
        foreach ($lb in $langButtons) { $lb.Kind = [StageUI.BtnKind]$(if ($lb.Payload -eq $script:GuideCode) { 'Filled' } else { 'Light' }) }
    }
    $x = 428
    foreach ($lang in @(@('EN', 'EN'), @('EL', 'ΕΛ'), @('SQ', 'SQ'), @('RO', 'RO'), @('FR', 'FR'))) {
        $lb = New-Btn $d $lang[1] 0 'Light' $Thm::Blue $x 16 40 30 {
            $script:GuideCode = $this.Payload; $script:Cfg.GuideLang = $this.Payload; Save-Settings; & $show
        }
        $lb.Payload = $lang[0]; $lb.TextSize = 8.5
        $langButtons += $lb
        $x += 44
    }
    $pdf = New-Btn $d '' 0x1F4D6 'Light' $Thm::Purple 24 368 380 36 { Open-GuidePdf $script:GuideCode $(if ($script:GuideKind -eq 'User') { 'PC' } else { 'Setup' }) }
    $pdfTablet = New-Btn $d 'Tablet (PDF)' 0x1F4D6 'Light' $Thm::Purple 218 368 186 36 { Open-GuidePdf $script:GuideCode 'Tablet' }
    $prev = New-Btn $d '' 0x25C0 'Light' $Thm::Blue 24 420 140 40 { if ($script:HelpIndex -gt 0) { $script:HelpIndex-- }; & $show }
    $next = New-Btn $d '' 0x25B6 'Filled' $Thm::Blue 172 420 260 40 {
        if ($script:HelpIndex -lt ($script:Guides[$script:GuideCode][$script:GuideKind].Count - 1)) { $script:HelpIndex++ }
        else { $script:GuideKind = $(if ($script:GuideKind -eq 'Setup') { 'User' } else { 'Setup' }); $script:HelpIndex = 0 }
        & $show
    }
    $close = New-Btn $d '' 0x2716 'Light' $Thm::Red 506 420 140 40 { $this.FindForm().Close() }
    & $show; [void]$d.ShowDialog(); $d.Dispose()
}
function Show-Help {
    $d = New-Object StageUI.StageForm; $d.Text = 'Meeting Dashboard - Info'; $d.ClientSize = New-Object Drawing.Size((P 520), (P 220)); $d.StartPosition = 'CenterParent'
    if ($script:Form.Icon) { $d.Icon = $script:Form.Icon }
    $null = New-Label $d 'Choose a guide' 24 18 470 34 15 'Bold'
    $null = New-Btn $d "Setup Guide`nfirst-time configuration" 0x2699 'Tile' $Thm::Purple 24 66 228 90 { Show-Guide 'Setup' }
    $null = New-Btn $d "User Guide`nduring the meeting" 0x25B6 'Tile' $Thm::Blue 268 66 228 90 { Show-Guide 'User' }
    $null = New-Btn $d 'Close' 0x2716 'Light' $Thm::Red 346 170 150 36 { $this.FindForm().Close() }
    [void]$d.ShowDialog($script:Form); $d.Dispose()
}
function Show-About {
    $d = New-Object StageUI.StageForm; $d.Text = 'About Meeting Dashboard'; $d.ClientSize = New-Object Drawing.Size((P 460), (P 504)); $d.StartPosition = 'CenterParent'
    $d.FormBorderStyle = 'FixedDialog'; $d.MaximizeBox = $false; $d.MinimizeBox = $false
    if ($script:Form.Icon) { $d.Icon = $script:Form.Icon }
    if ($script:LogoImage) {
        $pic = New-Object Windows.Forms.PictureBox
        $pic.SizeMode = 'Zoom'; $pic.BackColor = [Drawing.Color]::Transparent; $pic.Image = $script:LogoImage
        Place $pic 198 14 64 64; $d.Controls.Add($pic)
    }
    $null = New-Label $d 'Meeting Dashboard' 10 84 440 32 16 'Bold' $null 'MiddleCenter'
    $null = New-Label $d ('Version ' + $script:StageVersion + '  ·  Released ' + $script:ReleaseDate) 10 116 440 22 9.5 'Regular' $Thm::Muted 'MiddleCenter'
    $checkText = $(if ($script:UpdateText) { $script:UpdateText } else { 'Check for updates' })
    $checkColor = $(if ($script:UpdateText) { $Thm::Orange } else { $Thm::Blue })
    $null = New-Btn $d $checkText 0x1F504 'Filled' $checkColor 125 146 210 36 {
        $win = $this.FindForm()
        Check-MeetingVersion $this
        if ($script:Exiting) { $win.Close() }
    }
    $null = New-Line $d 30 196 400
    $null = New-Label $d ('Created by ' + $script:Author) 10 204 440 26 11 'Bold' $null 'MiddleCenter'
    $null = New-Label $d 'Ideas, problems or votes for the next features?' 10 230 440 22 9.5 'Regular' $null 'MiddleCenter'
    $null = New-Btn $d 'Send Feedback / Vote' 0x2714 'Filled' $Thm::Green 60 258 340 40 { Open-Link $script:FeedbackUrl }
    $null = New-Btn $d 'Send email' 0x2709 'Light' $Thm::Blue 60 306 166 36 { Open-Link ('mailto:' + $script:ContactMail + '?subject=' + [uri]::EscapeDataString('Meeting Dashboard ' + $script:StageVersion)) }
    $null = New-Btn $d 'GitHub page' 0x1F517 'Light' $Thm::Blue 234 306 166 36 { Open-Link $script:RepoUrl }
    $null = New-Label $d $script:ContactMail 10 348 440 22 9 'Regular' $Thm::Muted 'MiddleCenter'
    $null = New-Label $d "Uses scrcpy (Genymobile) and MacroDroid for tablet control.`r`nNot affiliated with or endorsed by Zoom or jw.org.`r`nMusic files are not included." 10 380 440 64 8.5 'Regular' $Thm::Muted 'MiddleCenter'
    $null = New-Btn $d 'Close' 0x2716 'Light' $Thm::Red 155 454 150 36 { $this.FindForm().Close() }
    [void]$d.ShowDialog($script:Form); $d.Dispose()
}
function Show-FirstRun {
    $d = New-Object StageUI.StageForm; $d.Text = 'Meeting Dashboard - Initial Configuration'
    $d.ClientSize = New-Object Drawing.Size((P 670), (P 452)); $d.StartPosition = 'CenterParent'
    $d.FormBorderStyle = 'FixedSingle'; $d.MaximizeBox = $false; $d.MinimizeBox = $false
    if ($script:Form.Icon) { $d.Icon = $script:Form.Icon }
    $head = New-Label $d '' 18 10 630 40 15 'Bold'
    $pageList = @()
    for ($i = 0; $i -lt 5; $i++) {
        $pn = New-Object Windows.Forms.Panel
        $pn.BackColor = [Drawing.Color]::White
        Place $pn 0 0 670 388; $pn.Visible = $false
        $d.Controls.Add($pn)
        $pageList += $pn
    }
    $p0 = $pageList[0]; $p1 = $pageList[1]; $p2 = $pageList[2]; $p3 = $pageList[4]; $pr = $pageList[3]
    # the title stays on top of the pages
    $head.BackColor = [Drawing.Color]::White; $head.BringToFront()
    $newCheck = {
        param($parent, [string]$text, [bool]$on, $x, $y, $w, [string]$style = 'Regular')
        $c = New-Object Windows.Forms.CheckBox
        $c.Text = $text; $c.Checked = $on; $c.BackColor = [Drawing.Color]::White
        $c.Font = $Thm::F('Segoe UI', 10, [Drawing.FontStyle]$style)
        Place $c $x $y $w 26; $parent.Controls.Add($c)
        $c
    }

    # ---- page 1: congregation and song language
    $null = New-Label $p0 'Congregation name' 18 62 190 28
    $congBox = New-Text $p0 ([string]$script:Cfg.Congregation) 220 62 420 28
    $null = New-Label $p0 'Songs language' 18 102 600 26 12 'Bold' $Thm::Blue
    $startLang = Get-DefaultSongLang
    $radios = @()
    $choices = @($script:SongLangs) + ,@('', 'Other')
    for ($i = 0; $i -lt $choices.Count; $i++) {
        $rb = New-Object Windows.Forms.RadioButton
        $rb.Text = $choices[$i][1]; $rb.Tag = $choices[$i][0]; $rb.BackColor = [Drawing.Color]::White
        $rb.Font = $Thm::F('Segoe UI', 10, [Drawing.FontStyle]::Regular)
        Place $rb (32 + ($i % 3) * 200) (134 + [int][Math]::Floor($i / 3) * 30) 180 26; $p0.Controls.Add($rb)
        $radios += $rb
    }
    $null = New-Label $p0 'Other: type the jw.org language code (e.g. I = Italian)' 18 198 620 24 9 'Regular' $Thm::Muted
    $codeBox = New-Text $p0 '' 18 226 120 28
    $codeNote = New-Label $p0 '' 270 226 380 28 9 'Regular' $Thm::Muted
    $codeCheck = New-Btn $p0 'Check' 0x2714 'Light' $Thm::Teal 150 223 110 34 { Test-SongCode $codeBox.Text $codeNote }
    $getCode = {
        foreach ($rb in $radios) { if ($rb.Checked -and $rb.Tag) { return [string]$rb.Tag } }
        return (Format-SongCode $codeBox.Text)
    }
    $download = & $newCheck $p0 'Download the songs now from the official website jw.org' $false 18 272 620 'Bold'
    $savedIn = New-Label $p0 '' 36 300 610 24 9 'Regular' $Thm::Muted
    $langChanged = {
        $other = $radios[$radios.Count - 1].Checked
        $codeBox.Enabled = $other; $codeCheck.Enabled = $other
        $c = [string](& $getCode)
        $savedIn.Text = $(if ($c) { 'Saved in ' + (Get-SongFolder $c) } else { '' })
    }
    $known = $false
    foreach ($rb in $radios) { if ($rb.Tag -eq $startLang) { $rb.Checked = $true; $known = $true } }
    if (-not $known) { $radios[$radios.Count - 1].Checked = $true; $codeBox.Text = $startLang }
    & $langChanged
    foreach ($rb in $radios) { $rb.Add_CheckedChanged({ & $langChanged }) }
    $codeBox.Add_TextChanged({ & $langChanged })
    $download.Checked = ((Get-Mp3Count (Get-MusicDir)) -eq 0 -and (Get-Mp3Count (Get-SongFolder $startLang)) -eq 0)

    # ---- page 2: features
    $isNew = [bool]$script:FreshInstall
    $features = @(
        @('Stopwatch', 'TitleStopwatch', 'Meeting timer on the tablet', $true),
        @('Messages', 'TitleMessages', 'Messages to the speaker', $true),
        @('Tablet', 'TitleTablet', 'Tablet screen on / off', $true),
        @('TabletZoom', 'TitleTabletZoom', 'Zoom on the tablet', $true),
        @('PcZoom', 'TitlePcZoom', 'Zoom on this PC', $true),
        @('Media', 'TitleMedia', 'Music before the meeting', $true),
        @('Custom', 'TitleCustom', 'Your own buttons', $true))
    $feat = @{}
    for ($i = 0; $i -lt $features.Count; $i++) {
        $f = $features[$i]; $y = 60 + $i * 40
        $on = ([bool]$f[3] -and [bool]$script:Cfg['Sec' + $f[0] + 'Visible'])
        $feat[$f[0]] = & $newCheck $p1 (Get-Name $f[1]) $on 32 $y 300 'Bold'
        $null = New-Label $p1 $f[2] 350 $y 300 26 9.5 'Regular' $Thm::Muted
    }
    $null = New-Label $p1 'You can change all of this later in Settings.' 18 348 620 24 9.5 'Regular' $Thm::Muted

    # ---- page 3: tablet connection
    $null = New-Label $p2 'Tablet connection (MacroDroid)' 18 58 600 26 12 'Bold' $Thm::Blue
    $null = New-Label $p2 'Tablet IP / Hostname' 18 94 150 28
    $hostBox = New-Text $p2 ([string]$script:Cfg.Host) 170 94 300 28
    $null = New-Label $p2 'Port' 486 94 44 28
    $portBox = New-Text $p2 ([string]$script:Cfg.Port) 532 94 116 28
    $saveConn = {
        $port = 0
        if (-not [int]::TryParse($portBox.Text.Trim(), [ref]$port) -or $port -lt 1 -or $port -gt 65535 -or $hostBox.Text.Trim() -notmatch '^[a-zA-Z0-9.-]+$') {
            [Windows.Forms.MessageBox]::Show('Enter a valid hostname/IP and TCP port.', 'Setup', 0, 48) | Out-Null; return $false
        }
        $script:Cfg.Host = $hostBox.Text.Trim(); $script:Cfg.Port = $port; Save-Settings
        $script:ConfigGeneration++; $script:PollBusy = $false; $script:LastPoll = [DateTime]::MinValue; $script:Fails = 0
        Set-Connection 'checking' ''; $script:PollNow = $true; Start-Poll
        return $true
    }
    $null = New-Btn $p2 'Save & Reconnect' 0x1F504 'Filled' $Thm::Blue 18 136 200 40 { if (& $saveConn) { $this.Flash($true) } }
    $connResult = New-Label $p2 'Not tested yet.' 18 182 630 26 10 'Bold' $Thm::Muted
    $null = New-Btn $p2 'Test Connection' 0x2714 'Light' $Thm::Teal 226 136 196 40 {
        if (-not (& $saveConn)) { return }
        Test-Tablet $this $connResult
    }
    $null = New-Line $p2 18 216 630
    $null = New-Label $p2 'Test a real speaker message' 18 224 600 26 12 'Bold' $Thm::Blue
    $null = New-Label $p2 'This sends a visible TEST message to the tablet for 10 seconds.' 18 252 625 24 9.5
    $script:WizMsgLabel = New-Label $p2 'Not sent yet.' 18 326 630 26 10 'Bold' $Thm::Muted
    $null = New-Btn $p2 'Send TEST Message' 0x2709 'Filled' $Thm::Blue 18 280 210 40 {
        if (-not (& $saveConn)) { return }
        $script:PendingHide = 10; $script:HideTimer.Stop()
        $script:WizMsgLabel.Text = 'Sending...'; $script:WizMsgLabel.ForeColor = $Thm::Orange
        Invoke-Tablet 'ShowPath' "TEST - Meeting Dashboard`nConnection successful" $this {
            param($r)
            $script:HideTimer.Interval = 10000; $script:HideTimer.Start()
            try { $script:WizMsgLabel.Text = ('Succeeded - the tablet accepted the message (HTTP ' + $r.Code + ', ' + $r.Ms + ' ms). Check the tablet screen.'); $script:WizMsgLabel.ForeColor = $Thm::Green } catch {}
        } {
            param($err)
            try { $script:WizMsgLabel.Text = ('Failed - ' + $err); $script:WizMsgLabel.ForeColor = $Thm::Red } catch {}
        }
    }
    $null = New-Btn $p2 'Hide Test Message' 0x2716 'Light' $Thm::Red 236 280 210 40 { $script:HideTimer.Stop(); Invoke-Tablet 'HidePath' $null $this $null }

    # ---- Remote Tablet (optional): what it is, then one step at a time
    $intro = New-Object Windows.Forms.Panel; $intro.BackColor = [Drawing.Color]::White; Place $intro 0 52 670 330; $pr.Controls.Add($intro)
    $null = New-Label $intro 'See and control the tablet screen from this PC, over Wi-Fi.' 18 10 630 28 12 'Bold'
    $null = New-Label $intro 'It uses the free tool Scrcpy. The dashboard works without it, so you can skip this.' 18 42 630 24 9.5 'Regular' $Thm::Muted
    $laterNote = New-Label $intro 'You can set it up any time: Settings > Scrcpy' 18 150 630 24 9.5 'Regular' $Thm::Muted
    $guide = New-Object Windows.Forms.Panel; $guide.BackColor = [Drawing.Color]::White; Place $guide 0 52 670 330; $guide.Visible = $false; $pr.Controls.Add($guide)
    $subTitle = New-Label $guide '' 18 6 630 28 12 'Bold' $Thm::Blue
    $subs = @()
    for ($i = 0; $i -lt 4; $i++) {
        $sp = New-Object Windows.Forms.Panel; $sp.BackColor = [Drawing.Color]::White; Place $sp 0 40 670 236; $sp.Visible = $false; $guide.Controls.Add($sp); $subs += $sp
    }
    $scrHasExe = { $dir = [string]$script:Cfg.ScrcpyDir; [bool]($dir -and (Test-Path -LiteralPath (Join-Path $dir 'scrcpy.exe'))) }
    # sub-step 1: the program on this PC
    $instState = New-Label $subs[0] '' 18 8 630 28 11 'Bold'
    $null = New-Label $subs[0] ('Folder: ' + [string]$script:Cfg.ScrcpyDir) 18 40 630 24 9.5 'Regular' $Thm::Muted
    $instShow = {
        if (& $scrHasExe) { $instState.Text = 'Scrcpy is installed. Press "Next step".'; $instState.ForeColor = $Thm::Green; $instBtn.Visible = $false }
        else { $instState.Text = 'Scrcpy is not installed yet.'; $instState.ForeColor = $Thm::Orange; $instBtn.Visible = $true }
    }
    $instBtn = New-Btn $subs[0] 'Install Scrcpy' 0x2B07 'Filled' $Thm::Green 18 76 220 42 {
        $dir = [string]$script:Cfg.ScrcpyDir
        $payload = Join-Path $PSScriptRoot 'payload\scrcpy'
        $local = [bool](Get-ChildItem -LiteralPath $payload -Recurse -Include 'scrcpy.exe', 'scrcpy-win*.zip' -ErrorAction SilentlyContinue | Select-Object -First 1)
        $tool = 'Install-Scrcpy.ps1'
        if (-not $local) {
            if ([Windows.Forms.MessageBox]::Show(('Download official Scrcpy from GitHub and install into ' + $dir + '?'), 'Scrcpy download', 4, 32) -ne 'Yes') { return }
            $tool = 'Download-Install-Scrcpy.ps1'
        }
        $instState.Text = 'Installing...'; $instState.ForeColor = $Thm::Orange
        Start-Bg $script:ScriptCode @((Join-Path $script:Tools $tool), @{ InstallPath = $dir; TabletHost = $hostBox.Text.Trim(); ConnectionPort = [string]$script:Cfg.ConnectPort }) {
            param($r, $ctx)
            Write-Log 'SCRCPY' $(if ($r -and $r.Ok) { 'INSTALLED' } else { 'INSTALL-FAILED' }) $(if ($r) { ([string]$r.Output) -replace '\s+', ' ' } else { 'no result' })
            try {
                if ($r -and $r.Ok) { $ctx.State.Text = 'Scrcpy is installed. Press "Next step".'; $ctx.State.ForeColor = $Thm::Green; $ctx.Btn.Visible = $false }
                else { $ctx.State.Text = 'Installation failed. Try again in Settings > Scrcpy.'; $ctx.State.ForeColor = $Thm::Red }
            } catch {}
        } @{ State = $instState; Btn = $this }
    }
    # sub-step 2: the tablet
    $tabletSteps = @('1.  Settings > About tablet: tap "OS version" 7 times.',
        '2.  Open Developer options.',
        '3.  Turn ON "Wireless debugging".',
        '4.  Turn ON "USB debugging (Security settings)" - needed to control the screen.',
        '5.  Open "Wireless debugging". Keep this screen open for the next step.')
    for ($i = 0; $i -lt $tabletSteps.Count; $i++) { $null = New-Label $subs[1] $tabletSteps[$i] 18 (8 + $i * 34) 630 28 10.5 }
    # sub-step 3: pair
    $null = New-Label $subs[2] 'On the tablet: "Pair device with pairing code". Type what it shows.' 18 4 630 26 10
    $null = New-Label $subs[2] 'Pairing port' 18 40 150 28 9.5 'Bold'
    $pairPort = New-Text $subs[2] ([string]$script:Cfg.PairPort) 180 40 120 28
    $null = New-Label $subs[2] 'Pairing code (6 digits)' 18 76 160 28 9.5 'Bold'
    $pairCode = New-Text $subs[2] '' 180 76 120 28
    $pairNote = New-Label $subs[2] 'Only the first time for this PC. Already paired? Press "Next step".' 18 168 630 48 9.5 'Regular' $Thm::Muted
    $adbGo = {
        param([string]$argsLine, $note, [string]$okPattern, [string]$okText, [string]$failText)
        $exe = Join-Path ([string]$script:Cfg.ScrcpyDir) 'adb.exe'
        $note.Text = 'Please wait...'; $note.ForeColor = $Thm::Orange
        Start-Bg $script:ProcCode @($exe, $argsLine, (Split-Path $exe -Parent), 20000) {
            param($r, $ctx)
            $out = $(if ($r) { [string]$r.Output } else { 'no result' })
            $good = ($r -and $out -match $ctx.Ok -and $out -notmatch '(?i)fail|unable|error|cannot')
            Write-Log 'ADB' $(if ($good) { 'OK' } else { 'ERROR' }) ($out -replace '\s+', ' ')
            if ($good -and $ctx.Ok -eq '(?m)^device') { Save-Settings; $null = Update-ScrcpyLauncher; Apply-Settings }
            try {
                if ($good) { $ctx.Note.Text = $ctx.OkText; $ctx.Note.ForeColor = $Thm::Green }
                else { $ctx.Note.Text = $ctx.FailText; $ctx.Note.ForeColor = $Thm::Red }
            } catch {}
        } @{ Note = $note; Ok = $okPattern; OkText = $okText; FailText = $failText }
    }
    $adbAddr = { if ($script:Cfg.ScrcpyUseMainAddress) { $hostBox.Text.Trim() } else { [string]$script:Cfg.AdbAddress } }
    $null = New-Btn $subs[2] 'Pair' 0x1F511 'Filled' $Thm::Blue 18 118 160 40 {
        $code = $pairCode.Text.Trim(); $port = $pairPort.Text.Trim()
        if ($code -notmatch '^\d{6}$' -or $port -notmatch '^\d{2,5}$') { $pairNote.Text = 'Type the pairing port and the 6-digit code.'; $pairNote.ForeColor = $Thm::Red; return }
        $script:Cfg.PairPort = $port
        & $adbGo ('pair ' + (& $adbAddr) + ':' + $port + ' ' + $code) $pairNote '(?i)successfully paired' 'Paired. Press "Next step".' 'Pairing failed. The code changes every time: open "Pair device" again on the tablet.'
        $pairCode.Text = ''
    }
    # sub-step 4: connect and test
    $null = New-Label $subs[3] 'Type the port shown under "IP address & Port" on the main Wireless debugging screen.' 18 4 630 40 10
    $null = New-Label $subs[3] 'Connection port' 18 50 150 28 9.5 'Bold'
    $connPort = New-Text $subs[3] ([string]$script:Cfg.ConnectPort) 180 50 120 28
    $connNote = New-Label $subs[3] 'Press Connect, then Test.' 18 142 630 80 10 'Bold' $Thm::Muted
    $null = New-Btn $subs[3] 'Connect' 0x1F517 'Filled' $Thm::Green 18 92 160 40 {
        $port = $connPort.Text.Trim()
        if ($port -notmatch '^\d{2,5}$') { $connNote.Text = 'Type the connection port.'; $connNote.ForeColor = $Thm::Red; return }
        $script:Cfg.ConnectPort = $port
        & $adbGo ('connect ' + (& $adbAddr) + ':' + $port) $connNote '(?i)connected to' 'Connected. Now press Test.' 'Not connected. Same Wi-Fi? Wireless debugging ON? Correct port?'
    }
    $null = New-Btn $subs[3] 'Test' 0x2714 'Light' $Thm::Teal 188 92 140 40 {
        $port = $connPort.Text.Trim()
        $script:Cfg.ConnectPort = $port
        & $adbGo ('-s ' + (& $adbAddr) + ':' + $port + ' get-state') $connNote '(?m)^device' 'It works! "Remote Tablet" is ready on the main window.' 'Test failed. Press Connect first, or pair again.'
    }
    $script:WizSub = 0
    $subShow = {
        $titles = @('Scrcpy on this PC', 'Prepare the tablet', 'Pair PC and tablet', 'Connect and test')
        for ($i = 0; $i -lt 4; $i++) { $subs[$i].Visible = ($i -eq $script:WizSub) }
        $subTitle.Text = [string]($script:WizSub + 1) + ' / 4   ' + $titles[$script:WizSub]
        $subPrev.Visible = ($script:WizSub -gt 0)
        $subNext.Visible = ($script:WizSub -lt 3)
        if ($script:WizSub -eq 0) { & $instShow }
    }
    $subPrev = New-Btn $guide 'Previous step' 0x25C0 'Light' $Thm::Blue 18 284 170 36 { $script:WizSub--; & $subShow }
    $subNext = New-Btn $guide 'Next step' 0x25B6 'Light' $Thm::Blue 478 284 170 36 { $script:WizSub++; & $subShow }
    $null = New-Btn $intro 'Set it up now' 0x25B6 'Filled' $Thm::Green 18 88 220 44 { $intro.Visible = $false; $guide.Visible = $true; $script:WizSub = 0; & $subShow }
    $null = New-Btn $intro 'Later' 0 'Light' $Thm::Blue 250 88 140 44 { & $move 1 }

    # ---- page 5: meetings and startup
    $null = New-Label $p3 'Meeting times' 18 56 600 26 12 'Bold' $Thm::Blue
    $null = New-Label $p3 'When does your meeting start? The music stops by itself at that time.' 18 82 630 24 9.5 'Regular' $Thm::Muted
    $times = @{}
    $null = New-Label $p3 'Midweek meeting' 18 112 150 28
    $times['Midweek'] = New-TimePick $p3 ([string]$script:Cfg.MidweekTime) 180 112
    $null = New-Label $p3 'Weekend meeting' 18 146 150 28
    $times['Weekend'] = New-TimePick $p3 ([string]$script:Cfg.WeekendTime) 180 146
    $autoStop = & $newCheck $p3 'Stop the music automatically at meeting start' ([bool]$script:Cfg.AutoStopEnabled -or $isNew) 18 182 500
    $autoStart = & $newCheck $p3 'Start the music automatically' ([bool]$script:Cfg.AutoStartEnabled) 18 210 236
    $minutes = New-MinutesCombo $p3 ([int]$script:Cfg.AutoStartMinutes) 262 210
    $null = New-Label $p3 'minutes before' 332 210 200 26
    $null = New-Line $p3 18 244 630
    $null = New-Label $p3 'Startup' 18 250 600 26 12 'Bold' $Thm::Blue
    $winStart = & $newCheck $p3 'Start Meeting Dashboard when Windows starts' ([bool]$script:Cfg.StartWithWindows) 18 278 560
    $awake = & $newCheck $p3 'Keep the PC awake while the Dashboard is running' ([bool]$script:Cfg.KeepAwake) 18 304 560
    $updates = & $newCheck $p3 'Check for a new version at startup' ([bool]$script:Cfg.CheckUpdates) 18 330 560
    $usage = & $newCheck $p3 'Send anonymous usage report (a random number and the version only)' ([bool]$script:Cfg.UsageReport) 18 356 620

    # ---- navigation
    $script:WizStep = 0
    $script:WizDownload = ''
    $script:WizFinished = $false
    # tablet pages only when a tablet feature is selected, Remote Tablet only with Tablet Control
    $steps = {
        $list = @(0, 1)
        if ($feat['Stopwatch'].Checked -or $feat['Messages'].Checked -or $feat['Tablet'].Checked -or $feat['TabletZoom'].Checked) { $list += 2 }
        if ($feat['Tablet'].Checked) { $list += 3 }
        $list += 4
        return $list
    }
    $show = {
        $list = @(& $steps)
        $at = [Array]::IndexOf($list, $script:WizStep)
        for ($i = 0; $i -lt 5; $i++) { $pageList[$i].Visible = ($i -eq $script:WizStep) }
        $names = @('Your congregation', 'Choose your features', 'Tablet', 'Remote Tablet (optional)', 'Meetings and startup')
        # the number of pages is known once the features are chosen
        $head.Text = 'Step ' + ($at + 1) + ' of ' + $list.Count + ' - ' + $names[$script:WizStep]
        $back.Visible = ($at -gt 0)
        $next.Visible = ($at -lt $list.Count - 1)
        $finish.Visible = ($at -eq $list.Count - 1)
    }
    $move = {
        param([int]$dir)
        $list = @(& $steps)
        $at = [Array]::IndexOf($list, $script:WizStep) + $dir
        if ($at -ge 0 -and $at -lt $list.Count) { $script:WizStep = $list[$at]; & $show }
    }
    $back = New-Btn $d 'Back' 0x25C0 'Light' $Thm::Blue 18 398 154 42 { & $move -1 }
    $next = New-Btn $d 'Next' 0x25B6 'Filled' $Thm::Blue 494 398 154 42 { & $move 1 }
    $finish = New-Btn $d 'Finish' 0x2714 'Filled' $Thm::Green 494 398 154 42 {
        $songCode = [string](& $getCode)
        if ($download.Checked -and -not $songCode) { [Windows.Forms.MessageBox]::Show('Step 1: type the jw.org language code, or clear the download box.', 'Setup', 0, 48) | Out-Null; return }
        $am = [int]$minutes.SelectedItem
        $script:Cfg.Congregation = $congBox.Text.Trim()
        if ($songCode) { $script:Cfg.SongLang = $songCode }
        if ($download.Checked) { $script:WizDownload = $songCode }
        elseif ($songCode -and -not $script:Cfg.MusicDir -and (Get-Mp3Count (Get-SongFolder $songCode)) -gt 0) { $script:Cfg.MusicDir = Get-SongFolder $songCode }
        foreach ($k in @($feat.Keys)) {
            $on = [bool]$feat[$k].Checked
            $script:Cfg['Sec' + $k + 'Visible'] = $on
            if ($on -and $k -ne 'Custom') { Set-SectionOpen $k }
        }
        foreach ($k in @('Midweek', 'Weekend')) { $script:Cfg[$k + 'Time'] = Get-TimePick $times[$k] }
        $script:Cfg.AutoStopEnabled = [bool]$autoStop.Checked
        $script:Cfg.AutoStartEnabled = [bool]$autoStart.Checked; $script:Cfg.AutoStartMinutes = $am
        $script:Cfg.StartWithWindows = [bool]$winStart.Checked; $script:Cfg.KeepAwake = [bool]$awake.Checked; $script:Cfg.CheckUpdates = [bool]$updates.Checked
        $script:Cfg.UsageReport = [bool]$usage.Checked
        Write-Log 'SETTINGS' 'WIZARD' ''
        $script:WizFinished = $true
        $this.FindForm().Close()
    }
    & $show
    [void]$d.ShowDialog($script:Form); $d.Dispose()
    # saved even when the window was just closed, so the wizard does not reopen next time
    Save-Settings
    $script:FreshInstall = $false
    Apply-Settings
    Apply-Startup
    Reset-TabletChecks
    if (-not $script:WizFinished) {
        [Windows.Forms.MessageBox]::Show(("You can run the setup later:`r`n`r`nSettings > General > Setup wizard"), 'Meeting Dashboard', 0, 64) | Out-Null
    }
    if ($script:WizDownload) {
        $folder = Invoke-SongDownload $script:WizDownload
        $script:WizDownload = ''
        if ($folder) { $script:Cfg.MusicDir = $folder; Save-Settings; Apply-Settings }
    }
}

# ================================================================ TIMERS & RUN
$script:HideTimer = New-Object Windows.Forms.Timer
$script:HideTimer.Add_Tick({ $script:HideTimer.Stop(); Check-Read $true; Invoke-Tablet 'HidePath' $null $null $null })
# one automatic connection test, 30 seconds after the window opens
$script:FirstTest = New-Object Windows.Forms.Timer
$script:FirstTest.Interval = 30000
$script:FirstTest.Add_Tick({ $script:FirstTest.Stop(); Test-Tablet $script:UI.Test $null })

$script:Pump = New-Object Windows.Forms.Timer
$script:Pump.Interval = 50
$script:Pump.Add_Tick({
    if ($script:Jobs.Count -eq 0) { return }
    foreach ($j in @($script:Jobs)) {
        if (-not $j.Handle.IsCompleted) { continue }
        [void]$script:Jobs.Remove($j)
        $out = $null
        try { $out = $j.PS.EndInvoke($j.Handle) } catch { $out = $null }
        try { $j.PS.Dispose() } catch {}
        $first = $null
        if ($out -and $out.Count -gt 0) { $first = $out[$out.Count - 1] }
        if ($j.Done) { try { & $j.Done $first $j.Ctx } catch { Write-Log 'UI' 'ERROR' $_.Exception.Message } }
    }
})

$script:Clock = New-Object Windows.Forms.Timer
$script:Clock.Interval = 1000
$script:Clock.Add_Tick({
    $now = [DateTime]::UtcNow
    # smooth local ticking between polls - the tablet value always wins on the next poll
    if ($script:SwState -eq 'running' -and $script:SwSec -ge 0) {
        $extra = [int][Math]::Floor(($now - $script:SwSync).TotalSeconds)
        if ($extra -le 15) { $script:UI.Clock.Text = Format-Elapsed ($script:SwSec + $extra) }
    }
    if ($script:PollNow -or ($now - $script:LastPoll).TotalSeconds -ge [int]$script:Cfg.RefreshSeconds) { $script:PollNow = $false; Start-Poll }
    Update-StopText
    Step-TabletChecks
    Step-ReadWatch
    # 1 = stopped, 8 = ended, 10 = ready (file could not play): go to the next song
    if ($script:Media -and $script:MediaWasPlaying -and ($now - $script:MediaStarted).TotalSeconds -ge 3 -and @(1, 8, 10) -contains [int]$script:Media.playState) {
        $script:MediaIndex++; Play-MediaTrack
    }
    # Screen status auto-poll disabled: avoids extra MacroDroid HTTP load
    if ($script:Cfg.PcZoomEnabled -and ($now - $script:Zoom.LastProbe).TotalSeconds -ge 4) { Start-ZoomProbe }
    foreach ($it in @($script:Schedules)) {
        if ($it.Due -le (Get-Date)) {
            [void]$script:Schedules.Remove($it); Refresh-Schedules
            $script:PendingHide = [int]$it.Secs; $script:HideTimer.Stop(); Clear-ReadWatch
            Invoke-Tablet 'ShowPath' ([string]$it.Text) $script:UI.Send { if ($script:PendingHide -gt 0) { $script:HideTimer.Interval = $script:PendingHide * 1000; $script:HideTimer.Start() }; Start-ReadWatch }
            Write-Log 'SCHEDULE' 'SENT' $it.Text
        }
    }
})

$form.Add_KeyDown({
    if ($_.Control -and $_.KeyCode -eq 'Return') { $_.SuppressKeyPress = $true; if ($script:Cfg.MSGSendVisible) { Send-Now $script:UI.Send } }
})
# a grey (switched off) button opens the settings page where it is enabled
$offGroups = @{
    Commands = @($U.SwStart, $U.SwPause, $U.SwReset, $U.Send, $U.Hide, $U.ScrOn, $U.ScrOff)
    Quick = @($U.Quick) + @($U.ScheduleOpen, $U.EditQuick)
    Scrcpy = @($U.ShowScreen)
    TabletZoom = @($U.TZ)
    PcZoom = @($U.ZStart, $U.ZLeft, $U.ZRight, $U.ZLeave, $U.ZEnd, $U.ZMuteAll, $U.ZHands, $U.ZCamera, $U.ZAudio)
    Media = @($U.MediaAll, $U.MediaPause, $U.MediaStop)
    Custom = @($U.CA[2], $U.CA[3], $U.CA[4])
}
foreach ($tab in @($offGroups.Keys)) {
    foreach ($b in $offGroups[$tab]) {
        $b.OffTab = $tab
        $b.Add_OffClick({ Set-Status ($this.Text + ' is switched off. Tick "Enable" in Settings to use it.') 'warn'; Open-Settings $this.OffTab })
    }
}
$form.Add_Shown({
    Set-SwPill 'unknown'; Set-ScreenTag 'unknown'; Set-TestResult 'none' ''
    Apply-Settings
    $script:Pump.Start(); $script:Clock.Start(); $script:FocusTimer.Start(); $script:FadeTimer.Start(); $script:FirstTest.Start()
    $script:PollNow = $true
    Write-Log 'APP' 'START' ('v' + $script:StageVersion + ' ' + $script:Scope)
    Set-Status ('Ready - ' + $script:Scope + ' profile')
    if ($env:STAGE_FIRST_RUN -eq '1' -or $script:FreshInstall) {
        # the wizard asks about startup options first, then applies them
        $script:Form.BeginInvoke([Action]{ Show-FirstRun; Start-UpdateCheck }) | Out-Null
    } else { Apply-Startup; Start-UpdateCheck }
})
$form.Add_FormClosing({
    $script:Clock.Stop(); $script:Pump.Stop(); $script:HideTimer.Stop(); $script:FadeTimer.Stop(); $script:FirstTest.Stop(); End-Fade
    try { $script:Media.controls.stop(); $script:Media.close() } catch {}
    try { [StageUI.Native]::KeepAwake($false) } catch {}
    Write-Log 'APP' 'EXIT' ''
})

Set-SwPill 'unknown'; Set-TestResult 'none' ''
Apply-Settings
[void]$form.ShowDialog()
try { $script:Mutex.ReleaseMutex() } catch {}
[Environment]::Exit(0)
