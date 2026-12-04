# ==============================================================================
# PWM_CORE v1.6.0 — Standalone Vivado Out-Of-Context (OOC) Synthesis Script
# Preferred Target: AMD/Xilinx Virtex UltraScale+ VCU118 (xcvu9p-flga2104-2L-e)
# Usage:
#   vivado -mode batch -nojournal -nolog -source scripts/run_vivado_synth.tcl
# ==============================================================================

set script_dir [file dirname [file normalize [info script]]]
set pkg_root   [file normalize [file join $script_dir ".."]]
set rtl_dir    [file join $pkg_root "rtl"]
set out_dir    [file join $pkg_root "synth_out"]

file mkdir $out_dir

set rtl_files [list \
    [file join $rtl_dir "pwm_config_decoder.sv"] \
    [file join $rtl_dir "pwm_command_controller.sv"] \
    [file join $rtl_dir "pwm_channel.sv"] \
    [file join $rtl_dir "pwm_status_aggregation.sv"] \
    [file join $rtl_dir "pwm_interrupt_controller.sv"] \
    [file join $rtl_dir "pwm_core.sv"] \
]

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
    puts "INFO: Target part xcvu9p-flga2104-2L-e not installed locally; using installed part '$target_part' for OOC synthesis."
}

# Out-of-context synthesis at 250 MHz (4.0 ns period) reference clock
synth_design -top pwm_core -part $target_part -mode out_of_context
create_clock -name clk -period 4.000 [get_ports clk]

report_utilization     -file [file join $out_dir "utilization.rpt"]
report_timing_summary  -file [file join $out_dir "timing_summary.rpt"]
report_methodology     -file [file join $out_dir "methodology.rpt"]
report_qor_assessment  -file [file join $out_dir "qor_assessment.rpt"]
write_checkpoint -force [file join $out_dir "pwm_core_synth.dcp"]

puts "INFO: OOC synthesis complete on $target_part. Reports written to $out_dir."
exit 0
