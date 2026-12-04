// =============================================================================
// Module      : pwm_status_aggregation (MOD-04)
// Project     : PWM_CORE v1.6.0 (VCU118 / XCVU9P)
// Source IR   : 04_reconcile/approved_ir.json (SCH-04, Spec Section 6.3)
// Description : Zero-latency purely combinational aggregation of per-channel
//               ready, running, and update_pending status flags into top-level
//               N_CH-bit status vectors.
// =============================================================================

module pwm_status_aggregation #(
    parameter int N_CH = 8
) (
    input  logic [N_CH-1:0] ready,
    input  logic [N_CH-1:0] running,
    input  logic [N_CH-1:0] update_pending,
    output logic [N_CH-1:0] ch_ready,
    output logic [N_CH-1:0] ch_running,
    output logic [N_CH-1:0] ch_update_pending
);

    // MOD-04-BLK-01: Direct Combinational Mapping
    assign ch_ready          = ready;
    assign ch_running        = running;
    assign ch_update_pending = update_pending;

endmodule
