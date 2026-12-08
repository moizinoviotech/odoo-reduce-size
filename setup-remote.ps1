# One-time setup for this portable reduced Odoo copy on a new Windows machine.
# Everything is bundled: Python 3.12 (python312\), PostgreSQL 16 (pgsql\), the
# database (pgdata\) and Odoo itself. Nothing has to be installed.
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $MyInvocation.MyCommand.Path
$py = Join-Path $root 'python312\python.exe'
$venvPy = Join-Path $root '.venv\Scripts\python.exe'
$pgctl = Join-Path $root 'pgsql\bin\pg_ctl.exe'
$pgdata = Join-Path $root 'pgdata'
$logdir = Join-Path $root 'data'
New-Item -ItemType Directory -Force -Path $logdir | Out-Null

function Test-Port($p) {
    return (Get-NetTCPConnection -LocalPort $p -State Listen -ErrorAction SilentlyContinue | Measure-Object).Count -gt 0
}

Write-Host "[1/4] Pointing .venv at the bundled Python 3.12..."
$cfgPath = Join-Path $root '.venv\pyvenv.cfg'
$kept = @(Get-Content $cfgPath | Where-Object { $_ -notmatch '^\s*(home|executable|command|version|include-system-site-packages)\s*=' })
$pyHome = Split-Path $py -Parent
$new = @(
    "home = $pyHome",
    "include-system-site-packages = false",
    "version = 3.12.10",
    "executable = $py",
    "command = $py -m venv `"$root\.venv`""
)
Set-Content -Path $cfgPath -Value ($kept + $new) -Encoding ASCII
& $venvPy -c "import sys, lxml, psycopg2, passlib; print('      python OK', sys.version.split()[0], '| base:', sys.base_prefix)"
if ($LASTEXITCODE -ne 0) { throw "The .venv does not work with the bundled Python." }

Write-Host "[2/4] Cleaning stale PostgreSQL lock files..."
foreach ($f in @('postmaster.pid', 'postmaster.opts')) {
    $p = Join-Path $pgdata $f
    if ((Test-Path $p) -and -not (Test-Port 5434)) { Remove-Item $p -Force }
}

Write-Host "[3/4] Starting the bundled PostgreSQL on port 5434..."
if (-not (Test-Port 5434)) {
    & $pgctl start -D $pgdata -o "-p 5434 -h 127.0.0.1" -l (Join-Path $logdir 'pg-5434.log') -w -t 120
    if ($LASTEXITCODE -ne 0) { throw "PostgreSQL failed to start. See data\pg-5434.log" }
} else {
    Write-Host "      PostgreSQL already running on 5434"
}

Write-Host "[4/4] Starting Odoo on http://127.0.0.1:8090 ..."
if (-not (Test-Port 8090)) {
    Start-Process -FilePath $venvPy `
        -ArgumentList 'vendor\odoo\odoo-bin -c odoo.conf --max-cron-threads=0' `
        -WorkingDirectory $root -WindowStyle Hidden `
        -RedirectStandardOutput (Join-Path $logdir 'run-8090.log') `
        -RedirectStandardError (Join-Path $logdir 'run-8090.err.log') | Out-Null
    $up = $false
    for ($i = 0; $i -lt 90; $i++) {
        if (Test-Port 8090) { $up = $true; break }
        Start-Sleep -Seconds 1
    }
    if (-not $up) { throw "Odoo failed to start. See data\run-8090.err.log" }
} else {
    Write-Host "      Odoo already running on 8090"
}

Write-Host ""
Write-Host "Ready. Open http://127.0.0.1:8090"
Write-Host "Login page: http://127.0.0.1:8090/web/login (db=odoo_reduce)"
Write-Host "Stop later with stop-all.cmd"
