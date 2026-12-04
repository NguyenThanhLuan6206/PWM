# Stage 04 Open Questions & Ambiguity Log (`PWM_CORE`)

- **Project:** Multi-Channel Pulse Width Modulation Generator IP Core (`PWM_CORE`)
- **Stage:** Stage 04 — Reconcile (`04_reconcile/`)
- **Authority Order (`inputs/run_config.yaml`):** `inputs/specification.md` > `inputs/PWM.drawio` > `inputs/rtl_coding_rules.md`
- **Blocking Open Questions Remaining:** **`0`** *(All questions deterministically resolved via primary specification authority)*
- **Last Updated:** `2026-12-04 16:51 (+07:00)`

---

## Summary Table

| Question ID | Source Hint | Topic | Blocking? | Resolution Status | Linked Decision |
| :---: | :---: | :--- | :---: | :---: | :---: |
| `OQ-01` | `REC-HINT-06` | Configuration Validator rejection of `cfg_mode == 2'b11` (Reserved/Invalid) | No | **RESOLVED** *(Spec `6.1.3`)* | `DEC-06` |
| `OQ-02` | `REC-HINT-06` | Burst Mode (`cfg_mode == 2'b10`) behavior when `cfg_repeat == 0` | No | **RESOLVED** *(Spec `6.1.3`)* | `DEC-06` |
| `OQ-03` | `REC-HINT-07` | Disposition of pre-existing partial RTL/TB files in `05_generate_rtl/` and `06_verify/` | No | **RESOLVED** *(Audit & Regenerate in Stage 05)* | `DEC-07` |

---

## Detailed Question Log

### `OQ-01` — Configuration Validator Handling of `cfg_mode == 2'b11` (`REC-HINT-06`)
- **Question:** `SCH-03` (`PWM_Channel_Array.xml`) explicitly draws `pending_period`, `pending_width`, and `pending_phase` into the Configuration Validator, whereas `inputs/specification.md` Sections `2.4` and `4.2` mark `cfg_mode == 2'b11` as `Reserved / Invalid`. Should `pending_mode == 2'b11` cause `cmd_apply` to reject the configuration and assert `config_error_event[i]`?
- **Authoritative Answer (`inputs/specification.md` Section `6.1.3`, Block 2):** **Yes.** Spec `6.1.3` explicitly defines:
  ```systemverilog
  period_ok = (pending_period > '0);
  width_ok  = (pending_width <= pending_period);
  phase_ok  = ({1'b0, pending_phase} + {1'b0, pending_width} <= {1'b0, pending_period});
  mode_ok   = (pending_mode != 2'b11);
  cfg_valid = period_ok && width_ok && phase_ok && mode_ok;
  ```
- **Status:** **CLOSED / RESOLVED** (`DEC-06`). Locked in `04_reconcile/approved_ir.json` (`MOD-03-BLK-02`).

### `OQ-02` — Burst Mode (`2'b10`) Handling of `cfg_repeat == 0` (`REC-HINT-06`)
- **Question:** In Burst Mode (`cfg_mode == 2'b10`), is `cfg_repeat == 0` rejected by the Configuration Validator as a configuration error, or accepted and handled by the Mode Control & Repeat Counter?
- **Authoritative Answer (`inputs/specification.md` Section `6.1.3`, Block 2 & Block 8):** **Accepted by the Configuration Validator and terminates after 1 period.**
  - Block 2 (`cfg_valid`) does not reject `pending_repeat == '0`.
  - Block 8 (`Mode Control & Repeat Counter`) explicitly specifies: *"Compares completed periods (`REPEAT_CNT + 1`) against `active_repeat`; if `REPEAT_CNT + 1 >= active_repeat` (or `active_repeat == 0`), asserts `sequence_done = 1'b1` and `done_event[i] = 1'b1`, otherwise increments `REPEAT_CNT <= REPEAT_CNT + 1`."*
- **Status:** **CLOSED / RESOLVED** (`DEC-06`). Locked in `04_reconcile/approved_ir.json` (`MOD-03-BLK-08`).

### `OQ-03` — Pre-Existing Draft Files in `05_generate_rtl/` and `06_verify/` (`REC-HINT-07`)
- **Question:** Two partial RTL files (`05_generate_rtl/pwm_config_decoder.sv`, `05_generate_rtl/pwm_interrupt_controller.sv`) and two testbenches (`06_verify/tb_pwm_config_decoder.sv`, `06_verify/tb_pwm_interrupt_controller.sv`) existed prior to Stage 04 sign-off. Should Stage 04 modify them or defer regeneration to Stage 05?
- **Resolution:** Per stage-gated pipeline discipline (`README.md`), Stage 04 does not edit Stage 05/06 files. Instead, Stage 04 audits them and records two concrete findings for Stage 05 (`DEC-07`):
  1. Both files currently use untyped `parameter N_CH = 8` instead of `parameter int N_CH = 8` (per `run_config.yaml` and `approved_ir.json`).
  2. Both files are placed at `05_generate_rtl/*.sv` rather than the documented `05_generate_rtl/rtl/*.sv` layout.
  3. Stage 05 must generate/harmonize all `6` SystemVerilog modules (`pwm_core.sv`, `pwm_config_decoder.sv`, `pwm_command_controller.sv`, `pwm_channel.sv`, `pwm_status_aggregation.sv`, `pwm_interrupt_controller.sv`) strictly from `04_reconcile/approved_ir.json`.
- **Status:** **CLOSED / RESOLVED** (`DEC-07`).

---

> **Gate Status:** `0` unresolved blocking open questions remain. `halt_on_unresolved_conflicts: true` is satisfied.
