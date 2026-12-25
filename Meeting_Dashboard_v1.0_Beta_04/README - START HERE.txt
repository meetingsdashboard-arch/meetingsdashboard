Meeting Dashboard v1.0 Beta 04  (BETA - test before using in a meeting)
=====================================================================

INSTALL / UPGRADE
  1. Extract the whole ZIP.
  2. Double-click:  Meeting Dashboard - SETUP.vbs   (the only file you run)
  Upgrading from Stage Tablet Dashboard keeps your settings, Quick Messages, logs and backups.
  The old "Stage Tablet Dashboard" shortcuts are replaced by "Meeting Dashboard".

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
  Settings > Media > Open Music Folder  -> copy the MP3 files there.
  Default folder: <install folder>\Music  (kept on upgrade).

Beta 03: Version badge performs online OneDrive JSON check on demand; no local OneDrive folder required. Info icon enlarged.

Beta 04: Version badge checks published GitHub Releases (including prereleases), downloads the ZIP, verifies GitHub SHA-256 digest and ZIP layout. Extract and run SETUP.vbs manually. Setup handles backup.
