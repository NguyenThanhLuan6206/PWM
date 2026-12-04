# Stage 03 Design IR Build Report (`PWM_CORE`)

- **Project:** Multi-Channel Pulse Width Modulation Generator IP Core (`PWM_CORE`)
- **Top-Level RTL Module:** `pwm_core` (`MOD-00`)
- **Specification / Schematic Version:** `v1.6` (`run_config.yaml` `schema_version: 1.2`, `project.version: 1.6.0`)
- **Stage 02 Extraction Lock:** `02_extract/extraction_report.md` (`PASS`, `12/12` sheets, `13` shards)
- **IR Build Timestamp:** `2026-12-04 16:42 (+07:00)`
- **Stage 03 Verdict:** **PASS** *(Unified Design IR and all lookup tables generated with 100% source coverage — Stage 04 `04_reconcile/` UNLOCKED)*

---

## 1. Executive Summary & Generated Artifacts

Stage 03 (`03_design_ir/`) synthesized the extracted schematic (`02_extract/drawio_extract.json`), specification (`02_extract/spec_extract.json`), and `13` focused shards (`02_extract/shards/`) into a unified, machine-readable hardware Intermediate Representation (**Design IR**) ready for formal cross-checking in Stage 04 (`04_reconcile/`).

| Output Artifact | Size | Contents Summary |
| :--- | :---: | :--- |
| `03_design_ir/design_ir.json` | `150,978 B` | Master unified Design IR (`status: DRAFT_PENDING_RECONCILE`): `6` modules, `52` signals, `33` structural connections, `17` registers, `6` FSMs, `7` timing rules, `5` design constraints, `7` reconcile hints. |
| `03_design_ir/module_list.json` | `39,220 B` | Module hierarchy lookup table (`MOD-00`..`MOD-05`), ports, parameters, internal functional blocks, owned registers/FSMs, and per-module coding rule bindings. |
| `03_design_ir/signal_list.json` | `37,934 B` | Complete signal & net catalog: `24` top-level ports (`SIG-TOP-01`..`24`), `9` inter-module buses (`SIG-NET-01`..`09`), `19` key internal module signals (`SIG-INT-01`..`19`), and `33` structural connections (`CONN-01`..`33`). |
| `03_design_ir/fsm_list.json` | `50,740 B` | Master FSM overview (`FSM-00`, `34` canonical states/decisions, `52` transitions) and `5` sub-FSMs (`FSM-01`..`FSM-05`) linked to owning modules, spec sections, and WaveDrom JSONs. |
| `03_design_ir/coverage_map.md` | *(companion)* | Full traceability matrix mapping every spec section, schematic sheet, register, and inter-module net to its IR entity IDs (`100%` coverage). |
| `03_design_ir/ir_report.md` | *(this file)* | Stage 03 build summary, architecture metrics, and preliminary cross-source findings queued for Stage 04 reconciliation. |

---

## 2. Unified Hardware Hierarchy (`MOD-00` .. `MOD-05`)

```text
pwm_core (MOD-00, structural_top, SCH-01)
├── u_config_decoder          : pwm_config_decoder       (MOD-01, combinational, 1x, SCH-05)
├── u_command_controller      : pwm_command_controller   (MOD-02, sequential,    1x, SCH-02)
├── gen_ch[0..N_CH-1]
│   └── u_pwm_channel         : pwm_channel              (MOD-03, sequential, N_CHx, SCH-03)
├── u_status_aggregation      : pwm_status_aggregation   (MOD-04, combinational, 1x, SCH-04)
└── u_interrupt_controller    : pwm_interrupt_controller (MOD-05, sequential,    1x, SCH-06)
```

