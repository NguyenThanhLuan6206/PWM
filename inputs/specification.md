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

![PWM Top-Level Block Diagram](../assets/module_submodule_png/PWM_Core_Top_Level.png)

---

## 2. IO Interface

### 2.1 Hardware Parameters
Parameters define the hardware structure at IP instantiation time and do not change during runtime.

| Parameter | Default | Description |
| :--- | :---: | :--- |
| `N_CH` | `8` | Number of PWM channels instantiated in the IP. |
| `CNT_W` | `32` | Bit-width of the timer counters and timing configuration signals. |
| `CH_ID_W` | `3` | Bit-width required to select a channel, derived from `N_CH`. |

### 2.3 Clock & Reset Interface

| Signal | Direction | Width | Description |
| :--- | :---: | :---: | :--- |
| `clk` | Input | `1` | Clock signal. |
| `rst_n` | Input | `1` | Active low reset signal. |

### 2.4 Configuration Interface (`cfg_*`)

| Signal | Direction | Width | Description |
| :--- | :---: | :---: | :--- |
| `cfg_we` | Input | `1` | Configuration write enable signal. |
| `cfg_ch_id` | Input | `CH_ID_W` | Target channel ID to configure (`0` to `N_CH-1`). |
| `cfg_period` | Input | `CNT_W` | PWM period in timer ticks. |
| `cfg_width` | Input | `CNT_W` | Active pulse width in timer ticks. |
| `cfg_phase` | Input | `CNT_W` | Phase delay in timer ticks. |
| `cfg_div` | Input | `CNT_W` | Clock prescaler divider (divides `clk` by `cfg_div + 1`). |
| `cfg_mode` | Input | `2` | Operation mode selection:<br>`00`: Continuous<br>`01`: One-shot<br>`10`: Burst<br>`11`: Reserved / Invalid |
| `cfg_repeat` | Input | `CNT_W` | Number of PWM periods in Burst Mode. |
| `cfg_polarity` | Input | `1` | Output active polarity:<br>`0`: Active-high<br>`1`: Active-low |
| `cfg_idle_level` | Input | `1` | Output level when channel is idle/stopped:<br>`0`: Logic Low<br>`1`: Logic High |

### 2.5 Command Interface (`cmd_*`)

| Signal | Direction | Width | Description |
| :--- | :---: | :---: | :--- |
| `cmd_ch_mask` | Input | `N_CH` | Channel selection bitmask:<br>`Bit i = 1`: Target Channel `i`<br>`Bit i = 0`: Ignore Channel `i` |
| `cmd_apply` | Input | `1` | Configuration apply command (`Pending` → `Active`). |
| `cmd_start` | Input | `1` | Channel start command. |
| `cmd_stop` | Input | `1` | Channel stop command. |

### 2.6 Interrupt Interface (`irq_*`)

| Signal | Direction | Width | Description |
| :--- | :---: | :---: | :--- |
| `irq_enable` | Input | `2*N_CH` | Interrupt enable mask:<br>`Bit k = 1`: Enable interrupt `k`<br>`Bit k = 0`: Mask interrupt `k` |
| `irq_eoi` | Input | `2*N_CH` | End-of-Interrupt clear mask:<br>`Bit k = 1`: Clear `irq_status[k]` |
| `irq` | Output | `1` | Global interrupt output:<br>`1`: Enabled interrupt pending<br>`0`: No active interrupt |
| `irq_status` | Output | `2*N_CH` | Sticky interrupt status vector:<br>`[N_CH-1:0]`: Channel Done<br>`[2*N_CH-1:N_CH]`: Configuration Error |

> **Note:** For `irq_status`, `irq_enable`, and `irq_eoi` (`2*N_CH` bits):
> - Bits `[N_CH-1:0]` (`k = i`): **Channel Done** event for Channel `i`.
> - Bits `[2*N_CH-1:N_CH]` (`k = N_CH + i`): **Configuration Error** event for Channel `i`.

### 2.7 PWM Output & Status Interface

| Signal | Direction | Width | Description |
| :--- | :---: | :---: | :--- |
| `pwm_out` | Output | `N_CH` | Modulated PWM output signals for channels `[N_CH-1:0]`. |
| `ch_ready` | Output | `N_CH` | Bit `i` is `1` when Channel `i` holds a valid Active Configuration, is currently `IDLE`, and is ready to accept `cmd_start`. |
| `ch_running` | Output | `N_CH` | Bit `i` is `1` when Channel `i` is actively generating PWM waveforms. |
| `ch_update_pending` | Output | `N_CH` | Bit `i` is `1` when Channel `i` has an accepted `cmd_apply` request waiting for the current Period Boundary to take effect. |

---

## 3. Signal Timing & Behavior Rules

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

## 4. Register Description

### 4.1 Register Summary

| Offset | Name | Description |
| :---: | :--- | :--- |
| `0x0000` | `PEND_CTRL[i]` | Pending Control Register |
| `0x0004` | `PEND_PERIOD[i]` | Pending Period Register |
| `0x0008` | `PEND_WIDTH[i]` | Pending Width Register |
| `0x000C` | `PEND_PHASE[i]` | Pending Phase Register |
| `0x0010` | `PEND_DIV[i]` | Pending Divider Register |
| `0x0014` | `PEND_REPEAT[i]` | Pending Repeat Register |
| `0x0018` | `ACT_CTRL[i]` | Active Control Register |
| `0x001C` | `ACT_PERIOD[i]` | Active Period Register |
| `0x0020` | `ACT_WIDTH[i]` | Active Width Register |
| `0x0024` | `ACT_PHASE[i]` | Active Phase Register |
| `0x0028` | `ACT_DIV[i]` | Active Divider Register |
| `0x002C` | `ACT_REPEAT[i]` | Active Repeat Register |
| `0x0030` | `PSC_CNT[i]` | Prescaler Counter Register |
| `0x0034` | `PERIOD_CNT[i]` | Period Tick Counter Register |
| `0x0038` | `REPEAT_CNT[i]` | Burst Repeat Counter Register |
| `0x003C` | `CH_STAT` | Channel Status Register |
| `0x0040` | `IRQ_STAT` | Interrupt Status Register |

