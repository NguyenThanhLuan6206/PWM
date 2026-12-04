# ==============================================================================
# PWM_CORE v1.6.0 — Standalone Vivado XSIM Functional Simulation Runner
# Runs all 6 unit & top-level testbenches directly against design_package/rtl/
# Usage (from any directory):
#   powershell -ExecutionPolicy Bypass -File 07_deliver/design_package/scripts/run_xsim.ps1
# ==============================================================================
param(
    [string]$VivadoBin = "C:\AMDDesignTools\2026.2\Vivado\bin"
)

$ErrorActionPreference = "Stop"

$ScriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$PkgRoot   = Split-Path -Parent $ScriptDir

$Xvlog = Join-Path $VivadoBin "xvlog.bat"
$Xelab = Join-Path $VivadoBin "xelab.bat"
$Xsim  = Join-Path $VivadoBin "xsim.bat"

Push-Location $PkgRoot
try {
    $LogDir  = "_xsim_logs"
    $WaveDir = "sim_waveform"
    New-Item -ItemType Directory -Force -Path $LogDir, $WaveDir | Out-Null

    $RtlFiles = @(
        "rtl/pwm_config_decoder.sv",
        "rtl/pwm_command_controller.sv",
        "rtl/pwm_channel.sv",
        "rtl/pwm_status_aggregation.sv",
        "rtl/pwm_interrupt_controller.sv",
        "rtl/pwm_core.sv"
    )

    $Testbenches = @(
        @{ Name = "tb_pwm_config_decoder";       File = "tb/tb_pwm_config_decoder.sv" },
        @{ Name = "tb_pwm_command_controller";   File = "tb/tb_pwm_command_controller.sv" },
        @{ Name = "tb_pwm_status_aggregation";   File = "tb/tb_pwm_status_aggregation.sv" },
        @{ Name = "tb_pwm_interrupt_controller"; File = "tb/tb_pwm_interrupt_controller.sv" },
        @{ Name = "tb_pwm_channel";              File = "tb/tb_pwm_channel.sv" },
        @{ Name = "tb_pwm_core";                 File = "tb/tb_pwm_core.sv" }
    )

    Write-Host "=== Compiling packaged RTL with xvlog --sv ==="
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

    # Clean up transient xsim scratch files inside design_package/
    Remove-Item -Force -Recurse -ErrorAction SilentlyContinue `
        "xsim.dir", "xelab.pb", "xvlog.pb", "xsim.jou", "xsim.log", `
        "xvlog.log", "xelab.log", "sim_*.wdb", "xsim_*.backup.jou", `
        "webtalk_*.backup.jou", "webtalk_*.backup.log"

    if (-not $AllPassed) {
        throw "One or more testbenches FAILED."
    }

    Write-Host ""
    Write-Host "ALL 6 PACKAGED TESTBENCHES PASSED SUCCESSFULLY!"
}
finally {
    Pop-Location
}
