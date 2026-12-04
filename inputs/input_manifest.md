# Stage 00 Input Manifest (`PWM_CORE` & VCU118 SoC)

- **Project:** Multi-Channel Pulse Width Modulation Generator IP Core (`PWM_CORE`)
- **Top-Level RTL Module:** `pwm_core`
- **Target FPGA Board / Device:** AMD/Xilinx Virtex UltraScale+ VCU118 (`XCVU9P-L2FLGA2104E`)
- **Reference Standards:** IEEE Std 1800-2012, AMD/Xilinx `UG949` (Ch. 3 & Ch. 5), AMD/Xilinx `UG901` (Ch. 2, 3, 5, 9, 10)
- **Manifest Version:** `1.2.0`
- **Date:** `2026-12-04`

---

## 1. Purpose

This manifest locks the inventory, directory paths, roles, versions, rule mappings, and SHA-256 integrity hashes of all raw design source files in `inputs/` (Stage 00). During **Stage 01 (`01_intake/`)**, the intake validation pipeline audits every file and rule section listed here before unlocking **Stage 02 (`02_extract/`)**.

---

## 2. Primary Design & Configuration Inputs

| ID | File Path | Category | Version | Size (Bytes) | Required | Role & Description | SHA-256 Checksum |
| :--- | :--- | :--- | :---: | :---: | :---: | :--- | :--- |
| `IN-01` | `inputs/specification.md` | Design Specification | `v1.6` | `63,035` | Yes | Authoritative functional specification: top-level IO interface, signal timing rules, register map (`0x0000`–`0x0040`), 5 functional sub-FSMs, constraints, and all 5 submodule specs (`6.1`–`6.5`). | `aa8e3ec08ead12fb494d597316f887d4ad40ec11002dc3f537f33c71f1b4332d` |
| `IN-02` | `inputs/rtl_coding_rules.md` | RTL Coding & Synthesis Rules | `v2.0` | `25,888` | Yes | SystemVerilog (IEEE 1800-2012) coding conventions, AMD/Xilinx UltraScale+ (`UG949` Ch. 3 & 5, `UG901` Ch. 2, 3, 5, 9, 10) synthesis guidelines, and Vivado RTL Linter rules (`RULE-01` through `RULE-35`). | `c600f8537d23aefead42ad3a963ced9b75deeaf7d94447555fc7e9d190756ed0` |
| `IN-03` | `inputs/PWM.drawio` | Master Schematic | `v1.6` | `235,978` | Yes | Multi-sheet Draw.io project (12 tabs) containing the complete structural block diagrams, internal channel datapath, all submodule circuits, and FSM state diagrams. | `c7de631955865d80a77cab33d8ebb34199f43c464cb64dac606796282a9d5d69` |
| `IN-04` | `inputs/run_config.yaml` | Run Configuration | `v1.2` | `15,642` | Yes | Pipeline execution configuration defining stage directories, `inputs/design/` & `inputs/fsm/` sheet paths, module hierarchy, parameters (`N_CH`, `CNT_W`, `CH_ID_W`), clock/reset policy, `RULE-01`..`RULE-35` enforcement, Vivado RTL Linter checks, and reconciliation settings. | `5288b345f4c924734f290f20eaa2c818b007977751336f8c2cce26a128c4d915` |

---

## 3. Structural & Submodule Schematic Sheets (`inputs/design/*.xml`)

These Draw.io XML sheets in `inputs/design/` define the hardware hierarchy, ports, internal datapaths, and gate/register primitives extracted in **Stage 02 (`02_extract/`)**:

