# Stage 03 Design IR Coverage & Traceability Map (`PWM_CORE`)

- **Project:** Multi-Channel Pulse Width Modulation Generator IP Core (`PWM_CORE`)
- **Top-Level RTL Module:** `pwm_core` (`MOD-00`)
- **Master Design IR:** `03_design_ir/design_ir.json` (`schema_version: 1.0`, `status: DRAFT_PENDING_RECONCILE`)
- **Generated At:** `2026-12-04 16:42 (+07:00)`

---

## 1. Coverage Summary Scorecard

| Source Domain | Source Items | Mapped in Design IR | Coverage | Notes |
| :--- | :---: | :---: | :---: | :--- |
| **Hardware Parameters (`Spec 2.1`)** | `3` | `3` (`N_CH`, `CNT_W`, `CH_ID_W`) | **100%** | Includes `RULE-19` `$clog2` guard for `N_CH = 1` |
| **Top-Level IO Ports (`Spec 2.3–2.4`)** | `24` | `24` (`SIG-TOP-01` .. `SIG-TOP-24`) | **100%** | Mapped across `pwm_core` (`MOD-00`) and `CONN-01`..`CONN-33` |
| **Signal Timing Rules (`Spec 2.5`)** | `7` | `7` | **100%** | Attached to `design_ir.json.timing_rules` and per-signal entries |
| **Registers (`Spec 4.2–4.18`)** | `17` | `17` (`REG-01` .. `REG-17`) | **100%** | `15` in `pwm_channel`, `1` in `pwm_status_aggregation`, `1` in `pwm_interrupt_controller` |
| **Architecture Sheets (`SCH-01`..`SCH-06`)** | `6` | `6` (`MOD-00` .. `MOD-05`) | **100%** | `1:1` mapping to SystemVerilog modules |
| **FSM Sheets (`FSM-00`..`FSM-05`)** | `6` | `6` (`FSM-00` .. `FSM-05`) | **100%** | `34/34` canonical master states/decisions, `105` transitions |
| **WaveDrom Timing JSONs** | `5` | `5` (`FSM-01` .. `FSM-05`) | **100%** | Linked in `fsm_list.json` and `design_ir.json` |
| **Design Constraints (`Spec 5/6`)** | `5` | `5` | **100%** | Captured in `design_ir.json.design_constraints` |
| **RTL Coding Rules (`rtl_coding_rules.md v2.0`)** | `35` | `35` (`RULE-01` .. `RULE-35`) | **100%** | Bound per module (`MOD-00`..`MOD-05`) and Vivado lint profile |

---

## 2. Specification-to-IR Traceability Matrix

| Spec Section | Topic | Draw.io Source(s) | Design IR Entity IDs | Status |
| :--- | :--- | :--- | :--- | :---: |
| **1. Overview** | IP Features & Use Cases | `SCH-01` | `design_ir.project` | **MAPPED** |
| **2.1** | Hardware Parameters (`N_CH`, `CNT_W`, `CH_ID_W`) | `SCH-05`, `run_config.yaml` | `design_ir.parameters` | **MAPPED** |
| **2.3** | Clock & Reset Interface (`clk`, `rst_n`) | `SCH-03` *(implicit in `SCH-01`)* | `SIG-TOP-01`, `SIG-TOP-02`, `CONN-01`, `CONN-02` | **MAPPED** |
| **2.4** | Top-Level IO Port List (`24` ports) | `SCH-01` | `SIG-TOP-01` .. `SIG-TOP-24`, `MOD-00-P01`..`P24` | **MAPPED** |
| **2.5** | Signal Timing & Protocol Rules | `assets/waveform_json/*.json` | `design_ir.timing_rules` (`7` rules) | **MAPPED** |
| **4.1–4.7** | Pending Configuration Registers (`0x0000`–`0x0014`) | `SCH-03` | `REG-01` .. `REG-06` (`MOD-03`) | **MAPPED** |
| **4.8–4.13** | Active Configuration Registers (`0x0018`–`0x002C`) | `SCH-03` | `REG-07` .. `REG-12` (`MOD-03`) | **MAPPED** |
| **4.14–4.16** | Internal Counters (`0x0030`–`0x0038`) | `SCH-03` | `REG-13` .. `REG-15` (`MOD-03`) | **MAPPED** |
| **4.17** | Global Channel Status (`CH_STAT`, `0x003C`) | `SCH-04` | `REG-16` (`MOD-04`) | **MAPPED** |
| **4.18** | Global Interrupt Status (`IRQ_STAT`, `0x0040`) | `SCH-06` | `REG-17` (`MOD-05`) | **MAPPED** |
| **5.1** | Master FSM Overview (`34` states/decisions) | `FSM-00` | `FSM-00` (`52` transitions) | **MAPPED** |
| **5.1.1 & 5.3** | Command & Sync Start/Stop FSM | `FSM-01` | `FSM-01` (`5` states, `2` decisions, `7` transitions) | **MAPPED** |
| **5.1.2 & 5.2** | Config Validation & Shadow Update FSM | `FSM-02` | `FSM-02` (`8` states, `2` decisions, `12` transitions) | **MAPPED** |
| **5.1.3 & 5.5** | Operation Mode & Repeat Control FSM | `FSM-04` | `FSM-04` (`9` states, `2` decisions, `13` transitions) | **MAPPED** |
| **5.1.4 & 5.4** | Waveform & Timer Engine FSM | `FSM-03` | `FSM-03` (`7` states, `1` decision, `12` transitions) | **MAPPED** |
| **5.1.5 & 5.6** | Sticky Interrupt & EOI Controller FSM | `FSM-05` | `FSM-05` (`6` states, `2` decisions, `9` transitions) | **MAPPED** |
| **6.1** | Top Wrapper (`pwm_core`) & Channel (`pwm_channel`) | `SCH-01`, `SCH-03` | `MOD-00`, `MOD-03`, `CONN-01`..`CONN-33` | **MAPPED** |
| **6.2** | Command Controller (`pwm_command_controller`) | `SCH-02` | `MOD-02`, `SIG-NET-02`..`04`, `SIG-INT-03`..`09` | **MAPPED** |
| **6.3** | Status Aggregation (`pwm_status_aggregation`) | `SCH-04` | `MOD-04`, `SIG-NET-05`..`07`, `REG-16` | **MAPPED** |
| **6.4** | Configuration Decoder (`pwm_config_decoder`) | `SCH-05` | `MOD-01`, `SIG-NET-01`, `SIG-INT-01`..`02` | **MAPPED** |
| **6.5** | Interrupt Controller (`pwm_interrupt_controller`) | `SCH-06` | `MOD-05`, `SIG-NET-08`..`09`, `SIG-INT-18`..`19`, `REG-17` | **MAPPED** |

