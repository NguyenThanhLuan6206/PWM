// =============================================================================
// Module      : pwm_command_controller (MOD-02)
// Project     : PWM_CORE v1.6.0 (VCU118 / XCVU9P)
// Source IR   : 04_reconcile/approved_ir.json (SCH-02, Spec Section 6.2)
// Description : Synchronous rising-edge detector for cmd_apply, cmd_start, and
//               cmd_stop with deterministic stop-over-start priority gating and
//               cmd_ch_mask qualification into 1-cycle per-channel pulses.
// =============================================================================

module pwm_command_controller #(
    parameter int N_CH = 8
) (
    input  logic            clk,
    input  logic            rst_n,
    input  logic            cmd_apply,
    input  logic            cmd_start,
    input  logic            cmd_stop,
    input  logic [N_CH-1:0] cmd_ch_mask,
    output logic [N_CH-1:0] apply_pulse,
    output logic [N_CH-1:0] start_pulse,
    output logic [N_CH-1:0] stop_pulse
);

    // Delayed command input registers (SIG-INT-03 .. SIG-INT-05)
    logic cmd_apply_d;
    logic cmd_start_d;
    logic cmd_stop_d;

    // Rising-edge detection & priority-gated signals (SIG-INT-06 .. SIG-INT-09)
    logic apply_edge;
    logic start_edge;
    logic stop_edge;
    logic start_gated;

    // MOD-02-BLK-01: Delayed Input Registers (Synchronous active-low reset)
    always_ff @(posedge clk) begin
        if (!rst_n) begin
            cmd_apply_d <= 1'b0;
            cmd_start_d <= 1'b0;
            cmd_stop_d  <= 1'b0;
        end else begin
            cmd_apply_d <= cmd_apply;
            cmd_start_d <= cmd_start;
            cmd_stop_d  <= cmd_stop;
        end
    end

    // MOD-02-BLK-02: Rising-Edge Detectors
    assign apply_edge  = cmd_apply & ~cmd_apply_d;
    assign start_edge  = cmd_start & ~cmd_start_d;
    assign stop_edge   = cmd_stop  & ~cmd_stop_d;

    // MOD-02-BLK-03: Stop-over-Start Priority Gating & Channel Mask Distribution
    assign start_gated = start_edge & ~stop_edge;
    assign apply_pulse = {N_CH{apply_edge}}  & cmd_ch_mask;
    assign start_pulse = {N_CH{start_gated}} & cmd_ch_mask;
    assign stop_pulse  = {N_CH{stop_edge}}   & cmd_ch_mask;

endmodule
