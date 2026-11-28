# SystemVerilog RTL Coding & Synthesis Rules (`PWM_CORE` & VCU118 SoC)

- **Target IP:** `PWM_CORE` (Multi-Channel PWM Generator IP Core)
- **Target FPGA Board / Device:** AMD/Xilinx Virtex UltraScale+ VCU118 (`XCVU9P-L2FLGA2104E`)
- **Reference Standards:**
  - AMD/Xilinx `UG949` — *UltraFast Design Methodology Guide for FPGAs and SoCs* (**Chapter 3: Design Creation with RTL**)
  - AMD/Xilinx `UG901` — *Vivado Design Suite User Guide: Synthesis*
  - IEEE Std 1800-2012 (SystemVerilog)

---

## 1. RTL Design Hierarchy & IP Rules (`UG949` Ch. 3 — Defining a Good RTL Design Hierarchy)

- **RULE-01 (Language Standard & One Module Per File):**
  - All RTL source files must use synthesizable **SystemVerilog (IEEE 1800-2012)** with the `.sv` extension.
  - Each `.sv` file in `05_generate_rtl/` must define exactly one `module`, and the file name must match the module name (e.g., `pwm_command_controller.sv` defines `module pwm_command_controller`).
- **RULE-02 (Purely Structural Top-Level Module):**
  - The top-level module (`pwm_core.sv`, as well as the SoC top module) must only instantiate and wire together child submodules (`pwm_config_decoder`, `pwm_command_controller`, the `pwm_channel` `generate` array, `pwm_status_aggregation`, and `pwm_interrupt_controller`).
  - Do not place combinational glue logic (AND/OR/MUX logic cones) at the top hierarchy level.
- **RULE-03 (Register Module Boundaries for Timing Isolation):**
  - Where protocol timing permits, drive submodule outputs directly from sequential registers (`FDRE`) or keep combinational boundary paths to at most **1 `LUT6` logic level**. This isolates critical timing paths inside individual modules and simplifies placement across VCU118 Super Logic Regions (SLRs).
- **RULE-04 (Behavioral Inference vs. Primitive Instantiation):**
  - Group logic sharing the same control set (`clk`, `rst_n`, `CE`) inside the same module hierarchy (such as `pwm_channel`) so Vivado packs flip-flops densely into CLB slices.
  - Prefer portable behavioral SystemVerilog inference (guided by synthesis attributes) over manual primitive instantiation (`FDRE`, `CARRY8`, `RAMB36E2`, `DSP48E2`). For complex SoC hard blocks or asynchronous FIFOs, use Vivado IP Catalog or **Xilinx Parameterized Macros (`XPM`)**.
- **RULE-05 (Strictly Synthesizable RTL):**
  - RTL modules must never contain `#delay` statements, `initial` blocks, `real` types, dynamic arrays, or simulation-only system tasks (`$display`, `$fatal`, `$finish` belong strictly in `06_verify/tb_*.sv`).

---

## 2. Naming Conventions, Data Types & Width-Safe Literals (`UG901`)

- **RULE-06 (Naming Conventions):**
  - **Modules:** `lowercase_snake_case` prefixed with `pwm_` (e.g., `pwm_config_decoder`, `pwm_command_controller`, `pwm_status_aggregation`, `pwm_interrupt_controller`, `pwm_channel`, `pwm_core`).
  - **Ports, Wires & Registers:** `lowercase_snake_case` matching `inputs/specification.md` and `inputs/PWM.drawio`.
  - **Active-Low Signals:** Suffixed with `_n` (e.g., `rst_n`).
  - **Delayed Edge-Detect Registers:** Suffixed with `_d` (e.g., `cmd_apply_d`, `cmd_start_d`, `cmd_stop_d`).
  - **Parameters, Constants & FSM States:** `UPPER_SNAKE_CASE` (e.g., `N_CH`, `CNT_W`, `CH_ID_W`, `ST_IDLE`, `ST_CH_READY`).
- **RULE-07 (`logic` Data Type Everywhere):**
  - Use `logic` for all module ports (`input logic`, `output logic`) and internal signals. Avoid legacy `reg` and `wire` keywords inside RTL modules.
