# PWM IP Core (`PWM_CORE`) — Design Specification

---

## 1. Overview

### 1.1 Introduction
`PWM_CORE` is a multi-channel Pulse Width Modulation (PWM) generator IP core with configurable **Frequency**, **Duty Cycle**, and **Phase**. Each channel can operate independently or be started/updated/stopped synchronously across multiple channels via a bitmask command interface.

Key PWM timing definitions:
- **Period ($T$):** Time required to complete one full PWM cycle (`cfg_period` timer ticks).
- **Width ($W$):** Duration within each Period where the PWM signal is in the Active state (`cfg_width` timer ticks).
- **Frequency ($f$):** Number of PWM cycles per second, $f = 1 / T$.
- **Duty Cycle:** Ratio of Active time within a Period, $\text{Duty} = (\text{Width} / \text{Period}) \times 100\%$.
- **Phase:** Delay in timer ticks from the start of a Period until the Active pulse begins (`cfg_phase` timer ticks).

#### Target Use Cases

| Application | Purpose | Example Configuration |
| :--- | :--- | :--- |
| **Camera** | Synchronize 4 Cameras via External Trigger | `30 Hz`, Pulse Width `100 µs` |
| **DC Motor** | Speed control via Motor Driver | `20 kHz`, Duty `30%` |
| **Servo** | Position control via Pulse Width | `50 Hz`, Pulse Width `1.5 ms` |
| **LED** | Brightness dimming control | `1 kHz`, Duty `50%` |
| **Buzzer** | Tone generation at target frequency | `2 kHz`, Duty `50%` |

### 1.2 Features
- **Multi-Channel Architecture:** Parameterizable number of independent PWM channels (`N_CH`, default `8`) with dedicated per-channel prescaler, counter, phase/width comparator, and repeat counter.
- **Configurable Timing Width:** Parameterizable counter and timing configuration bit-width (`CNT_W`, default `32`).
- **Independent Frequency, Duty Cycle, and Phase:**
  - Per-channel clock prescaler dividing `clk` by `DIV + 1`.
  - Programmable Period (`cfg_period`), Active Pulse Width (`cfg_width`), and Phase Delay (`cfg_phase`).
- **Three Operation Modes (`cfg_mode`):**
  - **Continuous Mode (`2'b00`):** Generates PWM cycles continuously until stopped.
  - **One-Shot Mode (`2'b01`):** Generates exactly one PWM period, then stops automatically and asserts the Channel Done interrupt.
  - **Burst Mode (`2'b10`):** Generates `cfg_repeat` PWM periods, then stops automatically and asserts the Channel Done interrupt.
- **Configurable Output Polarity & Idle Level:**
  - Supports Active-High (`cfg_polarity = 0`) and Active-Low (`cfg_polarity = 1`) output polarity.
  - Programmable safe output level (`cfg_idle_level`) when a channel is inactive/stopped.
- **Glitch-Free Shadow Update (`Pending` → `Active` Configuration):**
  - Writing via `cfg_*` updates the channel's Pending Configuration without disturbing current PWM generation.
  - Issuing `cmd_apply` validates the Pending Configuration and updates the Active Configuration immediately if `IDLE`, or synchronously at the next Period Boundary if `RUNNING`.
- **Hardware Configuration Validation:**
  - Automatically checks `PERIOD > 0`, `WIDTH <= PERIOD`, and `PHASE + WIDTH <= PERIOD` on `cmd_apply`.
  - Rejects invalid configurations and asserts a per-channel Configuration Error interrupt flag.
- **Synchronous Multi-Channel Command Control:**
  - Rising-edge triggered `cmd_apply`, `cmd_start`, and `cmd_stop` commands qualified by `cmd_ch_mask[N_CH-1:0]` enable simultaneous multi-channel start, update, and stop operations.
  - Deterministic priority: `cmd_stop` overrides `cmd_start` if both occur simultaneously for the same channel.
- **Sticky Interrupt Controller with EOI:**
  - Per-channel sticky status flags for **Channel Done** (`irq_status[N_CH-1:0]`) and **Configuration Error** (`irq_status[2*N_CH-1:N_CH]`).
  - Per-event interrupt enable (`irq_enable`) and End-of-Interrupt clear mask (`irq_eoi`) with new-event priority on simultaneous set/clear.

