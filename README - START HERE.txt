Meeting Dashboard v1.1.1
=====================================================================

INSTALL / UPGRADE
  1. Double-click:  Meeting Dashboard - SETUP.vbs   (the only file you run)
     You can run it directly from inside the ZIP, or after Extract All.
  Upgrading from Stage Tablet Dashboard keeps your settings, Quick Messages, logs and backups.
  The old "Stage Tablet Dashboard" shortcuts are replaced by "Meeting Dashboard".

NEW IN 1.1.1
  - "Not read yet" blinks until the speaker taps the message.
  - Buttons that are not enabled show in grey; clicking one opens its setting.
  - New installations: PC Zoom shows 2nd Screen Left, Join, 2nd Screen Right; Tablet Zoom shows
    Connect; Custom Actions is off. Upgrades keep your own settings.
  - Disconnect uses the same bold text as Connect. App icon outside the About button.
  - Setup always offers to restore a backup (Browse...) or start with defaults.
  - Setup wizard: new Remote Tablet (Scrcpy) step. Run it again: Settings > General > Setup wizard.
  - Greek PDF guides in the docs folder: PC operator, speaker (tablet), detailed setup.

NEW IN 1.1
  - Tablet Control bar: tablet battery and charging ("PLEASE CHARGE !" below 40%), screen status, refresh.
  - Messages: "Read" confirmation when the speaker taps the message. Default display time 60 s.
  - Songs: choose the language and download them from the official website jw.org.
  - Setup wizard in 4 steps, congregation name in the window title, meeting times from lists.
  - "Tablet Screen" is now "Remote Tablet". The Stop button shows the automatic stop time.
  - Automatic connection test 30 s after opening.
  - The anonymous usage report is on for new installations (can be unticked).
  - New MacroDroid paths (Settings > Commands): /battery  /charging  /msgstatus  /screenstatus

NEW IN 1.0
  - Initial Configuration Wizard: choose the sections you want, tablet, meeting times, startup.
  - Stop button with auto stop: the clock part shows the meeting time and opens its settings.
  - 30 s countdown with progress bar and "+1 min". Play All starts at full player volume.
  - Optional: start the music automatically before the meeting (off by default).
  - Start with Windows (on by default), keep the PC awake, notice when a new version exists.
  - Pause/Resume is hidden by default (Settings > Media). Each section can be hidden.
  - About window (logo button): check for updates, feedback and vote, e-mail.
  - Quick guides in EN, EL, SQ, RO, FR, with a link to the full PDF guide.
  - Logs > Send logs: prepares the log files to send by e-mail.
  - Anonymous usage report: a random number,
    the version and install / update / start, at most once a day.
  - Created by D.A

NEW IN BETA 13
  - Fixed: upgrade failed with "file is being used by another process".
    Files are now updated in place; a failed upgrade no longer deletes the old version or MP3 files.
  - No PowerShell window stays open behind Setup.

NEW IN BETA 12
  - Sing Out Joyfully-Meetings: Play All plays in random order non-stop; Shuffle removed.
  - Automatic stop at the meeting time with 30 s fade out and countdown popup
    (Settings > Media: midweek and weekend meeting). Off until you turn it on.
  - Button and section names can be edited in Settings.
  - Custom Actions always visible; round power button.

NEW IN BETA 11
  - Smaller buttons and headers; button text shrinks to fit instead of being cut.
  - Every button can be turned on/off in Settings. Off = not shown in the main window.
  - Separate Tablet Zoom and PC Zoom tabs; Zoom Test buttons removed.
  - 3 Custom Actions without empty space. Zoom right/left are set in the PC Zoom tab.

NEW IN BETA 10
  - Admin tab (password protected) replaces Advanced. Backup & Restore is not locked.
    Forgot the password: close the app and delete the AdminHash line in settings.json.
  - TEST OK / TEST FAILED in Scrcpy settings, new setup steps, new PC Zoom buttons.
  - Info has a Setup Guide and a User Guide. Updates download the Setup EXE.

NEW IN BETA 09
  - Save and Show Tablet Screen apply the saved address and port to ScrCpy.bat.
    A ScrCpy.bat that is not from Meeting Dashboard is backed up and replaced.
  - Install Scrcpy works with the Scrcpy already in the folder (launcher only).
  - Scrcpy problems are shown in the status line and written to the log.

NEW IN BETA 02
  - English-only interface (only the 3 default Quick Messages are Greek).
  - Quick Messages you edit are saved permanently in your user settings
    (kept after restart, upgrade and restore).
  - Compact Messages section, header buttons fixed (no cut text / gaps).
  - Section ON/OFF switches are remembered.
  - Settings > Media: Open Music Folder / Change... / Use Default.
  - Version button: manual check against the synced OneDrive folder
    Documents\Software\MeetingDashboard\Updates\version.json

MP3 FILES
  No need to add them before Setup. Any time later:
  Settings > Media > Download songs from jw.org  (saved in C:\Users\Public\Music\sjjm_<language>)
  or Settings > Media > Open Folder  -> copy your MP3 files there.

Beta 03: Version badge performs online OneDrive JSON check on demand; no local OneDrive folder required. Info icon enlarged.

Beta 04: Version badge checks published GitHub Releases (including prereleases), downloads the ZIP, verifies GitHub SHA-256 digest and ZIP layout. Extract and run SETUP.vbs manually. Setup handles backup.

BETA 05: Compact 30px headers, original section colors, orange PC Media Player.
Version button checks GitHub Releases; downloads and verifies SHA-256 and offers to extract and start Setup.
Initial install: download the ZIP from GitHub Release, extract all, run Meeting Dashboard - SETUP.vbs.
Do not run setup directly inside a ZIP. Windows runtime not yet verified.

Beta 06: Custom Actions section (5 buttons; #1-#2 move the active Zoom window to the right/left screen with Win+Shift+Arrow).
         Media Player shows the MP3 title (ID3 tag) instead of the file name. Media settings: Add MP3 Files... (copies into the music folder).
         Settings tabs in two rows with full names. SETUP.vbs runs directly from inside the ZIP (finds the ZIP in Downloads/Desktop/Documents).

Beta 08 development: action-level visibility in Zoom Settings, GitHub version comparison fix, and move buttons.
EXE: Compile Build_Setup_EXE.iss with Inno Setup 6 on Windows. The actual EXE is not included.
Test the app in a separate Windows installation before publishing.

Beta 08: Fixed PC Zoom Meeting link being overwritten by the duplicate Start Meeting settings row. Test saving, reopening Settings and launching Zoom on Windows.