| ID | File Path | Target Module / Scope | Applicable Coding Rules | Size (Bytes) | Required | Description | SHA-256 Checksum |
| :--- | :--- | :--- | :--- | :---: | :---: | :--- | :--- |
| `SCH-01` | `inputs/design/Block_diagram.xml` | `pwm_core` | `RULE-01`..`RULE-08`, `RULE-24`..`RULE-27`, `RULE-33`..`RULE-35` | `33,550` | Yes | Purely structural top-level block diagram (`RULE-02`) connecting `pwm_config_decoder`, `pwm_command_controller`, the `N_CH` `pwm_channel` array, `pwm_status_aggregation`, and `pwm_interrupt_controller`. | `15bef0afa8063c78edc4ae930d63f1214e488a55cb589c7e43a26fe4a8a93ab3` |
| `SCH-02` | `inputs/design/Command_Controller.xml` | `pwm_command_controller` | `RULE-01`, `RULE-03`..`RULE-15`, `RULE-24`, `RULE-27`, `RULE-33`, `RULE-35` | `21,597` | Yes | Gate- and register-level schematic for rising-edge detection (`_d` delayed flops per `RULE-06`) on `cmd_apply`, `cmd_start`, `cmd_stop`, stop-over-start priority gating (1 `LUT6` level per `RULE-15`), and `cmd_ch_mask` distribution. | `7d7daa3a18ecaeec259e25c96857be86f6f71e87f2de212118cc1d47b26a44d5` |
| `SCH-03` | `inputs/design/PWM_Channel_Array.xml` | `pwm_channel` | `RULE-01`, `RULE-03`..`RULE-20`, `RULE-24`..`RULE-27`, `RULE-29`..`RULE-35` | `52,282` | Yes | Single-channel internal schematic: Pending/Active CLB register banks (`(* ram_style = "registers" *)` per `RULE-20`), `(CNT_W + 1)` overflow-safe Configuration Validator (`RULE-18`), `CARRY8` Prescaler/Period/Repeat counters (`(* use_dsp = "no" *)` per `RULE-17`), synchronous `tick_enable` CE (`RULE-14`, `RULE-27`), and Polarity mux. | `b2cb116f63ad86ba86fdd0d9a24b40ba939689baeb1af0bdf1ca44aa250ee2c6` |
| `SCH-04` | `inputs/design/Status_Aggregation.xml` | `pwm_status_aggregation` | `RULE-01`, `RULE-05`..`RULE-08`, `RULE-24`, `RULE-25`, `RULE-35` | `16,515` | Yes | Zero-latency combinational aggregation schematic mapping per-channel `ready[i]`, `running[i]`, and `update_pending[i]` signals to `ch_ready`, `ch_running`, and `ch_update_pending`. | `bf87c4aa24e25bad55564c6b5f61442dffca7f5e66bfc75ccf1b2270d0cccd3b` |
| `SCH-05` | `inputs/design/pwm_config_decoder.xml` | `pwm_config_decoder` | `RULE-01`, `RULE-06`..`RULE-08`, `RULE-15`, `RULE-19`, `RULE-24`, `RULE-25`, `RULE-35` | `11,189` | Yes | Combinational decoder schematic translating `cfg_we` and `cfg_ch_id` into one-hot `cfg_write_sel[N_CH-1:0]` with `N_CH = 1` `$clog2` guard and `int'(cfg_ch_id) < N_CH` range check (`RULE-19`). | `9ef32d18b9108da7481c4af3c64760b15c70d4b5e71ebbd1b70eb9e86a596742` |
| `SCH-06` | `inputs/design/Interrupt_Controller.xml` | `pwm_interrupt_controller` | `RULE-01`, `RULE-03`, `RULE-06`..`RULE-11`, `RULE-15`, `RULE-24`, `RULE-27`, `RULE-35` | `9,812` | Yes | Sticky interrupt controller schematic for `done_event` and `config_error_event` latching into `irq_status[2*N_CH-1:0]`, new-event-over-`irq_eoi` priority, `irq_enable` masking, and global `irq` OR-reduction. | `c6b25af5a4aa2d60d29e7918d5c91d6feb5556bd267092c098dde149f8df7028` |

---

## 4. Finite State Machine (FSM) Sheets (`inputs/fsm/*.xml`)

These Draw.io XML sheets in `inputs/fsm/` define the state encodings, transitions, and output actions for the control-path FSMs (`RULE-26`, `RULE-33`, `RULE-34`) described in Section 5 of `inputs/specification.md`:

