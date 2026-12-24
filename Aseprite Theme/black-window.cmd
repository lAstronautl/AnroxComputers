@echo off
if "%~1"=="" (powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0black-window.ps1") else (powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0black-window.ps1" -Path "%~1")
pause
