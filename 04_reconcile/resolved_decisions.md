# Stage 04 Resolved Decisions Ledger (`PWM_CORE`)

- **Project:** Multi-Channel Pulse Width Modulation Generator IP Core (`PWM_CORE`)
- **Authority Order:** `inputs/specification.md` (`v1.6`) > `inputs/PWM.drawio` (`12` sheets) > `inputs/rtl_coding_rules.md` (`v2.0`)
- **Total Discrepancies & Clarifications Resolved:** `10` (`7` from Stage 03 `REC-HINT-01`..`07` + `3` discovered during Stage 04 automated audit `REC-08`..`10`)
- **Unresolved Conflicts:** `0`
- **Approved At:** `2026-12-04 16:51 (+07:00)`

---

## Decision Summary Table

| Decision ID | Source ID | Category | Affected Scope | Resolution Summary | Authority Used |
| :---: | :---: | :--- | :--- | :--- | :--- |
| `DEC-01` | `REC-HINT-01` | Naming Typo | `MOD-03` (`pwm_channel`), `CONN-28` | Canonicalize `SCH-03` typo `done_even[i]` → `done_event` | Spec `6.1`, `6.5` & `SCH-01` |
| `DEC-02` | `REC-HINT-02` | Label Notation | `MOD-04` (`pwm_status_aggregation`) | Normalize `SCH-04` `[N_CH-1:0]` bit labels → `[N_CH-1]` on `N_CH`-bit vectors | Spec `6.3` |
| `DEC-03` | `REC-HINT-03` | Implicit Signals | `MOD-00`, `CONN-01`, `CONN-02`, `SCH-01` | Explicit `clk`/`rst_n` fanout to sequential submodules; ignore duplicate `SCH-01` labels for `irq_enable`/`irq_eoi` | Spec `2.3`, `6.1`–`6.5` |
| `DEC-04` | `REC-HINT-04` | Implicit Signals | `MOD-02` (`pwm_command_controller`) | Model all `7` internal signals (`SIG-INT-03`..`09`) and `3` output pulses (`apply_pulse`, `start_pulse`, `stop_pulse`) explicitly | Spec `6.2` |
| `DEC-05` | `REC-HINT-05` | Schematic Routing | `CONN-01`..`CONN-33` | Accept deterministic port-contract resolution of `68` point-based Draw.io edges (`0` unconnected ports) | Spec `6.1`–`6.5` & `SCH-01` |
| `DEC-06` | `REC-HINT-06` | Functional Rule | `MOD-03` (`pwm_channel`) | Reject `pending_mode == 2'b11` in Configuration Validator (`mode_ok`); accept `active_repeat == 0` in Burst Mode and complete after 1 period | Spec `6.1.3` (Blocks 2 & 8) |
| `DEC-07` | `REC-HINT-07` | Pipeline Hygiene | `05_generate_rtl/`, `06_verify/` | Retain pre-existing files untouched in Stage 04; mandate full regeneration/harmonization of all `6` modules with `parameter int` in Stage 05 | `README.md`, `run_config.yaml` |
| `DEC-08` | `REC-08` *(new)* | FSM Metadata Fix | `FSM-00`..`FSM-05` | Fix all `6` FSM `reset_state` values in `approved_ir.json` so every `reset_state` references a valid canonical state in its own `states` array | Spec `5.1.1`–`5.1.5` & `FSM-00`..`05` |
| `DEC-09` | `REC-09` *(new)* | Parameter Typing | `MOD-01`..`MOD-05` | Enrich all submodule parameter objects with `type: "int"`, `default`, and `expression` (`CH_ID_W` `RULE-19` guard) | `run_config.yaml`, Spec `2.1`, `6.1`–`6.5` |
| `DEC-10` | `REC-10` *(new)* | RTL Precision | `MOD-03` (`pwm_channel`) | Embed exact Spec `6.1.3` boolean/arithmetic equations into `MOD-03.internal_blocks` (`BLK-02`, `BLK-03`, `BLK-05`–`BLK-10`) in `approved_ir.json` | Spec `6.1.3`, `RULE-18` |

