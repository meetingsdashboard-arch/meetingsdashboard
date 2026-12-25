# Meeting Dashboard - main application (Windows PowerShell 5.1, WinForms)
$ErrorActionPreference = 'Continue'
. (Join-Path $PSScriptRoot 'StageCommon.ps1')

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
    TZJoinPath = '/zoomjoin'; TZLeavePath = '/zoomleave'; TZMutePath = '/zoommute'; TZUnmutePath = '/zoomunmute'; TZAudioOffPath = '/zoomaudiooff'
    TabletZoomEnabled = $false; ZoomLink = ''
    PcZoomEnabled = $false; PcZoomLink = ''; PcZoomGlobalKeys = $false
    HkAudio = '%a'; HkCamera = '%v'; HkMuteAll = '%m'; HkLeave = '%q'
    Presets = @('Απάντηση Zoom', 'Αλλαγή ομιλητή ...', 'Τελική προσευχή ...'); DefaultSeconds = 10
    ScrcpyDir = 'C:\ADB'; AdbAddress = 'redmi-pad-2-pro.home'; ScrcpyUseMainAddress = $true; PairPort = ''; ConnectPort = '39815'
    CustomLabel = 'Custom Action'; CustomPath = ''; UpdateSource = ''
    Logging = $true; LogDir = ''
    BackupBeforeSave = $true; BackupBeforeUpgrade = $true; BackupBeforeUninstall = $true
    ShowStopwatch = $true; ShowMessages = $true; ShowTablet = $true; ShowMedia = $true; MusicDir = ''
}
function Import-AppSettings {
    $script:Cfg = [ordered]@{}
    foreach ($k in $script:Defaults.Keys) { $script:Cfg[$k] = $script:Defaults[$k] }
    $script:Cfg.LogDir = Join-Path $script:DataDir 'Logs'
    if (Test-Path -LiteralPath $script:SettingsFile) {
        try {
            $loaded = [IO.File]::ReadAllText($script:SettingsFile, [Text.Encoding]::UTF8) | ConvertFrom-Json
            foreach ($prop in $loaded.PSObject.Properties) { if ($script:Cfg.Contains($prop.Name) -and $null -ne $prop.Value) { $script:Cfg[$prop.Name] = $prop.Value } }
            if ($loaded.ScrcpyPath -and -not $loaded.ScrcpyDir) { $script:Cfg.ScrcpyDir = Split-Path ([string]$loaded.ScrcpyPath) -Parent }
        } catch {}
    }
    $pre = @($script:Cfg.Presets)
    while ($pre.Count -lt 3) { $pre += '' }
    $script:Cfg.Presets = @([string]$pre[0], [string]$pre[1], [string]$pre[2])
    $oldPresets = @('2 minutes remaining','Please wrap up your talk','Please pause for a moment')
    for ($i=0; $i -lt 3; $i++) { if ($script:Cfg.Presets[$i] -eq $oldPresets[$i]) { $script:Cfg.Presets[$i] = $script:Defaults.Presets[$i] } }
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
# Manual screen check: one /screenstatus request only when "Check Screen" is pressed (no automatic polling).
$script:ScreenCheckBusy = $false
function Set-ScreenCheck([string]$state, [string]$detail) {
    $b = $script:UI.ScrCheck
    if (-not $b) { return }
    switch ($state) {
        'on'       { $b.BaseColor = $Thm::Green; $b.Text = "Screen`nON" }
        'off'      { $b.BaseColor = $Thm::Red; $b.Text = "Screen`nOFF" }
        'checking' { $b.BaseColor = $Thm::Orange; $b.Text = "Checking`n..." }
        'unknown'  { $b.BaseColor = $Thm::Gray; $b.Text = "Screen`nUnknown" }
        default    { $b.BaseColor = $Thm::Gray; $b.Text = "Check`nScreen" }
    }
    $tip = 'Reads the screen status once from the tablet (no automatic polling).'
    if ($detail) { $tip = $detail + "`r`n" + $tip }
    if ($script:Tips) { $script:Tips.SetToolTip($b, $tip) }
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
    if ($t -match '\boff\b') { return 'off' }
    if ($t -match '\bon\b') { return 'on' }
    return ''
}
function Check-Screen($btn) {
    if ($script:ScreenCheckBusy) { return }
    $script:ScreenCheckBusy = $true
    Set-ScreenCheck 'checking' ''
    Set-Status ('Checking screen status ' + $script:Cfg.ScreenStatusPath + ' ...')
    Start-Bg $script:PollCode @((Get-Url 'ScreenStatusPath'), [int]$script:Cfg.Timeout) {
        param($r, $ctx)
        $script:ScreenCheckBusy = $false
        $when = Get-Date -Format 'HH:mm:ss'
        $state = ''
        if ($r -and $r.Ok) { $state = Get-ScreenStateFromBody ([string]$r.Body) }
        if ($state -eq 'on' -or $state -eq 'off') {
            Set-ScreenCheck $state ('Last check: ' + $when + ' (' + $r.Ms + ' ms)')
            $ctx.Flash($true)
            Set-Status ('Screen ' + $state.ToUpperInvariant() + '  (checked ' + $when + ', ' + $r.Ms + ' ms)') 'ok'
            Write-Log 'SCREEN' $state.ToUpperInvariant() ''
        } else {
            $err = 'no response'
            if ($r) { if ($r.Ok) { $err = 'unexpected reply: ' + ([string]$r.Body).Trim() } elseif ($r.Code) { $err = 'HTTP ' + $r.Code } elseif ($r.Error) { $err = $r.Error } }
            if ($err.Length -gt 90) { $err = $err.Substring(0, 87) + '...' }
            Set-ScreenCheck 'unknown' ('Last check: ' + $when + ' - ' + $err)
            $ctx.Flash($false)
            Set-Status ('Screen status unknown - ' + $err) 'error'
            Write-Log 'SCREEN' 'UNKNOWN' $err
        }
    } $btn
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
    $u.ZLeave.Led = 3
    $u.ZEnd.Led = 2
    $u.ZMuteAll.Led = $(if ($null -eq $script:Zoom.MuteAll) { 3 } elseif ($script:Zoom.MuteAll) { 2 } else { 1 })
    $u.ZHands.Led = 3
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
    if (-not $Keys) { $Button.Flash($false); Set-Status 'No shortcut configured (Settings > Zoom).' 'warn'; return $false }
    if ($script:Cfg.PcZoomGlobalKeys) {
        [StageUI.ZoomWin]::SendGlobal($Keys); $Button.Flash($true); return $true
    }
    $h = [StageUI.ZoomWin]::FindMeeting()
    if ($h -eq [IntPtr]::Zero) { $Button.Flash($false); Set-Status 'Zoom meeting window not found on this PC.' 'error'; return $false }
    $ok = [StageUI.ZoomWin]::SendTo($h, $Keys, $script:Form.Handle)
    $Button.Flash($ok)
    if (-not $ok) { Set-Status 'Windows blocked switching to Zoom. Enable Zoom global shortcuts (see Settings > Zoom).' 'warn' }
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
$form.Text = 'Meeting Dashboard v' + $script:StageVersion + $(if ($script:Scope -eq 'All') { '  (All users)' } else { '' })
$form.ClientSize = New-Object Drawing.Size((P 520), (P 760))
$form.FormBorderStyle = 'FixedSingle'; $form.MaximizeBox = $false; $form.StartPosition = 'CenterScreen'
$form.KeyPreview = $true
if (Test-Path -LiteralPath $script:IconPath) { $form.Icon = New-Object Drawing.Icon($script:IconPath) }
$tips = New-Object Windows.Forms.ToolTip
$script:Tips = $tips

# ---- header: logo | version | Info | Logs | Settings
$logo = New-Object Windows.Forms.PictureBox
$logo.SizeMode = 'Zoom'; $logo.BackColor = [Drawing.Color]::Transparent
$pngPath = Join-Path $PSScriptRoot 'StageTablet.png'
if (Test-Path -LiteralPath $pngPath) { $logo.Image = [Drawing.Image]::FromFile($pngPath) }
Place $logo 10 8 42 42
$form.Controls.Add($logo)
$ver = New-Btn $form ('v' + $script:StageVersion) 0 'Filled' $Thm::Blue 58 15 106 28 { Check-MeetingVersion $this }
$ver.TextSize = 9; $ver.Radius = 14
$tips.SetToolTip($ver, 'Check for a newer version')
$U.Help = New-Btn $form 'Info' 0x2139 'Light' $Thm::Blue 170 11 80 36 { Show-Help }
$U.Help.IconSize = 21; $U.Help.TextSize = 9.5
$U.Logs = New-Btn $form 'Logs' 0x1F4C2 'Light' $Thm::Orange 256 11 84 36 { Open-Logs }
$U.Logs.IconSize = 12; $U.Logs.TextSize = 9.5
$U.Power = New-Btn $form '' 0x23FB 'Filled' $Thm::Red 470 11 40 36 { $script:Form.Close() }
$U.Power.IconSize = 14
$tips.SetToolTip($U.Power, 'Close Meeting Dashboard')
$U.Gear = New-Btn $form 'Settings' 0x2699 'Light' $Thm::Blue 346 11 118 36 { if (((Get-Date) - $script:GearRight).TotalMilliseconds -lt 800) { return }; Open-Settings 'General' }
$script:GearRight = [DateTime]::MinValue
$U.Gear.Add_MouseDown({ if ($_.Button -eq [Windows.Forms.MouseButtons]::Right) { $script:GearRight = Get-Date } })
$U.Gear.IconSize = 12; $U.Gear.TextSize = 9.5
$tips.SetToolTip($U.Gear, 'Settings (right-click: Advanced, Backup & Restore)')

# ---- connection row: status | Test Connection | result
$U.Conn = New-Object StageUI.Pill
$U.Conn.Icon = G 0x1F4F6
Place $U.Conn 10 58 186 46
$form.Controls.Add($U.Conn)
$U.Test = New-Btn $form 'Test Connection' 0x1F4F6 'Light' $Thm::Teal 202 61 138 40 { Test-Tablet $this $null }
$U.Test.IconSize = 11; $U.Test.TextSize = 8.5
$U.TestResult = New-Object StageUI.Pill
Place $U.TestResult 346 58 164 46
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
Place $U.Timed 226 44 64 26; $m.Controls.Add($U.Timed)
$U.Until = New-Object Windows.Forms.RadioButton
$U.Until.Text = 'Until dismissed'; $U.Until.BackColor = [Drawing.Color]::White; $U.Until.Font = $U.Timed.Font
Place $U.Until 292 44 118 26; $m.Controls.Add($U.Until)
$U.Secs = New-Object Windows.Forms.ComboBox
$U.Secs.DropDownStyle = 'DropDownList'; $U.Secs.Font = $U.Timed.Font
foreach ($v in @('5 s', '10 s', '15 s', '20 s', '30 s', '45 s', '60 s', '90 s', '120 s')) { [void]$U.Secs.Items.Add($v) }
$U.Secs.SelectedItem = ([string]$script:Cfg.DefaultSeconds + ' s')
if ($U.Secs.SelectedIndex -lt 0) { $U.Secs.SelectedIndex = 1 }
Place $U.Secs 414 45 74 24; $m.Controls.Add($U.Secs)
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
    $qb.TextSize = 8.5; $qb.IconSize = 10
    $U.Quick += $qb
}

function Send-Now($btn) {
    $txt = $script:UI.Msg.Text.Trim()
    if (-not $txt) { $btn.Flash($false); Set-Status 'Type a message first.' 'warn'; return }
    $script:HideTimer.Stop()
    $script:PendingHide = Get-DisplaySeconds
    Invoke-Tablet 'ShowPath' $txt $btn { if ($script:PendingHide -gt 0) { $script:HideTimer.Interval = $script:PendingHide * 1000; $script:HideTimer.Start() } }
}
$U.Send = New-Btn $m 'Send Message' 0x2709 'Filled' $Thm::Blue 12 116 136 34 { Send-Now $this }
$U.Hide = New-Btn $m 'Hide Message' 0x2716 'Filled' $Thm::Red 154 116 136 34 { $script:HideTimer.Stop(); Invoke-Tablet 'HidePath' $null $this $null }
$U.ScheduleOpen = New-Btn $m 'Scheduled' 0x1F4C5 'Light' $Thm::Blue 296 116 118 34 { Open-Schedules }
$U.EditQuick = New-Btn $m 'Edit' 0x270F 'Light' $Thm::Blue 420 116 68 34 { Open-Settings 'Quick' }
foreach ($b in @($U.Send, $U.Hide, $U.ScheduleOpen, $U.EditQuick)) { $b.TextSize = 8.5; $b.IconSize = 10 }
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
    $script:UI.ScheduleOpen.Text = $(if ($n -gt 0) { 'Scheduled (' + $n + ')' } else { 'Scheduled' })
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
$U.ScrOn = New-Btn $tc "Screen`nON" 0x2600 'Light' $Thm::Green 12 46 96 48 { Invoke-Tablet 'ScreenOnPath' $null $this { Set-ScreenCheck 'reset' '' } }
$U.ScrOff = New-Btn $tc "Screen`nOFF + Lock" 0x1F512 'Light' $Thm::Red 114 46 112 48 {
    $a = [Windows.Forms.MessageBox]::Show('Turn off and lock the tablet screen?', 'Tablet Control', 4, 32)
    if ($a -eq 'Yes') { Invoke-Tablet 'ScreenOffPath' $null $this { Set-ScreenCheck 'reset' '' } }
}
$U.ShowScreen = New-Btn $tc "Show`nTablet Screen" 0x1F5A5 'Light' $Thm::Blue 232 46 134 48 { Start-ScrcpyBat $this }
$sep = New-Object Windows.Forms.Label
$sep.BackColor = [Drawing.Color]::FromArgb(206, 216, 232)
$sep.SetBounds((P 372), (P 52), 1, (P 36)); $tc.Controls.Add($sep)
$U.ScrCheck = New-Btn $tc "Check`nScreen" 0x25CF 'Light' $Thm::Gray 378 46 110 48 { Check-Screen $this }
$U.ScrCheck.IconSize = 18
foreach ($b in @($U.ScrOn, $U.ScrOff, $U.ShowScreen, $U.ScrCheck)) { $b.TextSize = 8.5 }
$U.ScrOn.IconSize = 15; $U.ScrOff.IconSize = 14; $U.ShowScreen.IconSize = 14
$tips.SetToolTip($U.ScrCheck, 'Reads the screen status once from the tablet (no automatic polling).')
$tips.SetToolTip($U.ShowScreen, 'Opens the tablet screen on this PC (Scrcpy).')

# ---- TABLET ZOOM
$tz = New-Card $form 'Tablet Zoom (via link)' 0x1F4F9 ([Drawing.Color]::FromArgb(26, 120, 230)) ([Drawing.Color]::FromArgb(16, 82, 190)) 10 648 500 106
$U.TZCard = $tz
$U.TZToggle = New-Object StageUI.ToggleSwitch
Place $U.TZToggle 428 7 60 24; $tz.Controls.Add($U.TZToggle)
$U.TZ = @()
$U.TZ += New-Btn $tz 'Connect' 0x1F517 'TileFilled' $Thm::Green 12 44 90 52 {
    if (-not $script:Cfg.ZoomLink) { $this.Flash($false); Set-Status 'Set the meeting link in Settings > Zoom.' 'warn'; return }
    Invoke-Tablet 'TZJoinPath' ([string]$script:Cfg.ZoomLink) $this $null }
$U.TZ += New-Btn $tz 'Disconnect' 0x1F50C 'TileFilled' $Thm::Red 108 44 90 52 { Invoke-Tablet 'TZLeavePath' $null $this $null }
$U.TZ += New-Btn $tz 'Mute' 0x1F507 'Tile' $Thm::Red 204 44 90 52 { Invoke-Tablet 'TZMutePath' $null $this $null }
$U.TZ += New-Btn $tz 'Unmute' 0x1F3A4 'Tile' $Thm::Blue 300 44 90 52 { Invoke-Tablet 'TZUnmutePath' $null $this $null }
$U.TZ += New-Btn $tz "Disconnect`nAudio" 0x1F3A7 'Tile' $Thm::Red 396 44 92 52 { Invoke-Tablet 'TZAudioOffPath' $null $this $null }
foreach ($b in $U.TZ) { $b.TextSize = 8.5; $b.IconSize = 14 }

# ---- PC ZOOM
$pz = New-Card $form 'PC Zoom Control' 0x1F5A5 ([Drawing.Color]::FromArgb(16, 132, 196)) ([Drawing.Color]::FromArgb(12, 92, 170)) 10 762 500 106
$U.PZCard = $pz
$U.PZToggle = New-Object StageUI.ToggleSwitch
Place $U.PZToggle 428 7 60 24; $pz.Controls.Add($U.PZToggle)
$U.ZStart = New-Btn $pz "Start`nMeeting" 0 'Tile' ([Drawing.Color]::FromArgb(45, 140, 255)) 12 44 64 52 {
    $link = [string]$script:Cfg.PcZoomLink
    if (-not $link) { $this.Flash($false); Set-Status 'Set the PC meeting link in Settings > Zoom.' 'warn'; return }
    try { Start-Process (Get-ZoomLaunchUrl $link); $this.Flash($true); Write-Log 'PCZOOM' 'START' $link; $script:Zoom.LastProbe = [DateTime]::MinValue }
    catch { $this.Flash($false); Set-Status ('Could not open Zoom: ' + $_.Exception.Message) 'error' }
}
$U.ZStart.Icon = 'zoom'
$U.ZLeave = New-Btn $pz "Leave`nMeeting" 0x21AA 'Tile' $Thm::Blue 81 44 64 52 {
    if (Send-ZoomKeys ([string]$script:Cfg.HkLeave) $this) { Invoke-ZoomButton '(?i)^leave( meeting)?$' 'Leave Meeting' $this $false }
}
$U.ZEnd = New-Btn $pz "End`nFor All" 0x23F9 'Tile' $Thm::Red 150 44 64 52 {
    $a = [Windows.Forms.MessageBox]::Show('End the meeting for ALL participants?', 'PC Zoom', 4, 48, 256)
    if ($a -ne 'Yes') { return }
    if (Send-ZoomKeys ([string]$script:Cfg.HkLeave) $this) { Invoke-ZoomButton '(?i)end (the )?meeting for all|end for all' 'End Meeting for All' $this $false }
}
$U.ZMuteAll = New-Btn $pz "Mute`nAll" 0x1F507 'Tile' $Thm::Red 219 44 64 52 {
    if (Send-ZoomKeys ([string]$script:Cfg.HkMuteAll) $this) {
        if ($null -eq $script:Zoom.MuteAll) { $script:Zoom.MuteAll = $true } else { $script:Zoom.MuteAll = -not $script:Zoom.MuteAll }
        Update-ZoomLeds; Write-Log 'PCZOOM' 'MUTEALL' ([string]$script:Zoom.MuteAll)
    }
}
$U.ZHands = New-Btn $pz "Lower All`nHands" 0x270B 'Tile' $Thm::Orange 288 44 64 52 {
    Invoke-ZoomButton '(?i)lower all hands' 'Lower All Hands' $this $true
}
$U.ZCamera = New-Btn $pz 'Camera' 0x1F4F7 'Tile' $Thm::Green 357 44 64 52 {
    if (Send-ZoomKeys ([string]$script:Cfg.HkCamera) $this) {
        if ($null -ne $script:Zoom.VideoOn) { $script:Zoom.VideoOn = -not $script:Zoom.VideoOn }
        Update-ZoomLeds; $script:Zoom.LastProbe = [DateTime]::UtcNow.AddSeconds(-3)
    }
}
$U.ZAudio = New-Btn $pz 'Audio' 0x1F3A4 'Tile' $Thm::Red 426 44 62 52 {
    if (Send-ZoomKeys ([string]$script:Cfg.HkAudio) $this) {
        if ($null -ne $script:Zoom.Muted) { $script:Zoom.Muted = -not $script:Zoom.Muted }
        Update-ZoomLeds; $script:Zoom.LastProbe = [DateTime]::UtcNow.AddSeconds(-3)
    }
}
$U.PZ = @($U.ZStart, $U.ZLeave, $U.ZEnd, $U.ZMuteAll, $U.ZHands, $U.ZCamera, $U.ZAudio)
foreach ($b in $U.PZ) { $b.TextSize = 8; $b.IconSize = 12 }
$U.ZStart.IconSize = 9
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
$script:MediaShuffle = $false
$script:MediaIndex = 0
$script:MediaTracks = @()
$script:MediaWasPlaying = $false
$music = New-Card $form 'PC Media Player' 0x266B $Thm::Blue ([Drawing.Color]::FromArgb(16, 82, 190)) 10 876 500 110
$U.MediaCard = $music
$U.MediaToggle = New-Object StageUI.ToggleSwitch
Place $U.MediaToggle 428 7 60 24; $music.Controls.Add($U.MediaToggle)
$U.MediaToggle.SetSilently([bool]$script:Cfg.ShowMedia)
$U.MediaStatus = New-Label $music 'No MP3 playing' 14 40 470 24 9 'Regular' $Thm::Muted
$U.MediaAll = New-Btn $music 'Play All' 0x25B6 'Light' $Thm::Green 12 68 112 36 { Start-Media $false }
$U.MediaShuffle = New-Btn $music 'Shuffle' 0x1F500 'Light' $Thm::Blue 132 68 112 36 { Start-Media $true }
$U.MediaPause = New-Btn $music 'Pause / Resume' 0x23F8 'Light' $Thm::Orange 252 68 112 36 { Toggle-MediaPause }
$U.MediaStop = New-Btn $music 'Stop' 0x23F9 'Light' $Thm::Red 372 68 116 36 { Stop-Media }
$U.MediaButtons = @($U.MediaAll,$U.MediaShuffle,$U.MediaPause,$U.MediaStop)
function Start-Media([bool]$shuffle) {
    if (-not $script:Media) { $script:UI.MediaStatus.Text = 'Windows Media Player unavailable'; Write-Log 'MEDIA' 'ERROR' 'Windows Media Player COM not available'; return }
    $script:MusicDir = Get-MusicDir
    $tracks = @(Get-ChildItem -LiteralPath $script:MusicDir -Filter '*.mp3' -File -ErrorAction SilentlyContinue | Sort-Object Name)
    if (-not $tracks.Count) { $script:UI.MediaStatus.Text = 'No MP3 files - Settings > Media > Open Music Folder'; Write-Log 'MEDIA' 'EMPTY' $script:MusicDir; return }
    if ($shuffle) { $tracks = @($tracks | Get-Random -Count $tracks.Count) }
    $script:MediaTracks = $tracks; $script:MediaIndex = 0; $script:MediaShuffle = $shuffle
    Play-MediaTrack
    Write-Log 'MEDIA' $(if ($shuffle) {'SHUFFLE'} else {'PLAY-ALL'}) ('Tracks: ' + $tracks.Count)
}
function Play-MediaTrack {
    if ($script:MediaIndex -ge $script:MediaTracks.Count) { Stop-Media; return }
    $track = $script:MediaTracks[$script:MediaIndex]
    try { $script:Media.URL = $track.FullName; $script:Media.controls.play(); $script:UI.MediaStatus.Text = $track.BaseName; $script:MediaWasPlaying = $true; Write-Log 'MEDIA' 'PLAY' $track.Name }
    catch { $script:UI.MediaStatus.Text = 'Playback error'; Write-Log 'MEDIA' 'ERROR' $_.Exception.Message }
}
function Toggle-MediaPause {
    try {
        if ($script:Media.playState -eq 3) { $script:Media.controls.pause(); $script:UI.MediaStatus.Text = 'Paused: ' + $script:MediaTracks[$script:MediaIndex].BaseName; Write-Log 'MEDIA' 'PAUSE' '' }
        else { $script:Media.controls.play(); Write-Log 'MEDIA' 'RESUME' '' }
    } catch { Write-Log 'MEDIA' 'ERROR' $_.Exception.Message }
}
function Stop-Media {
    try { $script:Media.controls.stop() } catch {}
    $script:MediaWasPlaying = $false
    $script:UI.MediaStatus.Text = 'Stopped'
    Write-Log 'MEDIA' 'STOP' ''
}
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

# ---- status bar
$script:StatusLabel = New-Label $form 'Ready' 14 876 492 22 9 'Regular' $Thm::Muted

# ---- Settings right-click menu
$advancedMenu = New-Object Windows.Forms.ContextMenuStrip
$null = $advancedMenu.Items.Add('Advanced Settings', $null, { Open-Settings 'Advanced' })
$null = $advancedMenu.Items.Add('Backup && Restore', $null, { Open-Settings 'Backup' })
$null = $advancedMenu.Items.Add('Media (Music Folder)', $null, { Open-Settings 'Media' })
$null = $advancedMenu.Items.Add('System Information', $null, { Show-SystemInfo })
$U.CustomItem = $advancedMenu.Items.Add('Run custom action', $null, { Start-Custom $script:UI.Gear })
$U.Gear.Add_MouseUp({ if ($_.Button -eq [Windows.Forms.MouseButtons]::Right) { $advancedMenu.Show($script:UI.Gear, 0, $script:UI.Gear.Height) } })

# ---- layout: Zoom panels collapse to their header when OFF; window height follows the content
function Update-MainLayout {
    $f = $script:Form
    $f.SuspendLayout()
    try {
        $top = 112
        foreach ($entry in @(
            @($script:UI.SwCard,$script:SectionToggles['Stopwatch'],144),
            @($script:UI.MsgCard,$script:SectionToggles['Messages'],160),
            @($script:UI.TCCard,$script:SectionToggles['Tablet'],106),
            @($script:UI.TZCard,$script:UI.TZToggle,106),
            @($script:UI.PZCard,$script:UI.PZToggle,106),
            @($script:UI.MediaCard,$script:UI.MediaToggle,110))) {
            $card = $entry[0]; $enabled = [bool]$entry[1].Checked
            $height = $(if ($enabled) { [int]$entry[2] } else { 41 })
            Place $card 10 $top 500 $height
            foreach ($child in @($card.Controls)) { if ($child -ne $entry[1]) { $child.Visible = $enabled } }
            $top += $height + 8
        }
        Place $script:StatusLabel 14 $top 492 22
        $need = P ($top + 26)
        $screen = [Windows.Forms.Screen]::PrimaryScreen
        $max = $screen.WorkingArea.Height - (P 48)
        if ($need -le $max) {
            $f.AutoScroll = $false
            $f.ClientSize = New-Object Drawing.Size((P 520), $need)
        } else {
            $f.AutoScroll = $true
            $f.AutoScrollMinSize = New-Object Drawing.Size(0,$need)
            $f.ClientSize = New-Object Drawing.Size(((P 520) + [Windows.Forms.SystemInformation]::VerticalScrollBarWidth),$max)
        }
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
    foreach ($k in @('Stopwatch','Messages','Tablet')) { if ($script:SectionToggles -and $script:SectionToggles[$k]) { $script:SectionToggles[$k].SetSilently([bool]$script:Cfg['Show' + $k]) } }
    if ($u.MediaToggle) { $u.MediaToggle.SetSilently([bool]$script:Cfg.ShowMedia) }
    $script:MusicDir = Get-MusicDir
    $u.TZToggle.SetSilently([bool]$script:Cfg.TabletZoomEnabled); $u.TZCard.Dimmed = $false
    foreach ($b in $u.TZ) { $b.Enabled = [bool]$script:Cfg.TabletZoomEnabled }
    $u.PZToggle.SetSilently([bool]$script:Cfg.PcZoomEnabled); $u.PZCard.Dimmed = $false
    foreach ($b in $u.PZ) { $b.Enabled = [bool]$script:Cfg.PcZoomEnabled }
    $u.CustomItem.Visible = [bool]$script:Cfg.CustomPath
    $u.CustomItem.Text = 'Run: ' + $(if ($script:Cfg.CustomLabel) { [string]$script:Cfg.CustomLabel } else { 'Custom action' })
    $script:Clock.Interval = 1000
    Update-ZoomLeds
    Update-MainLayout
}
$U.TZToggle.Add_CheckedChanged({ $script:Cfg.TabletZoomEnabled = $script:UI.TZToggle.Checked; Save-Settings; Apply-Settings; Write-Log 'SETTINGS' 'TABLETZOOM' ([string]$script:Cfg.TabletZoomEnabled) })
$U.PZToggle.Add_CheckedChanged({ $script:Cfg.PcZoomEnabled = $script:UI.PZToggle.Checked; Save-Settings; Apply-Settings; Write-Log 'SETTINGS' 'PCZOOM' ([string]$script:Cfg.PcZoomEnabled) })


# ================================================================ ACTIONS
function Start-ScrcpyBat($btn) {
    $dir = [string]$script:Cfg.ScrcpyDir
    $bat = Join-Path $dir 'ScrCpy.bat'
    if (-not (Test-Path -LiteralPath $bat)) {
        $btn.Flash($false); Set-Status ('ScrCpy.bat not found in ' + $dir + ' - install it in Settings > Scrcpy.') 'error'; return
    }
    try {
        Start-Process -FilePath $env:ComSpec -ArgumentList ('/c "' + $bat + '"') -WorkingDirectory $dir | Out-Null
        $btn.Flash($true); Set-Status 'Starting tablet screen (Scrcpy)...' 'ok'; Write-Log 'SCRCPY' 'START' $bat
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
    $null = New-Btn $d 'Close' 0x2716 'Light' $Thm::Red 760 488 128 40 { $this.FindForm().Close() }
    & $load
    [void]$d.ShowDialog($script:Form)
    $d.Dispose()
}

# ================================================================ SETTINGS
function Open-Settings([string]$StartTab = 'General') {
    $d = New-Object StageUI.StageForm
    $d.Text = 'Settings - Meeting Dashboard (' + $script:Scope + ' profile)'
    $d.ClientSize = New-Object Drawing.Size((P 900), (P 606))
    $d.FormBorderStyle = 'FixedSingle'; $d.MaximizeBox = $false; $d.MinimizeBox = $false; $d.StartPosition = 'CenterParent'
    if ($script:Form.Icon) { $d.Icon = $script:Form.Icon }
    $F = @{}
    $pages = [ordered]@{}
    $tabsDef = @(@('General', 'General', 0x2699, 96), @('Commands', 'Commands', 0x1F517, 108), @('Quick', 'Messages', 0x26A1, 104), @('Scrcpy', 'Scrcpy', 0x1F5A5, 90), @('Zoom', 'Zoom', 0x1F4F9, 80), @('Media', 'Media', 0x266B, 86), @('Advanced', 'Advanced', 0x1F39B, 102), @('Backup', 'Backup & Restore', 0x1F4BE, 152))
    $tabButtons = @()
    $x = 12
    foreach ($td in $tabsDef) {
        $w = [int]$td[3]
        $tb = New-Btn $d $td[1] $td[2] 'Tab' $Thm::Blue $x 12 $w 40 {
            foreach ($k in @($pages.Keys)) { $pages[$k].Visible = ($k -eq $this.Payload) }
            foreach ($o in $tabButtons) { $o.Selected = ($o.Payload -eq $this.Payload) }
        }
        $tb.Payload = $td[0]; $tb.TextSize = 8.5; $tb.IconSize = 10
        $tabButtons += $tb
        $x += $w + 6
    }
    $card = New-Card $d '' 0 $Thm::Blue $Thm::Blue 12 60 876 486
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
    $null = New-Btn $pg 'Connection setup wizard' 0x2139 'Light' $Thm::Blue 180 124 240 34 { $this.FindForm().Close(); Show-FirstRun }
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
    New-Line $pg 10 262 730
    Sec $pg 0x1F464 'Profile' 272
    $null = New-Label $pg ('This window edits the ' + $script:Scope + ' profile. Settings and logs are stored per Windows user in:') 10 306 730 26 9.5 'Regular' $Thm::Muted
    $null = New-Label $pg $script:DataDir 10 330 730 26 9.5 'Bold'

    # ---- Commands
    $pg = $pages['Commands']
    Sec $pg 0x1F517 'MacroDroid HTTP commands (paths)' 4
    $cmdDef = @(
        @('ShowPath', 'Show message (POST)'), @('HidePath', 'Hide message'), @('StartPath', 'Stopwatch start'), @('StopPath', 'Stopwatch pause'),
        @('ResetPath', 'Stopwatch reset'), @('StopwatchStatusPath', 'Stopwatch status'), @('ScreenOnPath', 'Screen ON'),
        @('ScreenOffPath', 'Screen OFF + lock'), @('ScreenStatusPath', 'Screen status'), @('TZJoinPath', 'Tablet Zoom join (POST link)'),
        @('TZLeavePath', 'Tablet Zoom leave'), @('TZMutePath', 'Tablet Zoom mute'), @('TZUnmutePath', 'Tablet Zoom unmute'), @('TZAudioOffPath', 'Tablet Zoom disconnect audio'))
    $F.Cmd = @{}
    for ($i = 0; $i -lt $cmdDef.Count; $i++) {
        $col = [int][Math]::Floor($i / 7); $row = $i % 7
        $bx = 10 + $col * 372; $by = 44 + $row * 50
        $null = New-Label $pg $cmdDef[$i][1] $bx $by 180 28 9.5
        $F.Cmd[$cmdDef[$i][0]] = New-Text $pg ([string]$script:Cfg[$cmdDef[$i][0]]) ($bx + 182) $by 170 28
    }
    $null = New-Btn $pg 'Restore defaults' 0x1F504 'Light' $Thm::Purple 10 404 190 38 {
        foreach ($k in @($F.Cmd.Keys)) { $F.Cmd[$k].Text = [string]$script:Defaults[$k] }
    }
    $null = New-Label $pg ('Base URL: http://' + $script:Cfg.Host + ':' + $script:Cfg.Port) 214 404 520 38 9.5 'Regular' $Thm::Muted

    # ---- Quick messages
    $pg = $pages['Quick']
    Sec $pg 0x26A1 'Quick Messages (saved in your user settings)' 4
    $F.Q = @()
    for ($i = 0; $i -lt 3; $i++) {
        $null = New-Label $pg ('Quick message ' + ($i + 1)) 10 (44 + $i * 96) 200 24 10 'Bold'
        $F.Q += New-Text $pg ([string]$script:Cfg.Presets[$i]) 10 (70 + $i * 96) 730 60 $true
    }
    $null = New-Btn $pg 'Restore Default Messages' 0x21BA 'Light' $Thm::Blue 445 334 295 34 {
        $defaults = @('Απάντηση Zoom','Αλλαγή ομιλητή ...','Τελική προσευχή ...')
        for ($j=0; $j -lt 3; $j++) { $F.Q[$j].Text = $defaults[$j] }
        $F.DefSecs.Text = '10'
    }
    $null = New-Label $pg 'Default display time (s)' 10 334 200 28
    $F.DefSecs = New-Text $pg ([string]$script:Cfg.DefaultSeconds) 214 334 80 28

    # ---- Scrcpy
    $pg = $pages['Scrcpy']
    Sec $pg 0x1F5A5 'Scrcpy - Wireless debugging (one-time setup per PC)' 0
    $guide = New-Card $pg 'Setup guide on the tablet' 0x1F4F1 ([Drawing.Color]::FromArgb(52, 132, 230)) ([Drawing.Color]::FromArgb(30, 100, 200)) 0 30 754 148
    $steps = @(
        '1  Settings > About tablet > tap "OS version" 7 times (Developer options on).',
        '2  Settings > Additional settings > Developer options.',
        '3  Enable "USB debugging (Security settings)" - needed for mouse/keyboard control (Mi account; reboot once).',
        '4  Enable "Wireless debugging" (tablet on the same Wi-Fi as this PC).',
        '5  Wireless debugging > "Pair device with pairing code": type IP, pairing port and code below, press PAIR.',
        '6  On the Wireless debugging screen read "IP address & Port": that port is the Connection port > CONNECT.')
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
            Write-Log 'SCRCPY' $(if ($r -and $r.Ok) { 'INSTALLED' } else { 'INSTALL-FAILED' }) ''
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
    $instBtn.Enabled = $hasPayload
    
    $null = New-Btn $pg 'Install from ZIP...' 0x1F4E6 'Light' $Thm::Green 188 424 190 40 {
        $of = New-Object Windows.Forms.OpenFileDialog
        $of.Filter = 'Scrcpy release (scrcpy-win64-*.zip)|*.zip'
        if ($of.ShowDialog() -eq 'OK') { & $scrInstall $this $of.FileName }
    }
    $null = New-Btn $pg 'Uninstall Scrcpy' 0x1F5D1 'Light' $Thm::Red 386 424 186 40 {
        $dir = $F.ScrDir.Text.Trim()
        if ([Windows.Forms.MessageBox]::Show(('Remove the Scrcpy/ADB files installed by Meeting Dashboard from:' + "`r`n" + $dir + "`r`n`r`nOther files in the folder are kept."), 'Uninstall Scrcpy', 4, 32) -ne 'Yes') { return }
        Start-Bg $script:ScriptCode @((Join-Path $script:Tools 'Uninstall-Scrcpy.ps1'), @{ InstallPath = $dir }) {
            param($r, $ctx)
            $ctx.Box.Text = $(if ($r) { [string]$r.Output } else { 'no result' })
            $ctx.Btn.Flash([bool]($r -and $r.Ok)); & $ctx.Refresh
        } @{ Box = $F.AdbOut; Btn = $this; Refresh = $scrRefresh }
    }
    $null = New-Btn $pg 'Download official Scrcpy' 0x2B07 'Light' $Thm::Blue 580 424 174 40 {
        $dir=$F.ScrDir.Text.Trim()
        if(-not $dir){return}
        if([Windows.Forms.MessageBox]::Show('Download official Scrcpy v5.2 from GitHub and install into '+$dir+'?', 'Scrcpy download', 4, 32) -ne 'Yes'){return}
        $F.AdbOut.Text='Downloading official Scrcpy v5.2 (SHA256 verified)...'
        Start-Bg $script:ScriptCode @((Join-Path $script:Tools 'Download-Install-Scrcpy.ps1'), @{InstallPath=$dir;TabletHost=$F.AdbAddr.Text.Trim();ConnectionPort=$F.ConnPort.Text.Trim()}) {
            param($r,$ctx)
            $ctx.Box.Text=$(if($r){[string]$r.Output}else{'No result'})
            $ctx.Btn.Flash([bool]($r -and $r.Ok))
            & $ctx.Refresh
        } @{Box=$F.AdbOut;Btn=$this;Refresh=$scrRefresh}
    }
    & $scrRefresh

    # ---- Zoom
    $pg = $pages['Zoom']
    $zc1 = New-Card $pg 'Tablet Zoom (MacroDroid)' 0x1F4F1 ([Drawing.Color]::FromArgb(26, 120, 230)) ([Drawing.Color]::FromArgb(16, 82, 190)) 0 0 754 150
    $F.TZEnable = New-Object Windows.Forms.CheckBox
    $F.TZEnable.Text = 'Enable Control Tablet Zoom'; $F.TZEnable.Checked = [bool]$script:Cfg.TabletZoomEnabled
    $F.TZEnable.BackColor = [Drawing.Color]::White; $F.TZEnable.Font = $Thm::F('Segoe UI', 10, [Drawing.FontStyle]::Bold)
    Place $F.TZEnable 14 44 400 26; $zc1.Controls.Add($F.TZEnable)
    $null = New-Label $zc1 'Meeting link' 14 78 110 28
    $F.ZoomLink = New-Text $zc1 ([string]$script:Cfg.ZoomLink) 126 78 612 28
    $null = New-Label $zc1 'Connect sends this link (POST body) to the "Tablet Zoom join" path; the other buttons call their paths (Commands tab).' 14 112 724 28 8.5 'Regular' $Thm::Muted
    $zc2 = New-Card $pg 'PC Zoom Control (Zoom app on this PC)' 0x1F5A5 ([Drawing.Color]::FromArgb(16, 132, 196)) ([Drawing.Color]::FromArgb(12, 92, 170)) 0 158 754 306
    $F.PZEnable = New-Object Windows.Forms.CheckBox
    $F.PZEnable.Text = 'Enable PC Zoom Control'; $F.PZEnable.Checked = [bool]$script:Cfg.PcZoomEnabled
    $F.PZEnable.BackColor = [Drawing.Color]::White; $F.PZEnable.Font = $Thm::F('Segoe UI', 10, [Drawing.FontStyle]::Bold)
    Place $F.PZEnable 14 44 360 26; $zc2.Controls.Add($F.PZEnable)
    $null = New-Label $zc2 'Meeting link' 14 78 110 28
    $F.PcZoomLink = New-Text $zc2 ([string]$script:Cfg.PcZoomLink) 126 78 612 28
    $null = New-Label $zc2 'Zoom shortcuts (SendKeys: % = Alt, ^ = Ctrl, + = Shift)' 14 114 500 24 9.5 'Bold'
    $hk = @(@('HkAudio', 'Mute/unmute my audio'), @('HkCamera', 'Start/stop video'), @('HkMuteAll', 'Mute all (host)'), @('HkLeave', 'End/leave prompt'))
    $F.Hk = @{}
    for ($i = 0; $i -lt $hk.Count; $i++) {
        $bx = 14 + ($i % 2) * 366; $by = 142 + [int][Math]::Floor($i / 2) * 38
        $null = New-Label $zc2 $hk[$i][1] $bx $by 200 28 9.5
        $F.Hk[$hk[$i][0]] = New-Text $zc2 ([string]$script:Cfg[$hk[$i][0]]) ($bx + 204) $by 120 28
    }
    $F.Global = New-Object Windows.Forms.CheckBox
    $F.Global.Text = 'These shortcuts are set as "global" in Zoom (send without switching window)'
    $F.Global.Checked = [bool]$script:Cfg.PcZoomGlobalKeys; $F.Global.BackColor = [Drawing.Color]::White
    $F.Global.Font = $Thm::F('Segoe UI', 9.5, [Drawing.FontStyle]::Regular)
    Place $F.Global 14 222 724 26; $zc2.Controls.Add($F.Global)
    $null = New-Label $zc2 'Leave / End for All / Lower All Hands click the Zoom buttons via Windows UI Automation (host rights needed for End and Lower All Hands).' 14 252 724 40 8.5 'Regular' $Thm::Muted

    # ---- Media
    $pg = $pages['Media']
    Sec $pg 0x266B 'PC Media Player - MP3 folder' 4
    $null = New-Label $pg 'Copy your MP3 files into this folder at any time - before or after Setup. They are kept on upgrade.' 10 36 830 24 9.5 'Regular' $Thm::Muted
    $null = New-Label $pg 'Music folder' 10 74 110 28
    $F.MusicDir = New-Text $pg (Get-MusicDir) 122 74 520 28
    $F.MusicDir.ReadOnly = $true; $F.MusicDir.BackColor = [Drawing.Color]::FromArgb(246, 248, 252)
    $F.MusicCustom = [string]$script:Cfg.MusicDir
    $F.MusicCount = New-Label $pg '' 122 106 520 24 9.5 'Bold'
    $F.MusicRefresh = {
        $dir = [Environment]::ExpandEnvironmentVariables($F.MusicDir.Text)
        $n = @(Get-ChildItem -LiteralPath $dir -Filter '*.mp3' -File -ErrorAction SilentlyContinue).Count
        if (-not (Test-Path -LiteralPath $dir)) { $F.MusicCount.Text = 'Folder not found - it will be created when you press Open Music Folder.'; $F.MusicCount.ForeColor = $Thm::Orange }
        elseif ($n -eq 0) { $F.MusicCount.Text = 'No MP3 files found yet.'; $F.MusicCount.ForeColor = $Thm::Orange }
        else { $F.MusicCount.Text = ([string]$n + ' MP3 file(s) found.'); $F.MusicCount.ForeColor = $Thm::Green }
    }
    $null = New-Btn $pg 'Open Music Folder' 0x1F4C2 'Filled' $Thm::Blue 122 140 200 38 {
        $dir = [Environment]::ExpandEnvironmentVariables($F.MusicDir.Text)
        try { New-Item -ItemType Directory -Force -Path $dir -ErrorAction Stop | Out-Null; Start-Process explorer.exe ('"' + $dir + '"'); Write-Log 'MEDIA' 'OPEN-FOLDER' $dir }
        catch { $this.Flash($false); [Windows.Forms.MessageBox]::Show(('Cannot open the folder:' + "`r`n" + $_.Exception.Message), 'Media', 0, 48) | Out-Null }
        & $F.MusicRefresh
    }
    $null = New-Btn $pg 'Refresh' 0x1F504 'Light' $Thm::Blue 330 140 120 38 { & $F.MusicRefresh }
    $null = New-Btn $pg 'Change...' 0x270F 'Light' $Thm::Purple 458 140 130 38 {
        $fb = New-Object Windows.Forms.FolderBrowserDialog
        $fb.Description = 'Select the folder with the MP3 files'
        $fb.SelectedPath = $F.MusicDir.Text
        if ($fb.ShowDialog() -eq 'OK') { $F.MusicDir.Text = $fb.SelectedPath; $F.MusicCustom = $fb.SelectedPath; & $F.MusicRefresh }
    }
    $null = New-Btn $pg 'Use Default' 0x21BA 'Light' $Thm::Gray 596 140 130 38 {
        $F.MusicCustom = ''; $F.MusicDir.Text = (Join-Path $PSScriptRoot 'Music'); & $F.MusicRefresh
    }
    $null = New-Label $pg 'Default folder: the Music folder inside the installed application. Volume is controlled by your amplifier.' 10 194 830 24 9 'Regular' $Thm::Muted
    & $F.MusicRefresh

    # ---- Advanced
    $pg = $pages['Advanced']
    Sec $pg 0x1F6E0 'Custom action button' 4
    $null = New-Label $pg 'Button label' 10 44 150 28
    $F.CustomLabel = New-Text $pg ([string]$script:Cfg.CustomLabel) 166 44 250 28
    $null = New-Label $pg 'Script / program' 10 84 150 28
    $F.CustomPath = New-Text $pg ([string]$script:Cfg.CustomPath) 166 84 520 28
    $null = New-Btn $pg '' 0x1F4C2 'Light' $Thm::Blue 694 82 44 32 {
        $of = New-Object Windows.Forms.OpenFileDialog
        $of.Filter = 'Scripts and programs|*.ps1;*.bat;*.cmd;*.vbs;*.exe|All files|*.*'
        if ($of.ShowDialog() -eq 'OK') { $F.CustomPath.Text = $of.FileName }
    }
    $null = New-Label $pg 'Leave the path empty to hide the button.' 166 116 500 22 8.5 'Regular' $Thm::Muted
    New-Line $pg 10 150 730
    Sec $pg 0x2139 'Application' 160
    $null = New-Label $pg ('Version ' + $script:StageVersion + '   |   Profile: ' + $script:Scope) 10 194 730 24 10
    $null = New-Label $pg ('Program folder: ' + $PSScriptRoot) 10 218 730 24 9 'Regular' $Thm::Muted
    $null = New-Label $pg ('Settings & logs: ' + $script:DataDir) 10 240 730 24 9 'Regular' $Thm::Muted
    $null = New-Btn $pg 'Open data folder' 0x1F4C2 'Light' $Thm::Blue 10 274 190 38 { Start-Process explorer.exe $script:DataDir }
    $null = New-Btn $pg 'Open program folder' 0x1F4C2 'Light' $Thm::Blue 208 274 210 38 { Start-Process explorer.exe $PSScriptRoot }
    New-Line $pg 10 330 730
    Sec $pg 0x1F5D1 'Uninstall' 340
    $null = New-Label $pg ('Removes Meeting Dashboard (' + $script:Scope + ' installation), its shortcuts and the Windows Apps entry. Scrcpy is not touched.') 10 372 730 40 9 'Regular' $Thm::Muted
    $null = New-Btn $pg 'Uninstall Meeting Dashboard...' 0x1F5D1 'Filled' $Thm::Red 10 414 330 42 {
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
            $script:UI.Secs.SelectedItem = ([string]$script:Cfg.DefaultSeconds + ' s')
            Apply-Settings
            $script:ConfigGeneration++; $script:PollBusy = $false; $script:LastPoll = [DateTime]::MinValue; $script:Fails = 0; $script:PollNow = $true
            Set-ScreenCheck 'reset' ''; Set-TestResult 'none' ''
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
    $null = New-Btn $d 'Save' 0x1F4BE 'Filled' $Thm::Blue 630 556 128 42 {
        $errs = @()
        $h = $F.Host.Text.Trim()
        if ($h -notmatch '^[A-Za-z0-9]([A-Za-z0-9.-]*[A-Za-z0-9])?$') { $errs += 'Hostname is not valid.' }
        $port = 0; if (-not [int]::TryParse($F.Port.Text.Trim(), [ref]$port) -or $port -lt 1 -or $port -gt 65535) { $errs += 'Port must be 1-65535.' }
        $ref = 0; if (-not [int]::TryParse($F.Refresh.Text.Trim(), [ref]$ref) -or $ref -lt 1 -or $ref -gt 30) { $errs += 'Refresh must be 1-30 seconds.' }
        $to = 0; if (-not [int]::TryParse($F.Timeout.Text.Trim(), [ref]$to) -or $to -lt 500 -or $to -gt 20000) { $errs += 'Timeout must be 500-20000 ms.' }
        $ds = 0; if (-not [int]::TryParse($F.DefSecs.Text.Trim(), [ref]$ds) -or $ds -lt 1 -or $ds -gt 600) { $errs += 'Default display time must be 1-600 s.' }
        foreach ($k in @($F.Cmd.Keys)) { if ($F.Cmd[$k].Text.Trim() -notmatch '^/[A-Za-z0-9/_.\-]*$') { $errs += ('Invalid path: ' + $F.Cmd[$k].Text) } }
        if ($errs.Count) { [Windows.Forms.MessageBox]::Show(($errs -join "`r`n"), 'Settings', 0, 48) | Out-Null; return }
        $oldHost = [string]$script:Cfg.Host; $oldPort = [int]$script:Cfg.Port
        $script:Cfg.Host = $h; $script:Cfg.Port = $port; $script:Cfg.RefreshSeconds = $ref; $script:Cfg.Timeout = $to; $script:Cfg.DefaultSeconds = $ds
        $script:Cfg.Logging = $F.Logging.Checked; $script:Cfg.LogDir = $F.LogDir.Text.Trim()
        foreach ($k in @($F.Cmd.Keys)) { $script:Cfg[$k] = $F.Cmd[$k].Text.Trim() }
        $script:Cfg.Presets = @($F.Q[0].Text, $F.Q[1].Text, $F.Q[2].Text)
        $script:Cfg.ScrcpyUseMainAddress = $F.ScrUseMain.Checked; $script:Cfg.AdbAddress = $F.AdbAddr.Text.Trim(); $script:Cfg.PairPort = $F.PairPort.Text.Trim(); $script:Cfg.ConnectPort = $F.ConnPort.Text.Trim()
        $script:Cfg.ScrcpyDir = $F.ScrDir.Text.Trim()
        $script:Cfg.TabletZoomEnabled = $F.TZEnable.Checked; $script:Cfg.ZoomLink = $F.ZoomLink.Text.Trim()
        $script:Cfg.PcZoomEnabled = $F.PZEnable.Checked; $script:Cfg.PcZoomLink = $F.PcZoomLink.Text.Trim(); $script:Cfg.PcZoomGlobalKeys = $F.Global.Checked
        foreach ($k in @($F.Hk.Keys)) { $script:Cfg[$k] = $F.Hk[$k].Text.Trim() }
        $script:Cfg.CustomLabel = $F.CustomLabel.Text.Trim(); $script:Cfg.CustomPath = $F.CustomPath.Text.Trim().Trim('"')
        foreach ($k in @($F.BkOpt.Keys)) { $script:Cfg[$k] = [bool]$F.BkOpt[$k].Checked }
        $script:Cfg.MusicDir = [string]$F.MusicCustom
        Save-Settings -Backup
        # keep ScrCpy.bat in sync (only the launcher installed by us)
        $conf = Join-Path $script:Cfg.ScrcpyDir 'ScrCpy.conf.bat'
        $bat = Join-Path $script:Cfg.ScrcpyDir 'ScrCpy.bat'
        if ((Test-Path -LiteralPath $bat) -and ((Get-Content -LiteralPath $bat -Raw) -match 'STAGE-SCRCPY-TEMPLATE') -and $script:Cfg.AdbAddress -match '^[A-Za-z0-9.\-]+$' -and $script:Cfg.ConnectPort -match '^\d+$') {
            try { [IO.File]::WriteAllText($conf, ('@echo off' + "`r`n" + 'set "TABLET_HOST=' + $script:Cfg.AdbAddress + '"' + "`r`n" + 'set "CONNECTION_PORT=' + $script:Cfg.ConnectPort + '"' + "`r`n"), [Text.Encoding]::ASCII) } catch {}
        }
        Apply-Settings
        if ($oldHost -ne $h -or $oldPort -ne $port) { $script:ConfigGeneration++; $script:PollBusy = $false; $script:ScreenPollBusy = $false; $script:LastPoll = [DateTime]::MinValue; $script:LastScreenPoll = [DateTime]::MinValue }
        $script:Fails = 0; $script:PollNow = $true; Start-Poll
        Write-Log 'SETTINGS' 'SAVED' ''
        Set-Status 'Settings saved.' 'ok'
        $this.FindForm().Close()
    }
    $null = New-Btn $d 'Cancel' 0x2716 'Light' $Thm::Red 766 556 122 42 { $this.FindForm().Close() }

    $sel = $StartTab
    if (-not $pages.Contains($sel)) { $sel = 'General' }
    $pages[$sel].Visible = $true
    foreach ($o in $tabButtons) { $o.Selected = ($o.Payload -eq $sel) }
    $script:ReopenSettings = $null
    [void]$d.ShowDialog($script:Form)
    $d.Dispose()
    if ($script:ReopenSettings) { $next = $script:ReopenSettings; $script:ReopenSettings = $null; Open-Settings $next }
}


# ================================================================ HELP & FIRST RUN
# Online manifest is requested only when the version badge is clicked.
# Public GitHub Releases API: includes prereleases, unlike /releases/latest.
function Check-MeetingVersion($btn) {
    $current = [string]$script:StageVersion
    Write-Log 'VERSION' 'CHECK-STARTED' $current
    Set-Status 'Checking GitHub releases...'
    try {
        $headers = @{ 'User-Agent'='MeetingDashboard-VersionCheck'; 'Accept'='application/vnd.github+json' }
        $releases = @(Invoke-RestMethod -Uri 'https://api.github.com/repos/meetingsdashboard-arch/meetingsdashboard/releases?per_page=30' -Headers $headers -TimeoutSec 15)
        $best = $null; $bestKey = 0L; $latest = ''
        foreach ($release in $releases) {
            if ($release.draft) { continue }
            $v = ([string]$release.tag_name) -replace '^v','' -replace '-beta0*',' Beta '
            $k = ConvertTo-StageVersionKey $v
            if ($k -and $k -gt $bestKey) { $best=$release; $bestKey=$k; $latest=$v }
        }
        if (-not $best) { throw 'No published GitHub release found.' }
        $installedKey = ConvertTo-StageVersionKey $current
        if ($bestKey -le $installedKey) {
            $btn.Flash($true)
            Write-Log 'VERSION' 'UP-TO-DATE' ('Installed='+$current+'; Latest='+$latest)
            Set-Status ('You are up to date (v'+$current+')') 'ok'
            [Windows.Forms.MessageBox]::Show(('You are up to date.'+"`r`n`r`nInstalled: v"+$current+"`r`nLatest: v"+$latest),'Meeting Dashboard - Version Check',0,64) | Out-Null
            return
        }
        $btn.FlashWith($Thm::Orange)
        Write-Log 'VERSION' 'UPDATE-AVAILABLE' ('Installed='+$current+'; Latest='+$latest)
        Set-Status ('New version available: v'+$latest) 'warn'
        $asset = @($best.assets | Where-Object { $_.name -match '^Meeting_Dashboard_v.*\.zip$' } | Select-Object -First 1)
        if (-not $asset -or -not $asset[0]) { throw 'Release has no Meeting Dashboard setup ZIP asset.' }
        $asset = $asset[0]
        $msg = 'A newer version is available.'+"`r`n`r`nInstalled: v"+$current+"`r`nAvailable: v"+$latest+"`r`n`r`nDownload the verified setup ZIP from GitHub?"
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
            Add-Type -AssemblyName System.IO.Compression, System.IO.Compression.FileSystem
            $zip = [IO.Compression.ZipFile]::OpenRead($partial)
            try {
                $entries = @($zip.Entries | ForEach-Object { $_.FullName })
                if ($entries -notcontains 'Meeting Dashboard - SETUP.vbs' -or -not (@($entries | Where-Object { $_ -like 'files/*' }).Count -gt 0)) { throw 'ZIP does not contain the expected setup structure.' }
            } finally { $zip.Dispose() }
            Move-Item -LiteralPath $partial -Destination $dest -Force
            Write-Log 'VERSION' 'DOWNLOAD-VERIFIED' ($dest+'; SHA256='+$actual)
            $text = 'Download verified (SHA-256).'+"`r`n`r`n"+$dest+"`r`n`r`nOpen the ZIP folder? Extract it and run Meeting Dashboard - SETUP.vbs to upgrade. The Setup performs the settings backup."
            if ([Windows.Forms.MessageBox]::Show($text,'Meeting Dashboard - Download Complete',4,64) -eq 'Yes') { Start-Process explorer.exe ('/select,"'+$dest+'"') }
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
function Show-Help {
    $d = New-Object StageUI.StageForm; $d.Text='Welcome to Meeting Dashboard'; $d.ClientSize=New-Object Drawing.Size((P 670),(P 440)); $d.StartPosition='CenterParent'
    if ($script:Form.Icon) { $d.Icon=$script:Form.Icon }
    $null=New-Label $d 'Welcome to Meeting Dashboard' 18 12 630 36 16 'Bold'
    $topics=@(
        @('Getting Started','Enter the tablet hostname/IP and MacroDroid HTTP port (usually 8080). Use Test Connection. If you change IP, the application reconnects without restart.'),
        @('Messages','Type a message, choose Timed or Until dismissed, and press Send Message. Quick Messages fill the text box but do not send automatically. Scheduled Messages run today while the app is open.'),
        @('Stopwatch','Start, Pause and Reset control the MacroDroid StopwatchStage. The display reads the real time from the tablet, including changes made directly by the speaker.'),
        @('Tablet Control','Screen ON wakes the tablet; Screen OFF + Lock locks it. Show Tablet Screen uses Scrcpy via Wireless Debugging. The connection port may change.'),
        @('Zoom Controls','Tablet Zoom requires working MacroDroid commands. PC Zoom requires the Zoom desktop app and host permissions for some actions. Status LEDs may be unknown.'),
        @('Troubleshooting','Check General > Hostname/IP and port, then Test Connection. Scrcpy and MacroDroid HTTP are independent connections. Use Logs and Version/System Info for diagnosis.')
    )
    $script:HelpIndex=0
    $head=New-Label $d '' 24 75 620 34 13 'Bold' $Thm::Blue
    $body=New-Text $d '' 24 114 620 216 $true; $body.ReadOnly=$true; $body.Font=$Thm::F('Segoe UI',11,[Drawing.FontStyle]::Regular)
    $counter=New-Label $d '' 24 340 260 24 9 'Regular' $Thm::Muted
    $show={ $head.Text=$topics[$script:HelpIndex][0]; $body.Text=$topics[$script:HelpIndex][1]; $counter.Text=([string]($script:HelpIndex+1))+' / '+$topics.Count }
    $null=New-Btn $d 'Previous' 0x25C0 'Light' $Thm::Blue 24 382 135 40 { if($script:HelpIndex -gt 0){$script:HelpIndex--}; & $show }
    $null=New-Btn $d 'Next' 0x25B6 'Filled' $Thm::Blue 166 382 135 40 { if($script:HelpIndex -lt ($topics.Count-1)){$script:HelpIndex++}; & $show }
    $null=New-Btn $d 'Open Settings' 0x2699 'Light' $Thm::Purple 310 382 168 40 { $this.FindForm().Close(); Open-Settings 'General' }
    $null=New-Btn $d 'Close' 0x2716 'Light' $Thm::Red 486 382 158 40 { $this.FindForm().Close() }
    & $show; [void]$d.ShowDialog($script:Form); $d.Dispose()
}
function Show-FirstRun {
    $d = New-Object StageUI.StageForm; $d.Text = 'Meeting Dashboard - Initial Configuration'
    $d.ClientSize = New-Object Drawing.Size((P 670), (P 452)); $d.StartPosition = 'CenterParent'
    $d.FormBorderStyle = 'FixedSingle'; $d.MaximizeBox = $false; $d.MinimizeBox = $false
    if ($script:Form.Icon) { $d.Icon = $script:Form.Icon }
    $null = New-Label $d 'Initial Configuration Wizard' 18 10 630 40 16 'Bold'
    $null = New-Label $d '1. Tablet HTTP connection' 18 58 600 26 12 'Bold' $Thm::Blue
    $null = New-Label $d 'Tablet IP / Hostname' 18 94 150 28
    $hostBox = New-Text $d ([string]$script:Cfg.Host) 170 94 300 28
    $null = New-Label $d 'Port' 486 94 44 28
    $portBox = New-Text $d ([string]$script:Cfg.Port) 532 94 116 28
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
    $null = New-Btn $d 'Save & Reconnect' 0x1F504 'Filled' $Thm::Blue 18 136 200 40 { if (& $saveConn) { $this.Flash($true) } }
    $connResult = New-Label $d 'Not tested yet.' 18 182 630 26 10 'Bold' $Thm::Muted
    $null = New-Btn $d 'Test Connection' 0x2714 'Light' $Thm::Teal 226 136 196 40 {
        if (-not (& $saveConn)) { return }
        Test-Tablet $this $connResult
    }
    $null = New-Line $d 18 216 630
    $null = New-Label $d '2. Test a real speaker message' 18 224 600 26 12 'Bold' $Thm::Blue
    $null = New-Label $d 'This sends a visible TEST message to the tablet for 10 seconds.' 18 252 625 24 9.5
    $script:WizMsgLabel = New-Label $d 'Not sent yet.' 18 326 630 26 10 'Bold' $Thm::Muted
    $null = New-Btn $d 'Send TEST Message' 0x2709 'Filled' $Thm::Blue 18 280 210 40 {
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
    $null = New-Btn $d 'Hide Test Message' 0x2716 'Light' $Thm::Red 236 280 210 40 { $script:HideTimer.Stop(); Invoke-Tablet 'HidePath' $null $this $null }
    $null = New-Line $d 18 360 630
    $null = New-Label $d '3. Continue setup in Settings > Scrcpy / Zoom if needed.' 18 366 620 24 10 'Bold'
    $null = New-Btn $d 'Open Scrcpy Settings' 0x1F5A5 'Light' $Thm::Blue 18 398 226 42 { $this.FindForm().Close(); Open-Settings 'Scrcpy' }
    $null = New-Btn $d 'Finish' 0x2714 'Filled' $Thm::Green 494 398 154 42 { $this.FindForm().Close() }
    [void]$d.ShowDialog($script:Form); $d.Dispose()
}

# ================================================================ TIMERS & RUN
$script:HideTimer = New-Object Windows.Forms.Timer
$script:HideTimer.Add_Tick({ $script:HideTimer.Stop(); Invoke-Tablet 'HidePath' $null $null $null })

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
    if ($script:Media -and $script:MediaWasPlaying -and $script:Media.playState -eq 8) {
        $script:MediaIndex++; Play-MediaTrack
    }
    # Screen status auto-poll disabled: avoids extra MacroDroid HTTP load
    if ($script:Cfg.PcZoomEnabled -and ($now - $script:Zoom.LastProbe).TotalSeconds -ge 4) { Start-ZoomProbe }
    foreach ($it in @($script:Schedules)) {
        if ($it.Due -le (Get-Date)) {
            [void]$script:Schedules.Remove($it); Refresh-Schedules
            $script:PendingHide = [int]$it.Secs; $script:HideTimer.Stop()
            Invoke-Tablet 'ShowPath' ([string]$it.Text) $script:UI.Send { if ($script:PendingHide -gt 0) { $script:HideTimer.Interval = $script:PendingHide * 1000; $script:HideTimer.Start() } }
            Write-Log 'SCHEDULE' 'SENT' $it.Text
        }
    }
})

$form.Add_KeyDown({
    if ($_.Control -and $_.KeyCode -eq 'Return') { $_.SuppressKeyPress = $true; Send-Now $script:UI.Send }
})
$form.Add_Shown({
    Set-SwPill 'unknown'; Set-ScreenCheck 'reset' ''; Set-TestResult 'none' ''
    Apply-Settings
    $script:Pump.Start(); $script:Clock.Start()
    $script:PollNow = $true
    Write-Log 'APP' 'START' ('v' + $script:StageVersion + ' ' + $script:Scope)
    Set-Status ('Ready - ' + $script:Scope + ' profile')
    if ($env:STAGE_FIRST_RUN -eq '1') { $script:Form.BeginInvoke([Action]{ Show-FirstRun }) | Out-Null }
})
$form.Add_FormClosing({
    $script:Clock.Stop(); $script:Pump.Stop(); $script:HideTimer.Stop()
    try { $script:Media.controls.stop(); $script:Media.close() } catch {}
    Write-Log 'APP' 'EXIT' ''
})

Set-SwPill 'unknown'; Set-TestResult 'none' ''
Apply-Settings
[void]$form.ShowDialog()
try { $script:Mutex.ReleaseMutex() } catch {}
[Environment]::Exit(0)
