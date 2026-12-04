// =============================================================================
// Module      : pwm_channel (MOD-03)
// Project     : PWM_CORE v1.6.0 (VCU118 / XCVU9P)
// Source IR   : 04_reconcile/approved_ir.json (SCH-03, Spec Section 6.1)
// Description : Self-contained single PWM channel implementing double-buffered
//               pending/active shadow registers, (CNT_W+1)-bit overflow-safe
//               configuration validation (RULE-18), channel execution FSM,
//               prescaler (tick_enable CE), period counter, continuous/
//               one-shot/burst mode & repeat controller, phase/width
//               comparator, and polarity/idle output control.
// =============================================================================

module pwm_channel #(
    parameter int CNT_W = 32
) (
    input  logic             clk,
    input  logic             rst_n,
    input  logic             cfg_write_sel,
    input  logic [CNT_W-1:0] cfg_period,
    input  logic [CNT_W-1:0] cfg_width,
    input  logic [CNT_W-1:0] cfg_phase,
    input  logic [CNT_W-1:0] cfg_div,
    input  logic [1:0]       cfg_mode,
    input  logic [CNT_W-1:0] cfg_repeat,
    input  logic             cfg_polarity,
    input  logic             cfg_idle_level,
    input  logic             apply_pulse,
    input  logic             start_pulse,
    input  logic             stop_pulse,
    output logic             pwm_out,
    output logic             ready,
    output logic             running,
    output logic             update_pending,
    output logic             done_event,
    output logic             config_error_event
);

    // -------------------------------------------------------------------------
    // Local Constants & FSM Type Definitions (RULE-06, RULE-08, RULE-26, RULE-33)
    // -------------------------------------------------------------------------
    localparam logic [1:0]       MODE_CONTINUOUS = 2'b00;
    localparam logic [1:0]       MODE_ONESHOT    = 2'b01;
    localparam logic [1:0]       MODE_BURST      = 2'b10;
    localparam logic [1:0]       MODE_INVALID    = 2'b11;
    localparam logic [CNT_W-1:0] CNT_ONE         = {{(CNT_W - 1){1'b0}}, 1'b1};
    localparam logic [CNT_W:0]   CNT_EXT_ONE     = {{CNT_W{1'b0}}, 1'b1};

    typedef enum logic [1:0] {
        ST_IDLE     = 2'b00,
        ST_CH_READY = 2'b01,
        ST_RUNNING  = 2'b10
    } ch_state_t;

    // -------------------------------------------------------------------------
    // Pending Configuration Registers (REG-01 .. REG-06)
    // -------------------------------------------------------------------------
    logic [CNT_W-1:0] pending_period;
    logic [CNT_W-1:0] pending_width;
    logic [CNT_W-1:0] pending_phase;
    logic [CNT_W-1:0] pending_div;
    logic [1:0]       pending_mode;
    logic [CNT_W-1:0] pending_repeat;
    logic             pending_polarity;
    logic             pending_idle_level;

    // -------------------------------------------------------------------------
    // Active Configuration Shadow Registers (REG-07 .. REG-12)
    // -------------------------------------------------------------------------
    logic [CNT_W-1:0] active_period;
    logic [CNT_W-1:0] active_width;
    logic [CNT_W-1:0] active_phase;
    logic [CNT_W-1:0] active_div;
    logic [1:0]       active_mode;
    logic [CNT_W-1:0] active_repeat;
    logic             active_polarity;
    logic             active_idle_level;
    logic             active_valid;

    // -------------------------------------------------------------------------
    // Runtime Counters (REG-13 .. REG-15, mapped to CLB CARRY8 per RULE-17)
    // -------------------------------------------------------------------------
    (* use_dsp = "no" *) logic [CNT_W-1:0] psc_cnt;
    (* use_dsp = "no" *) logic [CNT_W-1:0] period_count;
    (* use_dsp = "no" *) logic [CNT_W-1:0] repeat_cnt;

    // -------------------------------------------------------------------------
    // Channel State & Shadow Update Control (RULE-26, RULE-34)
    // -------------------------------------------------------------------------
    (* fsm_encoding = "auto", fsm_safe_state = "reset_state" *)
    ch_state_t ch_state_q;
    ch_state_t ch_state_d;

    logic update_pending_q;

    // -------------------------------------------------------------------------
    // Internal Combinational Signals (SIG-INT-10 .. SIG-INT-17)
    // -------------------------------------------------------------------------
    logic [CNT_W:0]   pending_phase_plus_width;
    logic             period_ok;
    logic             width_ok;
    logic             phase_ok;
    logic             mode_ok;
    logic             cfg_valid;

    logic             apply_valid_imm;
    logic             apply_valid_run;
    logic             sync_load;
    logic             active_load;

    logic             start_accepted;
    logic             tick_enable;
    logic [CNT_W-1:0] active_period_m1;
    logic             period_last;
    logic             period_boundary;

    logic [CNT_W:0]   repeat_cnt_next;
    logic             burst_last;
    logic             sequence_done;

    logic [CNT_W:0]   active_phase_plus_width;
    logic             pulse_active;

    // =========================================================================
    // MOD-03-BLK-01: Pending Configuration Registers (Sequential, RULE-12, RULE-14)
    // =========================================================================
    always_ff @(posedge clk) begin
        if (!rst_n) begin
            pending_period     <= '0;
            pending_width      <= '0;
            pending_phase      <= '0;
            pending_div        <= '0;
            pending_mode       <= MODE_CONTINUOUS;
            pending_repeat     <= '0;
            pending_polarity   <= 1'b0;
            pending_idle_level <= 1'b0;
        end else if (cfg_write_sel) begin
            pending_period     <= cfg_period;
            pending_width      <= cfg_width;
            pending_phase      <= cfg_phase;
            pending_div        <= cfg_div;
            pending_mode       <= cfg_mode;
            pending_repeat     <= cfg_repeat;
            pending_polarity   <= cfg_polarity;
            pending_idle_level <= cfg_idle_level;
        end
    end

    // =========================================================================
    // MOD-03-BLK-02: Configuration Validator (Combinational, RULE-18)
    // =========================================================================
    assign pending_phase_plus_width = {1'b0, pending_phase} + {1'b0, pending_width};
    assign period_ok = (pending_period > '0);
    assign width_ok  = (pending_width <= pending_period);
    assign phase_ok  = (pending_phase_plus_width <= {1'b0, pending_period});
    assign mode_ok   = (pending_mode != MODE_INVALID);
    assign cfg_valid = period_ok && width_ok && phase_ok && mode_ok;

    // =========================================================================
    // MOD-03-BLK-03: Shadow Apply Controller (Sequential + Combinational)
    // =========================================================================
    assign config_error_event = apply_pulse && !cfg_valid;
    assign apply_valid_imm    = apply_pulse && cfg_valid && !running;
    assign apply_valid_run    = apply_pulse && cfg_valid && running;
    assign sync_load          = update_pending_q && period_boundary;
    assign active_load        = apply_valid_imm || sync_load;

    always_ff @(posedge clk) begin
        if (!rst_n) begin
            update_pending_q <= 1'b0;
        end else begin
            update_pending_q <= (update_pending_q | apply_valid_run) & ~(stop_pulse | sync_load);
        end
    end

    assign update_pending = update_pending_q;

    // =========================================================================
    // MOD-03-BLK-04: Active Configuration Registers (Sequential, RULE-12, RULE-14)
    // =========================================================================
    always_ff @(posedge clk) begin
        if (!rst_n) begin
            active_period     <= '0;
            active_width      <= '0;
            active_phase      <= '0;
            active_div        <= '0;
            active_mode       <= MODE_CONTINUOUS;
            active_repeat     <= '0;
            active_polarity   <= 1'b0;
            active_idle_level <= 1'b0;
            active_valid      <= 1'b0;
        end else if (active_load) begin
            active_period     <= pending_period;
            active_width      <= pending_width;
            active_phase      <= pending_phase;
            active_div        <= pending_div;
            active_mode       <= pending_mode;
            active_repeat     <= pending_repeat;
            active_polarity   <= pending_polarity;
            active_idle_level <= pending_idle_level;
            active_valid      <= 1'b1;
        end
    end

    // =========================================================================
    // MOD-03-BLK-05: Channel Execution FSM (Sequential + Combinational)
    // =========================================================================
    assign running        = (ch_state_q == ST_RUNNING);
    assign ready          = active_valid && !running;
    assign start_accepted = start_pulse && active_valid && !running && !stop_pulse;

    always_comb begin
        ch_state_d = ch_state_q;
        case (ch_state_q)
            ST_IDLE: begin
                if (active_load) begin
                    ch_state_d = ST_CH_READY;
                end
            end
            ST_CH_READY: begin
                if (start_accepted) begin
                    ch_state_d = ST_RUNNING;
                end
            end
            ST_RUNNING: begin
                if (stop_pulse || sequence_done) begin
                    ch_state_d = ST_CH_READY;
                end
            end
            default: begin
                ch_state_d = ST_IDLE;
            end
        endcase
    end

    always_ff @(posedge clk) begin
        if (!rst_n) begin
            ch_state_q <= ST_IDLE;
        end else begin
            ch_state_q <= ch_state_d;
        end
    end

    // =========================================================================
    // MOD-03-BLK-06: Prescaler Counter (Synchronous tick_enable CE, RULE-27)
    // =========================================================================
    assign tick_enable = running && (psc_cnt == active_div);

    always_ff @(posedge clk) begin
        if (!rst_n) begin
            psc_cnt <= '0;
        end else if (!running || start_accepted || stop_pulse || sequence_done || (psc_cnt == active_div)) begin
            psc_cnt <= '0;
        end else begin
            psc_cnt <= psc_cnt + CNT_ONE;
        end
    end

    // =========================================================================
    // MOD-03-BLK-07: Period Counter (RULE-13, RULE-17, RULE-27)
    // =========================================================================
    assign active_period_m1 = active_period - CNT_ONE;
    assign period_last      = (period_count == active_period_m1);
    assign period_boundary  = running && tick_enable && period_last;

    always_ff @(posedge clk) begin
        if (!rst_n) begin
            period_count <= '0;
        end else if (!running || start_accepted || stop_pulse || sequence_done) begin
            period_count <= '0;
        end else if (tick_enable) begin
            if (period_last) begin
                period_count <= '0;
            end else begin
                period_count <= period_count + CNT_ONE;
            end
        end
    end

    // =========================================================================
    // MOD-03-BLK-08: Mode Control & Burst Repeat Counter (DEC-06, RULE-18)
    // =========================================================================
    assign repeat_cnt_next = {1'b0, repeat_cnt} + CNT_EXT_ONE;
    assign burst_last      = (repeat_cnt_next >= {1'b0, active_repeat}) || (active_repeat == '0);

    always_comb begin
        sequence_done = 1'b0;
        done_event    = 1'b0;
        if (period_boundary) begin
            case (active_mode)
                MODE_CONTINUOUS: begin
                    sequence_done = 1'b0;
                    done_event    = 1'b0;
                end
                MODE_ONESHOT: begin
                    sequence_done = 1'b1;
                    done_event    = 1'b1;
                end
                MODE_BURST: begin
                    if (burst_last) begin
                        sequence_done = 1'b1;
                        done_event    = 1'b1;
                    end
                end
                default: begin
                    sequence_done = 1'b0;
                    done_event    = 1'b0;
                end
            endcase
        end
    end

    always_ff @(posedge clk) begin
        if (!rst_n) begin
            repeat_cnt <= '0;
        end else if (!running || start_accepted || stop_pulse || sequence_done) begin
            repeat_cnt <= '0;
        end else if (period_boundary && (active_mode == MODE_BURST)) begin
            repeat_cnt <= repeat_cnt + CNT_ONE;
        end
    end

    // =========================================================================
    // MOD-03-BLK-09: Phase & Width Comparator (Overflow-Safe CNT_W+1, RULE-18)
    // =========================================================================
    assign active_phase_plus_width = {1'b0, active_phase} + {1'b0, active_width};
    assign pulse_active = (active_width > '0) &&
                          ({1'b0, period_count} >= {1'b0, active_phase}) &&
                          ({1'b0, period_count} < active_phase_plus_width);

    // =========================================================================
    // MOD-03-BLK-10: Polarity & Idle Output Control
    // =========================================================================
    always_comb begin
        if (running) begin
            pwm_out = pulse_active ^ active_polarity;
        end else begin
            pwm_out = active_valid ? active_idle_level : 1'b0;
        end
    end

endmodule