### 1.3 Block Diagram
The top-level block diagram of `PWM_CORE` is shown below:

![PWM Top-Level Block Diagram](../assets/diagrams/block_diagram.png)

---

## 2. IO Interface

### 2.1 Hardware Parameters
Parameters define the hardware structure at IP instantiation time and do not change during runtime.

| Parameter | Default | Description |
| :--- | :---: | :--- |
| `N_CH` | `8` | Number of PWM channels instantiated in the IP. |
| `CNT_W` | `32` | Bit-width of the timer counters and timing configuration signals. |
| `CH_ID_W` | `3` | Bit-width required to select a channel, derived from `N_CH` ($\max(1, \lceil\log_2(\text{N\_CH})\rceil)$). |

### 2.2 Interface Overview
`PWM_CORE` groups its signals into four functional interfaces:
1. **Clock & Reset Interface (`clk`, `rst_n`):** Synchronous rising-edge clock and active-low reset.
2. **Configuration Interface (`cfg_*`):** Sets up operating parameters (Frequency, Duty Cycle, Phase, Divider, Mode, Repeat, Polarity, Idle Level) into the selected channel's **Pending Configuration** when `cfg_we` is HIGH. Writing a configuration does not automatically start PWM or alter current outputs.
3. **Command Interface (`cmd_*`):** Instructs `PWM_CORE` when to perform actions (`cmd_apply`, `cmd_start`, `cmd_stop`) across the channels selected by `cmd_ch_mask`.
4. **Status, Output & Interrupt Interface (`pwm_out`, `ch_*`, `irq_*`):** Reports real-time channel readiness (`ch_ready`), activity (`ch_running`), pending shadow updates (`ch_update_pending`), modulated outputs (`pwm_out`), and sticky interrupt requests (`irq`, `irq_status`).

### 2.3 Clock & Reset Interface

| Signal | Direction | Width | Description |
| :--- | :---: | :---: | :--- |
| `clk` | Input | `1` | Primary IP clock. All sequential logic operates on the rising edge of `clk`. |
| `rst_n` | Input | `1` | Active-low reset. When `LOW`, resets all channels, configurations, and status flags. |

### 2.4 Configuration Interface (`cfg_*`)

| Signal | Direction | Width | Description |
| :--- | :---: | :---: | :--- |
| `cfg_we` | Input | `1` | Configuration write enable. When `HIGH` at the rising edge of `clk`, writes `cfg_*` into the Pending Configuration of channel `cfg_ch_id`. |
| `cfg_ch_id` | Input | `CH_ID_W` | Selects the target channel to configure (`0` to `N_CH-1`). |
| `cfg_period` | Input | `CNT_W` | Number of timer ticks in one PWM Period (determines Frequency). |
| `cfg_width` | Input | `CNT_W` | Number of timer ticks the output stays at the Active level (determines Duty Cycle). |
| `cfg_phase` | Input | `CNT_W` | Number of timer ticks to delay the Active pulse from the beginning of the Period. |
| `cfg_div` | Input | `CNT_W` | Clock division factor; timer tick rate is divided by `cfg_div + 1`. |
| `cfg_mode` | Input | `2` | Operation mode selection: `2'b00` = Continuous, `2'b01` = One-shot, `2'b10` = Burst. |
| `cfg_repeat` | Input | `CNT_W` | Number of PWM Periods to generate in Burst Mode (`cfg_mode == 2'b10`). |
| `cfg_polarity` | Input | `1` | Output active polarity: `0` = Active-high, `1` = Active-low. |
| `cfg_idle_level` | Input | `1` | Output logic level driven on `pwm_out` when the channel is inactive (`IDLE` / `STOP`). |

### 2.5 Command Interface (`cmd_*`)

| Signal | Direction | Width | Description |
| :--- | :---: | :---: | :--- |
| `cmd_ch_mask` | Input | `N_CH` | Channel selection bitmask for commands; bit `i` targets Channel `i`. |
| `cmd_apply` | Input | `1` | Validates and transfers Pending Configuration to Active Configuration for masked channels. If a channel is `RUNNING`, the transfer waits until the Period Boundary. |
| `cmd_start` | Input | `1` | Starts PWM generation on masked channels that have a valid Active Configuration. |
| `cmd_stop` | Input | `1` | Immediately stops masked channels and returns their `pwm_out` to `cfg_idle_level`. |

