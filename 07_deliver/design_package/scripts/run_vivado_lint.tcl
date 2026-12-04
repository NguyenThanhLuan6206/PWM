# ==============================================================================
# PWM_CORE v1.6.0 — Standalone Vivado Built-In RTL Linter Script (RULE-35)
# Preferred Target: AMD/Xilinx Virtex UltraScale+ VCU118 (xcvu9p-flga2104-2L-e)
# Fallback: Uses first installed part when running under Vivado Standard Edition
# Usage:
#   vivado -mode batch -nojournal -nolog -source scripts/run_vivado_lint.tcl
# ==============================================================================

set script_dir [file dirname [file normalize [info script]]]
set pkg_root   [file normalize [file join $script_dir ".."]]
set rtl_dir    [file join $pkg_root "rtl"]

set rtl_files [list \
    [file join $rtl_dir "pwm_config_decoder.sv"] \
    [file join $rtl_dir "pwm_command_controller.sv"] \
    [file join $rtl_dir "pwm_channel.sv"] \
    [file join $rtl_dir "pwm_status_aggregation.sv"] \
    [file join $rtl_dir "pwm_interrupt_controller.sv"] \
    [file join $rtl_dir "pwm_core.sv"] \
]

puts "INFO: Loading packaged RTL files from $rtl_dir:"
foreach f $rtl_files {
    puts "  - $f"
}

read_verilog -sv $rtl_files

set target_part "xcvu9p-flga2104-2L-e"
if {[llength [get_parts -quiet $target_part]] == 0} {
    set fallback_parts [get_parts -quiet "xcau*"]
    if {[llength $fallback_parts] == 0} {
        set fallback_parts [get_parts -quiet "xcku*"]
    }
    if {[llength $fallback_parts] == 0} {
        set fallback_parts [get_parts -quiet "xc7a*"]
    }
    if {[llength $fallback_parts] == 0} {
        set fallback_parts [get_parts -quiet "*"]
    }
    set target_part [lindex $fallback_parts 0]
    puts "INFO: Target part xcvu9p-flga2104-2L-e not installed locally; using installed part '$target_part' for RTL lint."
}

synth_design -top pwm_core -part $target_part -lint

puts "INFO: Packaged PWM_CORE Vivado RTL Lint completed on part $target_part."
exit 0
