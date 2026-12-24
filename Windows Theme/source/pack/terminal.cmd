@echo off
if "%~1"=="run" goto run
cd /d "%~dp0"
start "ANROX OS" %SystemRoot%\System32\conhost.exe %ComSpec% /k .\terminal.cmd run
exit /b
:run
title ANROX OS
color 0C
chcp 65001 >nul
type "%~dp0banner.txt"
echo.
cd /d "%USERPROFILE%"
prompt [%USERNAME%] $P$G$S
@echo on