### 2.6 Interrupt Interface (`irq_*`)

| Signal | Direction | Width | Description |
| :--- | :---: | :---: | :--- |
| `irq_enable` | Input | `2*N_CH` | Interrupt enable mask selecting which events can assert `irq`. |
| `irq_eoi` | Input | `2*N_CH` | End-of-Interrupt clear mask; a `HIGH` bit at the rising edge of `clk` clears the corresponding pending status bit. |
| `irq` | Output | `1` | Global interrupt output; held `HIGH` whenever any enabled event is pending (`|(irq_status & irq_enable)`). |
| `irq_status` | Output | `2*N_CH` | Sticky interrupt status vector recording Channel Done and Configuration Error events. |

#### Interrupt Status Bit Mapping (`irq_status`, `irq_enable`, `irq_eoi`)

| Bit Range | Event Meaning | Description |
| :---: | :--- | :--- |
| `[N_CH-1:0]` | **Channel Done** | Bit `i` is set when Channel `i` finishes One-shot (`1` period) or Burst (`REPEAT` periods) generation. |
| `[2*N_CH-1:N_CH]` | **Configuration Error** | Bit `N_CH + i` is set when `cmd_apply` is issued for Channel `i` with an invalid Pending Configuration. |

### 2.7 PWM Output & Status Interface

| Signal | Direction | Width | Description |
| :--- | :---: | :---: | :--- |
| `pwm_out` | Output | `N_CH` | Modulated PWM output signals for channels `[N_CH-1:0]`. |
| `ch_ready` | Output | `N_CH` | Bit `i` is `1` when Channel `i` holds a valid Active Configuration, is currently `IDLE`, and is ready to accept `cmd_start`. |
| `ch_running` | Output | `N_CH` | Bit `i` is `1` when Channel `i` is actively generating PWM waveforms. |
| `ch_update_pending` | Output | `N_CH` | Bit `i` is `1` when Channel `i` has an accepted `cmd_apply` request waiting for the current Period Boundary to take effect. |

### 2.8 Signal Timing & Behavior Rules

| Signal Group | Protocol Behavior |
| :--- | :--- |
| `cfg_we` | **Level-based:** Every rising edge of `clk` with `cfg_we == 1` performs a Configuration Write into channel `cfg_ch_id`. |
| `cfg_*` | **Synchronous Data:** Must be stable at the rising edge of `clk` when `cfg_we == 1`. May change on the next cycle to configure another channel. |
| `cmd_start`, `cmd_stop`, `cmd_apply` | **Rising-edge triggered:** Command executes only on a `LOW -> HIGH` (`0 -> 1`) transition sampled at the rising edge of `clk`. Holding the signal `HIGH` across multiple cycles does not repeat the command. |
| `cmd_ch_mask` | **Synchronous Data:** Must be stable at the rising edge of `clk` when a command rising edge occurs. |
| `ch_ready`, `ch_running`, `ch_update_pending` | **Status Level:** Continuously reflects the real-time state of each channel. |
| `irq` | **Sticky Pending Level:** Held `HIGH` as long as at least one bit in `(irq_status & irq_enable)` remains `1`. |
| `irq_eoi` | **Clear Mask:** Any bit `HIGH` at the rising edge of `clk` clears the corresponding bit in `irq_status`. If a hardware event and `irq_eoi` occur on the same clock edge for the same bit, the **new hardware event takes priority** (status bit remains `1`). |

---

## 3. Register Description

`PWM_CORE` maintains internal per-channel configuration registers (**Pending** and **Active/Shadow** banks), per-channel runtime counters, and global status/interrupt registers. When integrated with an external bus wrapper, these registers map directly to the configuration, command, and status ports.

### 3.1 Internal Register Summary Table (Per Channel `i = 0 .. N_CH-1` & Global)

