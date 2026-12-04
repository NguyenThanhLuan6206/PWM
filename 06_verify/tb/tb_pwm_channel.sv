`timescale 1ns/1ps

module tb_pwm_channel;

    localparam int CNT_W = 32;
    localparam logic [1:0] MODE_CONTINUOUS = 2'b00;
    localparam logic [1:0] MODE_ONESHOT    = 2'b01;
    localparam logic [1:0] MODE_BURST      = 2'b10;
    localparam logic [1:0] MODE_INVALID    = 2'b11;

    logic             clk;
    logic             rst_n;
    logic             cfg_write_sel;
    logic [CNT_W-1:0] cfg_period;
    logic [CNT_W-1:0] cfg_width;
    logic [CNT_W-1:0] cfg_phase;
    logic [CNT_W-1:0] cfg_div;
    logic [1:0]       cfg_mode;
    logic [CNT_W-1:0] cfg_repeat;
    logic             cfg_polarity;
    logic             cfg_idle_level;
    logic             apply_pulse;
    logic             start_pulse;
    logic             stop_pulse;

    logic             pwm_out;
    logic             ready;
    logic             running;
    logic             update_pending;
    logic             done_event;
    logic             config_error_event;

    int test_count;
    int pass_count;

    pwm_channel #(
        .CNT_W (CNT_W)
    ) dut (
        .clk                (clk),
        .rst_n              (rst_n),
        .cfg_write_sel      (cfg_write_sel),
        .cfg_period         (cfg_period),
        .cfg_width          (cfg_width),
        .cfg_phase          (cfg_phase),
        .cfg_div            (cfg_div),
        .cfg_mode           (cfg_mode),
        .cfg_repeat         (cfg_repeat),
        .cfg_polarity       (cfg_polarity),
        .cfg_idle_level     (cfg_idle_level),
        .apply_pulse        (apply_pulse),
        .start_pulse        (start_pulse),
        .stop_pulse         (stop_pulse),
        .pwm_out            (pwm_out),
        .ready              (ready),
        .running            (running),
        .update_pending     (update_pending),
        .done_event         (done_event),
        .config_error_event (config_error_event)
    );

    initial clk = 1'b0;
    always #5 clk = ~clk;

    task automatic expect_eq(input string label, input logic actual, input logic expected);
        test_count++;
        if (actual !== expected) begin
            $fatal(1, "FAIL [%s] @%0t: got=%b expected=%b", label, $time, actual, expected);
        end
        pass_count++;
    endtask

    task automatic do_reset();
        @(negedge clk);
        rst_n          = 1'b0;
        cfg_write_sel  = 1'b0;
        cfg_period     = '0;
        cfg_width      = '0;
        cfg_phase      = '0;
        cfg_div        = '0;
        cfg_mode       = MODE_CONTINUOUS;
        cfg_repeat     = '0;
        cfg_polarity   = 1'b0;
        cfg_idle_level = 1'b0;
        apply_pulse    = 1'b0;
        start_pulse    = 1'b0;
        stop_pulse     = 1'b0;
        repeat (2) @(posedge clk);
        @(negedge clk);
        rst_n = 1'b1;
        #1;
    endtask

    task automatic write_cfg(
        input logic [CNT_W-1:0] period,
        input logic [CNT_W-1:0] width,
        input logic [CNT_W-1:0] phase,
        input logic [CNT_W-1:0] div,
        input logic [1:0]       mode,
        input logic [CNT_W-1:0] rep,
        input logic             pol,
        input logic             idle_lvl
    );
        @(negedge clk);
        cfg_write_sel  = 1'b1;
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
        cfg_write_sel  = 1'b0;
    endtask

    task automatic pulse_apply(input logic expect_err, input string label);
        @(negedge clk);
        apply_pulse = 1'b1;
        #1;
        expect_eq({label, " config_error_event"}, config_error_event, expect_err);
        @(posedge clk);
        @(negedge clk);
        apply_pulse = 1'b0;
        #1;
    endtask

    task automatic pulse_start();
        @(negedge clk);
        start_pulse = 1'b1;
        @(posedge clk);
        @(negedge clk);
        start_pulse = 1'b0;
        #1;
    endtask

    task automatic pulse_stop();
        @(negedge clk);
        stop_pulse = 1'b1;
        @(posedge clk);
        @(negedge clk);
        stop_pulse = 1'b0;
        #1;
    endtask

    initial begin
        $dumpfile("06_verify/sim_waveform/tb_pwm_channel.vcd");
        $dumpvars(0, tb_pwm_channel);

        test_count = 0;
        pass_count = 0;

        // =====================================================================
        // TC-01: Post-reset state (ST_IDLE)
        // =====================================================================
        do_reset();
        expect_eq("TC01 ready=0", ready, 1'b0);
        expect_eq("TC01 running=0", running, 1'b0);
        expect_eq("TC01 update_pending=0", update_pending, 1'b0);
        expect_eq("TC01 pwm_out=0", pwm_out, 1'b0);

        // Start before valid config must be ignored
        pulse_start();
        expect_eq("TC01 start ignored in ST_IDLE", running, 1'b0);

        // =====================================================================
        // TC-02: Configuration Validator Error Cases (RULE-18 Overflow-Safe)
        // =====================================================================
        // 2a: PERIOD == 0
        write_cfg(32'd0, 32'd0, 32'd0, 32'd0, MODE_CONTINUOUS, 32'd0, 1'b0, 1'b0);
        pulse_apply(1'b1, "TC02a period==0");
        expect_eq("TC02a still not ready", ready, 1'b0);

        // 2b: WIDTH > PERIOD
        write_cfg(32'd4, 32'd5, 32'd0, 32'd0, MODE_CONTINUOUS, 32'd0, 1'b0, 1'b0);
        pulse_apply(1'b1, "TC02b width>period");

        // 2c: PHASE + WIDTH > PERIOD
        write_cfg(32'd6, 32'd4, 32'd3, 32'd0, MODE_CONTINUOUS, 32'd0, 1'b0, 1'b0);
        pulse_apply(1'b1, "TC02c phase+width>period");

        // 2d: 32-bit unsigned overflow trap: PHASE = 0xFFFF_FFFF, WIDTH = 2, PERIOD = 0xFFFF_FFFF
        //     32-bit wrapped sum would be 1 <= PERIOD, but (CNT_W+1)-bit sum is 0x1_0000_0001 > PERIOD!
        write_cfg(32'hFFFF_FFFF, 32'd2, 32'hFFFF_FFFF, 32'd0, MODE_CONTINUOUS, 32'd0, 1'b0, 1'b0);
        pulse_apply(1'b1, "TC02d 32-bit overflow trap");

        // 2e: MODE == 2'b11 (MODE_INVALID)
        write_cfg(32'd4, 32'd2, 32'd0, 32'd0, MODE_INVALID, 32'd0, 1'b0, 1'b0);
        pulse_apply(1'b1, "TC02e mode==2'b11");

        // =====================================================================
        // TC-03: Continuous Mode with Phase, Width, Idle Level & Polarity
        // =====================================================================
        // Period=6, Width=2, Phase=2, Div=0, Continuous, Pol=0, Idle=1
        // Expected active waveform per period (cnt=0..5): 0, 0, 1, 1, 0, 0
        write_cfg(32'd6, 32'd2, 32'd2, 32'd0, MODE_CONTINUOUS, 32'd0, 1'b0, 1'b1);
        pulse_apply(1'b0, "TC03 valid apply");
        expect_eq("TC03 ready=1", ready, 1'b1);
        expect_eq("TC03 running=0", running, 1'b0);
        expect_eq("TC03 idle_level=1", pwm_out, 1'b1);

        pulse_start();
        expect_eq("TC03 running=1", running, 1'b1);
        expect_eq("TC03 ready=0", ready, 1'b0);

        begin
            logic [5:0] exp_wave;
            exp_wave = 6'b001100; // index 0->cnt0, 1->cnt1, 2->cnt2, 3->cnt3, 4->cnt4, 5->cnt5
            for (int cyc = 0; cyc < 12; cyc++) begin
                expect_eq($sformatf("TC03 cont cyc=%0d", cyc), pwm_out, exp_wave[cyc % 6]);
                expect_eq($sformatf("TC03 no done_event cyc=%0d", cyc), done_event, 1'b0);
                @(posedge clk);
                #1;
            end
        end

        // =====================================================================
        // TC-04: Shadow Update While Running (takes effect at period_boundary)
        // =====================================================================
        // Write new config: Period=4, Width=1, Phase=0, Div=0, Pol=1 (inverted -> 0, 1, 1, 1), Idle=0
        write_cfg(32'd4, 32'd1, 32'd0, 32'd0, MODE_CONTINUOUS, 32'd0, 1'b1, 1'b0);
        pulse_apply(1'b0, "TC04 shadow apply while running");
        expect_eq("TC04 update_pending=1", update_pending, 1'b1);

        // Wait until update_pending clears at period_boundary
        begin
            int guard;
            guard = 0;
            while (update_pending && guard < 10) begin
                @(posedge clk);
                #1;
                guard++;
            end
            expect_eq("TC04 update_pending cleared", update_pending, 1'b0);
        end

        // Now running new config: Period=4, Width=1, Phase=0, Pol=1 -> cnt=0:0, cnt=1:1, cnt=2:1, cnt=3:1
        begin
            logic [3:0] exp_inv;
            exp_inv = 4'b1110;
            for (int cyc = 0; cyc < 4; cyc++) begin
                expect_eq($sformatf("TC04 shadow new cyc=%0d", cyc), pwm_out, exp_inv[cyc]);
                @(posedge clk);
                #1;
            end
        end

        // Queue another shadow update, then STOP -> update_pending must clear
        write_cfg(32'd8, 32'd4, 32'd0, 32'd0, MODE_CONTINUOUS, 32'd0, 1'b0, 1'b0);
        pulse_apply(1'b0, "TC04b shadow before stop");
        expect_eq("TC04b update_pending=1", update_pending, 1'b1);
        pulse_stop();
        expect_eq("TC04b running=0 after stop", running, 1'b0);
        expect_eq("TC04b ready=1 after stop", ready, 1'b1);
        expect_eq("TC04b update_pending cleared on stop", update_pending, 1'b0);
        expect_eq("TC04b pwm_out returns to idle_level=0", pwm_out, 1'b0);

        // =====================================================================
        // TC-05: One-Shot Mode + Prescaler (DIV = 1 -> 2 clk/tick)
        // =====================================================================
        // Period=3, Width=1, Phase=1, Div=1 -> total 6 clk cycles
        // tick0 (2 clks): cnt=0 -> pwm=0
        // tick1 (2 clks): cnt=1 -> pwm=1
        // tick2 (2 clks): cnt=2 -> pwm=0, done_event=1 on 2nd clk (psc_cnt==1)
        write_cfg(32'd3, 32'd1, 32'd1, 32'd1, MODE_ONESHOT, 32'd0, 1'b0, 1'b0);
        pulse_apply(1'b0, "TC05 oneshot apply");
        pulse_start();

        begin
            logic [5:0] exp_os_pwm;
            logic [5:0] exp_os_done;
            exp_os_pwm  = 6'b001100; // clk0=0, clk1=0, clk2=1, clk3=1, clk4=0, clk5=0
            exp_os_done = 6'b100000; // done_event asserted on clk5 (bit 5)
            for (int cyc = 0; cyc < 6; cyc++) begin
                expect_eq($sformatf("TC05 oneshot pwm cyc=%0d", cyc), pwm_out, exp_os_pwm[cyc]);
                expect_eq($sformatf("TC05 oneshot done cyc=%0d", cyc), done_event, exp_os_done[cyc]);
                @(posedge clk);
                #1;
            end
        end
        expect_eq("TC05 oneshot stopped", running, 1'b0);
        expect_eq("TC05 oneshot ready", ready, 1'b1);

        // =====================================================================
        // TC-06: Burst Mode (repeat == 3)
        // =====================================================================
        // Period=2, Width=1, Phase=0, Div=0, Burst, Repeat=3 -> 6 clks total
        write_cfg(32'd2, 32'd1, 32'd0, 32'd0, MODE_BURST, 32'd3, 1'b0, 1'b0);
        pulse_apply(1'b0, "TC06 burst3 apply");
        pulse_start();

        for (int cyc = 0; cyc < 6; cyc++) begin
            expect_eq($sformatf("TC06 burst3 pwm cyc=%0d", cyc), pwm_out, (cyc % 2 == 0) ? 1'b1 : 1'b0);
            expect_eq($sformatf("TC06 burst3 done cyc=%0d", cyc), done_event, (cyc == 5) ? 1'b1 : 1'b0);
            @(posedge clk);
            #1;
        end
        expect_eq("TC06 burst3 stopped", running, 1'b0);
        expect_eq("TC06 burst3 ready", ready, 1'b1);

        // =====================================================================
        // TC-07: Burst Mode (repeat == 0 -> completes after 1 period, DEC-06)
        // =====================================================================
        write_cfg(32'd3, 32'd2, 32'd0, 32'd0, MODE_BURST, 32'd0, 1'b0, 1'b0);
        pulse_apply(1'b0, "TC07 burst0 apply");
        pulse_start();

        for (int cyc = 0; cyc < 3; cyc++) begin
            expect_eq($sformatf("TC07 burst0 done cyc=%0d", cyc), done_event, (cyc == 2) ? 1'b1 : 1'b0);
            @(posedge clk);
            #1;
        end
        expect_eq("TC07 burst0 stopped after 1 period", running, 1'b0);

        // =====================================================================
        // TC-08: Runtime Reset-on-the-Fly while Running (RULE-09)
        // =====================================================================
        write_cfg(32'd10, 32'd5, 32'd0, 32'd0, MODE_CONTINUOUS, 32'd0, 1'b0, 1'b1);
        pulse_apply(1'b0, "TC08 apply before reset");
        pulse_start();
        expect_eq("TC08 running before reset", running, 1'b1);

        do_reset();
        expect_eq("TC08 running=0 after runtime reset", running, 1'b0);
        expect_eq("TC08 ready=0 after runtime reset", ready, 1'b0);
        expect_eq("TC08 pwm_out=0 after runtime reset", pwm_out, 1'b0);

        $display("----------------------------------------");
        $display("PASS: tb_pwm_channel (%0d/%0d checks passed)", pass_count, test_count);
        $display("----------------------------------------");
        $finish;
    end

endmodule