---

## 3. Schematic Sheet-to-Module Coverage (`SCH-01` .. `SCH-06`)

| Sheet ID | Draw.io Sheet | IR Module ID | Target RTL Module | Kind | Instances | Ports | Internal Blocks | Owned Regs | Owned FSMs |
| :--- | :--- | :---: | :--- | :---: | :---: | :---: | :---: | :---: | :---: |
| `SCH-01` | `Block_diagram.xml` | `MOD-00` | `pwm_core` | `structural_top` | `1` | `24` | `5` sub-instances | `0` | `FSM-00` |
| `SCH-05` | `pwm_config_decoder.xml` | `MOD-01` | `pwm_config_decoder` | `combinational` | `1` | `3` | `3` | `0` | `FSM-02` *(write decode)* |
| `SCH-02` | `Command_Controller.xml` | `MOD-02` | `pwm_command_controller` | `sequential` | `1` | `9` | `3` | `0` | `FSM-01` |
| `SCH-03` | `PWM_Channel_Array.xml` | `MOD-03` | `pwm_channel` | `sequential` | `N_CH` | `20` | `10` | `15` (`REG-01`..`15`) | `FSM-01`, `FSM-02`, `FSM-03`, `FSM-04` |
| `SCH-04` | `Status_Aggregation.xml` | `MOD-04` | `pwm_status_aggregation` | `combinational` | `1` | `6` | `1` | `1` (`REG-16`) | — |
| `SCH-06` | `Interrupt_Controller.xml` | `MOD-05` | `pwm_interrupt_controller` | `sequential` | `1` | `8` | `4` | `1` (`REG-17`) | `FSM-05` |

---

## 4. Register-to-Module Coverage (`REG-01` .. `REG-17`)

