@echo off
setlocal
cd /d "%~dp0"

echo Starting the reduced Odoo copy (standalone, port 8090, database odoo_reduce).
echo Leave this window open. Press Ctrl+C to stop.
echo.
echo Website: http://127.0.0.1:8090
echo Backend: http://127.0.0.1:8090/odoo
echo.

if not exist ".venv\Scripts\python.exe" (
    echo .venv not found. Run start-backend.cmd once first.
    pause
    exit /b 1
)

rem start this copy's own PostgreSQL cluster (port 5434) if not already running
powershell -NoProfile -Command "if(-not (Get-NetTCPConnection -LocalPort 5434 -State Listen -ErrorAction SilentlyContinue)){ exit 1 }"
if errorlevel 1 (
    echo Starting own PostgreSQL cluster on port 5434...
    "%~dp0pgsql\bin\pg_ctl.exe" start -D "%~dp0pgdata" -o "-p 5434 -h 127.0.0.1" -l "%~dp0data\pg-5434.log" -w -t 120
    if errorlevel 1 (
        echo Failed to start PostgreSQL. See data\pg-5434.log
        pause
        exit /b 1
    )
)

start "" http://127.0.0.1:8090
.venv\Scripts\python vendor\odoo\odoo-bin -c odoo.conf --max-cron-threads=0

echo.
echo Odoo (reduced) stopped.
pause
exit /b 0
