# ==============================================================================
# Stage 06 — Vivado Built-In RTL Linter Script (RULE-35)
# Preferred Target: AMD/Xilinx Virtex UltraScale+ VCU118 (xcvu9p-flga2104-2L-e)
# Fallback: Uses first installed part when running under Vivado Standard Edition
# ==============================================================================

set rtl_files [lsort [glob -nocomplain "05_generate_rtl/rtl/*.sv"]]
puts "INFO: Loading RTL files for Vivado RTL Lint:"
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
    puts "INFO: Target part xcvu9p-flga2104-2L-e not installed in local Vivado Standard Edition; using installed part '$target_part' for RTL lint."
}

# Run Vivado Built-In RTL Linter per run_config.yaml (RULE-35)
synth_design -top pwm_core -part $target_part -lint

puts "INFO: Vivado RTL Lint completed on part $target_part."
exit 0
