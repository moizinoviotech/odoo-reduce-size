# One-click start for the reduced Odoo copy.
$wd = Split-Path -Parent $MyInvocation.MyCommand.Path
& (Join-Path $wd 'deploy-run.ps1')
