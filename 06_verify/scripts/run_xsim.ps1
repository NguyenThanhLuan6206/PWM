# ==============================================================================
# Stage 06 — Vivado XSIM Functional Simulation Runner (All 6 Testbenches)
# Usage: powershell -ExecutionPolicy Bypass -File 06_verify/scripts/run_xsim.ps1
# ==============================================================================
$ErrorActionPreference = "Stop"

$VivadoBin = "C:\AMDDesignTools\2026.2\Vivado\bin"
$Xvlog     = Join-Path $VivadoBin "xvlog.bat"
$Xelab     = Join-Path $VivadoBin "xelab.bat"
$Xsim      = Join-Path $VivadoBin "xsim.bat"

$LogDir    = "06_verify\_xsim_logs"
$WaveDir   = "06_verify\sim_waveform"

New-Item -ItemType Directory -Force -Path $LogDir, $WaveDir | Out-Null

$RtlFiles = @(
    "05_generate_rtl/rtl/pwm_config_decoder.sv",
    "05_generate_rtl/rtl/pwm_command_controller.sv",
    "05_generate_rtl/rtl/pwm_channel.sv",
    "05_generate_rtl/rtl/pwm_status_aggregation.sv",
    "05_generate_rtl/rtl/pwm_interrupt_controller.sv",
    "05_generate_rtl/rtl/pwm_core.sv"
)

$Testbenches = @(
    @{ Name = "tb_pwm_config_decoder";       File = "06_verify/tb/tb_pwm_config_decoder.sv" },
    @{ Name = "tb_pwm_command_controller";   File = "06_verify/tb/tb_pwm_command_controller.sv" },
    @{ Name = "tb_pwm_status_aggregation";   File = "06_verify/tb/tb_pwm_status_aggregation.sv" },
    @{ Name = "tb_pwm_interrupt_controller"; File = "06_verify/tb/tb_pwm_interrupt_controller.sv" },
    @{ Name = "tb_pwm_channel";              File = "06_verify/tb/tb_pwm_channel.sv" },
    @{ Name = "tb_pwm_core";                 File = "06_verify/tb/tb_pwm_core.sv" }
)

Write-Host "=== Compiling RTL with xvlog --sv ==="
& $Xvlog --sv --log "$LogDir/xvlog_rtl.log" @RtlFiles
if ($LASTEXITCODE -ne 0) { throw "xvlog RTL compilation failed" }

$AllPassed = $true
foreach ($tb in $Testbenches) {
    $name = $tb.Name
    $file = $tb.File
    Write-Host ""
    Write-Host "========================================"
    Write-Host "Running Simulation: $name"
    Write-Host "========================================"

    & $Xvlog --sv --log "$LogDir/xvlog_$name.log" $file
    if ($LASTEXITCODE -ne 0) {
        Write-Host "FAIL: xvlog failed for $name"
        $AllPassed = $false
        continue
    }

    & $Xelab --debug typical "work.$name" -s "sim_$name" --log "$LogDir/xelab_$name.log"
    if ($LASTEXITCODE -ne 0) {
        Write-Host "FAIL: xelab failed for $name"
        $AllPassed = $false
        continue
    }

    & $Xsim "sim_$name" --runall --log "$LogDir/xsim_$name.log"
    if ($LASTEXITCODE -ne 0) {
        Write-Host "FAIL: xsim failed for $name"
        $AllPassed = $false
        continue
    }
}

# Clean up root-level xsim scratch files
Remove-Item -Force -ErrorAction SilentlyContinue "xsim.dir", "xelab.pb", "xvlog.pb", "xsim.jou", "xsim.log", "xvlog.log", "xelab.log", "webtalk_*.backup.jou", "webtalk_*.backup.log" -Recurse

if (-not $AllPassed) {
    throw "One or more testbenches FAILED."
}

Write-Host ""
Write-Host "ALL 6 TESTBENCHES PASSED SUCCESSFULLY!"
