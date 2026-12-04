# Stage 02 Extraction Report (`PWM_CORE`)

- **Project:** Multi-Channel Pulse Width Modulation Generator IP Core (`PWM_CORE`)
- **Top-Level RTL Module:** `pwm_core`
- **Specification / Schematic Version:** `v1.6` (`run_config.yaml` `schema_version: 1.2`, `project.version: 1.6.0`)
- **Stage 01 Intake Lock:** `01_intake/intake_report.md` (`PASS`, audited `2026-12-04 16:34 (+07:00)`, `16/16` files + `21/21` config paths verified)
- **Extraction Timestamp:** `2026-12-04 16:36 (+07:00)`
- **Stage 02 Verdict:** **PASS** *(All 12 Draw.io sheets, specification sections, and 13 focused shards extracted — Stage 03 `03_design_ir/` UNLOCKED)*

---

## 1. Executive Summary & Generated Artifacts

Stage 02 (`02_extract/`) deterministically parsed the validated Stage 00 sources (`inputs/PWM.drawio`, `12` standalone XML sheets, `inputs/specification.md`, `inputs/run_config.yaml`, and WaveDrom timing JSONs) into structured, machine-readable JSON artifacts ready for Stage 03 (`03_design_ir/`) construction.

| Output Artifact | Size | Contents Summary |
| :--- | :---: | :--- |
| `02_extract/drawio_extract.json` | `195,436 B` | Complete extraction of all `12` Draw.io sheets (`6` architecture + `6` FSM): `624` `mxCell`s, `61` blocks/gates, `159` wires, `61` FSM states, `17` decisions, and `105` transitions. |
| `02_extract/spec_extract.json` | `69,154 B` | Complete extraction of `inputs/specification.md` (`v1.6`): `3` parameters, `24` top-level IO ports, `7` timing rules, `17` registers, `5` sub-FSMs (`34` named states), and `5` submodule specifications. |
| `02_extract/shards/` | `13 shards + index.json` | Focused per-module (`6`), per-FSM (`6`), and register-map (`1`) JSON slices combining schematic + specification + waveform data for low-context downstream LLM processing. |
| `02_extract/extraction_report.md` | *(this file)* | Extraction metrics, master-vs-standalone XML parity verification, shard manifest, and non-blocking parsing notes for Stage 03/04. |

---

## 2. Draw.io Schematic & FSM Extraction Summary

### 2.1 Structural Architecture Sheets (`SCH-01` .. `SCH-06`)

| ID | Sheet / Tab | Target RTL Module | `mxCell`s | Blocks / Gates | Text Labels | Wires / Edges | `PWM.drawio` Parity |
| :--- | :--- | :--- | :---: | :---: | :---: | :---: | :---: |
| `SCH-01` | `Block_diagram` | `pwm_core` | `82` | `12` (`0` gates) | `33` | `35` | **MATCH** |
| `SCH-02` | `Command_Controller` | `pwm_command_controller` | `62` | `15` (`11` gates) | `9` | `30` | **MATCH** |
| `SCH-03` | `PWM_Channel_Array` | `pwm_channel` | `135` | `16` (`0` gates) | `58` | `59` | **MATCH** |
| `SCH-04` | `Status_Aggregation` | `pwm_status_aggregation` | `44` | `3` (`0` gates) | `18` | `18` | **MATCH** |
| `SCH-05` | `pwm_config_decoder` | `pwm_config_decoder` | `25` | `8` (`1` gates) | `8` | `7` | **MATCH** |
| `SCH-06` | `Interrupt_Controller` | `pwm_interrupt_controller` | `26` | `7` (`0` gates) | `7` | `10` | **MATCH** |

### 2.2 Finite State Machine Sheets (`FSM-00` .. `FSM-05`)

| ID | Sheet / Tab | Functional Group | `mxCell`s | States | Decision Nodes | Transitions | `PWM.drawio` Parity |
| :--- | :--- | :--- | :---: | :---: | :---: | :---: | :---: |
| `FSM-00` | `FSM` | Master FSM Overview (5.1) | `112` | `26` | `8` | `52` | **MATCH** |
| `FSM-01` | `cmd_sync_ctrl_fsm` | Command & Sync Start/Stop (5.1.1, 5.3) | `20` | `5` | `2` | `7` | **MATCH** |
| `FSM-02` | `config_shadow_fsm` | Config Validation & Shadow Update (5.1.2, 5.2) | `32` | `8` | `2` | `12` | **MATCH** |
| `FSM-03` | `waveform_timer_fsm` | Waveform & Timer Engine (5.1.4, 5.4) | `29` | `7` | `1` | `12` | **MATCH** |
| `FSM-04` | `mode_repeat_fsm` | Operation Mode & Repeat Control (5.1.3, 5.5) | `33` | `9` | `2` | `13` | **MATCH** |
| `FSM-05` | `irq_ctrl_fsm` | Sticky Interrupt & EOI Controller (5.1.5, 5.6) | `24` | `6` | `2` | `9` | **MATCH** |

