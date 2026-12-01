param(
    [Parameter(Mandatory=$true)][string]$VivadoBin,
    [string]$Python = ""
)
$ErrorActionPreference = "Stop"
$root = (Split-Path -Parent $PSScriptRoot).Replace("\", "/")
$tclBatch = (Join-Path $PSScriptRoot "resume_after_pass.tcl").Replace("\", "/")
$bin = (Resolve-Path -LiteralPath $VivadoBin).Path
if ($Python) {
    Push-Location $root
    try {
        & $Python scripts/assemble.py
        if ($LASTEXITCODE -ne 0) { throw "Game assembly failed" }
        & $Python scripts/assemble.py software/cpu_test.asm --output software/cpu_test.mem
        if ($LASTEXITCODE -ne 0) { throw "CPU assembly failed" }
        foreach ($program in @("member_a_cpu", "io_checks")) {
            & $Python scripts/assemble.py "software/$program.asm" --output "software/$program.mem"
            if ($LASTEXITCODE -ne 0) { throw "Assembly failed: $program" }
        }
    } finally { Pop-Location }
}
$run = Join-Path $root "build/midcheck"
[void][System.IO.Directory]::CreateDirectory($run)
Get-ChildItem "$root/software/*.mem" | Copy-Item -Destination $run
$sources = @(Get-ChildItem -LiteralPath "$root/rtl","$root/sim" -Filter "*.v" | ForEach-Object FullName)
$tops = @("tb_gpio","tb_led_driver","tb_input_filter","tb_seg_driver","tb_cpu","tb_memory","tb_soc","tb_member_a")
Push-Location $run
try {
    & "$bin/xvlog.bat" @sources
    if ($LASTEXITCODE -ne 0) { throw "Compilation failed" }
    foreach ($top in $tops) {
        & "$bin/xelab.bat" "work.$top" -s $top
        if ($LASTEXITCODE -ne 0) { throw "Elaboration failed for $top" }
        & "$bin/xsim.bat" $top -tclbatch $tclBatch -log "$top.log"
        if ($LASTEXITCODE -ne 0) { throw "Simulation failed for $top" }
        $log = Get-Content -LiteralPath "$top.log" -Raw
        if ($log -match "FAIL:" -or $log -notmatch "PASS:" -or $log -notmatch "RESUME_AFTER_PASS_OK") {
            throw "Test did not pass: $top"
        }
    }
    Write-Output "PASS: all eight simulation suites completed."
} finally { Pop-Location }
