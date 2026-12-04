// =============================================================================
// Module      : pwm_core (MOD-00)
// Project     : PWM_CORE v1.6.0 (VCU118 / XCVU9P)
// Source IR   : 04_reconcile/approved_ir.json (SCH-01, Spec Section 6.1)
// Description : Purely structural top-level wrapper (RULE-02) instantiating
//               pwm_config_decoder, pwm_command_controller, an N_CH generate
//               array of pwm_channel instances, pwm_status_aggregation, and
//               pwm_interrupt_controller.
// =============================================================================

module pwm_core #(
    parameter int N_CH    = 8,
    parameter int CNT_W   = 32,
    parameter int CH_ID_W = (N_CH > 1) ? $clog2(N_CH) : 1
) (
    // Clock & Reset
    input  logic               clk,
    input  logic               rst_n,

    // Configuration Interface
    input  logic               cfg_we,
    input  logic [CH_ID_W-1:0] cfg_ch_id,
    input  logic [CNT_W-1:0]   cfg_period,
    input  logic [CNT_W-1:0]   cfg_width,
    input  logic [CNT_W-1:0]   cfg_phase,
    input  logic [CNT_W-1:0]   cfg_div,
    input  logic [1:0]         cfg_mode,
    input  logic [CNT_W-1:0]   cfg_repeat,
    input  logic               cfg_polarity,
    input  logic               cfg_idle_level,

    // Command Interface
    input  logic [N_CH-1:0]    cmd_ch_mask,
    input  logic               cmd_apply,
    input  logic               cmd_start,
    input  logic               cmd_stop,

    // Interrupt Interface
    input  logic [2*N_CH-1:0]  irq_enable,
    input  logic [2*N_CH-1:0]  irq_eoi,
    output logic               irq,
    output logic [2*N_CH-1:0]  irq_status,

    // PWM Output & Status Interface
    output logic [N_CH-1:0]    pwm_out,
    output logic [N_CH-1:0]    ch_ready,
    output logic [N_CH-1:0]    ch_running,
    output logic [N_CH-1:0]    ch_update_pending
);

    // -------------------------------------------------------------------------
    // Inter-Module Nets (SIG-NET-01 .. SIG-NET-09)
    // -------------------------------------------------------------------------
    logic [N_CH-1:0] cfg_write_sel;
    logic [N_CH-1:0] apply_pulse;
    logic [N_CH-1:0] start_pulse;
    logic [N_CH-1:0] stop_pulse;
    logic [N_CH-1:0] ready;
    logic [N_CH-1:0] running;
    logic [N_CH-1:0] update_pending;
    logic [N_CH-1:0] done_event;
    logic [N_CH-1:0] config_error_event;

    // -------------------------------------------------------------------------
    // MOD-01: Configuration Decoder (u_config_decoder)
    // -------------------------------------------------------------------------
    pwm_config_decoder #(
        .N_CH    (N_CH),
        .CH_ID_W (CH_ID_W)
    ) u_config_decoder (
        .cfg_we        (cfg_we),
        .cfg_ch_id     (cfg_ch_id),
        .cfg_write_sel (cfg_write_sel)
    );

    // -------------------------------------------------------------------------
    // MOD-02: Command Controller (u_command_controller)
    // -------------------------------------------------------------------------
    pwm_command_controller #(
        .N_CH (N_CH)
    ) u_command_controller (
        .clk         (clk),
        .rst_n       (rst_n),
        .cmd_apply   (cmd_apply),
        .cmd_start   (cmd_start),
        .cmd_stop    (cmd_stop),
        .cmd_ch_mask (cmd_ch_mask),
        .apply_pulse (apply_pulse),
        .start_pulse (start_pulse),
        .stop_pulse  (stop_pulse)
    );

    // -------------------------------------------------------------------------
    // MOD-03: PWM Channel Array (gen_ch[0..N_CH-1].u_pwm_channel)
    // -------------------------------------------------------------------------
    genvar i;
    generate
        for (i = 0; i < N_CH; i = i + 1) begin : gen_ch
            pwm_channel #(
                .CNT_W (CNT_W)
            ) u_pwm_channel (
                .clk                (clk),
                .rst_n              (rst_n),
                .cfg_write_sel      (cfg_write_sel[i]),
                .cfg_period         (cfg_period),
                .cfg_width          (cfg_width),
                .cfg_phase          (cfg_phase),
                .cfg_div            (cfg_div),
                .cfg_mode           (cfg_mode),
                .cfg_repeat         (cfg_repeat),
                .cfg_polarity       (cfg_polarity),
                .cfg_idle_level     (cfg_idle_level),
                .apply_pulse        (apply_pulse[i]),
                .start_pulse        (start_pulse[i]),
                .stop_pulse         (stop_pulse[i]),
                .pwm_out            (pwm_out[i]),
                .ready              (ready[i]),
                .running            (running[i]),
                .update_pending     (update_pending[i]),
                .done_event         (done_event[i]),
                .config_error_event (config_error_event[i])
            );
        end
    endgenerate

    // -------------------------------------------------------------------------
    // MOD-04: Status Aggregation (u_status_aggregation)
    // -------------------------------------------------------------------------
    pwm_status_aggregation #(
        .N_CH (N_CH)
    ) u_status_aggregation (
        .ready             (ready),
        .running           (running),
        .update_pending    (update_pending),
        .ch_ready          (ch_ready),
        .ch_running        (ch_running),
        .ch_update_pending (ch_update_pending)
    );

    // -------------------------------------------------------------------------
    // MOD-05: Interrupt Controller (u_interrupt_controller)
    // -------------------------------------------------------------------------
    pwm_interrupt_controller #(
        .N_CH (N_CH)
    ) u_interrupt_controller (
        .clk                (clk),
        .rst_n              (rst_n),
        .done_event         (done_event),
        .config_error_event (config_error_event),
        .irq_enable         (irq_enable),
        .irq_eoi            (irq_eoi),
        .irq_status         (irq_status),
        .irq                (irq)
    );

endmodule