| ID | File Path | FSM / Functional Group | Applicable Coding Rules | Size (Bytes) | Required | Description | SHA-256 Checksum |
| :--- | :--- | :--- | :--- | :---: | :---: | :--- | :--- |
| `FSM-00` | `inputs/fsm/fsm.xml` | Master FSM Overview | `RULE-09`..`RULE-14`, `RULE-24`..`RULE-26`, `RULE-33`..`RULE-35` | `33,334` | Yes | Unified state diagram combining all five functional sub-FSMs of `PWM_CORE`. | `642e6d790a28df5737474b568d09ebfd0136814117c28cd5b6458d0dc4c5d1d0` |
| `FSM-01` | `inputs/fsm/cmd_sync_ctrl_fsm.xml` | Command & Sync Start/Stop (`5.1.1`, `5.3`) | `RULE-09`..`RULE-14`, `RULE-24`..`RULE-26`, `RULE-33`, `RULE-34` | `5,174` | Yes | States `ST_IDLE`, `ST_CH_READY`, `ST_CMD_PRIO_EVAL`, `ST_SYNC_START`, `ST_FORCE_STOP`. | `65bdf597205c9a12a3de9a902b8477cbf8136446411054d4877dc6b45f60b626` |
| `FSM-02` | `inputs/fsm/config_shadow_fsm.xml` | Config Validation & Shadow Update (`5.1.2`, `5.2`) | `RULE-09`..`RULE-14`, `RULE-18`, `RULE-20`, `RULE-24`..`RULE-26`, `RULE-33`, `RULE-34` | `8,804` | Yes | States `ST_PEND_LATCH`, `ST_APPLY_REQ`, `ST_RULE_CHECK`, `ST_CH_STATE_CHK`, `ST_ACT_LOAD_IMM`, `ST_WAIT_BOUNDARY`, `ST_ACT_LOAD_SYNC`. | `eef8892d04d7b19cbba6e69f2012fb2b3b06791835fc6b0f6099d18bb5362763` |
| `FSM-03` | `inputs/fsm/waveform_timer_fsm.xml` | Waveform & Timer Engine (`5.1.4`, `5.4`) | `RULE-09`..`RULE-17`, `RULE-24`..`RULE-27`, `RULE-33`, `RULE-34` | `8,538` | Yes | States `ST_TMR_INIT`, `ST_PSC_COUNT`, `ST_WIN_EVAL`, `ST_PHASE_DELAY`, `ST_PULSE_ACTIVE`, `ST_PULSE_INACTIVE`, `ST_PERIOD_INC`, `ST_PERIOD_WRAP`. | `623ffcaf0a95e6e07896df7b3a869c0ab923168b5c03bed71d4f7575db303c5b` |
| `FSM-04` | `inputs/fsm/mode_repeat_fsm.xml` | Operation Mode & Repeat Control (`5.1.3`, `5.5`) | `RULE-09`..`RULE-14`, `RULE-17`, `RULE-24`..`RULE-26`, `RULE-33`, `RULE-34` | `8,936` | Yes | States `ST_MODE_DECIDE`, `ST_CONT_RUN`, `ST_ONESHOT_RUN`, `ST_BURST_INIT`, `ST_BURST_RUN`, `ST_REPEAT_CHK`. | `7ecc8e12c09fb43474b06f8a76ee4507b5128db8a32510cfd592d625e9262693` |
| `FSM-05` | `inputs/fsm/irq_ctrl_fsm.xml` | Sticky Interrupt & EOI Controller (`5.1.5`, `5.6`) | `RULE-09`..`RULE-15`, `RULE-24`..`RULE-26`, `RULE-33`, `RULE-34` | `7,137` | Yes | States `ST_CFG_ERR`, `ST_MODE_DONE`, `ST_STATUS_STICKY`, `ST_MASK_CHECK`, `ST_PENDING_MASKED`, `ST_IRQ_ASSERT`, `ST_EOI_PRIO_EVAL`, `ST_IRQ_CLEAR`. | `c1bf594483576f56a1f0ff28008fb6edc0cdfe9a367a488ccb9b925ff96e637b` |

---

## 5. RTL Coding & Synthesis Rules Inventory (`inputs/rtl_coding_rules.md`)

`inputs/rtl_coding_rules.md` (`v2.0`) defines **35 mandatory rules** across **9 sections** enforced during **Stage 04 (`04_reconcile/`)** and **Stage 05 (`05_generate_rtl/`)**:

