
`timescale 1ns/1ps

module config_decoder_test #(
    parameter int N_CH = 8
)(
    output logic done
);
    localparam int CH_ID_W = (N_CH > 1) ? $clog2(N_CH) : 1;
    logic cfg_we;
    logic [CH_ID_W-1:0] cfg_ch_id;
    logic [N_CH-1:0] cfg_write_sel;
    logic [N_CH-1:0] expected;

    pwm_config_decoder #(
        .N_CH(N_CH)
    ) dut (
        .cfg_we(cfg_we),
        .cfg_ch_id(cfg_ch_id),
        .cfg_write_sel(cfg_write_sel)
    );

    initial begin
        done = 0;
        for (int id = 0; id < (2 ** CH_ID_W); id++) begin
            for (int we = 0; we < 2; we++) begin
                cfg_we = (we == 1);
                cfg_ch_id = CH_ID_W'(id);
                for (int ch = 0; ch < N_CH; ch++) begin
                    expected[ch] = (we == 1 && id == ch);
                end
                #10;
                if (cfg_write_sel !== expected) begin
                    $fatal(1,
                        "FAIL: N_CH=%0d, WE=%b, ID=%0d, Expected=%b, Actual=%b",
                        N_CH, cfg_we, cfg_ch_id, expected, cfg_write_sel);
                end
            end
        end
        $display("PASS: N_CH=%0d, CH_ID_W=%0d, Tests=%0d",
                 N_CH, CH_ID_W, 2 * (2 ** CH_ID_W));
        done = 1;
    end
endmodule


module tb_pwm_config_decoder;
    logic [7:0] done;
    config_decoder_test #(.N_CH(1))  test_1  (.done(done[0]));
    config_decoder_test #(.N_CH(2))  test_2  (.done(done[1]));
    config_decoder_test #(.N_CH(3))  test_3  (.done(done[2]));
    config_decoder_test #(.N_CH(4))  test_4  (.done(done[3]));
    config_decoder_test #(.N_CH(6))  test_6  (.done(done[4]));
    config_decoder_test #(.N_CH(8))  test_8  (.done(done[5]));
    config_decoder_test #(.N_CH(16)) test_16 (.done(done[6]));
    config_decoder_test #(.N_CH(32)) test_32 (.done(done[7]));

    initial begin
        $dumpfile("06_verify/sim_waveform/tb_pwm_config_decoder.vcd");
        $dumpvars(0, tb_pwm_config_decoder.test_8);
        wait (&done);
        $display("--------------------------------");
        $display("ALL TESTS PASSED");
        $display("--------------------------------");
        $finish;
    end

endmodule