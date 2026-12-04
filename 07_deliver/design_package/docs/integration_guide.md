# `PWM_CORE` v1.6.0 — IP Integration Guide

## 1. Overview

`pwm_core` is a synthesizable, multi-channel Pulse Width Modulation (PWM) generator IP core written in IEEE 1800-2012 SystemVerilog and targeted at AMD/Xilinx Virtex UltraScale+ (VCU118 / `XCVU9P-L2FLGA2104E`).

Key features:
- **Parameterized Multi-Channel Architecture:** Configurable channel count `N_CH` (default `8`, guarded for `N_CH = 1` per `RULE-19`) and timer width `CNT_W` (default `32`).
- **Shadow Double-Buffering:** Pending configuration writes apply atomically at the next `period_boundary` when running, or immediately when idle.
- **Overflow-Safe Configuration Validation (`RULE-18`):** `(CNT_W + 1)`-bit unsigned validation rejects `PERIOD == 0`, `WIDTH > PERIOD`, `PHASE + WIDTH > PERIOD`, and reserved `MODE == 2'b11`.
- **Operating Modes:** Continuous (`2'b00`), One-Shot (`2'b01`), and Burst (`2'b10`, with `repeat == 0` completing in 1 period per `DEC-06`).
- **Synchronous Command & Interrupt Control:** Rising-edge command pulses with stop-over-start priority (`DEC-04`), plus sticky per-channel `done` and `config_error` interrupts with new-event-over-EOI priority.
- **Synchronous Reset-on-the-Fly (`RULE-09`, `RULE-10`):** Single `posedge clk` domain with synchronous active-low `rst_n` clearing all state and counters.

---

## 2. Parameters

| Parameter | Type | Default | Description |
| :--- | :---: | :---: | :--- |
| `N_CH` | `int` | `8` | Number of independent PWM channels (`>= 1`). |
| `CNT_W` | `int` | `32` | Bit-width of prescaler, period, phase, width, and repeat counters. |
| `CH_ID_W` | `int` | `(N_CH > 1) ? $clog2(N_CH) : 1` | Channel select width; automatically guarded for `N_CH = 1`. |

---

## 3. SystemVerilog Instantiation Template

```systemverilog
pwm_core #(
    .N_CH  (8),
    .CNT_W (32)
) u_pwm_core (
    // Clock & Reset (single clock domain, synchronous active-low reset >= 2 cycles)
    .clk               (sys_clk),
    .rst_n             (sys_rst_n),

    // Configuration Interface
    .cfg_we            (cfg_we),
    .cfg_ch_id         (cfg_ch_id),
    .cfg_period        (cfg_period),
    .cfg_width         (cfg_width),
    .cfg_phase         (cfg_phase),
    .cfg_div           (cfg_div),
    .cfg_mode          (cfg_mode),
    .cfg_repeat        (cfg_repeat),
    .cfg_polarity      (cfg_polarity),
    .cfg_idle_level    (cfg_idle_level),

    // Command Interface (rising-edge triggered, masked by cmd_ch_mask)
    .cmd_ch_mask       (cmd_ch_mask),
    .cmd_apply         (cmd_apply),
    .cmd_start         (cmd_start),
    .cmd_stop          (cmd_stop),

    // Interrupt Interface ([N_CH-1:0] = done, [2*N_CH-1:N_CH] = config_error)
    .irq_enable        (irq_enable),
    .irq_eoi           (irq_eoi),
    .irq               (pwm_irq),
    .irq_status        (irq_status),

    // PWM Outputs & Status
    .pwm_out           (pwm_out),
    .ch_ready          (ch_ready),
    .ch_running        (ch_running),
    .ch_update_pending (ch_update_pending)
);
```

---

## 4. Clocking, Reset, and Constraint Guidelines

1. **Clock (`clk`):** Drive from a global clock buffer (`BUFG` / MMCM output). All internal prescaling uses synchronous clock-enable (`tick_enable`) pulses; no divided fabric clocks are generated (`RULE-27`).
2. **Reset (`rst_n`):** Active-low **synchronous** reset. Assert `rst_n = 1'b0` for at least `2` rising edges of `clk` (`RULE-28`). If originating from an external pushbutton or asynchronous source, synchronize `rst_n` through a 2-stage reset bridge (`ASYNC_REG = "TRUE"`) before driving `pwm_core`.
3. **Compilation Order:** Use `rtl/rtl.f` or add all `6` `.sv` files under `rtl/` with SystemVerilog (`-sv` / IEEE 1800-2012) enabled.

---

## 5. Quick Verification Commands

From the `design_package/` directory:

- **Run Vivado RTL Linter (`RULE-35`):**
  ```powershell
  & "C:\AMDDesignTools\2026.2\Vivado\bin\vivado.bat" -mode batch -nojournal -nolog -source scripts/run_vivado_lint.tcl
  ```
- **Run Full XSIM Testbench Suite (6 testbenches):**
  ```powershell
  powershell -ExecutionPolicy Bypass -File scripts/run_xsim.ps1
  ```
- **Run Out-Of-Context (OOC) Synthesis & QoR Reports:**
  ```powershell
  & "C:\AMDDesignTools\2026.2\Vivado\bin\vivado.bat" -mode batch -nojournal -nolog -source scripts/run_vivado_synth.tcl
  ```
