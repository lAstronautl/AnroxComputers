@echo off
copy /y "%~dp0files\uninstall.ps1" "%TEMP%\anrox-uninstall.ps1" >nul
powershell -NoProfile -ExecutionPolicy Bypass -File "%TEMP%\anrox-uninstall.ps1"
pause