- **Master-to-Standalone Parity:** `12/12` sheets match exact `mxCell` counts between `inputs/PWM.drawio` and standalone `inputs/design/*.xml` / `inputs/fsm/*.xml` files.

---

## 3. Specification Extraction Summary (`inputs/specification.md` `v1.6`)

| Category | Extracted Count | Highlights |
| :--- | :---: | :--- |
| **Hardware Parameters** | `3` | `N_CH = 8`, `CNT_W = 32`, `CH_ID_W = 3` (`(N_CH > 1) ? $clog2(N_CH) : 1`) |
| **Top-Level IO Ports** | `24` | `2` clock/reset, `10` `cfg_*`, `4` `cmd_*`, `4` `irq_*`, `4` PWM output/status |
| **Signal Timing Rules** | `7` | Level-based `cfg_we`, rising-edge `cmd_*`, sticky `irq`, set-over-clear `irq_eoi` |
| **Registers** | `17` | `6` Pending (`0x0000–0x0014`), `6` Active (`0x0018–0x002C`), `3` Counters (`0x0030–0x0038`), `2` Global Status (`0x003C–0x0040`) |
| **Master FSM State Definitions** | `34` | Grouped across `5` functional groups (`5.1.1`–`5.1.5`) |
| **Sub-FSM Specs & Waveforms** | `5` | All `5` sub-FSMs linked with PNGs and WaveDrom JSONs (`assets/waveform_json/*.json`) |
| **Submodule Specifications** | `5` | `pwm_channel`/`pwm_core`, `pwm_command_controller`, `pwm_status_aggregation`, `pwm_config_decoder`, `pwm_interrupt_controller` |
| **Design Constraints** | `5` | Timing legality (`PERIOD > 0`, `WIDTH <= PERIOD`, `PHASE + WIDTH <= PERIOD`), stop-over-start priority, safe idle level |

---

## 4. Focused Shards Inventory (`02_extract/shards/`)

To keep downstream LLM context concise and deterministic during Stage 03 (`03_design_ir/`) and Stage 04 (`04_reconcile/`), the monolithic extractions are partitioned into `13` focused JSON shards plus `index.json`:

| Shard File | Category | Target | Size | Description |
| :--- | :---: | :--- | :---: | :--- |
| `02_extract/shards/mod_pwm_core.json` | `module` | `pwm_core` | `45,645 B` | Top-level structural wrapper: Block_diagram schematic, top IO ports, parameters, hierarchy, and timing rules |
| `02_extract/shards/mod_pwm_config_decoder.json` | `module` | `pwm_config_decoder` | `11,038 B` | pwm_config_decoder: Draw.io schematic (SCH-05) + Spec 6.4 + 0 related register(s) |
| `02_extract/shards/mod_pwm_command_controller.json` | `module` | `pwm_command_controller` | `22,215 B` | pwm_command_controller: Draw.io schematic (SCH-02) + Spec 6.2 + 0 related register(s) |
| `02_extract/shards/mod_pwm_channel.json` | `module` | `pwm_channel` | `69,729 B` | pwm_channel: Draw.io schematic (SCH-03) + Spec 6.1 + 15 related register(s) |
| `02_extract/shards/mod_pwm_status_aggregation.json` | `module` | `pwm_status_aggregation` | `16,365 B` | pwm_status_aggregation: Draw.io schematic (SCH-04) + Spec 6.3 + 1 related register(s) |
| `02_extract/shards/mod_pwm_interrupt_controller.json` | `module` | `pwm_interrupt_controller` | `14,763 B` | pwm_interrupt_controller: Draw.io schematic (SCH-06) + Spec 6.5 + 1 related register(s) |
| `02_extract/shards/fsm_master.json` | `fsm` | `FSM` | `26,369 B` | FSM (FSM-00): 26 states, 8 decisions, 52 transitions |
| `02_extract/shards/fsm_cmd_sync_ctrl.json` | `fsm` | `cmd_sync_ctrl_fsm` | `7,165 B` | cmd_sync_ctrl_fsm (FSM-01): 5 states, 2 decisions, 7 transitions |
| `02_extract/shards/fsm_config_shadow.json` | `fsm` | `config_shadow_fsm` | `9,696 B` | config_shadow_fsm (FSM-02): 8 states, 2 decisions, 12 transitions |
| `02_extract/shards/fsm_waveform_timer.json` | `fsm` | `waveform_timer_fsm` | `9,064 B` | waveform_timer_fsm (FSM-03): 7 states, 1 decisions, 12 transitions |
| `02_extract/shards/fsm_mode_repeat.json` | `fsm` | `mode_repeat_fsm` | `9,080 B` | mode_repeat_fsm (FSM-04): 9 states, 2 decisions, 13 transitions |
| `02_extract/shards/fsm_irq_ctrl.json` | `fsm` | `irq_ctrl_fsm` | `7,753 B` | irq_ctrl_fsm (FSM-05): 6 states, 2 decisions, 9 transitions |
| `02_extract/shards/spec_registers.json` | `registers` | `PWM_CORE_REGISTERS` | `17,956 B` | All 17 registers (0x0000–0x0040), signal timing rules, and design constraints |