---

## Detailed Resolution Records

### `DEC-01` — Canonicalize `done_even[i]` → `done_event` (`REC-HINT-01`)
- **Conflict:** `inputs/design/PWM_Channel_Array.xml` (`SCH-03`) labels the channel completion output `done_even[i]` (missing `t`), whereas `inputs/specification.md` (Sections `6.1.2`, `6.1.3`, `6.5.2`), `SCH-01`, and `SCH-06` use `done_event`.
- **Decision:** Lock port and net name as `done_event` (`MOD-03` output `done_event`, `SIG-NET-08`, `CONN-28`).

### `DEC-02` — Normalize `SCH-04` Bit Slice Notation (`REC-HINT-02`)
- **Conflict:** `inputs/design/Status_Aggregation.xml` (`SCH-04`) labels the last input bits of `running` and `update_pending` as `running[N_CH-1:0]` and `update_pending[N_CH-1:0]` instead of `[N_CH-1]`.
- **Decision:** Lock `pwm_status_aggregation` (`MOD-04`) ports as `N_CH`-bit vectors (`ready`, `running`, `update_pending`, `ch_ready`, `ch_running`, `ch_update_pending`) with direct zero-latency combinational assignment per Spec `6.3.3`.

### `DEC-03` — Explicit Global Clock/Reset Fanout & `SCH-01` Duplicate Labels (`REC-HINT-03`)
- **Conflict:** `SCH-01` (`Block_diagram.xml`) omits explicit `clk`/`rst_n` wires and repeats text labels for `irq_enable[2*N_CH-1:0]` and `irq_eoi[2*N_CH-1:0]`.
- **Decision:** Explicitly lock `CONN-01` (`clk`) and `CONN-02` (`rst_n`) fanning out from `pwm_core` exclusively to the three sequential submodules (`u_command_controller`, `gen_ch[i].u_pwm_channel`, `u_interrupt_controller`). Combinational submodules (`u_config_decoder`, `u_status_aggregation`) remain clockless and resetless per Spec `6.3`–`6.4`.

### `DEC-04` — Explicit `pwm_command_controller` Internal & Output Signals (`REC-HINT-04`)
- **Conflict:** `SCH-02` (`Command_Controller.xml`) leaves `start_edge`, `start_gated`, and the three output pulse labels implicit on gate symbols.
- **Decision:** Lock all `7` internal signals (`cmd_apply_d`, `cmd_start_d`, `cmd_stop_d`, `apply_edge`, `start_edge`, `stop_edge`, `start_gated`) and `3` output ports (`apply_pulse`, `start_pulse`, `stop_pulse`) with stop-over-start gating (`start_pulse = {N_CH{start_edge & ~stop_edge}} & cmd_ch_mask`) per Spec `6.2.3`.

### `DEC-05` — Point-Based Schematic Wire Resolution (`REC-HINT-05`)
- **Conflict:** `68` Draw.io edges (`32` in `SCH-01`, `33` in `SCH-03`, `3` in `SCH-06`) use point-based coordinates without explicit `mxCell` source/target bindings.
- **Decision:** Audited all `33` connections (`CONN-01`..`CONN-33`) against all `6` module port lists (`70` total port endpoints across top + submodules). Verified `0` unconnected ports, `0` unknown endpoints, and `0` width mismatches. Locked in `approved_ir.json`.

### `DEC-06` — `pwm_channel` Configuration Validator & Burst `repeat == 0` Semantics (`REC-HINT-06`, `OQ-01`, `OQ-02`)
- **Conflict:** Clarify exact rejection conditions for `cfg_mode == 2'b11` and Burst Mode `cfg_repeat == 0`.
- **Decision:** Locked verbatim from `inputs/specification.md` Section `6.1.3`:
  - **Configuration Validator (`MOD-03-BLK-02`):** `cfg_valid = (pending_period > '0) && (pending_width <= pending_period) && ({1'b0, pending_phase} + {1'b0, pending_width} <= {1'b0, pending_period}) && (pending_mode != 2'b11)`. Uses `(CNT_W + 1)`-bit overflow-safe unsigned addition (`RULE-18`).
  - **Mode Control & Repeat Counter (`MOD-03-BLK-08`):** `cfg_repeat == 0` is valid; in Burst Mode (`2'b10`), at `period_boundary`, if `(REPEAT_CNT + 1 >= active_repeat) || (active_repeat == '0)`, assert `sequence_done = 1'b1` and `done_event = 1'b1`, else increment `REPEAT_CNT`.