- **RULE-08 (Width-Safe Literals):**
  - Use unsized fill literals `'0` and `'1` when clearing or filling parameterized vectors (e.g., `irq_status <= '0;`).
  - Use explicitly sized literals (e.g., `1'b0`, `1'b1`, `2'b00`, `2'b01`, `2'b10`) for fixed-width assignments and comparisons. Never assign unsized 32-bit integer literals (`0` or `1`) to single-bit or parameterized-width signals.

---

## 3. Control Signals: Resets & Clock Enables (`UG949` Ch. 3 — Control Signals and Reset Guidelines)

- **RULE-09 (When and Where to Use a Reset — `GSR` vs. Runtime Reset):**
  - AMD/Xilinx FPGAs initialize all sequential primitives to a known state at power-up via the dedicated **Global Set/Reset (`GSR`)** net; never add a reset solely for power-on initialization.
  - **Inside `PWM_CORE`:** All control-path registers (FSMs, `cmd_*_d`, `irq_status`, `active_valid`, `ch_ready`, `ch_running`, `ch_update_pending`), configuration registers (`PEND_*`, `ACT_*`), and runtime counters (`PSC_CNT`, `PERIOD_CNT`, `REPEAT_CNT`) **must** implement synchronous reset (`if (!rst_n)`) to `'0` to satisfy runtime reset-on-the-fly (`VP_004` in `06_verify/vplan.md`).
  - **In Wider SoC Datapaths:** Omit resets on pure streaming datapath pipeline registers, `SRL` shift registers, and `BRAM`/`URAM` memory arrays where runtime reset-to-zero is not required. This reduces reset routing fanout and unlocks `SRLC32E` and `RAMB36E2` inference.
- **RULE-10 (Strictly Synchronous Reset — No Asynchronous Resets):**
  - All sequential blocks requiring a reset must use **synchronous active-low reset** (`always_ff @(posedge clk)` with `if (!rst_n)`).
  - **Never** include `or negedge rst_n` in the sensitivity list. Synchronous resets are mandatory on VCU118 (`XCVU9P`) to:
    1. Allow register absorption into `DSP48E2` and `RAMB36E2` blocks (which physically only have synchronous reset pins).
    2. Enable Vivado to remap synchronous resets from the shared slice `SR` pin to the `LUT6 -> D` datapath when CLB control sets are full.
    3. Prevent `BRAM`, `LUTRAM`, and `SRL` memory corruption caused by asynchronous reset glitches on address/write-enable registers.
- **RULE-11 (Never Mix Reset and Non-Reset Registers in the Same `always_ff` Block — `UG949` Fig. 22–23):**
  - Every register assigned in the `else` branch of an `always_ff` block containing `if (!rst_n)` **must** also be assigned a reset value inside `if (!rst_n)`.
  - Leaving a register unassigned inside `if (!rst_n)` (or commenting out its reset line) forces Vivado to wire `rst_n` into that flip-flop's **Clock Enable (`CE`)** pin so it freezes during reset—increasing reset fanout and creating extra control sets.
  - When a module contains both reset and non-reset registers, split them into **two separate `always_ff @(posedge clk)` blocks**.
- **RULE-12 (Reset Priority Over Clock Enable — `FDRE` Hardware Precedence):**
  - In AMD/Xilinx `FDRE` flip-flops, the hardware Set/Reset (`SR`) pin always overrides the Clock Enable (`CE`) pin.
  - Always code `if (!rst_n)` as the **outermost** condition and `else if (en)` second:
    ```systemverilog
    always_ff @(posedge clk) begin
        if (!rst_n) begin
            reg_q <= '0;
        end else if (en) begin
            reg_q <= next_d;
        end
    end
    ```
  - Never place `if (!rst_n)` inside `if (en)`, which forces reset logic into extra LUTs on the `D` pin.
- **RULE-13 (Consistent Polarity, No Set+Reset Mixing, and Global vs. Local Clear — `UG949` Fig. 26–27):**
  - Keep clock edge (`posedge clk`), reset polarity (`!rst_n`), and enable polarity (`active-high`) uniform across all modules.
  - **Never code both a Set (`1`) and a Reset (`0`) into the same flip-flop:** An UltraScale+ flip-flop primitive has only a single `SR` pin and maps either to `FDRE` (reset to `0`) or `FDSE` (set to `1`), never both.
  - When a register or counter is cleared both by global reset (`!rst_n`) and by an internal synchronous condition (such as `start_accepted` or `psc_cnt == active_div`), code `if (!rst_n)` first and place the internal clear in `else if (...)` (or apply `(* direct_reset = "true" *)` to `rst_n`). This maps `rst_n` to the dedicated `FDRE/R` pin and folds the internal clear into the `LUT6 -> D` datapath.