| Register Group / Name | Acronym | Width | Access | Reset Value | Description |
| :--- | :--- | :---: | :---: | :---: | :--- |
| **Pending Configuration Bank (Per Channel `i`)** | | | | | |
| Pending Period Register | `PEND_PERIOD[i]` | `CNT_W` | RW (`cfg_we`) | `0` | Buffered period value written via `cfg_period` |
| Pending Width Register | `PEND_WIDTH[i]` | `CNT_W` | RW (`cfg_we`) | `0` | Buffered active width value written via `cfg_width` |
| Pending Phase Register | `PEND_PHASE[i]` | `CNT_W` | RW (`cfg_we`) | `0` | Buffered phase delay value written via `cfg_phase` |
| Pending Divider Register | `PEND_DIV[i]` | `CNT_W` | RW (`cfg_we`) | `0` | Buffered clock divider value written via `cfg_div` |
| Pending Repeat Register | `PEND_REPEAT[i]` | `CNT_W` | RW (`cfg_we`) | `0` | Buffered burst repeat count written via `cfg_repeat` |
| Pending Control Register | `PEND_CTRL[i]` | `4` | RW (`cfg_we`) | `4'h0` | Buffered `{idle_level, polarity, mode[1:0]}` |
| **Active (Shadow) Configuration Bank (Per Channel `i`)** | | | | | |
| Active Period Register | `ACT_PERIOD[i]` | `CNT_W` | Shadow | `0` | Working period value loaded on `cmd_apply` |
| Active Width Register | `ACT_WIDTH[i]` | `CNT_W` | Shadow | `0` | Working pulse width value loaded on `cmd_apply` |
| Active Phase Register | `ACT_PHASE[i]` | `CNT_W` | Shadow | `0` | Working phase offset loaded on `cmd_apply` |
| Active Divider Register | `ACT_DIV[i]` | `CNT_W` | Shadow | `0` | Working clock divider loaded on `cmd_apply` |
| Active Repeat Register | `ACT_REPEAT[i]` | `CNT_W` | Shadow | `0` | Working burst repeat count loaded on `cmd_apply` |
| Active Control Register | `ACT_CTRL[i]` | `5` | Shadow | `5'h0` | Working `{cfg_valid, idle_level, polarity, mode[1:0]}` |
| **Runtime Counters & Status Registers** | | | | | |
| Prescaler Counter | `PSC_CNT[i]` | `CNT_W` | Internal RO | `0` | Per-channel clock divider counter (`0 .. ACT_DIV[i]`) |
| Period Tick Counter | `PERIOD_CNT[i]` | `CNT_W` | Internal RO | `0` | Per-channel PWM period tick counter (`0 .. ACT_PERIOD[i]-1`) |
| Burst Repeat Counter | `REPEAT_CNT[i]` | `CNT_W` | Internal RO | `0` | Completed period counter in Burst Mode |
| Channel Status Flags | `CH_STAT` | `3*N_CH` | RO (`ch_*`) | `0` | `{ch_update_pending, ch_running, ch_ready}` |
| Interrupt Status Register | `IRQ_STAT` | `2*N_CH` | Sticky / EOI | `0` | `{cfg_err_status[N_CH-1:0], ch_done_status[N_CH-1:0]}` |

### 3.2 `PEND_CTRL[i]` & `ACT_CTRL[i]` — Channel Control Fields

| Bits | Field Name | Access | Reset | Description |
| :---: | :--- | :---: | :---: | :--- |
| `[4]` | `CFG_VALID` | Internal | `1'b0` | (`ACT_CTRL` only) Set to `1` when a valid configuration has been applied to Channel `i`. |
| `[3]` | `IDLE_LEVEL` | RW | `1'b0` | Output logic level on `pwm_out[i]` when Channel `i` is not running (`cfg_idle_level`). |
| `[2]` | `POLARITY` | RW | `1'b0` | Output polarity (`0`: Active-high, `1`: Active-low). |
| `[1:0]` | `MODE` | RW | `2'b00` | Operating mode (`2'b00`: Continuous, `2'b01`: One-shot, `2'b10`: Burst, `2'b11`: Invalid/Reserved). |

### 3.3 `PEND_PERIOD[i]` / `ACT_PERIOD[i]` — Period Registers

