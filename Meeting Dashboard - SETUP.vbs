' =====================================================
'  Meeting Dashboard - SETUP   (double-click me)
'  Works from the extracted folder, or directly from inside the ZIP.
' =====================================================
Option Explicit
Dim sh, fs, here, ps1, psExe, cmd, zipName, parentName, rx, m, rc, pathFile, outDir, ts
Set sh = CreateObject("WScript.Shell")
Set fs = CreateObject("Scripting.FileSystemObject")
psExe = """" & sh.ExpandEnvironmentStrings("%SystemRoot%") & "\System32\WindowsPowerShell\v1.0\powershell.exe"""
here = fs.GetParentFolderName(WScript.ScriptFullName)
ps1 = fs.BuildPath(here, "files\setup\SetupWizard.ps1")

If Not fs.FileExists(ps1) Then
    ' Started from inside the ZIP: Windows copied only this file to %TEMP%\TempN_<zip name>\
    parentName = fs.GetFileName(here)
    Set rx = New RegExp
    rx.Pattern = "^Temp\d+_(.+\.zip)$"
    rx.IgnoreCase = True
    zipName = ""
    If rx.Test(parentName) Then
        Set m = rx.Execute(parentName)
        zipName = m(0).SubMatches(0)
    End If
    If zipName = "" Then
        MsgBox "Setup files are missing." & vbCrLf & vbCrLf & "Right-click the ZIP > Extract All, then run this file again.", vbExclamation, "Meeting Dashboard"
        WScript.Quit 1
    End If
    pathFile = fs.BuildPath(sh.ExpandEnvironmentStrings("%TEMP%"), "MeetingDashboardSetup.path")
    If fs.FileExists(pathFile) Then fs.DeleteFile pathFile, True
    sh.Environment("PROCESS")("MD_ZIPNAME") = zipName
    cmd = psExe & " -NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -Command """ & _
        "try { $n = $env:MD_ZIPNAME; $d = @(); " & _
        "try { $d += (New-Object -ComObject Shell.Application).Namespace('shell:Downloads').Self.Path } catch {}; " & _
        "$d += (Join-Path $env:USERPROFILE 'Downloads'); $d += [Environment]::GetFolderPath('Desktop'); $d += [Environment]::GetFolderPath('MyDocuments'); " & _
        "$d = @($d | Where-Object { $_ -and (Test-Path -LiteralPath $_) } | Select-Object -Unique); " & _
        "$z = $d | ForEach-Object { Join-Path $_ $n } | Where-Object { Test-Path -LiteralPath $_ } | Select-Object -First 1; " & _
        "if (-not $z) { $z = Get-ChildItem -LiteralPath $d -Filter $n -Recurse -Depth 2 -File -ErrorAction SilentlyContinue | Sort-Object LastWriteTime -Descending | Select-Object -First 1 -ExpandProperty FullName }; " & _
        "if (-not $z) { exit 3 }; " & _
        "$o = Join-Path $env:TEMP ('MeetingDashboardSetup_' + [guid]::NewGuid().ToString('N').Substring(0, 8)); " & _
        "Expand-Archive -LiteralPath $z -DestinationPath $o -Force -ErrorAction Stop; " & _
        "if (-not (Test-Path -LiteralPath (Join-Path $o 'files\setup\SetupWizard.ps1'))) { exit 4 }; " & _
        "[IO.File]::WriteAllText((Join-Path $env:TEMP 'MeetingDashboardSetup.path'), $o); exit 0 } catch { exit 5 }"""
    rc = sh.Run(cmd, 0, True)
    If rc <> 0 Or Not fs.FileExists(pathFile) Then
        MsgBox "Setup could not find or open """ & zipName & """ automatically (code " & rc & ")." & vbCrLf & vbCrLf & _
               "Right-click the ZIP > Extract All, then run ""Meeting Dashboard - SETUP.vbs"" from the extracted folder.", vbExclamation, "Meeting Dashboard"
        WScript.Quit 1
    End If
    Set ts = fs.OpenTextFile(pathFile, 1)
    outDir = Trim(ts.ReadAll)
    ts.Close
    fs.DeleteFile pathFile, True
    ps1 = fs.BuildPath(outDir, "files\setup\SetupWizard.ps1")
    If Not fs.FileExists(ps1) Then
        MsgBox "Setup files are missing. Extract the whole ZIP first, then run this file again.", vbExclamation, "Meeting Dashboard"
        WScript.Quit 1
    End If
End If

cmd = psExe & " -NoProfile -STA -ExecutionPolicy Bypass -WindowStyle Hidden -File """ & ps1 & """"
sh.Run cmd, 0, False