- **RULE-14 (Clock Enable Fanout & Pushing Critical Control Paths to `D` — `UG949` Fig. 24–25, 28–29):**
  - **Use Clock Enables (`if (en)` without `else`) on Wide Buses:** Use inferred clock enables on multi-bit registers that must hold their value (such as the 32-bit `PEND_*`, `ACT_*`, `PSC_CNT`, `PERIOD_CNT`, and `REPEAT_CNT` registers enabled by `cfg_write_sel[i]`, `active_load`, or `tick_enable`), where 32 flip-flops share one `CE` line across 4 CLB half-slices and save dynamic power.
  - **Close Off `if/else` on 1-Bit / Small Registers:** An incomplete `if` without `else` infers a `CE`. For 1-bit pulses or flags where the inactive state is a known constant (`0` or `1`), always include an explicit `else` branch (e.g., `else pulse_q <= 1'b0;`) to avoid creating low-fanout `CE` control sets (on UltraScale+, default `control_set_opt_threshold = 2`).
  - **Pushing Slow `CE` Logic to the Fast `D` Pin (`extract_enable = "no"`):** Because the intra-slice `LUT6 -> FDRE/D` wire has near-zero delay compared to shared `CE`/`R` slice routing, if a multi-LUT enable cone becomes a timing critical path (`UG949` Fig. 28–29), apply `(* extract_enable = "no" *)` to the target register to move the enable mux to the `D` pin.

---

## 4. Know What You Infer: CLB Logic, MUXes, Adders & Parameter Safety (`UG949` Ch. 3)

- **RULE-15 (Logic-Level Estimation by Input Count):**
  - **$\le 6$ unique inputs:** Maps into **1 `LUT6` (1 logic level)** (e.g., `pwm_config_decoder`, `pwm_command_controller` edge/mask gating, and `pwm_interrupt_controller` status update each use 1 LUT level).
  - **7 to ~20 unique inputs:** Maps into **2 `LUT6` logic levels** in series.
  - **$> 20$ unique inputs:** Requires **$\ge 3$ logic levels**; pipeline across clock cycles if located on a high-frequency timing path.
- **RULE-16 (Wide Intra-Slice Multiplexers — `MUXF7` / `MUXF8`):**
  - Inside a single UltraScale+ CLB slice, dedicated `MUXF7` and `MUXF8` primitives combine `LUT6` outputs with negligible routing delay:
    - **4:1 MUX** = 1 `LUT6` (**1 effective logic level**)
    - **8:1 MUX** = 2 `LUT6`s + 1 `MUXF7` (**1 effective logic level** — ideal for `N_CH = 8` channel multiplexing)
    - **16:1 MUX** = 4 `LUT6`s + 2 `MUXF7`s + 1 `MUXF8` (**1 effective logic level**)
- **RULE-17 (Adders, Counters & Ternary Adders on `CARRY8`):**
  - For additions, subtractions, counters, and magnitude comparators $> 4$ bits, Vivado infers the dedicated **`CARRY8`** fast carry chain (`1 LUT + 1 Carry bit` per bit; `32 LUTs + 4 CARRY8s` for `CNT_W = 32`).
  - **Ternary Addition (`A + B + C`):** Because each `LUT6` has 6 inputs, adding 3 operands (`A + B + C`) in a single expression uses the **exact same LUT and `CARRY8` count** as a 2-input adder (`A + B`), cutting adder LUT resource usage in half.
  - Keep `PWM_CORE` 32-bit counters and comparators in CLB `CARRY8` logic (`(* use_dsp = "no" *)`) so `DSP48E2` slices remain available for SoC compute accelerators.
