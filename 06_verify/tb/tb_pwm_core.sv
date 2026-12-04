`timescale 1ns/1ps

module tb_pwm_core;

    localparam int N_CH    = 8;
    localparam int CNT_W   = 32;
    localparam int CH_ID_W = (N_CH > 1) ? $clog2(N_CH) : 1;

    localparam logic [1:0] MODE_CONTINUOUS = 2'b00;
    localparam logic [1:0] MODE_ONESHOT    = 2'b01;
    localparam logic [1:0] MODE_BURST      = 2'b10;
    localparam logic [1:0] MODE_INVALID    = 2'b11;

    logic               clk;
    logic               rst_n;
    logic               cfg_we;
    logic [CH_ID_W-1:0] cfg_ch_id;
    logic [CNT_W-1:0]   cfg_period;
    logic [CNT_W-1:0]   cfg_width;
    logic [CNT_W-1:0]   cfg_phase;
    logic [CNT_W-1:0]   cfg_div;
    logic [1:0]         cfg_mode;
    logic [CNT_W-1:0]   cfg_repeat;
    logic               cfg_polarity;
    logic               cfg_idle_level;

    logic [N_CH-1:0]    cmd_ch_mask;
    logic               cmd_apply;
    logic               cmd_start;
    logic               cmd_stop;

    logic [2*N_CH-1:0]  irq_enable;
    logic [2*N_CH-1:0]  irq_eoi;
    logic               irq;
    logic [2*N_CH-1:0]  irq_status;

    logic [N_CH-1:0]    pwm_out;
    logic [N_CH-1:0]    ch_ready;
    logic [N_CH-1:0]    ch_running;
    logic [N_CH-1:0]    ch_update_pending;

    int test_count;
    int pass_count;

    pwm_core #(
        .N_CH    (N_CH),
        .CNT_W   (CNT_W),
        .CH_ID_W (CH_ID_W)
    ) dut (
        .clk               (clk),
        .rst_n             (rst_n),
        .cfg_we            (cfg_we),
        .cfg_ch_id         (cfg_ch_id),
        .cfg_period        (cfg_period),
        .cfg_width         (cfg_width),
        .cfg_phase         (cfg_phase),
        .cfg_div           (cfg_div),
        .cfg_mode          (cfg_mode),
        .cfg_repeat        (cfg_repeat),
        .cfg_polarity      (cfg_polarity),
        .cfg_idle_level    (cfg_idle_level),
        .cmd_ch_mask       (cmd_ch_mask),
        .cmd_apply         (cmd_apply),
        .cmd_start         (cmd_start),
        .cmd_stop          (cmd_stop),
        .irq_enable        (irq_enable),
        .irq_eoi           (irq_eoi),
        .irq               (irq),
        .irq_status        (irq_status),
        .pwm_out           (pwm_out),
        .ch_ready          (ch_ready),
        .ch_running        (ch_running),
        .ch_update_pending (ch_update_pending)
    );

    initial clk = 1'b0;
    always #5 clk = ~clk;

    task automatic check_vec(input string label, input logic [15:0] actual, input logic [15:0] expected);
        test_count++;
        if (actual !== expected) begin
            $fatal(1, "FAIL [%s] @%0t: got=0x%04h expected=0x%04h", label, $time, actual, expected);
        end
        pass_count++;
    endtask

    task automatic check_bit(input string label, input logic actual, input logic expected);
        test_count++;
        if (actual !== expected) begin
            $fatal(1, "FAIL [%s] @%0t: got=%b expected=%b", label, $time, actual, expected);
        end
        pass_count++;
    endtask

    task automatic reset_dut();
        @(negedge clk);
        rst_n          = 1'b0;
        cfg_we         = 1'b0;
        cfg_ch_id      = '0;
        cfg_period     = '0;
        cfg_width      = '0;
        cfg_phase      = '0;
        cfg_div        = '0;
        cfg_mode       = MODE_CONTINUOUS;
        cfg_repeat     = '0;
        cfg_polarity   = 1'b0;
        cfg_idle_level = 1'b0;
        cmd_ch_mask    = '0;
        cmd_apply      = 1'b0;
        cmd_start      = 1'b0;
        cmd_stop       = 1'b0;
        irq_enable     = '0;
        irq_eoi        = '0;
        repeat (3) @(posedge clk);
        @(negedge clk);
        rst_n = 1'b1;
        #1;
    endtask

    task automatic cfg_channel(
        input logic [CH_ID_W-1:0] ch,
        input logic [CNT_W-1:0]   period,
        input logic [CNT_W-1:0]   width,
        input logic [CNT_W-1:0]   phase,
        input logic [CNT_W-1:0]   div,
        input logic [1:0]         mode,
        input logic [CNT_W-1:0]   rep,
        input logic               pol,
        input logic               idle_lvl
    );
        @(negedge clk);
        cfg_we         = 1'b1;
        cfg_ch_id      = ch;
        cfg_period     = period;
        cfg_width      = width;
        cfg_phase      = phase;
        cfg_div        = div;
        cfg_mode       = mode;
        cfg_repeat     = rep;
        cfg_polarity   = pol;
        cfg_idle_level = idle_lvl;
        @(posedge clk);
        @(negedge clk);
        cfg_we = 1'b0;
    endtask

    task automatic issue_cmd(
        input logic [N_CH-1:0] mask,
        input logic            do_apply,
        input logic            do_start,
        input logic            do_stop
    );
        @(negedge clk);
        cmd_ch_mask = mask;
        cmd_apply   = do_apply;
        cmd_start   = do_start;
        cmd_stop    = do_stop;
        @(posedge clk);
        @(negedge clk);
        cmd_apply   = 1'b0;
        cmd_start   = 1'b0;
        cmd_stop    = 1'b0;
        @(posedge clk);
        #1;
    endtask

    initial begin
        $dumpfile("06_verify/sim_waveform/tb_pwm_core.vcd");
        $dumpvars(0, tb_pwm_core);

        test_count = 0;
        pass_count = 0;

        // =====================================================================
        // SCENARIO 1: Reset State Verification
        // =====================================================================
        reset_dut();
        check_vec("S1 ch_ready",          {8'h00, ch_ready},          16'h0000);
        check_vec("S1 ch_running",        {8'h00, ch_running},        16'h0000);
        check_vec("S1 ch_update_pending", {8'h00, ch_update_pending}, 16'h0000);
        check_vec("S1 pwm_out",           {8'h00, pwm_out},           16'h0000);
        check_vec("S1 irq_status",        irq_status,                 16'h0000);
        check_bit("S1 irq",               irq,                        1'b0);

        // =====================================================================
        // SCENARIO 2: Multi-Channel Configuration & Invalid Config IRQ
        //   CH0: Continuous (P=4, W=2, Ph=0, Div=0, Pol=0, Idle=0)
        //   CH1: One-Shot   (P=4, W=2, Ph=1, Div=0, Pol=0, Idle=0)
        //   CH2: Burst x2   (P=3, W=1, Ph=0, Div=0, Pol=0, Idle=0)
        //   CH3: INVALID    (P=4, W=3, Ph=2 -> 5>4, triggers config_error_event[3])
        // =====================================================================
        cfg_channel(3'd0, 32'd4, 32'd2, 32'd0, 32'd0, MODE_CONTINUOUS, 32'd0, 1'b0, 1'b0);
        cfg_channel(3'd1, 32'd4, 32'd2, 32'd1, 32'd0, MODE_ONESHOT,    32'd0, 1'b0, 1'b0);
        cfg_channel(3'd2, 32'd3, 32'd1, 32'd0, 32'd0, MODE_BURST,      32'd2, 1'b0, 1'b0);
        cfg_channel(3'd3, 32'd4, 32'd3, 32'd2, 32'd0, MODE_CONTINUOUS, 32'd0, 1'b0, 1'b0);

        irq_enable = 16'hFFFF;
        issue_cmd(8'b0000_1111, 1'b1, 1'b0, 1'b0);

        // CH0, CH1, CH2 ready; CH3 rejected -> irq_status[N_CH + 3] = bit 11 set
        check_vec("S2 ch_ready",   {8'h00, ch_ready}, 16'h0007);
        check_vec("S2 irq_status", irq_status,        16'h0800);
        check_bit("S2 irq high",   irq,               1'b1);

        // Clear CH3 config_error IRQ via EOI
        @(negedge clk);
        irq_eoi = 16'h0800;
        @(posedge clk);
        @(negedge clk);
        irq_eoi = 16'h0000;
        #1;
        check_vec("S2 irq_status cleared", irq_status, 16'h0000);
        check_bit("S2 irq low",            irq,        1'b0);

        // =====================================================================
        // SCENARIO 3: Simultaneous Start of CH0, CH1, CH2 + Done IRQs
        // =====================================================================
        // Note: issue_cmd advances 1 extra clock after cmd_start posedge, so
        // drive cmd_start directly for exact cycle tracking
        @(negedge clk);
        cmd_ch_mask = 8'b0000_0111;
        cmd_start   = 1'b1;
        @(posedge clk);
        @(negedge clk);
        cmd_start   = 1'b0;
        #1;

        check_vec("S3 ch_running", {8'h00, ch_running}, 16'h0007);
        check_vec("S3 ch_ready",   {8'h00, ch_ready},   16'h0000);

        // Run 4 cycles -> CH1 (One-shot P=4) finishes at cycle 4
        repeat (4) @(posedge clk);
        #1;
        check_bit("S3 CH1 stopped",     ch_running[1], 1'b0);
        check_bit("S3 CH1 ready",       ch_ready[1],   1'b1);
        check_bit("S3 CH1 done irq",    irq_status[1], 1'b1);
        check_bit("S3 CH0 still runs",  ch_running[0], 1'b1);
        check_bit("S3 CH2 still runs",  ch_running[2], 1'b1);

        // Run 2 more cycles (total 6) -> CH2 (Burst x2, P=3 -> 6 clks) finishes
        repeat (2) @(posedge clk);
        #1;
        check_bit("S3 CH2 stopped",     ch_running[2], 1'b0);
        check_bit("S3 CH2 done irq",    irq_status[2], 1'b1);
        check_bit("S3 CH0 still runs",  ch_running[0], 1'b1);
        check_bit("S3 global irq high", irq,           1'b1);

        // =====================================================================
        // SCENARIO 4: Shadow Update on Running CH0 + Stop-Over-Start Priority
        // =====================================================================
        cfg_channel(3'd0, 32'd4, 32'd3, 32'd0, 32'd0, MODE_CONTINUOUS, 32'd0, 1'b0, 1'b0);
        @(negedge clk);
        cmd_ch_mask = 8'b0000_0001;
        cmd_apply   = 1'b1;
        @(posedge clk);
        @(negedge clk);
        cmd_apply   = 1'b0;
        #1;
        // Either still pending or already absorbed if we hit period_boundary; run 4 clks to guarantee absorption
        repeat (4) @(posedge clk);
        #1;
        check_bit("S4 CH0 update_pending cleared", ch_update_pending[0], 1'b0);
        check_bit("S4 CH0 still running",          ch_running[0],        1'b1);

        // Simultaneous cmd_start + cmd_stop on CH0 -> STOP must win
        @(negedge clk);
        cmd_ch_mask = 8'b0000_0001;
        cmd_start   = 1'b1;
        cmd_stop    = 1'b1;
        @(posedge clk);
        @(negedge clk);
        cmd_start   = 1'b0;
        cmd_stop    = 1'b0;
        #1;
        check_bit("S4 CH0 stopped by stop-over-start", ch_running[0], 1'b0);
        check_bit("S4 CH0 ready after stop",           ch_ready[0],   1'b1);

        // =====================================================================
        // SCENARIO 5: Runtime Reset-on-the-Fly clears active channels & sticky IRQs
        // =====================================================================
        reset_dut();
        check_vec("S5 ch_ready=0",   {8'h00, ch_ready},   16'h0000);
        check_vec("S5 ch_running=0", {8'h00, ch_running}, 16'h0000);
        check_vec("S5 irq_status=0", irq_status,          16'h0000);
        check_bit("S5 irq=0",        irq,                 1'b0);

        $display("----------------------------------------");
        $display("PASS: tb_pwm_core (%0d/%0d checks passed)", pass_count, test_count);
        $display("----------------------------------------");
        $finish;
    end

endmodule
