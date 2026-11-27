module pwm_config_decoder #(
    parameter N_CH = 8,
    parameter CH_ID_W = (N_CH > 1) ? $clog2(N_CH) : 1
)(
    input  logic               cfg_we,
    input  logic [CH_ID_W-1:0] cfg_ch_id,
    output logic [N_CH-1:0]    cfg_write_sel
);

always_comb begin
    cfg_write_sel = '0;
    if (cfg_we && (int'(cfg_ch_id) < N_CH)) begin
        cfg_write_sel[cfg_ch_id] = 1'b1;
    end
end

endmodule