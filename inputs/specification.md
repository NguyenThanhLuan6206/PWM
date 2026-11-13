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

![PWM Top-Level Block Diagram](../assets/module_submodule_png/block_diagram.png)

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

### 4.1 FSM (Master Overview of All Sub-FSMs)
The master state machine combines all states from the five functional sub-FSMs of `PWM_CORE` into a single unified state diagram. Every state in the master diagram belongs to one of the five functional groups defined below.

![PWM Controller Master FSM](../assets/fsm_png/FSM.png)

#### 4.1.1 Command & Synchronous Start/Stop Control States
- **`ST_IDLE`**: Initial state after reset (`rst_n == 0`); the channel is unconfigured (`ch_ready[i] = 0`, `ch_running[i] = 0`) and `pwm_out[i]` is driven to `0`.
- **`ST_CH_READY`**: Channel holds a valid Active Configuration (`ch_ready[i] = 1`, `ch_running[i] = 0`) and drives `pwm_out[i] = ACT_CTRL[i].IDLE_LEVEL` while waiting for a command.
- **`ST_CMD_PRIO_EVAL`**: Evaluates rising-edge commands (`cmd_start`, `cmd_stop`) qualified by `cmd_ch_mask[i]`. Enforces `cmd_stop` priority over `cmd_start` if both occur simultaneously.
- **`ST_SYNC_START`**: Synchronously initializes prescaler and period counters across all masked ready channels on the same rising `clk` edge (`ch_running[i] = 1`, `ch_ready[i] = 0`).
- **`ST_FORCE_STOP`**: Immediately stops PWM generation on `cmd_stop` or mode completion, resets runtime counters, drives `pwm_out[i]` to `ACT_CTRL[i].IDLE_LEVEL`, and returns to `ST_CH_READY`.

#### 4.1.2 Configuration Validation & Shadow Update States
- **`ST_PEND_LATCH`**: Latches `cfg_period`, `cfg_width`, `cfg_phase`, `cfg_div`, `cfg_mode`, `cfg_repeat`, `cfg_polarity`, and `cfg_idle_level` into the Pending Configuration bank of channel `cfg_ch_id` when `cfg_we == 1`.
- **`ST_APPLY_REQ`**: Triggered by a rising edge on `cmd_apply` with `cmd_ch_mask[i] == 1` to begin validating the channel's Pending Configuration.
- **`ST_RULE_CHECK`**: Verifies hardware constraints (`PERIOD > 0`, `WIDTH <= PERIOD`, `PHASE + WIDTH <= PERIOD`). Branches to `ST_CFG_ERR` if invalid, or to `ST_CH_STATE_CHK` if valid.
- **`ST_CH_STATE_CHK`**: Checks whether the channel is currently `IDLE` (`ch_running[i] == 0`) or `RUNNING` (`ch_running[i] == 1`).
- **`ST_ACT_LOAD_IMM`**: Immediately copies the validated Pending Configuration into the Active Configuration when `ch_running[i] == 0` and transitions to `ST_CH_READY`.
- **`ST_WAIT_BOUNDARY`**: Asserts `ch_update_pending[i] = 1` when `cmd_apply` is accepted while `ch_running[i] == 1`, holding the update until the current period finishes.
- **`ST_ACT_LOAD_SYNC`**: Atomically transfers the validated Pending Configuration into the Active Configuration at `period_boundary` and clears `ch_update_pending[i] = 0`.

#### 4.1.3 Operation Mode & Repeat Control States
- **`ST_MODE_DECIDE`**: Branches execution based on `ACT_CTRL[i].MODE`: Continuous (`2'b00`), One-shot (`2'b01`), or Burst (`2'b10`).
- **`ST_CONT_RUN`**: Configures the channel to repeat PWM periods indefinitely until `cmd_stop`.
- **`ST_ONESHOT_RUN`**: Configures the channel to generate exactly one PWM period before transitioning to `ST_MODE_DONE`.
- **`ST_BURST_INIT`**: Clears the burst repeat counter (`REPEAT_CNT[i] = 0`) at the start of Burst Mode.
- **`ST_BURST_RUN`**: Executes active PWM periods in Burst Mode and increments `REPEAT_CNT[i]` at each period boundary.
- **`ST_REPEAT_CHK`**: Compares `REPEAT_CNT[i]` against `ACT_REPEAT[i]`; loops back to `ST_BURST_RUN` while `rep_cnt < repeat`, or transitions to `ST_MODE_DONE` when `rep_cnt == repeat`.