- **RULE-18 (Overflow-Safe `(CNT_W + 1)` Addition in Configuration Validator — `VP_025`):**
  - When validating `PHASE + WIDTH <= PERIOD` on `CNT_W`-bit unsigned inputs, zero-extend the operands by 1 bit (`CNT_W + 1` bits) so a 32-bit wrap-around overflow cannot falsely pass validation:
    ```systemverilog
    logic [CNT_W:0] phase_plus_width;
    assign phase_plus_width = {1'b0, pending_phase} + {1'b0, pending_width};
    assign cfg_valid = (pending_period > '0) &&
                       (pending_width  <= pending_period) &&
                       (phase_plus_width <= {1'b0, pending_period});
    ```
- **RULE-19 (`N_CH = 1` Safe `$clog2` Guard & Channel ID Range Check — `VP_110`):**
  - Because `$clog2(1) == 0`, always guard `CH_ID_W` with:
    ```systemverilog
    parameter int N_CH    = 8,
    parameter int CH_ID_W = (N_CH > 1) ? $clog2(N_CH) : 1
    ```
  - Always guard channel indexing against non-power-of-two `N_CH` values: `if (cfg_we && (int'(cfg_ch_id) < N_CH))`.

---

## 5. Memory, Shift Register & DSP Coding Rules (`UG949` Ch. 3 — Coding for Optimal Resources)

- **RULE-20 (Memory Resource Selection — Flip-Flops vs. `LUTRAM` vs. `BRAM` vs. `URAM`):**
  - **Parallel Multi-Channel Registers (`PWM_CORE` `PEND_*[0..N_CH-1]` & `ACT_*[0..N_CH-1]`):** Because all `N_CH` channels are read simultaneously every clock cycle and can be updated simultaneously on `cmd_apply`, they must map to **CLB Flip-Flops (`FDRE`)** (`(* ram_style = "registers" *)`), **never** Block RAM (which has only 2 ports).
  - **Small Memories ($< 2\text{ Kb}$ / $\le 64\text{–}256$ deep in SoC):** Map to `SLICEM` **Distributed RAM (`LUTRAM`)** (`(* ram_style = "distributed" *)`).
  - **Medium Memories (`2 Kb` to `36+ Kb` in SoC):** Map to **Block RAM (`RAMB18E2` / `RAMB36E2`)** (`(* ram_style = "block" *)`).
  - **Large Memories ($\ge 288\text{ Kb}$ buffers/caches in SoC):** Map to **UltraRAM (`URAM288`)** (`(* ram_style = "ultra" *)`).
- **RULE-21 (Mandatory Output Pipeline Register on `BRAM` & `URAM` Reads):**
  - Unregistered Block RAM / UltraRAM outputs have a slow clock-to-out delay ($T_{\text{cko}} \approx 1.5\text{–}2.0\text{ ns}$). Always code a synchronous output register stage on `BRAM`/`URAM` read data (using synchronous reset or no reset) so Vivado pulls the register into the hard **`DOA_REG` / `OREG`** inside the RAM silicon ($T_{\text{cko}} \approx 0.4\text{ ns}$).
- **RULE-22 (Shift Registers — `SRL16E` / `SRLC32E`):**
  - **Never put a reset (`if (!rst_n)`) on a multi-stage delay shift register:** A single `SLICEM` `LUT6` can pack one 32-bit shift register (`SRLC32E`) or two 16-bit shift registers (`2 x SRL16E`) only when no reset is coded.
  - Ensure the **final stage** of a multi-bit shift register feeds directly into a sequential flip-flop without intermediate combinational taps so Vivado packs the last stage into the companion CLB **`FDRE`** for fast clock-to-out timing.
- **RULE-23 (`DSP48E2` Coding — `18 x 27` Multiplier with 3 Internal Pipeline Stages):**
  - Signed multiplications up to `18 x 27` bits map into a single VCU118 `DSP48E2` slice.
  - Always code **3 levels of synchronous pipeline registers** around inferred multipliers/MACs (`A/B` input registers, `M` multiplier register, and `P` output/accumulator register) using **synchronous resets only** (`RULE-10`) so Vivado absorbs all three register stages inside the `DSP48E2` silicon.

---

## 6. Sequential, Combinational & FSM Coding Style (`UG949` & `UG901`)

- **RULE-24 (`always_ff` vs. `always_comb` & Single Driver):**
  - Use `always_ff @(posedge clk)` with **non-blocking assignments (`<=`)** exclusively for sequential logic.
  - Use `always_comb` or continuous `assign` with **blocking assignments (`=`)** exclusively for combinational logic.
  - Never drive the same signal from more than one `always_ff`, `always_comb`, or `assign` block.