| Bits | Field Name | Access | Reset | Description |
| :---: | :--- | :---: | :---: | :--- |
| `[CNT_W-1:0]` | `PERIOD` | RW / Shadow | `0` | Number of prescaled timer ticks in one PWM period. Must satisfy `PERIOD > 0`. |

### 3.4 `PEND_WIDTH[i]` / `ACT_WIDTH[i]` — Pulse Width Registers

| Bits | Field Name | Access | Reset | Description |
| :---: | :--- | :---: | :---: | :--- |
| `[CNT_W-1:0]` | `WIDTH` | RW / Shadow | `0` | Number of prescaled timer ticks the PWM output is Active per period. Must satisfy `WIDTH <= PERIOD`. |

### 3.5 `PEND_PHASE[i]` / `ACT_PHASE[i]` — Phase Delay Registers

| Bits | Field Name | Access | Reset | Description |
| :---: | :--- | :---: | :---: | :--- |
| `[CNT_W-1:0]` | `PHASE` | RW / Shadow | `0` | Number of prescaled timer ticks from period start (`0`) before the Active pulse begins. Must satisfy `PHASE + WIDTH <= PERIOD`. |

### 3.6 `PEND_DIV[i]` / `ACT_DIV[i]` — Clock Divider Registers

| Bits | Field Name | Access | Reset | Description |
| :---: | :--- | :---: | :---: | :--- |
| `[CNT_W-1:0]` | `DIV` | RW / Shadow | `0` | Clock division factor. Timer tick frequency is $f_{\text{tick}} = f_{\text{clk}} / (\text{DIV} + 1)$. |

### 3.7 `PEND_REPEAT[i]` / `ACT_REPEAT[i]` — Burst Repeat Registers

| Bits | Field Name | Access | Reset | Description |
| :---: | :--- | :---: | :---: | :--- |
| `[CNT_W-1:0]` | `REPEAT` | RW / Shadow | `0` | Number of PWM periods to output in Burst Mode (`MODE == 2'b10`). |

### 3.8 `IRQ_STAT` — Sticky Interrupt Status Register

| Bits | Field Name | Access | Reset | Description |
| :---: | :--- | :---: | :---: | :--- |
| `[2*N_CH-1:N_CH]` | `CFG_ERR` | RO / EOI-Clear | `0` | Bit `N_CH + i` is set to `1` when `cmd_apply` targets Channel `i` with an invalid configuration. Cleared when `irq_eoi[N_CH + i] == 1`. |
| `[N_CH-1:0]` | `CH_DONE` | RO / EOI-Clear | `0` | Bit `i` is set to `1` when Channel `i` completes One-shot or Burst operation. Cleared when `irq_eoi[i] == 1`. |

---

## 4. Functional Description

### 4.1 FSM
Each PWM channel operates according to a coordinated state machine that manages configuration validation, shadow updates, prescaled counting, phase/width pulse generation, mode completion, and stop handling.

![PWM Controller FSM](../assets/diagrams/FSM.png)

#### 4.1.1 Control FSM (Top-Level Channel Control)
- **`ST_IDLE`**: The channel is stopped and `pwm_out[i]` is driven to the configured `idle_level`. Transitions to `ST_CFG_VALIDATE` when a rising edge on `cmd_apply` (with `cmd_ch_mask[i] == 1`) is detected.
- **`ST_STOP`**: Entered immediately when a rising edge on `cmd_stop` (with `cmd_ch_mask[i] == 1`) is detected, or after One-shot / Burst completion (`ST_CH_DONE_IRQ`). Clears runtime counters, deasserts `ch_running[i]` and `ch_update_pending[i]`, drives `pwm_out[i]` to `idle_level`, and returns to `ST_IDLE`.