#### 4.1.4 Waveform & Timer Engine States
- **`ST_TMR_INIT`**: Initializes `PSC_CNT[i] = 0` and `PERIOD_CNT[i] = 0` when the channel starts running.
- **`ST_PSC_COUNT`**: Increments `PSC_CNT[i]` on each `clk` cycle while `psc_cnt < div`. When `PSC_CNT[i] == ACT_DIV[i]`, wraps `PSC_CNT[i]` to `0`, asserts `tick_en`, and advances to `ST_WIN_EVAL`.
- **`ST_WIN_EVAL`**: Compares `PERIOD_CNT[i]` against `ACT_PHASE[i]` and `ACT_PHASE[i] + ACT_WIDTH[i]` to determine the waveform phase region.
- **`ST_PHASE_DELAY`**: Drives `pwm_out[i]` to the inactive polarity level while `PERIOD_CNT[i] < ACT_PHASE[i]`.
- **`ST_PULSE_ACTIVE`**: Drives `pwm_out[i]` to the active polarity level (`~ACT_CTRL[i].POLARITY`) while `ACT_PHASE[i] <= PERIOD_CNT[i] < ACT_PHASE[i] + ACT_WIDTH[i]`.
- **`ST_PULSE_INACTIVE`**: Drives `pwm_out[i]` to the inactive polarity level while `PERIOD_CNT[i] >= ACT_PHASE[i] + ACT_WIDTH[i]`.
- **`ST_PERIOD_INC`**: Increments `PERIOD_CNT[i]` on each `tick_en` while `cnt < period - 1` and loops back to `ST_PSC_COUNT`.
- **`ST_PERIOD_WRAP`**: Wraps `PERIOD_CNT[i]` to `0` when `cnt == period - 1` and generates the `period_boundary` trigger for shadow updates and mode/repeat evaluation.

#### 4.1.5 Sticky Interrupt & EOI Controller States
- **`ST_CFG_ERR`**: Latches a Configuration Error event (`cfg_err_evt[i]`) for bit `N_CH + i` when an invalid configuration is rejected on `cmd_apply`.
- **`ST_MODE_DONE`**: Latches a Channel Done event (`ch_done_evt[i]`) for bit `i` when One-shot or Burst execution finishes its required period(s).
- **`ST_STATUS_STICKY`**: Sets and holds `irq_status[k] = 1`.
- **`ST_MASK_CHECK`**: Checks `irq_enable[k]` to determine whether the pending status bit asserts the external `irq` pin.
- **`ST_PENDING_MASKED`**: Holds `irq_status[k] = 1` with `irq` unasserted (`irq_enable[k] == 0`) until enabled or cleared by `irq_eoi[k]`.
- **`ST_IRQ_ASSERT`**: Drives global `irq = 1` while `irq_status[k] & irq_enable[k]` is active.
- **`ST_EOI_PRIO_EVAL`**: Evaluates `irq_eoi[k] == 1` at the rising clock edge; if a new hardware event occurs simultaneously (`new_evt == 1`), keeps `irq_status[k] = 1` (`ST_STATUS_STICKY`), otherwise clears the bit (`ST_IRQ_CLEAR`).
- **`ST_IRQ_CLEAR`**: Holds `irq_status[k] = 0` until the next hardware event.

---

### 4.2 Function 1: Configuration Validation & Shadow Update (`config_shadow_fsm`)
This sub-FSM manages level-based writes (`cfg_we`) into the Pending Configuration bank, hardware rule checking upon `cmd_apply`, immediate Active loading when `IDLE`, and glitch-free Period Boundary shadow loading when `RUNNING` (`FR05`).

![Configuration Validation & Shadow Update FSM](../assets/fsm_png/config_shadow_fsm.png)

#### Signal Sequence Waveform (WaveDrom)

![Configuration Validation & Shadow Update FSM](../assets/waveform_png/config_shadow_timing.png)



---

### 4.3 Function 2: Command & Synchronous Start/Stop Control (`cmd_sync_ctrl_fsm`)
This sub-FSM detects rising edges on `cmd_start` and `cmd_stop`, enforces `STOP` priority over `START` when both occur simultaneously, and synchronously starts or stops all channels selected by `cmd_ch_mask` (`FR04`).

![Command & Synchronous Start/Stop FSM](../assets/fsm_png/cmd_sync_ctrl_fsm.png)