### 4.2 Pending Control Register (`PEND_CTRL[i]`)

**Offset address:** `0x0000`  
**Reset value:** `0x0000_0000`

```text
  31                                  ...                                  16
+-----------------------------------------------------------------------------+
|                                  Reserved                                   |
+-----------------------------------------------------------------------------+
  15                ...                4        3           2        1     0
+-----------------------------------------+------------+----------+-----------+
|                Reserved                 | IDLE_LEVEL | POLARITY | MODE[1:0] |
+-----------------------------------------+------------+----------+-----------+
```

| Bits | Name | Access | Default | Description |
| :---: | :---: | :---: | :---: | :--- |
| `31:4` | `Reserved` | RO | `28'b0` | Reserved. Must be kept at reset value (`0`). |
| `3` | `IDLE_LEVEL` | RW | `1'b0` | **Pending Idle Output Level:**<br>`0`: Drive `pwm_out[i]` Low (`0`) when channel is idle/stopped.<br>`1`: Drive `pwm_out[i]` High (`1`) when channel is idle/stopped. |
| `2` | `POLARITY` | RW | `1'b0` | **Pending Output Polarity:**<br>`0`: Active-high output.<br>`1`: Active-low output. |
| `1:0` | `MODE[1:0]` | RW | `2'b0` | **Pending Operation Mode Select:**<br>`00`: Continuous Mode<br>`01`: One-shot Mode<br>`10`: Burst Mode<br>`11`: Reserved / Invalid |

### 4.3 Pending Period Register (`PEND_PERIOD[i]`)

**Offset address:** `0x0004`  
**Reset value:** `0x0000_0000`

```text
  31                                  ...                                  16
+-----------------------------------------------------------------------------+
|                                PERIOD[31:16]                                |
+-----------------------------------------------------------------------------+
  15                                  ...                                   0
+-----------------------------------------------------------------------------+
|                                 PERIOD[15:0]                                |
+-----------------------------------------------------------------------------+
```

| Bits | Name | Access | Default | Description |
| :---: | :---: | :---: | :---: | :--- |
| `31:0` | `PERIOD[31:0]` | RW | `32'b0` | **Pending PWM Period:** Buffered number of prescaled timer ticks in one PWM period written via `cfg_period`. Must satisfy `PERIOD > 0` upon `cmd_apply`. |

### 4.4 Pending Width Register (`PEND_WIDTH[i]`)

**Offset address:** `0x0008`  
**Reset value:** `0x0000_0000`

```text
  31                                  ...                                  16
+-----------------------------------------------------------------------------+
|                                 WIDTH[31:16]                                |
+-----------------------------------------------------------------------------+
  15                                  ...                                   0
+-----------------------------------------------------------------------------+
|                                 WIDTH[15:0]                                 |
+-----------------------------------------------------------------------------+
```

| Bits | Name | Access | Default | Description |
| :---: | :---: | :---: | :---: | :--- |
| `31:0` | `WIDTH[31:0]` | RW | `32'b0` | **Pending Active Pulse Width:** Buffered number of prescaled timer ticks the PWM output remains Active per period written via `cfg_width`. Must satisfy `WIDTH <= PERIOD` upon `cmd_apply`. |

### 4.5 Pending Phase Register (`PEND_PHASE[i]`)

**Offset address:** `0x000C`  
**Reset value:** `0x0000_0000`

```text
  31                                  ...                                  16
+-----------------------------------------------------------------------------+
|                                 PHASE[31:16]                                |
+-----------------------------------------------------------------------------+
  15                                  ...                                   0
+-----------------------------------------------------------------------------+
|                                 PHASE[15:0]                                 |
+-----------------------------------------------------------------------------+
```

| Bits | Name | Access | Default | Description |
| :---: | :---: | :---: | :---: | :--- |
| `31:0` | `PHASE[31:0]` | RW | `32'b0` | **Pending Phase Delay:** Buffered number of prescaled timer ticks from period start (`0`) before the Active pulse begins, written via `cfg_phase`. Must satisfy `PHASE + WIDTH <= PERIOD` upon `cmd_apply`. |

### 4.6 Pending Divider Register (`PEND_DIV[i]`)

**Offset address:** `0x0010`  
**Reset value:** `0x0000_0000`

```text
  31                                  ...                                  16
+-----------------------------------------------------------------------------+
|                                  DIV[31:16]                                 |
+-----------------------------------------------------------------------------+
  15                                  ...                                   0
+-----------------------------------------------------------------------------+
|                                  DIV[15:0]                                  |
+-----------------------------------------------------------------------------+
```

| Bits | Name | Access | Default | Description |
| :---: | :---: | :---: | :---: | :--- |
| `31:0` | `DIV[31:0]` | RW | `32'b0` | **Pending Clock Prescaler Divider:** Buffered clock division factor written via `cfg_div`. Divides `clk` by `DIV + 1` ($f_{\text{tick}} = f_{\text{clk}} / (\text{DIV} + 1)$). |