- **RULE-25 (Zero Inferred Latches):**
  - Assign default values to every combinational output at the very top of `always_comb` before any `if` or `case` statement, and include a `default:` branch in every `case` statement. Inferred latches (`LDCE`) are strictly prohibited.
- **RULE-26 (Finite State Machine `FSM` Coding):**
  - Define states using `typedef enum logic [W-1:0]` and allow Vivado to select optimal encoding via `(* fsm_encoding = "auto" *)`.
  - Always provide a safe `default:` transition in the next-state `case` statement returning to the idle/ready state.

---

## 7. Clocking & Clock Domain Crossing (`CDC`) Rules (`UG949` Ch. 3 — Clocking & CDC Guidelines)

- **RULE-27 (Global Clock Trees Only — Never Divide or Gate Clocks in Fabric):**
  - All clocks must be routed on dedicated UltraScale+ global clock buffers (`BUFG` / `BUFGCE`).
  - **Never** use a counter bit, prescaler output (`tick_enable`), or LUT-gated clock (`clk & en`) as a clock edge (`@(posedge tick_enable)` is forbidden).
  - Inside `PWM_CORE`, `tick_enable` must be used strictly as a synchronous Clock Enable (`CE`) condition inside `always_ff @(posedge clk)`. For full clock-domain power gating at the SoC level, instantiate a dedicated **`BUFGCE`** primitive.
- **RULE-28 (Clock Domain Crossing `CDC` & Reset Synchronization at SoC Boundaries):**
  - **Single-Bit Level Signals:** Synchronize across asynchronous clock domains using a $\ge 2$-stage flip-flop synchronizer annotated with **`(* ASYNC_REG = "TRUE" *)`** so Vivado places the synchronizer flip-flops adjacent inside the same CLB slice.
  - **Single-Bit Pulses:** Do not pass 1-cycle pulses directly across clock domains; use a toggle-handshake synchronizer or `xpm_cdc_pulse`.
  - **Multi-Bit Buses:** Never synchronize multi-bit binary buses with parallel 2-FF synchronizers. Use **Gray-code** pointers, a synchronized **Valid/Ack handshake**, or an asynchronous FIFO (`xpm_fifo_async`).
  - **External Board Reset Synchronization:** Synchronize the external VCU118 board reset pushbutton (`CPU_RESET`, active-high on VCU118) to the target clock domain through a reset bridge so the synchronous active-low `rst_n` assertions and deassertions meet setup/hold timing wrt `posedge clk`, and assert `rst_n = 0` for at least **2 clock cycles** (`VP_001`).

---

## 8. Synthesis Optimization Attributes & Post-Synthesis QoR Rules (`UG949` Ch. 5 — Design Implementation)

- **RULE-29 (Strict Restrictions on `KEEP` and `DONT_TOUCH` Attributes — `UG949` Ch. 5, p. 194):**
  - Use `(* keep = "true" *)` and `(* dont_touch = "true" *)` **only** for temporary debugging and remove them in production RTL, as they block cross-boundary optimization (`opt_design`) and increase area and power.
  - **Never** place `KEEP` or `DONT_TOUCH` on a register capturing a Block RAM or UltraRAM read output—doing so prevents Vivado from merging that register into the internal RAM output register (`DOA_REG` / `OREG`) and can prevent BRAM inference entirely.
  - **Never** place `KEEP` or `DONT_TOUCH` on a submodule boundary driving a 3-state (`inout`) signal, as it prevents `IOBUF` inference at the top level.
- **RULE-30 (`MAX_FANOUT` Usage vs. Manual / Physical Replication — `UG949` Ch. 5, p. 195):**
  - **Never** place `(* max_fanout = N *)` on a top-level module input port or black-box output (synthesis can only replicate an internal driving register, not an external input port).
  - **Never** combine `(* dont_touch = "true" *)` with `(* max_fanout = N *)` on the same register or across a `DONT_TOUCH` hierarchy boundary, or `MAX_FANOUT` will be ignored.
  - Use `MAX_FANOUT` sparingly in RTL: prefer letting Vivado's `place_design` and `phys_opt_design` perform placement-aware physical replication, or manually code dedicated fanout pipeline registers in RTL for critical high-fanout buses (such as shared address/control lines feeding multiple BRAMs or channels).
