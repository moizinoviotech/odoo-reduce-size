@echo off
setlocal
cd /d "%~dp0"
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0deploy-run.ps1"
if errorlevel 1 (
    echo.
    echo Something failed. Read the message above.
    pause
)