### 4.7 Pending Repeat Register (`PEND_REPEAT[i]`)

**Offset address:** `0x0014`  
**Reset value:** `0x0000_0000`

```text
  31                                  ...                                  16
+-----------------------------------------------------------------------------+
|                                REPEAT[31:16]                                |
+-----------------------------------------------------------------------------+
  15                                  ...                                   0
+-----------------------------------------------------------------------------+
|                                 REPEAT[15:0]                                |
+-----------------------------------------------------------------------------+
```

| Bits | Name | Access | Default | Description |
| :---: | :---: | :---: | :---: | :--- |
| `31:0` | `REPEAT[31:0]` | RW | `32'b0` | **Pending Burst Repeat Count:** Buffered number of PWM periods to generate in Burst Mode (`MODE == 2'b10`), written via `cfg_repeat`. |

### 4.8 Active Control Register (`ACT_CTRL[i]`)

**Offset address:** `0x0018`  
**Reset value:** `0x0000_0000`

```text
  31                                  ...                                  16
+-----------------------------------------------------------------------------+
|                                  Reserved                                   |
+-----------------------------------------------------------------------------+
  15          ...          5       4           3           2           1     0
+----------------------------+-----------+------------+----------+------------+
|          Reserved          | CFG_VALID | IDLE_LEVEL | POLARITY | MODE[1:0]  |
+----------------------------+-----------+------------+----------+------------+
```

| Bits | Name | Access | Default | Description |
| :---: | :---: | :---: | :---: | :--- |
| `31:5` | `Reserved` | RO | `27'b0` | Reserved. Must be kept at reset value (`0`). |
| `4` | `CFG_VALID` | RO | `1'b0` | **Configuration Valid Flag:**<br>`0`: Channel does not hold a valid active configuration.<br>`1`: Valid configuration has been applied to Channel `i` via `cmd_apply`. |
| `3` | `IDLE_LEVEL` | RO | `1'b0` | **Active Idle Output Level (Shadow):**<br>`0`: Drive `pwm_out[i]` Low (`0`) when channel is idle/stopped.<br>`1`: Drive `pwm_out[i]` High (`1`) when channel is idle/stopped. |
| `2` | `POLARITY` | RO | `1'b0` | **Active Output Polarity (Shadow):**<br>`0`: Active-high output.<br>`1`: Active-low output. |
| `1:0` | `MODE[1:0]` | RO | `2'b0` | **Active Operation Mode (Shadow):**<br>`00`: Continuous Mode<br>`01`: One-shot Mode<br>`10`: Burst Mode<br>`11`: Reserved / Invalid |

### 4.9 Active Period Register (`ACT_PERIOD[i]`)

**Offset address:** `0x001C`  
**Reset value:** `0x0000_0000`

```text
  31                                  ...                                  16
+-----------------------------------------------------------------------------+
|                                PERIOD[31:16]                                |
+-----------------------------------------------------------------------------+
  15                                  ...                                   0
+-----------------------------------------------------------------------------+
|                                 PERIOD[15:0]                                |
+-----------------------------------------------------------------------------+
```

| Bits | Name | Access | Default | Description |
| :---: | :---: | :---: | :---: | :--- |
| `31:0` | `PERIOD[31:0]` | RO | `32'b0` | **Active PWM Period (Shadow):** Working number of prescaled timer ticks in one PWM period loaded from `PEND_PERIOD[i]` upon `cmd_apply`. |

### 4.10 Active Width Register (`ACT_WIDTH[i]`)

**Offset address:** `0x0020`  
**Reset value:** `0x0000_0000`

```text
  31                                  ...                                  16
+-----------------------------------------------------------------------------+
|                                 WIDTH[31:16]                                |
+-----------------------------------------------------------------------------+
  15                                  ...                                   0
+-----------------------------------------------------------------------------+
|                                 WIDTH[15:0]                                 |
+-----------------------------------------------------------------------------+
```

| Bits | Name | Access | Default | Description |
| :---: | :---: | :---: | :---: | :--- |
| `31:0` | `WIDTH[31:0]` | RO | `32'b0` | **Active Pulse Width (Shadow):** Working number of prescaled timer ticks the PWM output stays Active per period loaded from `PEND_WIDTH[i]` upon `cmd_apply`. |

### 4.11 Active Phase Register (`ACT_PHASE[i]`)

**Offset address:** `0x0024`  
**Reset value:** `0x0000_0000`

```text
  31                                  ...                                  16
+-----------------------------------------------------------------------------+
|                                 PHASE[31:16]                                |
+-----------------------------------------------------------------------------+
  15                                  ...                                   0
+-----------------------------------------------------------------------------+
|                                 PHASE[15:0]                                 |
+-----------------------------------------------------------------------------+
```

| Bits | Name | Access | Default | Description |
| :---: | :---: | :---: | :---: | :--- |
| `31:0` | `PHASE[31:0]` | RO | `32'b0` | **Active Phase Delay (Shadow):** Working phase offset in prescaled timer ticks loaded from `PEND_PHASE[i]` upon `cmd_apply`. |

### 4.12 Active Divider Register (`ACT_DIV[i]`)

**Offset address:** `0x0028`  
**Reset value:** `0x0000_0000`

```text
  31                                  ...                                  16
+-----------------------------------------------------------------------------+
|                                  DIV[31:16]                                 |
+-----------------------------------------------------------------------------+
  15                                  ...                                   0
+-----------------------------------------------------------------------------+
|                                  DIV[15:0]                                  |
+-----------------------------------------------------------------------------+
```

