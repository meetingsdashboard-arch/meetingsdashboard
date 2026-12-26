#define MyAppName "Meeting Dashboard"
#define MyAppVersion "1.0 Beta 13"
[Setup]
AppId={{B5A9DF31-25AD-4A8C-B16E-54CE2A7421D1}
AppName={#MyAppName}
AppVersion={#MyAppVersion}
DefaultDirName={localappdata}\MeetingDashboardInstaller
DisableDirPage=yes
DisableProgramGroupPage=yes
Uninstallable=no
PrivilegesRequired=lowest
OutputDir=.
OutputBaseFilename=Meeting_Dashboard_v1.0_Beta_13_Setup
Compression=lzma2
SolidCompression=yes
WizardStyle=modern
[Files]
Source: "Meeting Dashboard - SETUP.vbs"; DestDir: "{tmp}\MDPayload"; Flags: deleteafterinstall
Source: "files\*"; DestDir: "{tmp}\MDPayload\files"; Flags: recursesubdirs createallsubdirs deleteafterinstall
[Run]
Filename: "{sys}\WindowsPowerShell\v1.0\powershell.exe"; Parameters: "-NoProfile -STA -ExecutionPolicy Bypass -WindowStyle Hidden -File ""{tmp}\MDPayload\files\setup\SetupWizard.ps1"""; Description: "Launch Meeting Dashboard Setup Wizard"; Flags: waituntilterminated