#### 4.1.2 Configuration Validation and Shadow Register Control
- **`ST_CFG_VALIDATE`**: Samples the channel's Pending Configuration (`PEND_PERIOD`, `PEND_WIDTH`, `PEND_PHASE`, `PEND_DIV`, `PEND_MODE`, `PEND_REPEAT`) upon `cmd_apply` and transitions to `ST_VALID_EVAL`.
- **`ST_SHADOW_LOAD`**: Entered when the Pending Configuration is valid (`cfg_valid`). Copies Pending Configuration into Active Configuration, asserts `ch_ready[i] = 1` while `IDLE`, and transitions to `ST_MODE_EVAL` when a rising edge on `cmd_start` (with `cmd_ch_mask[i] == 1` and no simultaneous `cmd_stop`) occurs.
- **`ST_SHADOW_UPD`**: Executed at the Period Boundary during active operation. If `ch_update_pending[i] == 1`, atomically transfers the validated Pending Configuration into Active Configuration and clears `ch_update_pending[i]`. Loops back to `ST_MODE_EVAL` while `running`, or transitions to `ST_STOP` on `cmd_stop`.

#### 4.1.3 Validation and Mode Evaluation Control
- **`ST_VALID_EVAL`**: Checks hardware constraints (`PERIOD > 0`, `WIDTH <= PERIOD`, `PHASE + WIDTH <= PERIOD`). Branches to `ST_CFG_ERR_IRQ` if `cfg_invalid`, or to `ST_SHADOW_LOAD` if `cfg_valid`.
- **`ST_MODE_EVAL`**: Evaluates `ACT_CTRL[i].MODE` (`cfg_mode`): branches to `ST_CNT_SETUP` for Continuous (`2'b00`) or One-shot (`2'b01`) mode, or to `ST_BURST_SETUP` for Burst (`2'b10`) mode.

#### 4.1.4 Continuous and One-Shot Timing Engine Control
- **`ST_CNT_SETUP`**: Initializes `PSC_CNT[i] = 0` and `PERIOD_CNT[i] = 0`, asserts `ch_running[i] = 1`, deasserts `ch_ready[i] = 0`, and transitions to `ST_PSC_WAIT`.
- **`ST_PSC_WAIT`**: Counts `clk` cycles in `PSC_CNT[i]` from `0` to `ACT_DIV[i]`. Loops until `tick_en` (`PSC_CNT[i] == ACT_DIV[i]`), then transitions to `ST_PERIOD_CNT`.
- **`ST_PERIOD_CNT`**: Advances `PERIOD_CNT[i]` (`0 .. ACT_PERIOD[i] - 1`) on each prescaler tick and transitions to `ST_PHASE_WIDTH_CMP`.
- **`ST_PHASE_WIDTH_CMP`**: Evaluates whether `ACT_PHASE[i] <= PERIOD_CNT[i] < (ACT_PHASE[i] + ACT_WIDTH[i])` and drives `pwm_out[i]` according to `ACT_CTRL[i].POLARITY`. Loops back to `ST_PSC_WAIT` within the period; at the period boundary, transitions to `ST_CH_DONE_IRQ` if `oneshot_done` (`MODE == 2'b01`), or to `ST_SHADOW_UPD` if in Continuous mode (`MODE == 2'b00`).

#### 4.1.5 Burst Mode and Repeat Counter Control
- **`ST_BURST_SETUP`**: Initializes `REPEAT_CNT[i] = 0`, `PSC_CNT[i] = 0`, and `PERIOD_CNT[i] = 0` for Burst mode (`MODE == 2'b10`), asserts `ch_running[i] = 1`, and transitions to `ST_BURST_PSC_WAIT`.
- **`ST_BURST_PSC_WAIT`**: Waits in a loop for the prescaler tick (`PSC_CNT[i] == ACT_DIV[i]`) during Burst operation, then transitions to `ST_BURST_PERIOD_CNT`.
- **`ST_BURST_PERIOD_CNT`**: Advances `PERIOD_CNT[i]`, drives `pwm_out[i]` using the Phase/Width comparator, and transitions to `ST_BURST_REPEAT_INC` at the end of each period.
- **`ST_BURST_REPEAT_INC`**: Increments `REPEAT_CNT[i]`. If `REPEAT_CNT[i] < ACT_REPEAT[i]`, applies any pending shadow update and loops back to `ST_BURST_PSC_WAIT`; when `burst_done` (`REPEAT_CNT[i] == ACT_REPEAT[i]`), transitions to `ST_CH_DONE_IRQ`.