| Bits | Name | Access | Default | Description |
| :---: | :---: | :---: | :---: | :--- |
| `31:0` | `DIV[31:0]` | RO | `32'b0` | **Active Clock Prescaler Divider (Shadow):** Working clock division factor loaded from `PEND_DIV[i]` upon `cmd_apply` ($f_{\text{tick}} = f_{\text{clk}} / (\text{DIV} + 1)$). |

### 4.13 Active Repeat Register (`ACT_REPEAT[i]`)

**Offset address:** `0x002C`  
**Reset value:** `0x0000_0000`

```text
  31                                  ...                                  16
+-----------------------------------------------------------------------------+
|                                REPEAT[31:16]                                |
+-----------------------------------------------------------------------------+
  15                                  ...                                   0
+-----------------------------------------------------------------------------+
|                                 REPEAT[15:0]                                |
+-----------------------------------------------------------------------------+
```

| Bits | Name | Access | Default | Description |
| :---: | :---: | :---: | :---: | :--- |
| `31:0` | `REPEAT[31:0]` | RO | `32'b0` | **Active Burst Repeat Count (Shadow):** Working number of PWM periods to generate in Burst Mode loaded from `PEND_REPEAT[i]` upon `cmd_apply`. |

### 4.14 Prescaler Counter Register (`PSC_CNT[i]`)

**Offset address:** `0x0030`  
**Reset value:** `0x0000_0000`

```text
  31                                  ...                                  16
+-----------------------------------------------------------------------------+
|                                PSC_CNT[31:16]                               |
+-----------------------------------------------------------------------------+
  15                                  ...                                   0
+-----------------------------------------------------------------------------+
|                                PSC_CNT[15:0]                                |
+-----------------------------------------------------------------------------+
```

| Bits | Name | Access | Default | Description |
| :---: | :---: | :---: | :---: | :--- |
| `31:0` | `PSC_CNT[31:0]` | RO | `32'b0` | **Prescaler Counter:** Runtime clock divider counter for Channel `i` counting from `0` up to `ACT_DIV[i]`. Wraps to `0` and generates `tick_en` when `PSC_CNT[i] == ACT_DIV[i]`. |

### 4.15 Period Tick Counter Register (`PERIOD_CNT[i]`)

**Offset address:** `0x0034`  
**Reset value:** `0x0000_0000`

```text
  31                                  ...                                  16
+-----------------------------------------------------------------------------+
|                              PERIOD_CNT[31:16]                              |
+-----------------------------------------------------------------------------+
  15                                  ...                                   0
+-----------------------------------------------------------------------------+
|                               PERIOD_CNT[15:0]                              |
+-----------------------------------------------------------------------------+
```

| Bits | Name | Access | Default | Description |
| :---: | :---: | :---: | :---: | :--- |
| `31:0` | `PERIOD_CNT[31:0]` | RO | `32'b0` | **Period Tick Counter:** Runtime PWM period tick counter for Channel `i` counting from `0` up to `ACT_PERIOD[i] - 1` on each `tick_en`. |

### 4.16 Burst Repeat Counter Register (`REPEAT_CNT[i]`)

**Offset address:** `0x0038`  
**Reset value:** `0x0000_0000`

```text
  31                                  ...                                  16
+-----------------------------------------------------------------------------+
|                              REPEAT_CNT[31:16]                              |
+-----------------------------------------------------------------------------+
  15                                  ...                                   0
+-----------------------------------------------------------------------------+
|                               REPEAT_CNT[15:0]                              |
+-----------------------------------------------------------------------------+
```

| Bits | Name | Access | Default | Description |
| :---: | :---: | :---: | :---: | :--- |
| `31:0` | `REPEAT_CNT[31:0]` | RO | `32'b0` | **Burst Repeat Counter:** Runtime counter tracking the number of completed PWM periods for Channel `i` in Burst Mode (`0` to `ACT_REPEAT[i]`). |

### 4.17 Channel Status Register (`CH_STAT`)

**Offset address:** `0x003C`  
**Reset value:** `0x0000_0000`

```text
  31             ...             24   23               ...               16
+-----------------------------------+-----------------------------------------+
|             Reserved              |         CH_UPDATE_PENDING[7:0]          |
+-----------------------------------+-----------------------------------------+
  15             ...              8    7                ...                0
+-----------------------------------+-----------------------------------------+
|          CH_RUNNING[7:0]          |              CH_READY[7:0]              |
+-----------------------------------+-----------------------------------------+
```

| Bits | Name | Access | Default | Description |
| :---: | :---: | :---: | :---: | :--- |
| `31:24` | `Reserved` | RO | `8'b0` | Reserved. Must be kept at reset value (`0`). |
| `23:16` | `CH_UPDATE_PENDING[7:0]` | RO | `8'b0` | **Channel Update Pending Flags (`[3*N_CH-1:2*N_CH]`):**<br>`0`: No pending shadow update waiting on Channel `i`.<br>`1`: Channel `i` has an accepted `cmd_apply` waiting for the next Period Boundary. |
| `15:8` | `CH_RUNNING[7:0]` | RO | `8'b0` | **Channel Running Flags (`[2*N_CH-1:N_CH]`):**<br>`0`: Channel `i` is idle/stopped.<br>`1`: Channel `i` is actively generating PWM waveforms. |
| `7:0` | `CH_READY[7:0]` | RO | `8'b0` | **Channel Ready Flags (`[N_CH-1:0]`):**<br>`0`: Channel `i` is unconfigured or currently running.<br>`1`: Channel `i` holds a valid Active Configuration, is `IDLE`, and is ready for `cmd_start`. |