| Module ID | RTL Module | File | Kind | Instances | Ports | Internal Blocks | Owned Regs | Coding Rules |
| :---: | :--- | :--- | :---: | :---: | :---: | :---: | :---: | :---: |
| `MOD-00` | `pwm_core` | `pwm_core.sv` | `structural_top` | `1` | `24` | `5` sub-instances | `0` | `10` rules (`RULE-02` structural) |
| `MOD-01` | `pwm_config_decoder` | `pwm_config_decoder.sv` | `combinational` | `1` | `3` | `3` | `0` | `10` rules (`RULE-19` guard) |
| `MOD-02` | `pwm_command_controller` | `pwm_command_controller.sv` | `sequential` | `1` | `9` | `3` | `0` | `13` rules (stop > start) |
| `MOD-03` | `pwm_channel` | `pwm_channel.sv` | `sequential` | `N_CH` | `20` | `10` | `15` | `24` rules (`RULE-18`, `RULE-20`, `RULE-26`) |
| `MOD-04` | `pwm_status_aggregation` | `pwm_status_aggregation.sv` | `combinational` | `1` | `6` | `1` | `1` | `8` rules (`RULE-24`, `RULE-25`) |
| `MOD-05` | `pwm_interrupt_controller` | `pwm_interrupt_controller.sv` | `sequential` | `1` | `8` | `4` | `1` | `13` rules (event > EOI) |

---

## 3. Signal, Connection & Register Architecture Summary

- **Parameters (`3`):** `N_CH = 8`, `CNT_W = 32`, `CH_ID_W = (N_CH > 1) ? $clog2(N_CH) : 1` (`3` for default `N_CH = 8`, `RULE-19` compliant).
- **Clock & Reset Domain:** Single synchronous domain `posedge clk` (`BUFG`, no divided/gated fabric clocks per `RULE-27`; `tick_enable` strictly used as synchronous CE). Active-low synchronous reset `rst_n` (`>= 2` cycles, outermost `if (!rst_n)` over CE per `RULE-10`/`RULE-12`), resetting all `PWM_CORE` registers to `0` (`RULE-09`).
- **Signals (`52` total):**
  - `24` Top-Level IO Ports (`SIG-TOP-01`..`24`): `2` clock/reset, `10` `cfg_*`, `4` `cmd_*`, `4` `irq_*`, `4` PWM output/status.
  - `9` Inter-Module Buses (`SIG-NET-01`..`09`): `cfg_write_sel`, `apply_pulse`, `start_pulse`, `stop_pulse`, `ready`, `running`, `update_pending`, `done_event`, `config_error_event` (all `N_CH`-bit `logic` vectors).
  - `19` Key Internal Module Signals (`SIG-INT-01`..`19`): decoder guards, command edge detectors & priority gate, channel validator/shadow/timer/comparator strobes, and interrupt event/mask vectors.
- **Structural Netlist (`33` connections):** `CONN-01`..`CONN-33` explicitly bind every top-level port and inter-module bus across `pwm_core` and its 5 submodule instances, including per-channel bit slicing `[i]` for `gen_ch[i].u_pwm_channel`.
- **Registers (`17` total, `0x0000`–`0x0040`):**
  - `6` Pending Config (`REG-01`..`06`, `pwm_channel`), `6` Active Config (`REG-07`..`12`, `pwm_channel`), `3` Timers/Counters (`REG-13`..`15`, `pwm_channel`), `2` Global Status (`REG-16` `CH_STAT` in `pwm_status_aggregation`, `REG-17` `IRQ_STAT` in `pwm_interrupt_controller`).

---

## 4. FSM Model Summary (`FSM-00` .. `FSM-05`)

All `34/34` canonical state/decision definitions in `inputs/specification.md` Section 5.1 match `FSM-00` (`26` states + `8` decisions = `34` nodes, `0` missing, `0` extra) and are fully covered by the `5` sub-FSMs:

