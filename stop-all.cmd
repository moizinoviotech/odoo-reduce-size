@echo off
setlocal
cd /d "%~dp0"

echo Stopping Odoo (8090) and PostgreSQL (5434)...

for /f %%P in ('powershell -NoProfile -Command "(Get-NetTCPConnection -LocalPort 8090 -State Listen -ErrorAction SilentlyContinue | Select-Object -First 1).OwningProcess"') do (
    taskkill /PID %%P /T /F >nul 2>&1
)

"pgsql\bin\pg_ctl.exe" stop -D "%~dp0pgdata" -m fast -w -t 60
if errorlevel 1 echo PostgreSQL was not running.

echo Done.
pause
exit /b 0
