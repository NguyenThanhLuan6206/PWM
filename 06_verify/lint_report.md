# Stage 06 RTL Lint Report (`PWM_CORE`)

- **Project:** Multi-Channel Pulse Width Modulation Generator IP Core (`PWM_CORE` `v1.6.0`)
- **Top-Level Module:** `pwm_core` (`MOD-00`)
- **Linter Tool:** AMD Vivado `v2026.2` (64-bit, SW Build `6713330`) — Built-In RTL Linter (`synth_design -lint`)
- **Lint Script:** `06_verify/scripts/run_vivado_lint.tcl`
- **Target Device (Spec):** AMD/Xilinx Virtex UltraScale+ VCU118 (`xcvu9p-flga2104-2L-e`)
- **Local Execution Part:** `xcku3p-ffva676-1-e` *(UltraScale+ family fallback; local Vivado Standard Edition license does not include `xcvu9p` device files — RTL linter checks are device-independent across UltraScale+)*
- **Coding Rules Baseline:** `inputs/rtl_coding_rules.md` (`v2.0`, `RULE-01`..`RULE-35`)
- **Execution Timestamp:** `2026-12-04 18:34 (+07:00)`
- **Lint Verdict:** **PASS (`0` Violations, `0` Warnings, `0` Critical Warnings, `0` Errors)**

---

## 1. Analyzed RTL Source Files (`6/6`)

| File | Module ID | Module Name | Synthesis Elaboration |
| :--- | :---: | :--- | :---: |
| `05_generate_rtl/rtl/pwm_core.sv` | `MOD-00` | `pwm_core` | **PASS** |
| `05_generate_rtl/rtl/pwm_config_decoder.sv` | `MOD-01` | `pwm_config_decoder` (`N_CH=8`, `CH_ID_W=3`) | **PASS** |
| `05_generate_rtl/rtl/pwm_command_controller.sv` | `MOD-02` | `pwm_command_controller` (`N_CH=8`) | **PASS** |
| `05_generate_rtl/rtl/pwm_channel.sv` | `MOD-03` | `pwm_channel` (`CNT_W=32`) | **PASS** |
| `05_generate_rtl/rtl/pwm_status_aggregation.sv` | `MOD-04` | `pwm_status_aggregation` (`N_CH=8`) | **PASS** |
| `05_generate_rtl/rtl/pwm_interrupt_controller.sv` | `MOD-05` | `pwm_interrupt_controller` (`N_CH=8`) | **PASS** |

---

## 2. Vivado Built-In RTL Linter Summary (`RULE-35`)

Raw Vivado `v2026.2` linter summary:

```text
INFO: [Synth 37-85] Total of 0 linter message(s) generated.
INFO: [Synth 37-45] Linter Run Finished!
19 Infos, 0 Warnings, 0 Critical Warnings and 0 Errors encountered.
synth_design completed successfully
```

### Mandatory `21`-Rule Zero-Violation Matrix (`inputs/run_config.yaml`)

| Rule ID | Description | Violations | Status |
| :--- | :--- | :---: | :---: |
| `ASSIGN-1` | Arithmetic overflow | `0` | **PASS** |
| `ASSIGN-2` | Operands have mixed signs | `0` | **PASS** |
| `ASSIGN-3` | Shifter overflow | `0` | **PASS** |
| `ASSIGN-5` | Signal bits not set | `0` | **PASS** |
| `ASSIGN-6` | Signal bits not used | `0` | **PASS** |
| `ASSIGN-7` | Multiple assignments in an array | `0` | **PASS** |
| `ASSIGN-8` | Comparison of arrays of different sizes | `0` | **PASS** |
| `ASSIGN-9` | IO bits not set | `0` | **PASS** |
| `ASSIGN-10` | IO bits not used | `0` | **PASS** |
| `ASSIGN-11` | Mixed blocking and non-blocking assignments | `0` | **PASS** |
| `ASSIGN-12` | Unconnected inputs on module instances | `0` | **PASS** |
| `INFER-1` | Inferred latch (`[Synth 8-327]`) | `0` | **PASS** |
| `INFER-2` | Full case statement | `0` | **PASS** |
| `INFER-3` | Case equality detection (`===` / `!==`) | `0` | **PASS** |
| `INFER-4` | Combinational loop detection | `0` | **PASS** |
| `CLOCK-1` | Module using both clock edges | `0` | **PASS** |
| `RESET-1` | Mixed asynchronous resets | `0` | **PASS** |
| `RESET-2` | Missing asynchronous resets | `0` | **PASS** |
| `RESET-3` | Enable contains synchronous reset | `0` | **PASS** |
| `QOR-1` | Arithmetic operators not mergeable | `0` | **PASS** |

---

## 3. Reproducibility

Run the Vivado RTL linter directly from the repository root:

```powershell
& "C:\AMDDesignTools\2026.2\Vivado\bin\vivado.bat" -mode batch -nojournal -nolog -source 06_verify/scripts/run_vivado_lint.tcl
```