### 4.18 Interrupt Status Register (`IRQ_STAT`)

**Offset address:** `0x0040`  
**Reset value:** `0x0000_0000`

```text
  31                                  ...                                  16
+-----------------------------------------------------------------------------+
|                                  Reserved                                   |
+-----------------------------------------------------------------------------+
  15             ...              8    7                ...                0
+-----------------------------------+-----------------------------------------+
|            CFG_ERR[7:0]           |               CH_DONE[7:0]              |
+-----------------------------------+-----------------------------------------+
```

| Bits | Name | Access | Default | Description |
| :---: | :---: | :---: | :---: | :--- |
| `31:16` | `Reserved` | RO | `16'b0` | Reserved. Must be kept at reset value (`0`). |
| `15:8` | `CFG_ERR[7:0]` | RO | `8'b0` | **Configuration Error Sticky Flags (`[2*N_CH-1:N_CH]`):**<br>`0`: No configuration error pending on Channel `i`.<br>`1`: Invalid Pending Configuration rejected on `cmd_apply` for Channel `i`. Cleared via `irq_eoi[N_CH + i]`. |
| `7:0` | `CH_DONE[7:0]` | RO | `8'b0` | **Channel Done Sticky Flags (`[N_CH-1:0]`):**<br>`0`: Channel `i` has not completed One-shot/Burst operation.<br>`1`: Channel `i` completed One-shot (`1` period) or Burst (`REPEAT` periods) generation. Cleared via `irq_eoi[i]`. |

---

## 5. Functional Description

### 5.1 FSM (Master Overview of All Sub-FSMs)
The master state machine combines all states from the five functional sub-FSMs of `PWM_CORE` into a single unified state diagram. Every state in the master diagram belongs to one of the five functional groups defined below.

![PWM Controller Master FSM](../assets/fsm_png/FSM.png)

#### 5.1.1 Command & Synchronous Start/Stop Control States
- **`ST_IDLE`**: Initial state after reset (`rst_n == 0`); the channel is unconfigured (`ch_ready[i] = 0`, `ch_running[i] = 0`) and `pwm_out[i]` is driven to `0`.
- **`ST_CH_READY`**: Channel holds a valid Active Configuration (`ch_ready[i] = 1`, `ch_running[i] = 0`) and drives `pwm_out[i] = ACT_CTRL[i].IDLE_LEVEL` while waiting for a command.
- **`ST_CMD_PRIO_EVAL`**: Evaluates rising-edge commands (`cmd_start`, `cmd_stop`) qualified by `cmd_ch_mask[i]`. Enforces `cmd_stop` priority over `cmd_start` if both occur simultaneously.
- **`ST_SYNC_START`**: Synchronously initializes prescaler and period counters across all masked ready channels on the same rising `clk` edge (`ch_running[i] = 1`, `ch_ready[i] = 0`).
- **`ST_FORCE_STOP`**: Immediately stops PWM generation on `cmd_stop` or mode completion, resets runtime counters, drives `pwm_out[i]` to `ACT_CTRL[i].IDLE_LEVEL`, and returns to `ST_CH_READY`.

#### 5.1.2 Configuration Validation & Shadow Update States
- **`ST_PEND_LATCH`**: Latches `cfg_period`, `cfg_width`, `cfg_phase`, `cfg_div`, `cfg_mode`, `cfg_repeat`, `cfg_polarity`, and `cfg_idle_level` into the Pending Configuration bank of channel `cfg_ch_id` when `cfg_we == 1`.
- **`ST_APPLY_REQ`**: Triggered by a rising edge on `cmd_apply` with `cmd_ch_mask[i] == 1` to begin validating the channel's Pending Configuration.
- **`ST_RULE_CHECK`**: Verifies hardware constraints (`PERIOD > 0`, `WIDTH <= PERIOD`, `PHASE + WIDTH <= PERIOD`). Branches to `ST_CFG_ERR` if invalid, or to `ST_CH_STATE_CHK` if valid.
- **`ST_CH_STATE_CHK`**: Checks whether the channel is currently `IDLE` (`ch_running[i] == 0`) or `RUNNING` (`ch_running[i] == 1`).
- **`ST_ACT_LOAD_IMM`**: Immediately copies the validated Pending Configuration into the Active Configuration when `ch_running[i] == 0` and transitions to `ST_CH_READY`.
- **`ST_WAIT_BOUNDARY`**: Asserts `ch_update_pending[i] = 1` when `cmd_apply` is accepted while `ch_running[i] == 1`, holding the update until the current period finishes.
- **`ST_ACT_LOAD_SYNC`**: Atomically transfers the validated Pending Configuration into the Active Configuration at `period_boundary` and clears `ch_update_pending[i] = 0`.

#### 5.1.3 Operation Mode & Repeat Control States
- **`ST_MODE_DECIDE`**: Branches execution based on `ACT_CTRL[i].MODE`: Continuous (`2'b00`), One-shot (`2'b01`), or Burst (`2'b10`).
- **`ST_CONT_RUN`**: Configures the channel to repeat PWM periods indefinitely until `cmd_stop`.
- **`ST_ONESHOT_RUN`**: Configures the channel to generate exactly one PWM period before transitioning to `ST_MODE_DONE`.
- **`ST_BURST_INIT`**: Clears the burst repeat counter (`REPEAT_CNT[i] = 0`) at the start of Burst Mode.
- **`ST_BURST_RUN`**: Executes active PWM periods in Burst Mode and increments `REPEAT_CNT[i]` at each period boundary.
- **`ST_REPEAT_CHK`**: Compares `REPEAT_CNT[i]` against `ACT_REPEAT[i]`; loops back to `ST_BURST_RUN` while `rep_cnt < repeat`, or transitions to `ST_MODE_DONE` when `rep_cnt == repeat`.

