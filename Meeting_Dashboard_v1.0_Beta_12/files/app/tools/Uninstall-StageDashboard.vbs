' Used by Windows "Apps & features" to uninstall without a console window.
Option Explicit
Dim sh, fs, ps1, scope, cmd
Set sh = CreateObject("WScript.Shell")
Set fs = CreateObject("Scripting.FileSystemObject")
ps1 = fs.BuildPath(fs.GetParentFolderName(WScript.ScriptFullName), "Uninstall-StageDashboard.ps1")
scope = "Current"
If WScript.Arguments.Count > 0 Then scope = WScript.Arguments(0)
cmd = """" & sh.ExpandEnvironmentStrings("%SystemRoot%") & "\System32\WindowsPowerShell\v1.0\powershell.exe"" -NoProfile -STA -ExecutionPolicy Bypass -WindowStyle Hidden -File """ & ps1 & """ -Scope " & scope
sh.Run cmd, 0, False
