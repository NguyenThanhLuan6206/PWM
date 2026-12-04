# Stage 04 Consistency Matrix (`PWM_CORE`)

- **Project:** Multi-Channel Pulse Width Modulation Generator IP Core (`PWM_CORE`)
- **Top-Level RTL Module:** `pwm_core` (`MOD-00`)
- **Authority Order:** `inputs/specification.md` (`v1.6`) > `inputs/PWM.drawio` (`12` sheets) > `inputs/rtl_coding_rules.md` (`v2.0`)
- **Draft IR Input:** `03_design_ir/design_ir.json` (`status: DRAFT_PENDING_RECONCILE`)
- **Golden IR Output:** `04_reconcile/approved_ir.json` (`status: APPROVED_FOR_RTL`)
- **Audit Timestamp:** `2026-12-04 16:51 (+07:00)`

---

## 1. Domain-Level Consistency Scorecard

| Audit Domain | Items Checked | Draft IR vs Spec | Draft IR vs Draw.io | Coding Rules (`v2.0`) | Approved IR Verdict | Linked Decisions |
| :--- | :---: | :---: | :---: | :---: | :---: | :--- |
| **Hardware Parameters** | `3` | `3/3` Match | `3/3` Match | `RULE-19` Compliant | **PASS** *(enriched)* | `DEC-09` |
| **Clock & Reset Architecture** | `2` ports + `6` rules | `100%` Match | Implicit in `SCH-01` | `RULE-09`–`13`, `27`, `28` | **PASS** | `DEC-03` |
| **Top-Level IO Ports (`MOD-00`)** | `24` ports | `24/24` Exact Match | `22/24` labeled (`clk`/`rst_n` implicit) | `RULE-06`, `07`, `08` | **PASS** | `DEC-03` |
| **Submodule IO Ports (`MOD-01`–`05`)** | `46` ports | `46/46` Exact Match | `41/46` explicit (`SCH-02`/`03`/`04` notes) | `RULE-06`, `07`, `08` | **PASS** | `DEC-01`, `DEC-02`, `DEC-04` |
| **Structural Netlist (`CONN-01`–`33`)** | `33` nets | `33/33` Verified | `68` point-based edges resolved | `RULE-02`, `24` | **PASS** | `DEC-05` |
| **Register Map (`REG-01`–`17`)** | `17` regs (`0x0000`–`0x0040`) | `17/17` Exact Match | Mapped across `SCH-03`/`04`/`06` | `RULE-09`, `14`, `20` | **PASS** | — |
| **FSM Models (`FSM-00`–`05`)** | `6` FSMs, `105` transitions | `0` dangling transitions; `6` `reset_state` fixed | `12/12` sheet parity | `RULE-26`, `33`, `34` | **PASS** *(fixed)* | `DEC-08` |
| **Channel Validation & Mode Logic** | `10` internal blocks | Spec `6.1.3` exact equations | `SCH-03` validator inputs clarified | `RULE-17`, `18`, `25` | **PASS** *(enriched)* | `DEC-06`, `DEC-10` |
| **Signal Timing & Design Constraints** | `7` timing + `5` constraints | `12/12` Match | `5/5` WaveDrom JSONs linked | `RULE-03`, `15`, `27` | **PASS** | — |
| **Pre-Existing Stage 05/06 Drafts** | `2` RTL + `2` TB files | Functional parity; path/typing gaps | Matches `SCH-05` & `SCH-06` | Untyped `parameter` noted | **FLAGGED FOR STAGE 05** | `DEC-07` |

---

## 2. Parameter Consistency (`Spec 2.1` vs `run_config.yaml` vs `approved_ir.json`)

| Parameter | Type | Default / Expression | Modules Using Parameter | Draft IR Status | Approved IR Status |
| :--- | :---: | :--- | :--- | :---: | :---: |
| `N_CH` | `int` | `8` | `pwm_core`, `pwm_config_decoder`, `pwm_command_controller`, `pwm_status_aggregation`, `pwm_interrupt_controller` | Defaults missing on `MOD-01`..`05` | **MATCH** (`DEC-09` enriched) |
| `CNT_W` | `int` | `32` | `pwm_core`, `pwm_channel` | Default missing on `MOD-03` | **MATCH** (`DEC-09` enriched) |
| `CH_ID_W` | `int` | `(N_CH > 1) ? $clog2(N_CH) : 1` (`3` for `N_CH=8`) | `pwm_core`, `pwm_config_decoder` | Expression/default missing on `MOD-01` | **MATCH** (`DEC-09`, `RULE-19`) |

---

## 3. Top-Level Interface Consistency (`MOD-00: pwm_core` — `24/24` Ports)

