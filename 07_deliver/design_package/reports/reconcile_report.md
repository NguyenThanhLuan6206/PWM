# Stage 04 Reconciliation Report (`PWM_CORE`)

- **Project:** Multi-Channel Pulse Width Modulation Generator IP Core (`PWM_CORE`)
- **Top-Level RTL Module:** `pwm_core` (`MOD-00`)
- **Specification / Schematic Version:** `v1.6` (`run_config.yaml` `schema_version: 1.2`, `project.version: 1.6.0`)
- **Stage 03 Input Lock:** `03_design_ir/ir_report.md` (`PASS`, `6` modules, `52` signals, `33` connections, `17` registers, `6` FSMs)
- **Reconciliation Timestamp:** `2026-12-04 16:51 (+07:00)`
- **Stage 04 Verdict:** **PASS** *(Golden Design IR `04_reconcile/approved_ir.json` locked with `0` unresolved conflicts — Stage 05 `05_generate_rtl/` UNLOCKED)*

---

## 1. Executive Summary & Generated Artifacts

Stage 04 (`04_reconcile/`) performed an automated and manual cross-check of `03_design_ir/design_ir.json` against `inputs/specification.md` (`v1.6`), `inputs/PWM.drawio` (`12` sheets), `inputs/rtl_coding_rules.md` (`v2.0`, `35` rules), and `inputs/run_config.yaml`. All `7` Stage 03 handoff hints (`REC-HINT-01`..`07`) plus `3` newly detected IR metadata gaps (`REC-08`..`10`) were resolved under the configured authority hierarchy (`specification.md` > `PWM.drawio` > `rtl_coding_rules.md`), producing the conflict-free **Golden Design IR** (`04_reconcile/approved_ir.json`).

| Output Artifact | Role | Key Contents |
| :--- | :--- | :--- |
| `04_reconcile/consistency_matrix.md` | Cross-Check Matrix | Side-by-side audit of parameters, `24` top ports, `46` submodule ports, `33` nets, `17` registers, `6` FSMs, and `35` coding rules. |
| `04_reconcile/open_questions.md` | Ambiguity Tracker | Logs `OQ-01`..`OQ-03` (`REC-HINT-06`, `REC-HINT-07`); all `3` resolved via Spec `6.1.3` & pipeline rules (`0` blocking questions open). |
| `04_reconcile/resolved_decisions.md` | Decision Ledger | Formal sign-off records `DEC-01`..`DEC-10` documenting every discrepancy resolution and IR enrichment. |
| `04_reconcile/approved_ir.json` | **Golden Design IR** | Verified, conflict-free master IR (`status: APPROVED_FOR_RTL`) with fixed FSM `reset_state`s, typed submodule parameters, and full `pwm_channel` equations. |
| `04_reconcile/reconcile_report.md` | *(this file)* | Executive summary, strict check scorecard, and Stage 05 handoff instructions. |

---

## 2. Strict Reconciliation Gate Checks (`inputs/run_config.yaml`)

| Configured Strict Check | Result | Evidence |
| :--- | :---: | :--- |
| `strict_port_width_check: true` | **PASS** | `24/24` top-level ports and `46/46` submodule ports match `inputs/specification.md` with `0` width or direction mismatches. |
| `strict_signal_name_check: true` | **PASS** | `SCH-03` typo `done_even[i]` canonicalized to `done_event` (`DEC-01`); `SCH-04` bit notation normalized (`DEC-02`); `0` naming conflicts remain. |
| `strict_reset_value_check: true` | **PASS** | `17/17` registers (`0x0000`–`0x0040`) verified contiguous with `0x0000_0000` synchronous active-low reset (`RULE-09`, `RULE-10`, `RULE-12`). |
| `strict_fsm_transition_check: true` | **PASS** | `0` dangling transitions across `105` total transitions (`FSM-00`..`FSM-05`); all `6` `reset_state` fields fixed to valid member states (`DEC-08`). |
| `strict_coding_rule_check: true` | **PASS** | `35/35` rules (`RULE-01`..`RULE-35`) and `21` mandatory Vivado lint checks bound across `MOD-00`..`MOD-05`; `RULE-18`/`RULE-19` guards verified. |
| `halt_on_unresolved_conflicts: true` | **PASS** | `10/10` findings resolved (`DEC-01`..`DEC-10`), `0` unresolved conflicts, `0` blocking open questions. |

---

## 3. Summary of Key Corrections Applied to `approved_ir.json`

Beyond confirming `100%` port, netlist, and register parity, Stage 04 applied three targeted improvements when promoting `03_design_ir/design_ir.json` to `04_reconcile/approved_ir.json`:

1. **FSM `reset_state` Canonicalization (`DEC-08`):** Replaced non-member placeholder names (`ST_RESET`, `ST_RUN_INIT`, `ST_MODE_DISPATCH`, `ST_IRQ_IDLE`) and decision node `ST_CMD_PRIO_EVAL` with canonical member states (`ST_IDLE`, `ST_CH_READY`, `ST_IDLE`, `ST_TMR_INIT`, `ST_SYNC_START`, `ST_IRQ_CLEAR`), ensuring every FSM enum in Stage 05 has a valid `(* fsm_safe_state = "reset_state" *)` target (`RULE-26`, `RULE-34`).
2. **Typed Submodule Parameters (`DEC-09`):** Populated `type: "int"`, `default`, and `expression` (`CH_ID_W = (N_CH > 1) ? $clog2(N_CH) : 1`) on all parameter definitions across `MOD-01`..`MOD-05` to prevent untyped parameter declarations in Stage 05.
3. **Complete `pwm_channel` (`MOD-03`) Hardware Equations (`DEC-06`, `DEC-10`):** Embedded the exact Spec `6.1.3` formulas for the `(CNT_W+1)`-bit overflow-safe Configuration Validator (`mode_ok = (pending_mode != 2'b11)`), Shadow Apply Controller, Channel FSM (`start_accepted`), Prescaler (`tick_enable` CE), Period Counter (`period_boundary`), Mode/Repeat Controller (Burst `active_repeat == 0` completes after `1` period), Phase/Width Comparator, and Polarity/Idle Output Control.

---

## 4. Stage 05 (`05_generate_rtl/`) Handoff Notes

- **Authoritative Input:** Generate all `6` SystemVerilog RTL modules strictly from `04_reconcile/approved_ir.json` and `inputs/rtl_coding_rules.md` (`v2.0`):
  1. `pwm_config_decoder.sv` (`MOD-01`)
  2. `pwm_command_controller.sv` (`MOD-02`)
  3. `pwm_channel.sv` (`MOD-03`)
  4. `pwm_status_aggregation.sv` (`MOD-04`)
  5. `pwm_interrupt_controller.sv` (`MOD-05`)
  6. `pwm_core.sv` (`MOD-00`, purely structural top wrapper per `RULE-02`)
- **Pre-Existing Drafts (`DEC-07`):** Reconcile/regenerate `05_generate_rtl/pwm_config_decoder.sv` and `05_generate_rtl/pwm_interrupt_controller.sv` to use `parameter int` and align with the `05_generate_rtl/rtl/` directory structure documented in `README.md`.
- **Verification Gate:** Follow Stage 05 with Vivado RTL lint (`synth_design -top pwm_core -part xcvu9p-flga2104-2L-e -lint`, `0` violations across `21` checks) and full functional simulation in Stage 06 (`06_verify/`).
