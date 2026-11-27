module pwm_interrupt_controller #(
    parameter N_CH = 8
)(
    input  logic                  clk,
    input  logic                  rst_n,
    input  logic [N_CH-1:0]       done_event,
    input  logic [N_CH-1:0]       config_error_event,
    input  logic [2*N_CH-1:0]     irq_enable,
    input  logic [2*N_CH-1:0]     irq_eoi,
    output logic [2*N_CH-1:0]     irq_status,
    output logic                  irq
);

    logic [2*N_CH-1:0] event_vector;
    logic [2*N_CH-1:0] masked_irq;
    // Event Mapping Logic
    assign event_vector = {config_error_event, done_event};
    // Sticky Interrupt Status Registers
    always_ff @(posedge clk) begin
        if (!rst_n)
            irq_status <= '0;
        else
            irq_status <= (irq_status & ~irq_eoi) | event_vector;
    end
    // Interrupt Masking Logic
    assign masked_irq = irq_status & irq_enable;
    // IRQ Aggregation Logic
    assign irq = |masked_irq;
endmodule
