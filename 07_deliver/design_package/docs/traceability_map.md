# Stage 05 RTL Traceability Map (`PWM_CORE`)

- **Project:** Multi-Channel Pulse Width Modulation Generator IP Core (`PWM_CORE` `v1.6.0`)
- **Authoritative IR:** `04_reconcile/approved_ir.json` (`APPROVED_FOR_RTL`)
- **RTL Output Directory:** `05_generate_rtl/rtl/`
- **Traceability Coverage:** `6/6` modules, `19/19` internal blocks, `17/17` registers, `6/6` FSMs, `24/24` top-level ports, `9/9` inter-module nets (`100%`)

---

## 1. Module-Level Traceability

| IR ID | RTL File | Module Name | Instance in `pwm_core` | Draw.io Sheet | Spec Section | Applicable Rules |
| :---: | :--- | :--- | :--- | :---: | :---: | :--- |
| `MOD-00` | `05_generate_rtl/rtl/pwm_core.sv` | `pwm_core` | *(top)* | `SCH-01` (`Block_diagram.xml`) | `6.1` | `RULE-01`, `02`, `05`–`08`, `19`, `24`, `27`, `35` |
| `MOD-01` | `05_generate_rtl/rtl/pwm_config_decoder.sv` | `pwm_config_decoder` | `u_config_decoder` | `SCH-05` (`pwm_config_decoder.xml`) | `6.4` | `RULE-01`, `05`–`08`, `15`, `19`, `24`, `25`, `35` |
| `MOD-02` | `05_generate_rtl/rtl/pwm_command_controller.sv` | `pwm_command_controller` | `u_command_controller` | `SCH-02` (`Command_Controller.xml`) | `6.2` | `RULE-01`, `03`, `05`–`11`, `15`, `24`, `27`, `35` |
| `MOD-03` | `05_generate_rtl/rtl/pwm_channel.sv` | `pwm_channel` | `gen_ch[i].u_pwm_channel` | `SCH-03` (`PWM_Channel_Array.xml`) | `6.1` | `RULE-01`, `03`–`15`, `17`, `18`, `20`, `24`–`27`, `33`–`35` |
| `MOD-04` | `05_generate_rtl/rtl/pwm_status_aggregation.sv` | `pwm_status_aggregation` | `u_status_aggregation` | `SCH-04` (`Status_Aggregation.xml`) | `6.3` | `RULE-01`, `05`–`08`, `24`, `25`, `35` |
| `MOD-05` | `05_generate_rtl/rtl/pwm_interrupt_controller.sv` | `pwm_interrupt_controller` | `u_interrupt_controller` | `SCH-06` (`Interrupt_Controller.xml`) | `6.5` | `RULE-01`, `03`, `05`–`11`, `15`, `24`, `27`, `35` |

---

## 2. Internal Block Traceability