| IR ID | Offset | Register Name | Group | Scope | Owner Module | Spec Sec | Reset Value |
| :---: | :---: | :--- | :--- | :---: | :--- | :---: | :---: |
| `REG-01` | `0x0000` | `PEND_CTRL[i]` | `pending_config` | `per_channel` | `pwm_channel` (`MOD-03`) | `4.2` | `0x0000_0000` |
| `REG-02` | `0x0004` | `PEND_PERIOD[i]` | `pending_config` | `per_channel` | `pwm_channel` (`MOD-03`) | `4.3` | `0x0000_0000` |
| `REG-03` | `0x0008` | `PEND_WIDTH[i]` | `pending_config` | `per_channel` | `pwm_channel` (`MOD-03`) | `4.4` | `0x0000_0000` |
| `REG-04` | `0x000C` | `PEND_PHASE[i]` | `pending_config` | `per_channel` | `pwm_channel` (`MOD-03`) | `4.5` | `0x0000_0000` |
| `REG-05` | `0x0010` | `PEND_DIV[i]` | `pending_config` | `per_channel` | `pwm_channel` (`MOD-03`) | `4.6` | `0x0000_0000` |
| `REG-06` | `0x0014` | `PEND_REPEAT[i]` | `pending_config` | `per_channel` | `pwm_channel` (`MOD-03`) | `4.7` | `0x0000_0000` |
| `REG-07` | `0x0018` | `ACT_CTRL[i]` | `active_config` | `per_channel` | `pwm_channel` (`MOD-03`) | `4.8` | `0x0000_0000` |
| `REG-08` | `0x001C` | `ACT_PERIOD[i]` | `active_config` | `per_channel` | `pwm_channel` (`MOD-03`) | `4.9` | `0x0000_0000` |
| `REG-09` | `0x0020` | `ACT_WIDTH[i]` | `active_config` | `per_channel` | `pwm_channel` (`MOD-03`) | `4.10` | `0x0000_0000` |
| `REG-10` | `0x0024` | `ACT_PHASE[i]` | `active_config` | `per_channel` | `pwm_channel` (`MOD-03`) | `4.11` | `0x0000_0000` |
| `REG-11` | `0x0028` | `ACT_DIV[i]` | `active_config` | `per_channel` | `pwm_channel` (`MOD-03`) | `4.12` | `0x0000_0000` |
| `REG-12` | `0x002C` | `ACT_REPEAT[i]` | `active_config` | `per_channel` | `pwm_channel` (`MOD-03`) | `4.13` | `0x0000_0000` |
| `REG-13` | `0x0030` | `PSC_CNT[i]` | `counters` | `per_channel` | `pwm_channel` (`MOD-03`) | `4.14` | `0x0000_0000` |
| `REG-14` | `0x0034` | `PERIOD_CNT[i]` | `counters` | `per_channel` | `pwm_channel` (`MOD-03`) | `4.15` | `0x0000_0000` |
| `REG-15` | `0x0038` | `REPEAT_CNT[i]` | `counters` | `per_channel` | `pwm_channel` (`MOD-03`) | `4.16` | `0x0000_0000` |
| `REG-16` | `0x003C` | `CH_STAT` | `global_status` | `global` | `pwm_status_aggregation` (`MOD-04`) | `4.17` | `0x0000_0000` |
| `REG-17` | `0x0040` | `IRQ_STAT` | `global_status` | `global` | `pwm_interrupt_controller` (`MOD-05`) | `4.18` | `0x0000_0000` |

---

## 5. Inter-Module Net Coverage (`SIG-NET-01` .. `SIG-NET-09`)

| Signal ID | Net Name | Width | Driver Instance / Port | Receiver Instance(s) / Port | Connection ID |
| :---: | :--- | :---: | :--- | :--- | :---: |
| `SIG-NET-01` | `cfg_write_sel` | `N_CH` | `u_config_decoder.cfg_write_sel` | `gen_ch[i].u_pwm_channel.cfg_write_sel` | `CONN-05` |
| `SIG-NET-02` | `apply_pulse` | `N_CH` | `u_command_controller.apply_pulse` | `gen_ch[i].u_pwm_channel.apply_pulse` | `CONN-18` |
| `SIG-NET-03` | `start_pulse` | `N_CH` | `u_command_controller.start_pulse` | `gen_ch[i].u_pwm_channel.start_pulse` | `CONN-19` |
| `SIG-NET-04` | `stop_pulse` | `N_CH` | `u_command_controller.stop_pulse` | `gen_ch[i].u_pwm_channel.stop_pulse` | `CONN-20` |
| `SIG-NET-05` | `ready` | `N_CH` | `gen_ch[i].u_pwm_channel.ready` | `u_status_aggregation.ready` | `CONN-22` |
| `SIG-NET-06` | `running` | `N_CH` | `gen_ch[i].u_pwm_channel.running` | `u_status_aggregation.running` | `CONN-23` |
| `SIG-NET-07` | `update_pending` | `N_CH` | `gen_ch[i].u_pwm_channel.update_pending` | `u_status_aggregation.update_pending` | `CONN-24` |
| `SIG-NET-08` | `done_event` | `N_CH` | `gen_ch[i].u_pwm_channel.done_event` | `u_interrupt_controller.done_event` | `CONN-28` |
| `SIG-NET-09` | `config_error_event` | `N_CH` | `gen_ch[i].u_pwm_channel.config_error_event` | `u_interrupt_controller.config_error_event` | `CONN-29` |

---

## 6. Stage 04 Reconciliation Handoff Flags

All `7` cross-source discrepancies/clarifications identified while mapping `02_extract/` into `03_design_ir/` (`REC-HINT-01` .. `REC-HINT-07`) are embedded in `03_design_ir/design_ir.json` and detailed in `03_design_ir/ir_report.md` (Section 5) for formal resolution in Stage 04 (`04_reconcile/`).