#### Signal Sequence Waveform (WaveDrom)

![Command & Synchronous Start/Stop timing](../assets/waveform_png/cmd_sync_ctrl_timing.png)

---

### 4.4 Function 3: PWM Waveform & Timer Engine (`waveform_timer_fsm`)
This sub-FSM implements the per-channel Prescaler (`DIV`), Period Tick Counter (`PERIOD`), Phase Delay comparator (`PHASE`), Pulse Width comparator (`WIDTH`), and Polarity inversion (`FR01`, `FR02`).

![Waveform & Timer Engine FSM](../assets/fsm_png/waveform_timer_fsm.png)

#### Signal Sequence Waveform (WaveDrom)

![PWM Waveform & Timer Engine timing](../assets/waveform_png/waveform_timer_timing.png)



---

### 4.5 Function 4: Operation Mode & Repeat Control (`mode_repeat_fsm`)
This sub-FSM controls Continuous (`2'b00`), One-shot (`2'b01`), and Burst (`2'b10`) execution across PWM period boundaries (`FR03`).

![Operation Mode & Repeat Control FSM](../assets/fsm_png/mode_repeat_fsm.png)

#### Signal Sequence Waveform (WaveDrom)

![Operation Mode & Repeat Control FSM](../assets/waveform_png/mode_repeat_timing.png)



---

### 4.6 Function 5: Sticky Interrupt & EOI Controller (`irq_ctrl_fsm`)
This sub-FSM latches `Channel Done` (`irq_status[N_CH-1:0]`) and `Configuration Error` (`irq_status[2*N_CH-1:N_CH]`) events, applies `irq_enable`, and clears sticky bits via `irq_eoi` with hardware set priority (`FR06`).

![Sticky Interrupt & EOI Controller FSM](../assets/fsm_png/irq_ctrl_fsm.png)

#### Signal Sequence Waveform (WaveDrom)

![Sticky Interrupt & EOI Controller FSM](../assets/waveform_png/irq_ctrl_timing.png)



---

### 4.7 Software Programming Model & Examples

#### 4.7.1 General Operation Sequence
1. **Configure:** Select target channel via `cfg_ch_id`, drive `cfg_*` parameters, and assert `cfg_we = 1` for one `clk` cycle.
2. **Apply:** Set `cmd_ch_mask` for target channel(s) and generate a rising edge on `cmd_apply`.
3. **Verify Ready:** Check `ch_ready[i] == 1` (and ensure no `Configuration Error` in `irq_status[2*N_CH-1:N_CH]`).
4. **Start:** Set `cmd_ch_mask` and generate a rising edge on `cmd_start` to begin PWM generation.
5. **Runtime Shadow Update:** Write new `cfg_*` values with `cfg_we = 1` and issue `cmd_apply` while `ch_running[i] == 1`; update takes effect at the next Period Boundary.
6. **Stop:** Set `cmd_ch_mask` and generate a rising edge on `cmd_stop` to halt channel(s) and return `pwm_out` to `cfg_idle_level`.
7. **Interrupt Handling:** Read `irq_status`, service the event, and pulse the corresponding bit(s) in `irq_eoi` for one `clk` cycle.

#### 4.7.2 Multi-Application Configuration Table (`clk = 120 MHz`, `DIV = 0`)

| Parameter | Camera (`CH0–CH3`) | DC Motor (`CH4`) | Servo (`CH5`) | LED (`CH6`) |
| :--- | :---: | :---: | :---: | :---: |
| **Target Frequency** | `30 Hz` | `20 kHz` | `50 Hz` | `1 kHz` |
| **`PERIOD`** | `4,000,000` | `6,000` | `2,400,000` | `120,000` |
| **`WIDTH`** | `12,000` (`100 µs`) | `1,800` (`30%`) | `180,000` (`1.5 ms`) | `60,000` (`50%`) |
| **`PHASE`** | `0` | `0` | `0` | `0` |
| **`MODE`** | Continuous (`00`) | Continuous (`00`) | Continuous (`00`) | Continuous (`00`) |

### 4.8 Design Constraints Summary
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
| `v1.1` | 2026-11-10 | Luan Nguyen | Add feauture: Overview, Block Diagram, FSM, Register Table, Register Description, Interface IO Table|
| `v1.2` | 2026-11-14 | Tran Truong | Add feauture: Waveform Table, Waveform Description, Timing Diagram |