| Block ID | RTL File | RTL Construct / Signal Group | Spec Section |
| :---: | :--- | :--- | :---: |
| `MOD-01-BLK-01` | `pwm_config_decoder.sv` | `id_valid = (int'(cfg_ch_id) < N_CH)` | `6.4.3` |
| `MOD-01-BLK-02` | `pwm_config_decoder.sv` | `decode_en = cfg_we && id_valid` | `6.4.3` |
| `MOD-01-BLK-03` | `pwm_config_decoder.sv` | One-hot `cfg_write_sel` with `'0` default | `6.4.3` |
| `MOD-02-BLK-01` | `pwm_command_controller.sv` | `cmd_apply_d`, `cmd_start_d`, `cmd_stop_d` `always_ff` | `6.2.3` |
| `MOD-02-BLK-02` | `pwm_command_controller.sv` | `apply_edge`, `start_edge`, `stop_edge` | `6.2.3` |
| `MOD-02-BLK-03` | `pwm_command_controller.sv` | `start_gated`, `apply_pulse`, `start_pulse`, `stop_pulse` | `6.2.3` |
| `MOD-03-BLK-01` | `pwm_channel.sv` | `pending_*` sequential bank (`cfg_write_sel` CE) | `6.1.3` (1) |
| `MOD-03-BLK-02` | `pwm_channel.sv` | `pending_phase_plus_width`, `period_ok`, `width_ok`, `phase_ok`, `mode_ok`, `cfg_valid` | `6.1.3` (2) |
| `MOD-03-BLK-03` | `pwm_channel.sv` | `config_error_event`, `apply_valid_imm`, `apply_valid_run`, `sync_load`, `active_load`, `update_pending_q` | `6.1.3` (3) |
| `MOD-03-BLK-04` | `pwm_channel.sv` | `active_*` & `active_valid` sequential shadow bank (`active_load` CE) | `6.1.3` (4) |
| `MOD-03-BLK-05` | `pwm_channel.sv` | `ch_state_q` (`ST_IDLE`/`ST_CH_READY`/`ST_RUNNING`), `start_accepted`, `ready`, `running` | `6.1.3` (5) |
| `MOD-03-BLK-06` | `pwm_channel.sv` | `psc_cnt`, `tick_enable` (`RULE-27` synchronous CE) | `6.1.3` (6) |
| `MOD-03-BLK-07` | `pwm_channel.sv` | `period_count`, `active_period_m1`, `period_last`, `period_boundary` | `6.1.3` (7) |
| `MOD-03-BLK-08` | `pwm_channel.sv` | `repeat_cnt`, `repeat_cnt_next`, `burst_last`, `sequence_done`, `done_event` | `6.1.3` (8) |
| `MOD-03-BLK-09` | `pwm_channel.sv` | `active_phase_plus_width`, `pulse_active` (`RULE-18` overflow-safe) | `6.1.3` (9) |
| `MOD-03-BLK-10` | `pwm_channel.sv` | `pwm_out` polarity XOR & `active_idle_level` mux | `6.1.3` (10) |
| `MOD-04-BLK-01` | `pwm_status_aggregation.sv` | Direct `assign` for `ch_ready`, `ch_running`, `ch_update_pending` | `6.3.3` |
| `MOD-05-BLK-01` | `pwm_interrupt_controller.sv` | `event_vector = {config_error_event, done_event}` | `6.5.3` (1) |
| `MOD-05-BLK-02` | `pwm_interrupt_controller.sv` | `irq_status <= (irq_status & ~irq_eoi) | event_vector` | `6.5.3` (2) |
| `MOD-05-BLK-03` | `pwm_interrupt_controller.sv` | `masked_irq = irq_status & irq_enable` | `6.5.3` (3) |
| `MOD-05-BLK-04` | `pwm_interrupt_controller.sv` | `irq = |masked_irq` | `6.5.3` (4) |

---

## 3. Register-to-RTL Traceability (`17/17` Registers)

| Reg ID | Offset | Spec Register | RTL Module | RTL Signal(s) | Reset Value |
| :---: | :---: | :--- | :--- | :--- | :---: |
| `REG-01` | `0x0000` | `PEND_CTRL[i]` | `pwm_channel.sv` | `pending_idle_level`, `pending_polarity`, `pending_mode` | `'0` |
| `REG-02` | `0x0004` | `PEND_PERIOD[i]` | `pwm_channel.sv` | `pending_period` | `'0` |
| `REG-03` | `0x0008` | `PEND_WIDTH[i]` | `pwm_channel.sv` | `pending_width` | `'0` |
| `REG-04` | `0x000C` | `PEND_PHASE[i]` | `pwm_channel.sv` | `pending_phase` | `'0` |
| `REG-05` | `0x0010` | `PEND_DIV[i]` | `pwm_channel.sv` | `pending_div` | `'0` |
| `REG-06` | `0x0014` | `PEND_REPEAT[i]` | `pwm_channel.sv` | `pending_repeat` | `'0` |
| `REG-07` | `0x0018` | `ACT_CTRL[i]` | `pwm_channel.sv` | `active_valid`, `active_idle_level`, `active_polarity`, `active_mode` | `'0` |
| `REG-08` | `0x001C` | `ACT_PERIOD[i]` | `pwm_channel.sv` | `active_period` | `'0` |
| `REG-09` | `0x0020` | `ACT_WIDTH[i]` | `pwm_channel.sv` | `active_width` | `'0` |
| `REG-10` | `0x0024` | `ACT_PHASE[i]` | `pwm_channel.sv` | `active_phase` | `'0` |
| `REG-11` | `0x0028` | `ACT_DIV[i]` | `pwm_channel.sv` | `active_div` | `'0` |
| `REG-12` | `0x002C` | `ACT_REPEAT[i]` | `pwm_channel.sv` | `active_repeat` | `'0` |
| `REG-13` | `0x0030` | `PSC_CNT[i]` | `pwm_channel.sv` | `psc_cnt` | `'0` |
| `REG-14` | `0x0034` | `PERIOD_CNT[i]` | `pwm_channel.sv` | `period_count` | `'0` |
| `REG-15` | `0x0038` | `REPEAT_CNT[i]` | `pwm_channel.sv` | `repeat_cnt` | `'0` |
| `REG-16` | `0x003C` | `CH_STAT` | `pwm_status_aggregation.sv` | `ch_update_pending`, `ch_running`, `ch_ready` | `'0` |
| `REG-17` | `0x0040` | `IRQ_STAT` | `pwm_interrupt_controller.sv` | `irq_status` (`[2*N_CH-1:N_CH]` err, `[N_CH-1:0]` done) | `'0` |

