# Universal launcher for this portable reduced Odoo copy.
# Finds an installed Python 3.12 and PostgreSQL 16 (or the bundled python312\ /
# pgsql\ folders if present), re-points .venv at that Python, starts the
# database cluster in pgdata\ on port 5434 and runs Odoo on port 8090.
param(
    [switch]$DbOnly,
    [switch]$NoBrowser
)

$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $MyInvocation.MyCommand.Path
$logdir = Join-Path $root 'data'
New-Item -ItemType Directory -Force -Path $logdir | Out-Null

function Test-Port($p) {
    return (Get-NetTCPConnection -LocalPort $p -State Listen -ErrorAction SilentlyContinue | Measure-Object).Count -gt 0
}

function Find-Python {
    $cands = @()
    $cands += (Join-Path $root 'python312\python.exe')
    $cmd = Get-Command python -ErrorAction SilentlyContinue
    if ($cmd) { $cands += $cmd.Source }
    $cands += (Join-Path $env:LOCALAPPDATA 'Programs\Python\Python312\python.exe')
    $cands += 'C:\Python312\python.exe'
    $cands += 'C:\Program Files\Python312\python.exe'
    foreach ($p in $cands) { if ($p -and (Test-Path $p)) { return $p } }
    return $null
}

function Find-PgCtl {
    $pgdata = Join-Path $root 'pgdata'
    $major = '16'
    if (Test-Path (Join-Path $pgdata 'PG_VERSION')) {
        $major = (Get-Content (Join-Path $pgdata 'PG_VERSION') | Select-Object -First 1).Trim()
    }
    $cands = @()
    $cands += (Join-Path $root 'pgsql\bin\pg_ctl.exe')
    $cmd = Get-Command pg_ctl -ErrorAction SilentlyContinue
    if ($cmd) { $cands += $cmd.Source }
    $cands += (Get-ChildItem "C:\Program Files\PostgreSQL\$major\bin\pg_ctl.exe" -ErrorAction SilentlyContinue | ForEach-Object FullName)
    $cands += (Get-ChildItem "C:\Program Files\PostgreSQL\*\bin\pg_ctl.exe" -ErrorAction SilentlyContinue |
        Where-Object { $_.FullName -match "\\PostgreSQL\\$major\\" } | ForEach-Object FullName)
    foreach ($p in $cands) { if ($p -and (Test-Path $p)) { return $p } }
    return $null
}

function Prepare-Venv($py) {
    $info = (& $py -c "import sys,struct; print('%d.%d|%d' % (sys.version_info[0], sys.version_info[1], struct.calcsize('P')*8))" 2>$null)
    if ("$info".Trim() -ne '3.12|64') {
        throw "Python 3.12 (64-bit) is required, but '$py' reports version '$info'. Install Python 3.12 from python.org."
    }
    $pyHome = Split-Path $py -Parent
    $cfg = Join-Path $root '.venv\pyvenv.cfg'
    $kept = @(Get-Content $cfg | Where-Object { $_ -notmatch '^\s*(home|executable|command|version|include-system-site-packages)\s*=' })
    $new = @(
        "home = $pyHome",
        "include-system-site-packages = false",
        "version = 3.12.10",
        "executable = $py",
        "command = $py -m venv `"$root\.venv`""
    )
    Set-Content -Path $cfg -Value ($kept + $new) -Encoding ASCII
    $venvPy = Join-Path $root '.venv\Scripts\python.exe'
    & $venvPy -c "import lxml, psycopg2, passlib" 2>$null
    if ($LASTEXITCODE -ne 0) { throw "The .venv cannot load its packages with '$py'." }
    return $venvPy
}

function Start-Db($pgctl) {
    if (Test-Port 5434) {
        Write-Host "PostgreSQL already running on 5434."
        return
    }
    $pgdata = Join-Path $root 'pgdata'
    foreach ($f in @('postmaster.pid', 'postmaster.opts')) {
        $p = Join-Path $pgdata $f
        if (Test-Path $p) { Remove-Item $p -Force }
    }
    Write-Host "Starting PostgreSQL on 5434..."
    & $pgctl start -D $pgdata -o "-p 5434 -h 127.0.0.1" -l (Join-Path $logdir 'pg-5434.log') -w -t 120
    if ($LASTEXITCODE -ne 0) { throw "PostgreSQL failed to start. See data\pg-5434.log" }
    Write-Host "PostgreSQL running on 5434."
}

Push-Location $root
try {
    $py = Find-Python
    if (-not $py) { throw "Python 3.12 not found. Install it from python.org (check 'Add python.exe to PATH')." }
    Write-Host "Python : $py"
    $venvPy = Prepare-Venv $py

    $pgctl = Find-PgCtl
    if (-not $pgctl) { throw "PostgreSQL 16 not found. Install it (service can stay stopped; this copy runs its own cluster in pgdata\)." }
    Write-Host "PgCtl  : $pgctl"
    Start-Db $pgctl

    if ($DbOnly) { return }

    if (-not $NoBrowser) { Start-Process 'http://127.0.0.1:8090' }
    if (Test-Port 8090) {
        Write-Host "Odoo is already running: http://127.0.0.1:8090"
        return
    }
    Write-Host "Starting Odoo on http://127.0.0.1:8090 (Ctrl+C to stop)..."
    & $venvPy 'vendor\odoo\odoo-bin' '-c' 'odoo.conf' '--max-cron-threads=0'
}
finally {
    Pop-Location
}
