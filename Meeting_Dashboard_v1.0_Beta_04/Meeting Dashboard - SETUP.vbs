' =====================================================
'  Meeting Dashboard - SETUP   (double-click me)
' =====================================================
Option Explicit
Dim sh, fs, ps1, cmd
Set sh = CreateObject("WScript.Shell")
Set fs = CreateObject("Scripting.FileSystemObject")
ps1 = fs.BuildPath(fs.GetParentFolderName(WScript.ScriptFullName), "files\setup\SetupWizard.ps1")
If Not fs.FileExists(ps1) Then
    MsgBox "Setup files are missing. Extract the whole ZIP first, then run this file again.", vbExclamation, "Meeting Dashboard"
    WScript.Quit 1
End If
cmd = """" & sh.ExpandEnvironmentStrings("%SystemRoot%") & "\System32\WindowsPowerShell\v1.0\powershell.exe"" -NoProfile -STA -ExecutionPolicy Bypass -WindowStyle Hidden -File """ & ps1 & """"
sh.Run cmd, 0, False