#### 5.1.4 Waveform & Timer Engine States
- **`ST_TMR_INIT`**: Initializes `PSC_CNT[i] = 0` and `PERIOD_CNT[i] = 0` when the channel starts running.
- **`ST_PSC_COUNT`**: Increments `PSC_CNT[i]` on each `clk` cycle while `psc_cnt < div`. When `PSC_CNT[i] == ACT_DIV[i]`, wraps `PSC_CNT[i]` to `0`, asserts `tick_en`, and advances to `ST_WIN_EVAL`.
- **`ST_WIN_EVAL`**: Compares `PERIOD_CNT[i]` against `ACT_PHASE[i]` and `ACT_PHASE[i] + ACT_WIDTH[i]` to determine the waveform phase region.
- **`ST_PHASE_DELAY`**: Drives `pwm_out[i]` to the inactive polarity level while `PERIOD_CNT[i] < ACT_PHASE[i]`.
- **`ST_PULSE_ACTIVE`**: Drives `pwm_out[i]` to the active polarity level (`~ACT_CTRL[i].POLARITY`) while `ACT_PHASE[i] <= PERIOD_CNT[i] < ACT_PHASE[i] + ACT_WIDTH[i]`.
- **`ST_PULSE_INACTIVE`**: Drives `pwm_out[i]` to the inactive polarity level while `PERIOD_CNT[i] >= ACT_PHASE[i] + ACT_WIDTH[i]`.
- **`ST_PERIOD_INC`**: Increments `PERIOD_CNT[i]` on each `tick_en` while `cnt < period - 1` and loops back to `ST_PSC_COUNT`.
- **`ST_PERIOD_WRAP`**: Wraps `PERIOD_CNT[i]` to `0` when `cnt == period - 1` and generates the `period_boundary` trigger for shadow updates and mode/repeat evaluation.

#### 5.1.5 Sticky Interrupt & EOI Controller States
- **`ST_CFG_ERR`**: Latches a Configuration Error event (`cfg_err_evt[i]`) for bit `N_CH + i` when an invalid configuration is rejected on `cmd_apply`.
- **`ST_MODE_DONE`**: Latches a Channel Done event (`ch_done_evt[i]`) for bit `i` when One-shot or Burst execution finishes its required period(s).
- **`ST_STATUS_STICKY`**: Sets and holds `irq_status[k] = 1`.
- **`ST_MASK_CHECK`**: Checks `irq_enable[k]` to determine whether the pending status bit asserts the external `irq` pin.
- **`ST_PENDING_MASKED`**: Holds `irq_status[k] = 1` with `irq` unasserted (`irq_enable[k] == 0`) until enabled or cleared by `irq_eoi[k]`.
- **`ST_IRQ_ASSERT`**: Drives global `irq = 1` while `irq_status[k] & irq_enable[k]` is active.
- **`ST_EOI_PRIO_EVAL`**: Evaluates `irq_eoi[k] == 1` at the rising clock edge; if a new hardware event occurs simultaneously (`new_evt == 1`), keeps `irq_status[k] = 1` (`ST_STATUS_STICKY`), otherwise clears the bit (`ST_IRQ_CLEAR`).
- **`ST_IRQ_CLEAR`**: Holds `irq_status[k] = 0` until the next hardware event.

---

### 5.2 Function 1: Configuration Validation & Shadow Update (`config_shadow_fsm`)
This sub-FSM manages level-based writes (`cfg_we`) into the Pending Configuration bank, hardware rule checking upon `cmd_apply`, immediate Active loading when `IDLE`, and glitch-free Period Boundary shadow loading when `RUNNING` (`FR05`).

![Configuration Validation & Shadow Update FSM](../assets/fsm_png/config_shadow_fsm.png)

#### Signal Sequence Waveform (WaveDrom)

![Configuration Validation & Shadow Update FSM](../assets/waveform_png/config_shadow_timing.png)



---

### 5.3 Function 2: Command & Synchronous Start/Stop Control (`cmd_sync_ctrl_fsm`)
This sub-FSM detects rising edges on `cmd_start` and `cmd_stop`, enforces `STOP` priority over `START` when both occur simultaneously, and synchronously starts or stops all channels selected by `cmd_ch_mask` (`FR04`).

![Command & Synchronous Start/Stop FSM](../assets/fsm_png/cmd_sync_ctrl_fsm.png)

#### Signal Sequence Waveform (WaveDrom)

![Command & Synchronous Start/Stop timing](../assets/waveform_png/cmd_sync_ctrl_timing.png)

---

### 5.4 Function 3: PWM Waveform & Timer Engine (`waveform_timer_fsm`)
This sub-FSM implements the per-channel Prescaler (`DIV`), Period Tick Counter (`PERIOD`), Phase Delay comparator (`PHASE`), Pulse Width comparator (`WIDTH`), and Polarity inversion (`FR01`, `FR02`).

![Waveform & Timer Engine FSM](../assets/fsm_png/waveform_timer_fsm.png)

#### Signal Sequence Waveform (WaveDrom)

![PWM Waveform & Timer Engine timing](../assets/waveform_png/waveform_timer_timing.png)



---

### 5.5 Function 4: Operation Mode & Repeat Control (`mode_repeat_fsm`)
This sub-FSM controls Continuous (`2'b00`), One-shot (`2'b01`), and Burst (`2'b10`) execution across PWM period boundaries (`FR03`).

