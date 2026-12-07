param(
    [Parameter(Mandatory=$true)][string]$VivadoBin,
    [Parameter(Mandatory=$true)][string]$Python
)
$ErrorActionPreference = "Stop"
$root = Split-Path -Parent $PSScriptRoot
& "$PSScriptRoot/run_checks.ps1" -VivadoBin $VivadoBin -Python $Python
$run = Join-Path $root "build/midcheck"
$export = (Join-Path $PSScriptRoot "export_cpu_vcd.tcl").Replace("\", "/")
Push-Location $run
try {
    & "$VivadoBin/xelab.bat" work.tb_cpu -s tb_cpu_midcheck -debug typical
    if ($LASTEXITCODE -ne 0) { throw "CPU debug elaboration failed" }
    & "$VivadoBin/xsim.bat" tb_cpu_midcheck -tclbatch $export -log cpu_midcheck.log
    if ($LASTEXITCODE -ne 0) { throw "CPU export failed" }
    $log = Get-Content cpu_midcheck.log -Raw
    if ($log -notmatch "PASS:" -or $log -notmatch "MIDCHECK_VCD_COMPLETE" -or $log -match "ERROR:|Fatal:|FAIL:") { throw "CPU VCD export did not pass" }
} finally { Pop-Location }
& $Python "$PSScriptRoot/prepare_midcheck.py"
if ($LASTEXITCODE -ne 0) { throw "Evidence generation failed" }
