// =============================================================================
// Module      : pwm_config_decoder (MOD-01)
// Project     : PWM_CORE v1.6.0 (VCU118 / XCVU9P)
// Source IR   : 04_reconcile/approved_ir.json (SCH-05, Spec Section 6.4)
// Description : Purely combinational one-hot decoder mapping cfg_we and
//               cfg_ch_id to cfg_write_sel[N_CH-1:0] with N_CH = 1 $clog2 guard
//               and out-of-range channel ID protection (RULE-19).
// =============================================================================

module pwm_config_decoder #(
    parameter int N_CH    = 8,
    parameter int CH_ID_W = (N_CH > 1) ? $clog2(N_CH) : 1
) (
    input  logic               cfg_we,
    input  logic [CH_ID_W-1:0] cfg_ch_id,
    output logic [N_CH-1:0]    cfg_write_sel
);

    logic id_valid;
    logic decode_en;

    always_comb begin
        id_valid      = (int'(cfg_ch_id) < N_CH);
        decode_en     = cfg_we && id_valid;
        cfg_write_sel = '0;
        if (decode_en) begin
            cfg_write_sel[cfg_ch_id] = 1'b1;
        end
    end

endmodule
