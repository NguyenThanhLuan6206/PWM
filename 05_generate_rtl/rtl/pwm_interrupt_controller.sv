// =============================================================================
// Module      : pwm_interrupt_controller (MOD-05)
// Project     : PWM_CORE v1.6.0 (VCU118 / XCVU9P)
// Source IR   : 04_reconcile/approved_ir.json (SCH-06, Spec Section 6.5)
// Description : Sticky interrupt status registers for per-channel done_event
//               and config_error_event pulses with new-event-over-EOI priority,
//               non-destructive irq_enable masking, and global irq aggregation.
// =============================================================================

module pwm_interrupt_controller #(
    parameter int N_CH = 8
) (
    input  logic              clk,
    input  logic              rst_n,
    input  logic [N_CH-1:0]   done_event,
    input  logic [N_CH-1:0]   config_error_event,
    input  logic [2*N_CH-1:0] irq_enable,
    input  logic [2*N_CH-1:0] irq_eoi,
    output logic [2*N_CH-1:0] irq_status,
    output logic              irq
);

    // Internal signals (SIG-INT-18, SIG-INT-19)
    logic [2*N_CH-1:0] event_vector;
    logic [2*N_CH-1:0] masked_irq;

    // MOD-05-BLK-01: Event Mapping Logic
    // [N_CH-1:0]      = Channel Done events
    // [2*N_CH-1:N_CH] = Configuration Error events
    assign event_vector = {config_error_event, done_event};

    // MOD-05-BLK-02: Sticky Interrupt Status Registers (Set-over-EOI priority)
    always_ff @(posedge clk) begin
        if (!rst_n) begin
            irq_status <= '0;
        end else begin
            irq_status <= (irq_status & ~irq_eoi) | event_vector;
        end
    end

    // MOD-05-BLK-03: Interrupt Masking Logic
    assign masked_irq = irq_status & irq_enable;

    // MOD-05-BLK-04: Global IRQ Aggregation Logic
    assign irq = |masked_irq;

endmodule
