`timescale 1ns/1ps

module tb_pwm_command_controller;

    localparam int N_CH = 8;

    logic            clk;
    logic            rst_n;
    logic            cmd_apply;
    logic            cmd_start;
    logic            cmd_stop;
    logic [N_CH-1:0] cmd_ch_mask;
    logic [N_CH-1:0] apply_pulse;
    logic [N_CH-1:0] start_pulse;
    logic [N_CH-1:0] stop_pulse;

    int test_count;
    int pass_count;

    pwm_command_controller #(
        .N_CH (N_CH)
    ) dut (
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

    initial clk = 1'b0;
    always #5 clk = ~clk;

    task automatic check_pulses(
        input string           label,
        input logic [N_CH-1:0] exp_apply,
        input logic [N_CH-1:0] exp_start,
        input logic [N_CH-1:0] exp_stop
    );
        test_count++;
        if (apply_pulse !== exp_apply || start_pulse !== exp_start || stop_pulse !== exp_stop) begin
            $fatal(1, "FAIL [%s]: apply=%b (exp %b), start=%b (exp %b), stop=%b (exp %b)",
                   label, apply_pulse, exp_apply, start_pulse, exp_start, stop_pulse, exp_stop);
        end
        pass_count++;
    endtask

    initial begin
        $dumpfile("06_verify/sim_waveform/tb_pwm_command_controller.vcd");
        $dumpvars(0, tb_pwm_command_controller);

        test_count  = 0;
        pass_count  = 0;
        rst_n       = 1'b0;
        cmd_apply   = 1'b0;
        cmd_start   = 1'b0;
        cmd_stop    = 1'b0;
        cmd_ch_mask = 8'hFF;

        // Hold synchronous reset for 2 cycles
        repeat (2) @(posedge clk);
        #1;
        check_pulses("After reset idle", 8'h00, 8'h00, 8'h00);

        // Release reset on negedge for clean setup
        @(negedge clk);
        rst_n = 1'b1;

        // 1. Rising edge on cmd_apply with mask 8'hA5 -> 1-cycle pulse
        cmd_ch_mask = 8'hA5;
        cmd_apply   = 1'b1;
        #1;
        check_pulses("cmd_apply rising edge", 8'hA5, 8'h00, 8'h00);

        // Hold cmd_apply high across posedge -> pulse must deassert
        @(posedge clk);
        #1;
        check_pulses("cmd_apply held high (no re-trigger)", 8'h00, 8'h00, 8'h00);

        // Deassert cmd_apply
        @(negedge clk);
        cmd_apply = 1'b0;
        @(posedge clk);
        #1;
        check_pulses("cmd_apply falling edge", 8'h00, 8'h00, 8'h00);

        // 2. Rising edge on cmd_start with mask 8'h3C
        @(negedge clk);
        cmd_ch_mask = 8'h3C;
        cmd_start   = 1'b1;
        #1;
        check_pulses("cmd_start rising edge", 8'h00, 8'h3C, 8'h00);

        @(posedge clk);
        #1;
        check_pulses("cmd_start held high", 8'h00, 8'h00, 8'h00);

        @(negedge clk);
        cmd_start = 1'b0;
        @(posedge clk);

        // 3. Simultaneous cmd_start + cmd_stop -> STOP overrides START (stop-over-start priority)
        @(negedge clk);
        cmd_ch_mask = 8'h55;
        cmd_start   = 1'b1;
        cmd_stop    = 1'b1;
        #1;
        check_pulses("Simultaneous start+stop (stop wins)", 8'h00, 8'h00, 8'h55);

        @(posedge clk);
        #1;
        check_pulses("Simultaneous start+stop held", 8'h00, 8'h00, 8'h00);

        // 4. Simultaneous cmd_apply + cmd_start + cmd_stop -> apply & stop fire, start suppressed
        @(negedge clk);
        cmd_start = 1'b0;
        cmd_stop  = 1'b0;
        @(posedge clk);

        @(negedge clk);
        cmd_ch_mask = 8'h0F;
        cmd_apply   = 1'b1;
        cmd_start   = 1'b1;
        cmd_stop    = 1'b1;
        #1;
        check_pulses("Apply+start+stop (apply+stop fire)", 8'h0F, 8'h00, 8'h0F);

        @(posedge clk);
        #1;
        check_pulses("Apply+start+stop held", 8'h00, 8'h00, 8'h00);

        // 5. Mask = 0 blocks all pulses even on rising edges
        @(negedge clk);
        cmd_apply = 1'b0;
        cmd_start = 1'b0;
        cmd_stop  = 1'b0;
        @(posedge clk);

        @(negedge clk);
        cmd_ch_mask = 8'h00;
        cmd_apply   = 1'b1;
        cmd_start   = 1'b1;
        #1;
        check_pulses("Zero mask suppresses pulses", 8'h00, 8'h00, 8'h00);

        // 6. Synchronous reset clears delayed registers while inputs held high
        @(posedge clk);
        @(negedge clk);
        rst_n       = 1'b0;
        cmd_ch_mask = 8'hFF;
        cmd_apply   = 1'b1;
        cmd_start   = 1'b1;
        cmd_stop    = 1'b0;
        @(posedge clk);
        #1;
        // cmd_*_d are now 0, cmd_apply/cmd_start still 1 -> edges reappear after reset clears _d
        check_pulses("After sync reset clears _d", 8'hFF, 8'hFF, 8'h00);

        @(negedge clk);
        rst_n     = 1'b1;
        cmd_apply = 1'b0;
        cmd_start = 1'b0;
        @(posedge clk);
        #1;
        check_pulses("Return to idle", 8'h00, 8'h00, 8'h00);

        $display("----------------------------------------");
        $display("PASS: tb_pwm_command_controller (%0d/%0d checks passed)", pass_count, test_count);
        $display("----------------------------------------");
        $finish;
    end

endmodule