- **RULE-31 (Eliminate the Top-5 Post-Synthesis Timing Offenders in RTL — `UG949` Ch. 5, p. 200):**
  - Every RTL module must be written to avoid the five primary causes of post-synthesis timing failure identified by `UG949`:
    1. **Unregistered Block RAM outputs** (always include the synchronous `DOA_REG` output stage — `RULE-21`).
    2. **Unregistered `SRL` shift-register outputs** (always terminate the final stage of an `SRL` in a companion CLB `FDRE` flip-flop — `RULE-22`).
    3. **Unregistered or cascaded `DSP48E2` blocks** (always include the 3 internal DSP pipeline registers `A/B`, `M`, `P` — `RULE-23`).
    4. **Excessive combinational logic levels** (keep critical paths to minimal `LUT6` depth via `RULE-03` and `RULE-15`).
    5. **Unbuffered high-fanout nets** (register or replicate high-fanout control/reset/address drivers).
- **RULE-32 (Clock Buffer Topology & Post-Synthesis Methodology Sign-Off — `UG949` Ch. 5, pp. 197–201):**
  - **No Cascaded Clock Buffers:** Never connect `BUFG` primitives in series, and use identical clock buffer types (`BUFG`) on all outputs of an `MMCM`/`PLL` to prevent clock skew and post-placement hold violations.
  - **Stage 06 Verification & Synthesis Sign-Off:** Generated RTL must pass `report_drc` and `report_methodology` with **zero Critical Warnings** (including `SYNTH-6`, `SYNTH-11`, `SYNTH-12`, `SYNTH-13` for RAM/DSP pipelining) and achieve a `report_qor_assessment` score of **$\ge 4$** ("Design will likely meet timing") before proceeding to physical implementation.

---

## 9. SystemVerilog Synthesis Pitfalls & Vivado RTL Linter Rules (`UG901` Ch. 2, 3, 5, 9, 10)

- **RULE-33 (SystemVerilog Language Pitfalls in Vivado Synthesis — `UG901` Ch. 9 & 10):**
  - **No Unsized Integers in `case` Items or Concatenations (`UG901` pp. 248–249):** Always specify the exact bit-width on every `case` branch label (e.g., `2'b00:`, `3'd4:`, never bare `4:`) and never place unsized integer expressions inside concatenations `{...}` (which silently expand to 32 bits).
  - **Explicit `enum` Base Type (`UG901` p. 286):** An `enum` without a data type defaults to a 32-bit signed `int`. Always declare FSM enums with an explicit `logic` width: `typedef enum logic [W-1:0] { ... } state_t;`.
  - **Declare Functions as `automatic` (`UG901` pp. 293–294):** Vivado synthesis treats all functions/tasks as `automatic`, whereas simulators default to `static`. Always declare helper functions as `function automatic` to prevent simulation-vs-synthesis mismatches.
  - **No Loose `$unit` Declarations (`UG901` pp. 282–284):** Never declare parameters, `typedef`s, or functions in the global compilation-unit scope outside a `module` or `package`. Place shared definitions inside a `package` (`import pwm_pkg::*;`).
  - **No `===` or `!==` in Synthesizable RTL (`UG901` p. 20 `INFER-3`, p. 263):** Vivado synthesis converts case-equality `===` / `!==` into logical equality `==` / `!=`, which can mask `'X'`/`'Z'` bugs and cause simulation-vs-synthesis mismatches.
  - **No Mixed `=` and `<=` on Different Bits of the Same Vector (`UG901` p. 248 `ASSIGN-11`):** Never assign one bit of a vector with blocking `=` and another bit of the same vector with non-blocking `<=`.