| Port ID | Signal Name | Direction | Width | Spec (`2.3`–`2.7`) | Draw.io (`SCH-01`) | Draft IR | Status |
| :---: | :--- | :---: | :---: | :---: | :---: | :---: | :---: |
| `MOD-00-P01` | `clk` | `input` | `1` | `input [1]` | Implicit *(global)* | `input [1]` | **RESOLVED** (`DEC-03`) |
| `MOD-00-P02` | `rst_n` | `input` | `1` | `input [1]` | Implicit *(global)* | `input [1]` | **RESOLVED** (`DEC-03`) |
| `MOD-00-P03` | `cfg_we` | `input` | `1` | `input [1]` | Explicit | `input [1]` | **MATCH** |
| `MOD-00-P04` | `cfg_ch_id` | `input` | `CH_ID_W` | `input [CH_ID_W]` | Explicit | `input [CH_ID_W]` | **MATCH** |
| `MOD-00-P05` | `cfg_period` | `input` | `CNT_W` | `input [CNT_W]` | Explicit | `input [CNT_W]` | **MATCH** |
| `MOD-00-P06` | `cfg_width` | `input` | `CNT_W` | `input [CNT_W]` | Explicit | `input [CNT_W]` | **MATCH** |
| `MOD-00-P07` | `cfg_phase` | `input` | `CNT_W` | `input [CNT_W]` | Explicit | `input [CNT_W]` | **MATCH** |
| `MOD-00-P08` | `cfg_div` | `input` | `CNT_W` | `input [CNT_W]` | Explicit | `input [CNT_W]` | **MATCH** |
| `MOD-00-P09` | `cfg_mode` | `input` | `2` | `input [2]` | Explicit | `input [2]` | **MATCH** |
| `MOD-00-P10` | `cfg_repeat` | `input` | `CNT_W` | `input [CNT_W]` | Explicit | `input [CNT_W]` | **MATCH** |
| `MOD-00-P11` | `cfg_polarity` | `input` | `1` | `input [1]` | Explicit | `input [1]` | **MATCH** |
| `MOD-00-P12` | `cfg_idle_level` | `input` | `1` | `input [1]` | Explicit | `input [1]` | **MATCH** |
| `MOD-00-P13` | `cmd_ch_mask` | `input` | `N_CH` | `input [N_CH]` | Explicit | `input [N_CH]` | **MATCH** |
| `MOD-00-P14` | `cmd_apply` | `input` | `1` | `input [1]` | Explicit | `input [1]` | **MATCH** |
| `MOD-00-P15` | `cmd_start` | `input` | `1` | `input [1]` | Explicit | `input [1]` | **MATCH** |
| `MOD-00-P16` | `cmd_stop` | `input` | `1` | `input [1]` | Explicit | `input [1]` | **MATCH** |
| `MOD-00-P17` | `irq_enable` | `input` | `2*N_CH` | `input [2*N_CH]` | Duplicate label *(cosmetic)* | `input [2*N_CH]` | **RESOLVED** (`DEC-03`) |
| `MOD-00-P18` | `irq_eoi` | `input` | `2*N_CH` | `input [2*N_CH]` | Duplicate label *(cosmetic)* | `input [2*N_CH]` | **RESOLVED** (`DEC-03`) |
| `MOD-00-P19` | `irq` | `output` | `1` | `output [1]` | Explicit | `output [1]` | **MATCH** |
| `MOD-00-P20` | `irq_status` | `output` | `2*N_CH` | `output [2*N_CH]` | Explicit | `output [2*N_CH]` | **MATCH** |
| `MOD-00-P21` | `pwm_out` | `output` | `N_CH` | `output [N_CH]` | Explicit | `output [N_CH]` | **MATCH** |
| `MOD-00-P22` | `ch_ready` | `output` | `N_CH` | `output [N_CH]` | Explicit | `output [N_CH]` | **MATCH** |
| `MOD-00-P23` | `ch_running` | `output` | `N_CH` | `output [N_CH]` | Explicit | `output [N_CH]` | **MATCH** |
| `MOD-00-P24` | `ch_update_pending` | `output` | `N_CH` | `output [N_CH]` | Explicit | `output [N_CH]` | **MATCH** |

---

## 4. Submodule Interface & Structural Connection Consistency (`MOD-01` .. `MOD-05`)

| Module ID | RTL Module | Ports (IR / Spec) | Width & Dir Mismatches | Unconnected Ports | Schematic Notes Resolved | Verdict |
| :---: | :--- | :---: | :---: | :---: | :--- | :---: |
| `MOD-01` | `pwm_config_decoder` | `3 / 3` | `0` | `0` | Clean 1:1 match with `SCH-05` and Spec `6.4` | **PASS** |
| `MOD-02` | `pwm_command_controller` | `9 / 9` | `0` | `0` | Implicit gate labels on `SCH-02` resolved via Spec `6.2` (`DEC-04`) | **PASS** |
| `MOD-03` | `pwm_channel` | `20 / 20` | `0` | `0` | `SCH-03` typo `done_even[i]` canonicalized to `done_event` (`DEC-01`); validator & burst rules locked (`DEC-06`, `DEC-10`) | **PASS** |
| `MOD-04` | `pwm_status_aggregation` | `6 / 6` | `0` | `0` | `SCH-04` `[N_CH-1:0]` final-bit notation normalized to `[N_CH-1]` (`DEC-02`) | **PASS** |
| `MOD-05` | `pwm_interrupt_controller` | `8 / 8` | `0` | `0` | Clean 1:1 match with `SCH-06` and Spec `6.5`; `3` point-based edges resolved (`DEC-05`) | **PASS** |