---

## 5. Parsing Warnings & Notes for Stage 03 / Stage 04

No blocking extraction errors occurred. The following non-blocking observations are recorded for Stage 03 (`03_design_ir/`) and Stage 04 (`04_reconcile/`):

- **[SCH-01 / `Block_diagram`]:** 32 wire(s) have neither explicit source nor target mxCell ID (point-based routing).
- **[SCH-01 / `Block_diagram`]:** Standalone XML uses default internal diagram tab name "Trang-1" instead of "Block_diagram".
- **[SCH-02 / `Command_Controller`]:** Standalone XML uses default internal diagram tab name "Page-1" instead of "Command_Controller".
- **[SCH-03 / `PWM_Channel_Array`]:** 33 wire(s) have neither explicit source nor target mxCell ID (point-based routing).
- **[SCH-03 / `PWM_Channel_Array`]:** Standalone XML uses default internal diagram tab name "Page-1" instead of "PWM_Channel_Array".
- **[SCH-04 / `Status_Aggregation`]:** Standalone XML uses default internal diagram tab name "Page-1" instead of "Status_Aggregation".
- **[SCH-05 / `pwm_config_decoder`]:** Standalone XML uses default internal diagram tab name "Page-1" instead of "pwm_config_decoder".
- **[SCH-06 / `Interrupt_Controller`]:** 3 wire(s) have neither explicit source nor target mxCell ID (point-based routing).
- **[SCH-06 / `Interrupt_Controller`]:** Standalone XML uses default internal diagram tab name "Trang-1" instead of "Interrupt_Controller".
- **[FSM-00 / `FSM`]:** Standalone XML uses default internal diagram tab name "Page-1" instead of "FSM".
- **[FSM-01 / `cmd_sync_ctrl_fsm`]:** Standalone XML uses default internal diagram tab name "Page-1" instead of "cmd_sync_ctrl_fsm".
- **[FSM-02 / `config_shadow_fsm`]:** Standalone XML uses default internal diagram tab name "Page-1" instead of "config_shadow_fsm".
- **[FSM-03 / `waveform_timer_fsm`]:** Standalone XML uses default internal diagram tab name "Page-1" instead of "waveform_timer_fsm".
- **[FSM-04 / `mode_repeat_fsm`]:** Standalone XML uses default internal diagram tab name "Page-1" instead of "mode_repeat_fsm".
- **[FSM-05 / `irq_ctrl_fsm`]:** Standalone XML uses default internal diagram tab name "Page-1" instead of "irq_ctrl_fsm".
- **[Specification]:** Specification Section 2 skips numbering 2.2 (jumps from 2.1 Hardware Parameters directly to 2.3 Clock & Reset Interface); purely editorial.
- **[Specification]:** Section 6.1 covers both the purely structural top wrapper (pwm_core) and per-channel logic (pwm_channel).

> **Next Step:** Proceed to Stage 03 (`03_design_ir/`) to synthesize `design_ir.json`, `module_list.json`, `signal_list.json`, `fsm_list.json`, `coverage_map.md`, and `ir_report.md` from these extracted artifacts.