#### 4.1.6 Interrupt Generation Control
- **`ST_CFG_ERR_IRQ`**: Asserts `irq_status[N_CH + i]` (`Configuration Error`) when an invalid configuration is rejected on `cmd_apply`, then returns to `ST_IDLE`.
- **`ST_CH_DONE_IRQ`**: Asserts `irq_status[i]` (`Channel Done`) when One-shot (`1` period) or Burst (`REPEAT` periods) execution completes, then transitions to `ST_STOP`.

---

### 4.2 Submodule Descriptions

#### 4.2.1 Command Edge Detector & Configuration Decoder (`pwm_cfg_cmd_if`)
- Detects rising edges (`0 -> 1`) on `cmd_apply`, `cmd_start`, and `cmd_stop`.
- Routes level-based configuration writes (`cfg_we == 1`) to the Pending Configuration bank of channel `cfg_ch_id`.
- Enforces command priority: if `cmd_start` and `cmd_stop` rising edges occur on the same clock cycle for the same channel (`cmd_ch_mask[i] == 1`), **`cmd_stop` takes priority**.

#### 4.2.2 Configuration Validator & Shadow Controller (`pwm_shadow_ctrl`)
- Validates Pending Configuration parameters for each masked channel upon `cmd_apply`:
  1. `cfg_period > 0`
  2. `cfg_width <= cfg_period`
  3. `(cfg_phase + cfg_width) <= cfg_period` (including overflow protection)
  4. `cfg_mode != 2'b11` and, when `cfg_mode == 2'b10` (Burst), `cfg_repeat > 0`
- If validation fails:
  - Rejects the `cmd_apply` request, preserves the previous Active Configuration, and asserts `cfg_err_evt[i]` (`irq_status[N_CH + i] = 1`).
- If validation succeeds:
  - If `ch_running[i] == 0`: Immediately loads Pending Configuration into Active Configuration and asserts `ch_ready[i] = 1`.
  - If `ch_running[i] == 1`: Sets `ch_update_pending[i] = 1` and performs the shadow transfer synchronously at the end of the current PWM period.

#### 4.2.3 Per-Channel Prescaler & Timer Engine (`pwm_channel_core`)
- Instantiated `N_CH` times (`ch = 0 .. N_CH-1`).
- **Frequency & Duty Cycle (`FR01`):** Divides `clk` by `ACT_DIV[i] + 1` to generate timer ticks and counts `ACT_PERIOD[i]` ticks per period.
  - *Example:* With `clk = 100 MHz`, `DIV = 0`, `PERIOD = 5000`, `WIDTH = 1500` → Frequency = `20 kHz`, Duty = `30%`. Increasing `WIDTH` to `2500` yields `50%` Duty at the same `20 kHz` frequency.
- **Phase & Polarity (`FR02`):** Shifts the active pulse start to tick `ACT_PHASE[i]` and applies `ACT_CTRL[i].POLARITY`.
- **Operation Modes (`FR03`):** Supports Continuous (`00`), One-shot (`01`), and Burst (`10` with `ACT_REPEAT[i]` periods).
- **Synchronous Start (`FR04`):** When multiple channels are selected in `cmd_ch_mask` and `cmd_start` is pulsed, all selected channels initialize their prescalers and period counters on the exact same clock edge.

#### 4.2.4 Sticky Interrupt Controller (`pwm_irq_ctrl`)
- Maintains the `2*N_CH`-bit sticky `irq_status` register (`[N_CH-1:0]` = Channel Done, `[2*N_CH-1:N_CH]` = Configuration Error).
- Clears status bits on rising clock edges where `irq_eoi` bits are `HIGH`, giving priority to new hardware set events if both occur on the same cycle:
  $$\text{irq\_status\_next} = (\text{irq\_status} \ \& \ \sim\text{irq\_eoi}) \ \mid \ \text{hw\_event\_set}$$
- Drives the global interrupt line:
  $$\text{irq} = \big| (\text{irq\_status} \ \& \ \text{irq\_enable})$$

---

### 4.3 Software Programming Model & Examples