![Operation Mode & Repeat Control FSM](../assets/fsm_png/mode_repeat_fsm.png)

#### Signal Sequence Waveform (WaveDrom)

![Operation Mode & Repeat Control FSM](../assets/waveform_png/mode_repeat_timing.png)



---

### 5.6 Function 5: Sticky Interrupt & EOI Controller (`irq_ctrl_fsm`)
This sub-FSM latches `Channel Done` (`irq_status[N_CH-1:0]`) and `Configuration Error` (`irq_status[2*N_CH-1:N_CH]`) events, applies `irq_enable`, and clears sticky bits via `irq_eoi` with hardware set priority (`FR06`).

![Sticky Interrupt & EOI Controller FSM](../assets/fsm_png/irq_ctrl_fsm.png)

#### Signal Sequence Waveform (WaveDrom)

![Sticky Interrupt & EOI Controller FSM](../assets/waveform_png/irq_ctrl_timing.png)



---

### 5.7 Software Programming Model & Examples

#### 5.7.1 General Operation Sequence
1. **Configure:** Select target channel via `cfg_ch_id`, drive `cfg_*` parameters, and assert `cfg_we = 1` for one `clk` cycle.
2. **Apply:** Set `cmd_ch_mask` for target channel(s) and generate a rising edge on `cmd_apply`.
3. **Verify Ready:** Check `ch_ready[i] == 1` (and ensure no `Configuration Error` in `irq_status[2*N_CH-1:N_CH]`).
4. **Start:** Set `cmd_ch_mask` and generate a rising edge on `cmd_start` to begin PWM generation.
5. **Runtime Shadow Update:** Write new `cfg_*` values with `cfg_we = 1` and issue `cmd_apply` while `ch_running[i] == 1`; update takes effect at the next Period Boundary.
6. **Stop:** Set `cmd_ch_mask` and generate a rising edge on `cmd_stop` to halt channel(s) and return `pwm_out` to `cfg_idle_level`.
7. **Interrupt Handling:** Read `irq_status`, service the event, and pulse the corresponding bit(s) in `irq_eoi` for one `clk` cycle.

#### 5.7.2 Multi-Application Configuration Table (`clk = 120 MHz`, `DIV = 0`)

| Parameter | Camera (`CH0–CH3`) | DC Motor (`CH4`) | Servo (`CH5`) | LED (`CH6`) |
| :--- | :---: | :---: | :---: | :---: |
| **Target Frequency** | `30 Hz` | `20 kHz` | `50 Hz` | `1 kHz` |
| **`PERIOD`** | `4,000,000` | `6,000` | `2,400,000` | `120,000` |
| **`WIDTH`** | `12,000` (`100 µs`) | `1,800` (`30%`) | `180,000` (`1.5 ms`) | `60,000` (`50%`) |
| **`PHASE`** | `0` | `0` | `0` | `0` |
| **`MODE`** | Continuous (`00`) | Continuous (`00`) | Continuous (`00`) | Continuous (`00`) |

### 5.8 Design Constraints Summary
- `PERIOD > 0`, `WIDTH <= PERIOD`, and `PHASE + WIDTH <= PERIOD`.
- Invalid configurations must be rejected upon `cmd_apply` and flagged in `irq_status[2*N_CH-1:N_CH]`.
- `cmd_start` is only accepted when the target channel holds a valid Active Configuration.
- Upon `cmd_stop` (or mode completion), `pwm_out` returns to the configured `cfg_idle_level`.
- If `cmd_start` and `cmd_stop` occur simultaneously for the same channel, `cmd_stop` takes priority.

---

## 6. Submodule Architecture & Specification

### 6.1 Submodule 1: PWM Array Top (`PWM_Core Top Level`)
The top-level hardware architecture of `PWM_CORE` partitions the design into modular blocks interconnecting with the `PWM Channel Array` (`Channel 0` to `Channel N_CH-1`):

![PWM Core Top-Level Architecture](../assets/module_submodule_png/PWM_Channel.png)

---

### 6.2 Submodule 2: Command Controller (`Command_Controller`)

#### 6.2.1 Functional Overview
The **Command Controller** processes external command inputs (`cmd_apply`, `cmd_start`, `cmd_stop`) and the channel selection bitmask (`cmd_ch_mask[N_CH-1:0]`) to generate synchronous, single-cycle per-channel command pulses (`apply_pulse`, `start_pulse`, `stop_pulse`) for the `PWM Channel Array`.

Key hardware responsibilities:
1. **Synchronous Rising-Edge Detection (`0 -> 1`):** Samples `cmd_apply`, `cmd_start`, and `cmd_stop` on each rising edge of `clk`. Holding a command signal `HIGH` across multiple clock cycles produces only a single `1`-clock-cycle pulse on the `0 -> 1` transition.
2. **Deterministic Stop-over-Start Priority:** Enforces `cmd_stop` priority over `cmd_start`. If both `cmd_start` and `cmd_stop` exhibit a rising edge on the same `clk` cycle, the start pulse is suppressed (`start_valid = start_edge & ~stop_edge`) and only `stop_pulse` is asserted.
3. **Multi-Channel Bitmask Qualification:** Replicates each 1-bit command edge across `N_CH` bits and performs a bitwise `AND` with `cmd_ch_mask[N_CH-1:0]` so all masked channels receive their command pulse simultaneously on the same clock cycle.

![Command Controller Architecture](../assets/module_submodule_png/Command_Controller.png)