| Section | Rule Range | Category & Reference Standard | Key Enforced Constraints |
| :---: | :---: | :--- | :--- |
| **1** | `RULE-01`..`RULE-05` | **RTL Design Hierarchy & IP Rules** (`UG949` Ch. 3) | IEEE 1800-2012 `.sv`, one module per file, purely structural top-level (`pwm_core.sv`), registered module boundaries ($\le 1$ `LUT6`), behavioral inference over primitives, strictly synthesizable constructs. |
| **2** | `RULE-06`..`RULE-08` | **Naming, Data Types & Width-Safe Literals** (`UG901`) | `pwm_` module prefix, `lowercase_snake_case` signals (`_n` active-low, `_d` delayed edge-detect), `UPPER_SNAKE_CASE` constants/states, `logic` everywhere, `'0`/`'1` and explicitly sized literals. |
| **3** | `RULE-09`..`RULE-14` | **Control Signals: Resets & Clock Enables** (`UG949` Ch. 3) | Runtime reset to `'0` for all `PWM_CORE` registers/counters, strictly synchronous active-low reset (`always_ff @(posedge clk)` with `if (!rst_n)`), no mixed reset/non-reset flops in one `always_ff` (`RESET-3`), reset priority over `CE`, no mixed Set+Reset on one flop, high-fanout `CE` usage vs. `(* extract_enable = "no" *)`. |
| **4** | `RULE-15`..`RULE-19` | **CLB Logic, MUXes, Adders & Parameter Safety** (`UG949` Ch. 3) | `LUT6` logic-level budgeting, intra-slice `MUXF7`/`MUXF8` 8:1/16:1 multiplexing, `CARRY8` counters/comparators/ternary adders (`(* use_dsp = "no" *)`), overflow-safe `(CNT_W + 1)` addition for `PHASE + WIDTH <= PERIOD`, `N_CH = 1` safe `$clog2` guard and `int'(cfg_ch_id) < N_CH` range guard. |
| **5** | `RULE-20`..`RULE-23` | **Memory, Shift Register & DSP Coding Rules** (`UG949` Ch. 3) | `(* ram_style = "registers" *)` CLB flip-flops for parallel `PEND_*`/`ACT_*` channel banks, mandatory `DOA_REG`/`OREG` output pipeline register on SoC `BRAM`/`URAM`, no reset on `SRL16E`/`SRLC32E` shift registers with `FDRE` final stage, 3 internal pipeline stages (`A/B`, `M`, `P`) on `DSP48E2`. |
| **6** | `RULE-24`..`RULE-26` | **Sequential, Combinational & FSM Style** (`UG949` & `UG901`) | `always_ff` (`<=`) vs. `always_comb` (`=`), single driver rule, zero inferred latches (`LDCE` forbidden), `typedef enum logic [W-1:0]` FSM states with `(* fsm_encoding = "auto" *)` and safe `default:` recovery. |
| **7** | `RULE-27`..`RULE-28` | **Clocking & Clock Domain Crossing (`CDC`)** (`UG949` Ch. 3) | Single global clock tree (`BUFG`), no divided or fabric-gated clocks (`tick_enable` used strictly as synchronous `CE`), `(* ASYNC_REG = "TRUE" *)` 2-FF synchronizers, toggle/handshake/Gray-code/XPM CDC, synchronized external board reset (`rst_n = 0` for $\ge 2$ cycles). |
| **8** | `RULE-29`..`RULE-32` | **Synthesis Optimization Attributes & QoR** (`UG949` Ch. 5) | Restrictions on `KEEP` and `DONT_TOUCH` (never on RAM output regs or 3-state boundaries), proper `MAX_FANOUT` usage, elimination of the Top-5 post-synthesis timing offenders, no cascaded `BUFG`s, zero critical methodology warnings and QoR score $\ge 4$. |
| **9** | `RULE-33`..`RULE-35` | **SystemVerilog Pitfalls & Vivado RTL Linter** (`UG901` Ch. 2, 3, 5, 9, 10) | Sized `case` items and concatenations, explicit `enum` base types, `function automatic`, no loose `$unit` declarations, no `===`/`!==`, no mixed `=`/`<=` on the same vector, `(* fsm_safe_state = "reset_state" *)`, `(* srl_style = "srl_reg" *)`, and compliance with Vivado built-in RTL Linter rules (`ASSIGN-1`..`12`, `INFER-1`..`4`, `CLOCK-1`, `RESET-1`..`3`, `QOR-1`). |

---

## 6. Stage 01 (`01_intake`) Gatekeeper Readiness Criteria

For **Stage 01 (`01_intake/intake_report.md`)** to return `PASS`:
1. **File Existence & Integrity:** Every `Required = Yes` file in Sections 2, 3, and 4 (16 files total) must exist at its recorded path under `inputs/` and match its recorded byte size and SHA-256 checksum.
2. **XML Well-Formedness:** `inputs/PWM.drawio` and all 12 `.xml` sheets (`SCH-01`..`SCH-06` in `inputs/design/`, `FSM-00`..`FSM-05` in `inputs/fsm/`) must parse as valid Draw.io (`<mxfile>` / `<mxGraphModel>`) XML documents.
3. **Specification Completeness:** `inputs/specification.md` must contain:
   - Section 1 (`Overview`), Section 2 (`IO Interface`), Section 3 (`Signal Timing & Behavior Rules`), Section 4 (`Register Description`), Section 5 (`Functional Description`), and Section 6 (`Submodule Architecture & Specification`, covering all 5 submodules `6.1`–`6.5`).
4. **Coding Rules Completeness:** `inputs/rtl_coding_rules.md` must contain all **9 sections** and **`RULE-01` through `RULE-35`** (including the Vivado Built-In RTL Linter compliance table in `RULE-35`) for `PWM_CORE` targeting `XCVU9P-L2FLGA2104E`.
5. **Configuration Lock:** `inputs/run_config.yaml` must parse as valid YAML and align with the top module name (`pwm_core`), default parameters (`N_CH = 8`, `CNT_W = 32`, `CH_ID_W = 3`), clock/reset signals (`clk`, `rst_n`), and all `inputs/design/` and `inputs/fsm/` schematic paths.