### `DEC-07` — Audit of Pre-Existing Draft RTL/TB Files (`REC-HINT-07`, `OQ-03`)
- **Finding:** `05_generate_rtl/pwm_config_decoder.sv` and `05_generate_rtl/pwm_interrupt_controller.sv` exist from prior manual drafting. Functional logic matches Spec `6.4` and `6.5`, but:
  1. Parameters omit explicit `int` type (`parameter N_CH = 8` instead of `parameter int N_CH = 8`).
  2. Files sit in `05_generate_rtl/` instead of `05_generate_rtl/rtl/`.
- **Decision:** Stage 04 records this audit without altering Stage 05 files; Stage 05 must generate/harmonize all `6` RTL modules from `04_reconcile/approved_ir.json` under `05_generate_rtl/rtl/` with full `RULE-01`..`RULE-35` compliance.

### `DEC-08` — Canonicalize FSM `reset_state` Metadata (`REC-08`)
- **Conflict:** Stage 04 automated audit discovered that `5` of `6` FSMs in `03_design_ir/design_ir.json` had placeholder `reset_state` names (`ST_RESET`, `ST_RUN_INIT`, `ST_MODE_DISPATCH`, `ST_IRQ_IDLE`) that did not exist in their own `states` arrays, and `FSM-01` pointed to decision node `ST_CMD_PRIO_EVAL`.
- **Decision:** Corrected `reset_state` in `04_reconcile/approved_ir.json` so every FSM maps to its canonical entry/reset state inside its own `states` array:
  - `FSM-00` (`FSM`): `ST_RESET` → **`ST_IDLE`**
  - `FSM-01` (`cmd_sync_ctrl_fsm`): `ST_CMD_PRIO_EVAL` → **`ST_CH_READY`**
  - `FSM-02` (`config_shadow_fsm`): `ST_RESET` → **`ST_IDLE`**
  - `FSM-03` (`waveform_timer_fsm`): `ST_RUN_INIT` → **`ST_TMR_INIT`**
  - `FSM-04` (`mode_repeat_fsm`): `ST_MODE_DISPATCH` → **`ST_SYNC_START`**
  - `FSM-05` (`irq_ctrl_fsm`): `ST_IRQ_IDLE` → **`ST_IRQ_CLEAR`**

### `DEC-09` — Enrich Submodule Parameter Metadata (`REC-09`)
- **Conflict:** `MOD-01`..`MOD-05` parameter objects in `03_design_ir/design_ir.json` lacked `type`, `default`, and `expression` fields (only `MOD-00` carried them).
- **Decision:** Populated `type: "int"`, `default` (`N_CH=8`, `CNT_W=32`, `CH_ID_W=3`), and `expression: "(N_CH > 1) ? $clog2(N_CH) : 1"` across all `6` modules in `04_reconcile/approved_ir.json`.

### `DEC-10` — Enrich `pwm_channel` (`MOD-03`) Internal Block Equations (`REC-10`)
- **Conflict:** Stage 03 `MOD-03.internal_blocks` only retained header sentences for several sub-blocks, omitting the exact Spec `6.1.3` RTL equations (e.g., overflow-safe validator, comparator window, burst repeat completion, polarity/idle output formula).
- **Decision:** Embedded the complete, exact Spec `6.1.3` hardware equations into `MOD-03.internal_blocks` in `04_reconcile/approved_ir.json` so Stage 05 RTL generation is completely self-contained and deterministic.