#### 4.3.1 General Operation Sequence
1. **Configure:** Select target channel via `cfg_ch_id`, drive `cfg_*` parameters, and assert `cfg_we = 1` for one `clk` cycle.
2. **Apply:** Set `cmd_ch_mask` for target channel(s) and generate a rising edge on `cmd_apply`.
3. **Verify Ready:** Check `ch_ready[i] == 1` (and ensure no `Configuration Error` in `irq_status[2*N_CH-1:N_CH]`).
4. **Start:** Set `cmd_ch_mask` and generate a rising edge on `cmd_start` to begin PWM generation.
5. **Runtime Shadow Update:** Write new `cfg_*` values with `cfg_we = 1` and issue `cmd_apply` while `ch_running[i] == 1`; update takes effect at the next Period Boundary.
6. **Stop:** Set `cmd_ch_mask` and generate a rising edge on `cmd_stop` to halt channel(s) and return `pwm_out` to `cfg_idle_level`.
7. **Interrupt Handling:** Read `irq_status`, service the event, and pulse the corresponding bit(s) in `irq_eoi` for one `clk` cycle.

#### 4.3.2 Multi-Application Configuration Table (`clk = 120 MHz`, `DIV = 0`)

| Parameter | Camera (`CH0–CH3`) | DC Motor (`CH4`) | Servo (`CH5`) | LED (`CH6`) |
| :--- | :---: | :---: | :---: | :---: |
| **Target Frequency** | `30 Hz` | `20 kHz` | `50 Hz` | `1 kHz` |
| **`PERIOD`** | `4,000,000` | `6,000` | `2,400,000` | `120,000` |
| **`WIDTH`** | `12,000` (`100 µs`) | `1,800` (`30%`) | `180,000` (`1.5 ms`) | `60,000` (`50%`) |
| **`PHASE`** | `0` | `0` | `0` | `0` |
| **`MODE`** | Continuous (`00`) | Continuous (`00`) | Continuous (`00`) | Continuous (`00`) |

### 4.4 Design Constraints Summary
- `PERIOD > 0`, `WIDTH <= PERIOD`, and `PHASE + WIDTH <= PERIOD`.
- Invalid configurations must be rejected upon `cmd_apply` and flagged in `irq_status[2*N_CH-1:N_CH]`.
- `cmd_start` is only accepted when the target channel holds a valid Active Configuration.
- Upon `cmd_stop` (or mode completion), `pwm_out` returns to the configured `cfg_idle_level`.
- If `cmd_start` and `cmd_stop` occur simultaneously for the same channel, `cmd_stop` takes priority.

---

## 5. History

| Version | Date | Author | Description of Changes |
| :---: | :---: | :--- | :--- |
| `v1.0` | 2026-11-10 | Luan Nguyen | Initial Version |
| `v1.1` | 2026-11-10 | Luan Nguyen | Updated specification to match `PWM_CORE` Requirement Specification (multi-channel `cfg_*`/`cmd_*`/`irq_*`/`ch_*` interfaces, phase/burst/one-shot modes, and design constraints). |

---

## 6. Issue and Decision

| ID | Issue / Question | Status | Decision / Resolution | Date |
| :---: | :--- | :---: | :--- | :---: |
| `ISS-001` | In Burst Mode (`cfg_mode == 2'b10`), is `cfg_repeat == 0` considered a Configuration Error upon `cmd_apply`? | Open | Recommend treating `cfg_mode == 2'b10 && cfg_repeat == 0` (as well as `cfg_mode == 2'b11`) as a Configuration Error on `cmd_apply`. | 2026-11-10 |
| `ISS-002` | When a running channel receives an invalid Pending Configuration and `cmd_apply` is pulsed, should the channel continue running with its previous valid Active Configuration while asserting `Configuration Error`? | Resolved | Yes — reject the invalid Apply, assert `irq_status[N_CH + i]`, and keep the current valid Active Configuration running without interruption. | 2026-11-10 |
| `ISS-003` | Does `cfg_idle_level` take effect immediately after reset (default `0`) and update when `cmd_apply` commits a valid configuration? | Resolved | Yes — at reset `pwm_out` is `0`; once a valid configuration is applied, `pwm_out` reflects the committed `ACT_CTRL[i].IDLE_LEVEL` whenever `ch_running[i] == 0`. | 2026-11-10 |
