@echo off
setlocal
cd /d "%~dp0"
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0deploy-run.ps1" -NoBrowser
if errorlevel 1 pause
