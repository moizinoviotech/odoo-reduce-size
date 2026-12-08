@echo off
setlocal
set PG="%~dp0pgsql\bin\pg_ctl.exe"
set DATA="%~dp0pgdata"
set LOG="%~dp0pgdata\start.log"
echo Starting the reduced copy's own PostgreSQL cluster on port 5434...
%PG% start -D %DATA% -o "-p 5434 -h 127.0.0.1" -l %LOG% -w -t 120
if errorlevel 1 (
  echo Failed to start. See %LOG%
  exit /b 1
)
echo PostgreSQL is ready on 127.0.0.1:5434 (user odoo / password 1234)