- **RULE-34 (Advanced Synthesis Attributes for FSMs, Shift Registers, DSPs & IOBs — `UG901` Ch. 3 & 5):**
  - **Safe FSM Recovery (`FSM_SAFE_STATE`, `UG901` p. 59):** For mission/safety-critical state machines (such as motor/servo PWM control), annotate the state register with `(* fsm_safe_state = "reset_state" *)` or `"default_state"` so Vivado synthesizes Hamming/invalid-state recovery logic rather than optimizing away the `default:` branch.
  - **Shift-Register Output Staging (`SRL_STYLE`, `UG901` p. 71):** When inferring static shift registers ($\ge 3$ stages, `shreg_min_size = 3`), use `(* srl_style = "srl_reg" *)` (or `"reg_srl_reg"`) on the last register in the chain so the final stage is placed in a fast CLB `FDRE` flip-flop.
  - **DSP Pre-Adder & Byte-Write BRAM Rules (`UG901` pp. 103, 120–123, 137):**
    - When inferring a `DSP48E2` pre-adder (`a +/- b` before `* c`), use `signed` arithmetic and make the pre-adder result **1 bit wider (`SIZEIN:0`)** so Vivado packs it into the DSP pre-adder.
    - When inferring byte-write-enable Block RAMs in the SoC, column widths must be multiples of **8 or 9 bits** (`8, 9, 16, 18`).
    - When inferring UltraRAM (`URAM288`, fixed `4K x 72`), both ports must share a **single clock**, output resets can only reset to `0`, and simultaneous read/write to the same address in True Dual-Port mode must be avoided.
- **RULE-35 (Mandatory Compliance with Vivado Built-In RTL Linter — `UG901` Ch. 2, Table 1, pp. 18–20):**
  - In **Stage 06 (`06_verify/lint_report.md`)**, all generated `.sv` modules must be checked against (and pass with **0 violations**) Vivado's built-in RTL Linter rules (`synth_design -top <top> -part xcvu9p-flga2104-2L-e -lint`):

| Rule ID | Linter Check Name | Required RTL Prevention Rule |
| :--- | :--- | :--- |
| **`ASSIGN-1`** | Arithmetic overflow | Extend target width (e.g., `CNT_W+1` carry bit on `PHASE + WIDTH`, `RULE-18`). |
| **`ASSIGN-2`** | Operands have mixed signs | Do not mix `signed` and `unsigned` operands in comparisons or arithmetic (`RULE-08`). |
| **`ASSIGN-3`** | Shifter overflow | Ensure shift amount never exceeds the bit-width of the shifted vector. |
| **`ASSIGN-5` / `6`** | Signal bits not set / not used | Every declared internal signal bit must be driven and read (no dead/floating bits). |
| **`ASSIGN-7`** | Multiple assignments in an array | Never drive the same array element from multiple blocks or overlapping loop indices (`RULE-24`). |
| **`ASSIGN-8`** | Comparison of arrays of different sizes | Match vector bit-widths explicitly on both sides of `==`, `!=`, `<`, `<=`, `>`, `>=`. |
| **`ASSIGN-9` / `10`** | IO bits are not set / not used | Drive all output port bits and connect/use all input port bits (or document waivers). |
| **`ASSIGN-11`** | Mixed blocking and non-blocking assign | Never mix `=` and `<=` on the same signal or vector (`RULE-24`, `RULE-33`). |
| **`ASSIGN-12`** | Unconnected inputs on module instances | Connect every input port explicitly by name (`.port(sig)`) on all submodule instances. |
| **`INFER-1`** | Inferred latch (`[Synth 8-327]`) | Assign defaults at the top of `always_comb` and provide `default:` in all `case` blocks (`RULE-25`). |
| **`INFER-2`** | Full case statement | Cover all case branches or provide an explicit `default:` statement (`RULE-25`). |
| **`INFER-3`** | Case equality detection (`===` / `!==`) | Use `==` and `!=` only in synthesizable RTL (`RULE-33`). |
| **`INFER-4`** | Combinational loop detection | Break all feedback loops with a clocked `always_ff @(posedge clk)` register. |
| **`CLOCK-1`** | Module using both clock edges | Use `posedge clk` exclusively across the entire design (`RULE-10`, `RULE-27`). |
| **`RESET-1` / `2`** | Mixed or missing asynchronous resets | Do not use asynchronous resets (`RULE-10`). |
| **`RESET-3`** | Enable contains synchronous reset | Reset **every** register assigned inside an `always_ff` block that contains `if (!rst_n)` (`RULE-11`). |
| **`QOR-1`** | Arithmetic operators not mergeable | Structure chained arithmetic/pipelining cleanly so carry/DSP chains merge (`RULE-17`, `RULE-23`). |


