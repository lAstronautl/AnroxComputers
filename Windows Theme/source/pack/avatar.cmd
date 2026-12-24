@echo off
rem Sets avatar.png from this folder as the Windows account picture. Put your own PNG here under the same name.
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0files\avatar.ps1"
pause
