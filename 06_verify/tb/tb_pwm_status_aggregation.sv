`timescale 1ns/1ps

module status_aggregation_test #(
    parameter int N_CH = 8
) (
    output logic done
);
    logic [N_CH-1:0] ready;
    logic [N_CH-1:0] running;
    logic [N_CH-1:0] update_pending;
    logic [N_CH-1:0] ch_ready;
    logic [N_CH-1:0] ch_running;
    logic [N_CH-1:0] ch_update_pending;

    pwm_status_aggregation #(
        .N_CH (N_CH)
    ) dut (
        .ready             (ready),
        .running           (running),
        .update_pending    (update_pending),
        .ch_ready          (ch_ready),
        .ch_running        (ch_running),
        .ch_update_pending (ch_update_pending)
    );

    initial begin
        done = 1'b0;
        // Directed corner patterns
        ready          = '0;
        running        = '0;
        update_pending = '0;
        #5;
        if (ch_ready !== ready || ch_running !== running || ch_update_pending !== update_pending)
            $fatal(1, "FAIL zero pattern N_CH=%0d", N_CH);

        ready          = '1;
        running        = '1;
        update_pending = '1;
        #5;
        if (ch_ready !== ready || ch_running !== running || ch_update_pending !== update_pending)
            $fatal(1, "FAIL all-ones pattern N_CH=%0d", N_CH);

        // Randomized vector patterns
        for (int k = 0; k < 200; k++) begin
            for (int b = 0; b < N_CH; b++) begin
                ready[b]          = $urandom_range(1, 0);
                running[b]        = $urandom_range(1, 0);
                update_pending[b] = $urandom_range(1, 0);
            end
            #5;
            if (ch_ready !== ready || ch_running !== running || ch_update_pending !== update_pending) begin
                $fatal(1, "FAIL random N_CH=%0d iter=%0d", N_CH, k);
            end
        end

        $display("PASS: pwm_status_aggregation N_CH=%0d (202 vectors)", N_CH);
        done = 1'b1;
    end
endmodule

module tb_pwm_status_aggregation;
    logic [4:0] done;

    status_aggregation_test #(.N_CH(1))  test_1  (.done(done[0]));
    status_aggregation_test #(.N_CH(4))  test_4  (.done(done[1]));
    status_aggregation_test #(.N_CH(8))  test_8  (.done(done[2]));
    status_aggregation_test #(.N_CH(16)) test_16 (.done(done[3]));
    status_aggregation_test #(.N_CH(32)) test_32 (.done(done[4]));

    initial begin
        $dumpfile("06_verify/sim_waveform/tb_pwm_status_aggregation.vcd");
        $dumpvars(0, tb_pwm_status_aggregation.test_8);
        wait (&done);
        $display("----------------------------------------");
        $display("ALL STATUS AGGREGATION TESTS PASSED");
        $display("----------------------------------------");
        $finish;
    end
endmodule