---

## 4. Inter-Module Net Traceability (`pwm_core.sv`)

| Signal ID | Net Name | Width | Driver Instance & Port | Receiver Instance(s) & Port |
| :---: | :--- | :---: | :--- | :--- |
| `SIG-NET-01` | `cfg_write_sel` | `N_CH` | `u_config_decoder.cfg_write_sel` | `gen_ch[i].u_pwm_channel.cfg_write_sel` (`[i]`) |
| `SIG-NET-02` | `apply_pulse` | `N_CH` | `u_command_controller.apply_pulse` | `gen_ch[i].u_pwm_channel.apply_pulse` (`[i]`) |
| `SIG-NET-03` | `start_pulse` | `N_CH` | `u_command_controller.start_pulse` | `gen_ch[i].u_pwm_channel.start_pulse` (`[i]`) |
| `SIG-NET-04` | `stop_pulse` | `N_CH` | `u_command_controller.stop_pulse` | `gen_ch[i].u_pwm_channel.stop_pulse` (`[i]`) |
| `SIG-NET-05` | `ready` | `N_CH` | `gen_ch[i].u_pwm_channel.ready` (`[i]`) | `u_status_aggregation.ready` |
| `SIG-NET-06` | `running` | `N_CH` | `gen_ch[i].u_pwm_channel.running` (`[i]`) | `u_status_aggregation.running` |
| `SIG-NET-07` | `update_pending` | `N_CH` | `gen_ch[i].u_pwm_channel.update_pending` (`[i]`) | `u_status_aggregation.update_pending` |
| `SIG-NET-08` | `done_event` | `N_CH` | `gen_ch[i].u_pwm_channel.done_event` (`[i]`) | `u_interrupt_controller.done_event` |
| `SIG-NET-09` | `config_error_event` | `N_CH` | `gen_ch[i].u_pwm_channel.config_error_event` (`[i]`) | `u_interrupt_controller.config_error_event` |

---

## 5. FSM-to-RTL Traceability (`6/6` FSMs)

| FSM ID | Source Sheet | Reset State (`DEC-08`) | Implementing RTL Module(s) |
| :---: | :--- | :---: | :--- |
| `FSM-00` | `inputs/fsm/fsm.xml` | `ST_IDLE` | `pwm_core.sv` (system integration across `MOD-01`..`MOD-05`) |
| `FSM-01` | `inputs/fsm/cmd_sync_ctrl_fsm.xml` | `ST_CH_READY` | `pwm_command_controller.sv` + `pwm_channel.sv` (`ch_state_q`) |
| `FSM-02` | `inputs/fsm/config_shadow_fsm.xml` | `ST_IDLE` | `pwm_config_decoder.sv` + `pwm_channel.sv` (`MOD-03-BLK-01`..`04`) |
| `FSM-03` | `inputs/fsm/waveform_timer_fsm.xml` | `ST_TMR_INIT` | `pwm_channel.sv` (`MOD-03-BLK-06`, `07`, `09`, `10`) |
| `FSM-04` | `inputs/fsm/mode_repeat_fsm.xml` | `ST_SYNC_START` | `pwm_channel.sv` (`MOD-03-BLK-08`) |
| `FSM-05` | `inputs/fsm/irq_ctrl_fsm.xml` | `ST_IRQ_CLEAR` | `pwm_interrupt_controller.sv` (`MOD-05-BLK-01`..`04`) |