#### 6.2.2 Parameters & IO Interface

| Signal / Parameter | Direction | Width | Description |
| :--- | :---: | :---: | :--- |
| `N_CH` | Parameter | — | Number of PWM channels (default `8`). |
| `clk` | Input | `1` | System clock signal. |
| `rst_n` | Input | `1` | Active-low reset signal. |
| `cmd_apply` | Input | `1` | Rising-edge triggered configuration apply command (`Pending` $\rightarrow$ `Active`). |
| `cmd_start` | Input | `1` | Rising-edge triggered channel start command. |
| `cmd_stop` | Input | `1` | Rising-edge triggered channel stop command. |
| `cmd_ch_mask` | Input | `N_CH` | Channel target bitmask (`Bit i = 1`: target Channel `i`, `Bit i = 0`: ignore Channel `i`). |
| `apply_pulse` | Output | `N_CH` | Per-channel 1-cycle configuration apply trigger pulse vector (`apply_pulse[N_CH-1:0]`). |
| `start_pulse` | Output | `N_CH` | Per-channel 1-cycle start trigger pulse vector (`start_pulse[N_CH-1:0]`). |
| `stop_pulse` | Output | `N_CH` | Per-channel 1-cycle stop trigger pulse vector (`stop_pulse[N_CH-1:0]`). |

#### 6.2.3 Internal Architecture & Hardware Logic
1. **Delayed Input Registers (1-Bit D Flip-Flops):**
   - On `!rst_n`: `cmd_apply_d <= 1'b0`, `cmd_start_d <= 1'b0`, `cmd_stop_d <= 1'b0`.
   - On `posedge clk`: `cmd_apply_d <= cmd_apply`, `cmd_start_d <= cmd_start`, `cmd_stop_d <= cmd_stop`.
2. **Rising-Edge Detectors:**
   - `apply_edge = cmd_apply & ~cmd_apply_d`
   - `start_edge = cmd_start & ~cmd_start_d`
   - `stop_edge  = cmd_stop  & ~cmd_stop_d`
3. **Priority Gating & Channel Mask Distribution:**
   - `apply_pulse[N_CH-1:0] = {N_CH{apply_edge}} & cmd_ch_mask[N_CH-1:0]`
   - `start_pulse[N_CH-1:0] = {N_CH{start_edge & ~stop_edge}} & cmd_ch_mask[N_CH-1:0]`
   - `stop_pulse[N_CH-1:0]  = {N_CH{stop_edge}} & cmd_ch_mask[N_CH-1:0]`

---

### 6.3 Submodule 3: Status Aggregation (`Status_Aggregation`)

#### 6.3.1 Functional Overview
The **Status Aggregation** block collects the per-channel real-time status flags (`ready[i]`, `running[i]`, `update_pending[i]`) from all `N_CH` channels in the `PWM Channel Array` and aggregates them into the top-level `N_CH`-bit status output vectors (`ch_ready`, `ch_running`, `ch_update_pending`).

Key hardware responsibilities:
- **Zero-Latency Combinational Aggregation:** Purely combinational bus concatenation without registers (`clk` or `rst_n`), ensuring top-level status outputs reflect internal channel state transitions on the exact same clock edge.

![Status Aggregation Architecture](../assets/module_submodule_png/Status_Aggregation.png)

#### 6.3.2 Parameters & IO Interface

| Signal / Parameter | Direction | Width | Description |
| :--- | :---: | :---: | :--- |
| `N_CH` | Parameter | — | Number of PWM channels (default `8`). |
| `ready` | Input | `N_CH` | Per-channel ready status inputs (`ready[N_CH-1:0]`) from `PWM Channel Array`. |
| `running` | Input | `N_CH` | Per-channel running status inputs (`running[N_CH-1:0]`) from `PWM Channel Array`. |
| `update_pending` | Input | `N_CH` | Per-channel shadow update pending inputs (`update_pending[N_CH-1:0]`) from `PWM Channel Array`. |
| `ch_ready` | Output | `N_CH` | Top-level aggregated Channel Ready status output vector (`ch_ready[N_CH-1:0]`). |
| `ch_running` | Output | `N_CH` | Top-level aggregated Channel Running status output vector (`ch_running[N_CH-1:0]`). |
| `ch_update_pending` | Output | `N_CH` | Top-level aggregated Channel Update Pending status output vector (`ch_update_pending[N_CH-1:0]`). |

#### 6.3.3 Internal Architecture & Hardware Logic
For each channel index `i` (`0` to `N_CH-1`), the block maps channel status bit `i` directly to bit `i` of the corresponding top-level status bus:
- `ch_ready[N_CH-1:0]          = ready[N_CH-1:0]`
- `ch_running[N_CH-1:0]        = running[N_CH-1:0]`
- `ch_update_pending[N_CH-1:0] = update_pending[N_CH-1:0]`

---

## 7. History

| Version | Date | Author | Description of Changes |
| :---: | :---: | :--- | :--- |
| `v1.0` | 2026-11-10 | Luan Nguyen | Initial Version |
| `v1.1` | 2026-11-10 | Luan Nguyen | Add feauture: Overview, Block Diagram, FSM, Register Table, Register Description, Interface IO Table|
| `v1.2` | 2026-11-13 | Tran Truong | Add feauture: Waveform Table, Waveform Description, Timing Diagram |
| `v1.3` | 2026-11-13 | Tran Truong | Fixing: Register Description & IO PORT List |
| `v1.4` | 2026-11-27 | Luan Nguyen | Add Submodule Specification: PWM Array Top, Command Controller, and Status Aggregation |