@echo off
rem STAGE-SCRCPY-TEMPLATE 1.1.0  (installed by Meeting Dashboard)
rem Host / port are read from ScrCpy.conf.bat in this folder.
setlocal EnableExtensions
set "BASE=%~dp0"
cd /d "%BASE%"
set "TABLET_HOST=redmi-pad-2-pro.home"
set "CONNECTION_PORT=39815"
if exist "%BASE%ScrCpy.conf.bat" call "%BASE%ScrCpy.conf.bat"
set "TARGET=%TABLET_HOST%:%CONNECTION_PORT%"
title REDMI PAD 2 PRO - REMOTE CONTROL
color 0B
cls
echo.
echo ==============================================
echo.
echo   REDMI PAD 2 PRO
echo   REMOTE CONTROL
echo.
echo ==============================================
echo.
if not exist "%BASE%adb.exe" goto MISSING
if not exist "%BASE%scrcpy.exe" goto MISSING
echo [1/2] Connecting to tablet %TARGET% ...
echo.
"%BASE%adb.exe" connect %TARGET% >nul 2>&1
"%BASE%adb.exe" -s %TARGET% get-state 2>nul | findstr /x "device" >nul
if errorlevel 1 goto FAILED
color 0A
echo [OK] CONNECTION SUCCESSFUL
echo.
echo Tablet : Redmi Pad 2 Pro
echo Host   : %TABLET_HOST%
echo Status : Connected
echo.
echo ==============================================
echo.
echo [2/2] Starting screen control...
timeout /t 2 /nobreak >nul
start "" /D "%BASE:~0,-1%" "%BASE%scrcpy.exe" -s %TARGET%
exit /b 0

:MISSING
color 0C
echo [ERROR] adb.exe or scrcpy.exe not found in %BASE%
echo Install Scrcpy from Meeting Dashboard ^> Settings ^> Scrcpy.
echo.
pause
exit /b 2

:FAILED
color 0C
echo.
echo [ERROR] CONNECTION FAILED  (%TARGET%)
echo.
echo Please check:
echo - Tablet is switched ON.
echo - Wi-Fi is connected (same network as this PC).
echo - Wireless Debugging is enabled.
echo - The Connection Port is still %CONNECTION_PORT%
echo   (it changes when Wireless Debugging is turned off/on).
echo.
echo ==============================================
pause
exit /b 1