| FSM ID | Name | Kind | Owner Module(s) | Reset / Entry State | States | Decisions | Transitions | Waveform JSON |
| :---: | :--- | :---: | :--- | :--- | :---: | :---: | :---: | :--- |
| `FSM-00` | `FSM` | `master_overview` | `pwm_core` *(system)* | `ST_RESET` | `26` | `8` | `52` | — |
| `FSM-01` | `cmd_sync_ctrl_fsm` | `sub_fsm` | `pwm_command_controller`, `pwm_channel` | `ST_CMD_PRIO_EVAL` | `5` | `2` | `7` | `cmd_sync_ctrl_timing.json` |
| `FSM-02` | `config_shadow_fsm` | `sub_fsm` | `pwm_config_decoder`, `pwm_channel` | `ST_RESET` | `8` | `2` | `12` | `config_shadow_timing.json` |
| `FSM-03` | `waveform_timer_fsm` | `sub_fsm` | `pwm_channel` | `ST_RUN_INIT` | `7` | `1` | `12` | `waveform_timer_timing.json` |
| `FSM-04` | `mode_repeat_fsm` | `sub_fsm` | `pwm_channel` | `ST_MODE_DISPATCH` | `9` | `2` | `13` | `mode_repeat_timing.json` |
| `FSM-05` | `irq_ctrl_fsm` | `sub_fsm` | `pwm_interrupt_controller` | `ST_IRQ_IDLE` | `6` | `2` | `9` | `irq_ctrl_timing.json` |

All sequential FSMs carry `RULE-26` / `RULE-33` / `RULE-34` metadata (`explicit logic width enum`, `(* fsm_encoding = "auto" *)`, `(* fsm_safe_state = "reset_state" *)`).

---

## 5. Preliminary Cross-Source Observations for Stage 04 (`04_reconcile/`)

Per pipeline authority order (`inputs/specification.md` > `inputs/PWM.drawio` > `inputs/rtl_coding_rules.md`), the following `7` items were recorded in `design_ir.json.reconcile_hints` for formal reconciliation before locking `04_reconcile/approved_ir.json`:

| Hint ID | Severity | Sources Involved | Finding & Draft IR Handling |
| :---: | :--- | :--- | :--- |
| `REC-HINT-01` | `minor_naming_mismatch` | `SCH-03` vs Spec `6.1`/`6.5` & `SCH-01` | `SCH-03` has a label typo `done_even[i]` (missing `t`); canonicalized to `done_event` in IR. |
| `REC-HINT-02` | `minor_label_notation` | `SCH-04` vs Spec `6.3` | `SCH-04` labels the final bit of `running` and `update_pending` as `[N_CH-1:0]` instead of `[N_CH-1]`; modeled as `N_CH`-bit vectors per Spec `6.3`. |
| `REC-HINT-03` | `implicit_schematic_signal` | `SCH-01` vs Spec `2.3`, `6.1`–`6.5` | Global `clk`/`rst_n` wires are omitted from `SCH-01` labels, and `irq_enable`/`irq_eoi` labels appear twice; explicit clock/reset fanout modeled in `CONN-01`/`CONN-02`. |
| `REC-HINT-04` | `implicit_schematic_signal` | `SCH-02` vs Spec `6.2` | `SCH-02` leaves `start_edge`, `start_gated`, and output port labels implicit on logic gates; all `7` internal signals and `3` output ports modeled per Spec `6.2`. |
| `REC-HINT-05` | `schematic_routing_warning` | `SCH-01`, `SCH-03`, `SCH-06` | `68` point-based Draw.io edges lack explicit `mxCell` endpoints; all `33` top-level connections resolved cleanly from Spec port contracts. |
| `REC-HINT-06` | `validation_rule_clarification` | `SCH-03` vs Spec `2.4`, `4.2`, `5.1.2`, `6.1` | Confirm exact Configuration Validator rejection conditions for `cfg_mode == 2'b11` (Reserved/Invalid) and Burst Mode `cfg_repeat == 0` in Stage 04 `open_questions.md`. |
| `REC-HINT-07` | `pipeline_hygiene_note` | `05_generate_rtl/`, `06_verify/` | Pre-existing draft files (`pwm_config_decoder.sv`, `pwm_interrupt_controller.sv`, and their testbenches) exist prior to Stage 04 sign-off and should be audited against `approved_ir.json` in Stage 05. |

---

> **Next Step:** Proceed to Stage 04 (`04_reconcile/`) to cross-check `03_design_ir/design_ir.json` against `inputs/specification.md`, `inputs/PWM.drawio`, and `inputs/rtl_coding_rules.md`, resolve `REC-HINT-01`..`07`, and lock `04_reconcile/approved_ir.json`.
