# Stage 06 Functional Simulation Report (`PWM_CORE`)

- **Project:** Multi-Channel Pulse Width Modulation Generator IP Core (`PWM_CORE` `v1.6.0`)
- **Simulator:** AMD Vivado Simulator (`xvlog` / `xelab` / `xsim` `v2026.2`, 64-bit)
- **Simulation Runner:** `06_verify/scripts/run_xsim.ps1`
- **Testbench Directory:** `06_verify/tb/` *(all 6 unit & top-level testbenches)*
- **Waveform Directory:** `06_verify/sim_waveform/` *(6 `.vcd` waveform dumps)*
- **Execution Timestamp:** `2026-12-04 18:36 (+07:00)`
- **Simulation Verdict:** **PASS (`6/6` Testbenches Passed, `0` Failures)**

---

## 1. Testbench Hygiene & Placement Fix

Two pre-existing unit testbenches (`tb_pwm_config_decoder.sv` and `tb_pwm_interrupt_controller.sv`) had been placed directly in `06_verify/` rather than a dedicated `06_verify/tb/` subdirectory. Both files were:
1. Relocated into `06_verify/tb/` alongside the newly generated unit and full-chip testbenches.
2. Harmonized with explicit `parameter int` / `localparam int` and `logic` types (`DEC-09`, `RULE-07`).
3. Instrumented with `$dumpfile` / `$dumpvars` on the default `N_CH = 8` instance to export VCD waveforms into `06_verify/sim_waveform/`.

---

## 2. Simulation Results Summary

| Testbench | Target Module | Parameter Sweeps / Scope | Checks / Vectors | Sim Time | Waveform Artifact | Status |
| :--- | :--- | :--- | :--- | :---: | :--- | :---: |
| `06_verify/tb/tb_pwm_config_decoder.sv` | `pwm_config_decoder` (`MOD-01`) | `N_CH` ∈ `{1, 2, 3, 4, 6, 8, 16, 32}` (exhaustive `cfg_we` × `cfg_ch_id`, out-of-range ID guard) | `152` exhaustive vectors | `640 ns` | `06_verify/sim_waveform/tb_pwm_config_decoder.vcd` (`1,940 B`) | **PASS** |
| `06_verify/tb/tb_pwm_command_controller.sv` | `pwm_command_controller` (`MOD-02`) | `N_CH = 8`: rising-edge detection, held-high suppression, stop-over-start priority, `cmd_ch_mask` gating, sync reset | `13/13` directed checks | `126 ns` | `06_verify/sim_waveform/tb_pwm_command_controller.vcd` (`2,755 B`) | **PASS** |
| `06_verify/tb/tb_pwm_status_aggregation.sv` | `pwm_status_aggregation` (`MOD-04`) | `N_CH` ∈ `{1, 4, 8, 16, 32}` (all-0, all-1, and 200 random vectors per width) | `1,010` vectors (`202` × `5`) | `1,010 ns` | `06_verify/sim_waveform/tb_pwm_status_aggregation.vcd` (`29,038 B`) | **PASS** |
| `06_verify/tb/tb_pwm_interrupt_controller.sv` | `pwm_interrupt_controller` (`MOD-05`) | `N_CH` ∈ `{1, 2, 3, 4, 6, 8, 16, 32}` (directed, exhaustive 32-combo per bit, 1,000 random cycles per config) | `17,352` cycles (`4,352` exhaustive + `8,000` random + directed) | `56,243 ns` | `06_verify/sim_waveform/tb_pwm_interrupt_controller.vcd` (`529,144 B`) | **PASS** |
| `06_verify/tb/tb_pwm_channel.sv` | `pwm_channel` (`MOD-03`) | `CNT_W = 32`: reset-on-the-fly, validator (`PERIOD=0`, `WIDTH>PERIOD`, `PHASE+WIDTH>PERIOD`, 32-bit overflow trap `0xFFFF_FFFF+2`, `MODE=2'b11`), Continuous, shadow update at `period_boundary`, `update_pending` clear on stop, One-Shot + prescaler `DIV=1`, Burst `repeat=3` & `repeat=0` (`DEC-06`), polarity & idle level | `94/94` cycle-accurate checks | `971 ns` | `06_verify/sim_waveform/tb_pwm_channel.vcd` (`14,509 B`) | **PASS** |
| `06_verify/tb/tb_pwm_core.sv` | `pwm_core` (`MOD-00` full chip) | `N_CH = 8`, `CNT_W = 32`: multi-channel config (`CH0` Continuous, `CH1` One-Shot, `CH2` Burst×2, `CH3` invalid), simultaneous start, `config_error_event` & `done_event` sticky IRQs + EOI, shadow update while running, stop-over-start priority, runtime reset-on-the-fly | `30/30` full-chip checks | `361 ns` | `06_verify/sim_waveform/tb_pwm_core.vcd` (`34,729 B`) | **PASS** |

---

## 3. Reproducibility

Run the complete simulation suite from the repository root:

```powershell
powershell -ExecutionPolicy Bypass -File 06_verify/scripts/run_xsim.ps1
```