- **Structural Netlist Audit (`CONN-01`..`CONN-33`):** All `33` connections verified end-to-end; `100%` of ports across `pwm_core` and all `5` instantiated submodules are connected with matching widths (including `[i]` bit slicing on `gen_ch[i].u_pwm_channel`), `0` dangling nets, `0` multi-driver conflicts.

---

## 5. Register Map & Reset Consistency (`REG-01` .. `REG-17`)

| Register Group | IDs | Address Range | Count | Contiguous 4B Offsets | Reset Value (`RULE-09`) | Owner Module | Verdict |
| :--- | :---: | :---: | :---: | :---: | :---: | :--- | :---: |
| Pending Config (`PEND_*[i]`) | `REG-01`..`06` | `0x0000`–`0x0014` | `6` | Yes (`+0x4`) | `0x0000_0000` | `pwm_channel` (`MOD-03`) | **PASS** |
| Active Config (`ACT_*[i]`) | `REG-07`..`12` | `0x0018`–`0x002C` | `6` | Yes (`+0x4`) | `0x0000_0000` | `pwm_channel` (`MOD-03`) | **PASS** |
| Runtime Counters (`*_CNT[i]`) | `REG-13`..`15` | `0x0030`–`0x0038` | `3` | Yes (`+0x4`) | `0x0000_0000` | `pwm_channel` (`MOD-03`) | **PASS** |
| Global Channel Status (`CH_STAT`) | `REG-16` | `0x003C` | `1` | Yes (`+0x4`) | `0x0000_0000` | `pwm_status_aggregation` (`MOD-04`) | **PASS** |
| Global IRQ Status (`IRQ_STAT`) | `REG-17` | `0x0040` | `1` | Yes (`+0x4`) | `0x0000_0000` | `pwm_interrupt_controller` (`MOD-05`) | **PASS** |

---

## 6. FSM Consistency (`FSM-00` .. `FSM-05`)

| FSM ID | Name | States / Decisions / Transitions | Dangling Transitions | Draft IR `reset_state` | Approved IR `reset_state` | Status |
| :---: | :--- | :---: | :---: | :--- | :--- | :---: |
| `FSM-00` | `FSM` *(Master)* | `26` / `8` / `52` | `0` | `ST_RESET` *(not in node list)* | `ST_IDLE` *(Spec `5.1.1`)* | **FIXED** (`DEC-08`) |
| `FSM-01` | `cmd_sync_ctrl_fsm` | `5` / `2` / `7` | `0` | `ST_CMD_PRIO_EVAL` *(decision node)* | `ST_CH_READY` *(entry state)* | **FIXED** (`DEC-08`) |
| `FSM-02` | `config_shadow_fsm` | `8` / `2` / `12` | `0` | `ST_RESET` *(not in node list)* | `ST_IDLE` *(Spec `5.1.1`)* | **FIXED** (`DEC-08`) |
| `FSM-03` | `waveform_timer_fsm` | `7` / `1` / `12` | `0` | `ST_RUN_INIT` *(not in node list)* | `ST_TMR_INIT` *(Spec `5.1.4`)* | **FIXED** (`DEC-08`) |
| `FSM-04` | `mode_repeat_fsm` | `9` / `2` / `13` | `0` | `ST_MODE_DISPATCH` *(not in node list)* | `ST_SYNC_START` *(entry state)* | **FIXED** (`DEC-08`) |
| `FSM-05` | `irq_ctrl_fsm` | `6` / `2` / `9` | `0` | `ST_IRQ_IDLE` *(not in node list)* | `ST_IRQ_CLEAR` *(Spec `5.1.5`)* | **FIXED** (`DEC-08`) |

---

## 7. Coding Rules Compliance Check (`inputs/rtl_coding_rules.md v2.0`)

- **Total Rules Bound:** `35/35` (`RULE-01`..`RULE-35`) attached to `approved_ir.json.coding_rules_profile` and per-module `applicable_coding_rules` arrays (`MOD-00`: `10`, `MOD-01`: `10`, `MOD-02`: `13`, `MOD-03`: `24`, `MOD-04`: `8`, `MOD-05`: `13`).
- **Vivado RTL Linter Zero-Violation Profile (`RULE-35`):** `21` mandatory lint checks (`ASSIGN-1`..`12`, `INFER-1`..`4`, `CLOCK-1`, `RESET-1`..`3`, `QOR-1`) locked in `approved_ir.json`.
- **Target Device Lock:** `xcvu9p-flga2104-2L-e` (AMD/Xilinx Virtex UltraScale+ VCU118).
