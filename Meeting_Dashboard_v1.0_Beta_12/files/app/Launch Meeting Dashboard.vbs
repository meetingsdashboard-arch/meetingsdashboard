' Starts Meeting Dashboard without a console window.
Option Explicit
Dim sh, fs, ps1, cmd
Set sh = CreateObject("WScript.Shell")
Set fs = CreateObject("Scripting.FileSystemObject")
ps1 = fs.BuildPath(fs.GetParentFolderName(WScript.ScriptFullName), "StageDashboard.ps1")
cmd = """" & sh.ExpandEnvironmentStrings("%SystemRoot%") & "\System32\WindowsPowerShell\v1.0\powershell.exe"" -NoProfile -STA -ExecutionPolicy Bypass -WindowStyle Hidden -File """ & ps1 & """"
sh.Run cmd, 0, False
