# One-click start for the reduced Odoo copy (fully standalone).
$wd = Split-Path -Parent $MyInvocation.MyCommand.Path
$py = Join-Path $wd '.venv\Scripts\python.exe'
$pgctl = Join-Path $wd 'pgsql\bin\pg_ctl.exe'
$pgdata = Join-Path $wd 'pgdata'

function Test-Port($p) {
    return (Get-NetTCPConnection -LocalPort $p -State Listen -ErrorAction SilentlyContinue | Measure-Object).Count -gt 0
}

# 1) This copy's own PostgreSQL cluster (port 5434, data inside this folder)
if (-not (Test-Port 5434)) {
    Write-Host "Starting reduced PostgreSQL (5434)..."
    & $pgctl start -D $pgdata -o "-p 5434 -h 127.0.0.1" -l (Join-Path $wd 'data\pg-5434.log') -w -t 120
    Start-Sleep -Seconds 2
}
if (-not (Test-Port 5434)) { Write-Host "ERROR: PostgreSQL (5434) did not start"; exit 1 }
Write-Host "PostgreSQL OK (5434)"

# 2) Reduced Odoo (port 8090, database odoo_reduce)
if (-not (Test-Port 8090)) {
    $log = Join-Path $wd 'data\run-8090.log'
    Start-Process -FilePath $py -ArgumentList 'vendor\odoo\odoo-bin -c odoo.conf --max-cron-threads=0' `
        -WorkingDirectory $wd -RedirectStandardOutput $log `
        -RedirectStandardError "$log.err" -WindowStyle Hidden | Out-Null
    Write-Host "Started reduced Odoo on 8090"
}
Start-Sleep -Seconds 10
$state = if (Test-Port 8090) { 'UP' } else { 'DOWN' }
Write-Host "8090 $state"
Write-Host ""
Write-Host "Website : http://127.0.0.1:8090"
Write-Host "Backend : http://127.0.0.1:8090/odoo"
