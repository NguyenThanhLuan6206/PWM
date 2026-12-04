# Stage 01 Intake Validation Report (`PWM_CORE`)

- **Project:** Multi-Channel Pulse Width Modulation Generator IP Core (`PWM_CORE`)
- **Top-Level RTL Module:** `pwm_core`
- **Target FPGA Board / Device:** AMD/Xilinx Virtex UltraScale+ VCU118 (`XCVU9P-L2FLGA2104E` / `xcvu9p-flga2104-2L-e`)
- **Manifest Audited:** `inputs/input_manifest.md` (`v1.2.0`, dated `2026-12-04`)
- **Config Audited:** `inputs/run_config.yaml` (`schema_version: 1.2`, `project.version: 1.6.0`)
- **Audit Timestamp:** `2026-12-04 16:34 (+07:00)`
- **Gatekeeper Verdict:** **PASS** *(All 5 Gatekeeper Criteria verified — Stage 02 `02_extract/` UNLOCKED)*

---

## 1. Executive Summary & Gatekeeper Scorecard

This report records the Stage 01 (`01_intake/`) audit of all Stage 00 (`inputs/`) artifacts against the five Gatekeeper Readiness Criteria defined in Section 6 of `inputs/input_manifest.md` (`v1.2.0`).

| # | Gatekeeper Criterion | Status | Summary of Verification |
| :---: | :--- | :---: | :--- |
| **1** | **File Existence & Integrity (Path, Size & SHA-256)** | **PASS** | `16/16` manifest-registered files (`IN-01`..`IN-04`, `SCH-01`..`SCH-06`, `FSM-00`..`FSM-05`) exist at their exact paths under `inputs/`, `inputs/design/`, and `inputs/fsm/` and match their recorded byte sizes and SHA-256 checksums (`0` unregistered files, `0` missing files). |
| **2** | **XML Well-Formedness (`.drawio` & `.xml`)** | **PASS** | `inputs/PWM.drawio` (`12` tabs, `624` `mxCell`s) and all `12` standalone `.xml` sheets (`6` in `inputs/design/`, `6` in `inputs/fsm/`) parse cleanly as valid Draw.io `<mxfile>` / `<mxGraphModel>` documents with exact 1-to-1 tab-to-file correspondence. |
| **3** | **Specification Completeness (`specification.md`)** | **PASS** | `v1.6` (`63,035` bytes) verified. All 6 required sections (`1. Overview` through `6. Submodule Architecture & Specification`, covering all 5 submodules `6.1`–`6.5`) plus `7. History` are present, and all `17/17` embedded PNG links resolve to existing assets. |
| **4** | **Coding Rules Completeness (`rtl_coding_rules.md`)** | **PASS** | `v2.0` (`25,888` bytes) verified. All **9 sections** and **35 rules (`RULE-01`..`RULE-35`)**, including the Vivado Built-In RTL Linter compliance table (`RULE-35`) for `XCVU9P-L2FLGA2104E`, are present. |
| **5** | **Configuration Lock (`run_config.yaml`)** | **PASS** | Valid YAML (`schema_version: "1.2"`, `15,642` bytes), `project.version: "1.6.0"`, top module `pwm_core`, parameters (`N_CH=8`, `CNT_W=32`, `CH_ID_W=3`), clock/reset (`clk`, `rst_n`), `35` coding rules, all 7 stage directories, and all `21/21` referenced `inputs/...` and `assets/...` paths verified (`0` missing). |

> **Stage 02 (`02_extract/`) Unlock Status:** **UNLOCKED** — All Stage 00 inputs are validated, integrity-locked, and ready for automated extraction.

---

## 2. File Existence, Size & SHA-256 Integrity Audit

### 2.1 Primary Design & Configuration Inputs (`IN-01` .. `IN-04`)

| ID | File Path | Version | Expected Bytes | Actual Bytes | SHA-256 Checksum | Status |
| :--- | :--- | :---: | :---: | :---: | :--- | :---: |
| `IN-01` | `inputs/specification.md` | `v1.6` | `63,035` | `63,035` | `aa8e3ec08ead12fb494d597316f887d4ad40ec11002dc3f537f33c71f1b4332d` | **PASS** |
| `IN-02` | `inputs/rtl_coding_rules.md` | `v2.0` | `25,888` | `25,888` | `c600f8537d23aefead42ad3a963ced9b75deeaf7d94447555fc7e9d190756ed0` | **PASS** |
| `IN-03` | `inputs/PWM.drawio` | `v1.6` | `235,978` | `235,978` | `c7de631955865d80a77cab33d8ebb34199f43c464cb64dac606796282a9d5d69` | **PASS** |
| `IN-04` | `inputs/run_config.yaml` | `v1.2` | `15,642` | `15,642` | `5288b345f4c924734f290f20eaa2c818b007977751336f8c2cce26a128c4d915` | **PASS** |

### 2.2 Structural & Submodule Schematic Sheets (`SCH-01` .. `SCH-06`)

| ID | File Path | Target Module | Expected Bytes | Actual Bytes | SHA-256 Checksum | Status |
| :--- | :--- | :--- | :---: | :---: | :--- | :---: |
| `SCH-01` | `inputs/design/Block_diagram.xml` | `pwm_core` | `33,550` | `33,550` | `15bef0afa8063c78edc4ae930d63f1214e488a55cb589c7e43a26fe4a8a93ab3` | **PASS** |
| `SCH-02` | `inputs/design/Command_Controller.xml` | `pwm_command_controller` | `21,597` | `21,597` | `7d7daa3a18ecaeec259e25c96857be86f6f71e87f2de212118cc1d47b26a44d5` | **PASS** |
| `SCH-03` | `inputs/design/PWM_Channel_Array.xml` | `pwm_channel` | `52,282` | `52,282` | `b2cb116f63ad86ba86fdd0d9a24b40ba939689baeb1af0bdf1ca44aa250ee2c6` | **PASS** |
| `SCH-04` | `inputs/design/Status_Aggregation.xml` | `pwm_status_aggregation` | `16,515` | `16,515` | `bf87c4aa24e25bad55564c6b5f61442dffca7f5e66bfc75ccf1b2270d0cccd3b` | **PASS** |
| `SCH-05` | `inputs/design/pwm_config_decoder.xml` | `pwm_config_decoder` | `11,189` | `11,189` | `9ef32d18b9108da7481c4af3c64760b15c70d4b5e71ebbd1b70eb9e86a596742` | **PASS** |
| `SCH-06` | `inputs/design/Interrupt_Controller.xml` | `pwm_interrupt_controller` | `9,812` | `9,812` | `c6b25af5a4aa2d60d29e7918d5c91d6feb5556bd267092c098dde149f8df7028` | **PASS** |

### 2.3 Finite State Machine (FSM) Sheets (`FSM-00` .. `FSM-05`)

| ID | File Path | FSM / Functional Group | Expected Bytes | Actual Bytes | SHA-256 Checksum | Status |
| :--- | :--- | :--- | :---: | :---: | :--- | :---: |
| `FSM-00` | `inputs/fsm/fsm.xml` | Master FSM Overview | `33,334` | `33,334` | `642e6d790a28df5737474b568d09ebfd0136814117c28cd5b6458d0dc4c5d1d0` | **PASS** |
| `FSM-01` | `inputs/fsm/cmd_sync_ctrl_fsm.xml` | Command & Sync Start/Stop (`5.1.1`, `5.3`) | `5,174` | `5,174` | `65bdf597205c9a12a3de9a902b8477cbf8136446411054d4877dc6b45f60b626` | **PASS** |
| `FSM-02` | `inputs/fsm/config_shadow_fsm.xml` | Config Validation & Shadow Update (`5.1.2`, `5.2`) | `8,804` | `8,804` | `eef8892d04d7b19cbba6e69f2012fb2b3b06791835fc6b0f6099d18bb5362763` | **PASS** |
| `FSM-03` | `inputs/fsm/waveform_timer_fsm.xml` | Waveform & Timer Engine (`5.1.4`, `5.4`) | `8,538` | `8,538` | `623ffcaf0a95e6e07896df7b3a869c0ab923168b5c03bed71d4f7575db303c5b` | **PASS** |
| `FSM-04` | `inputs/fsm/mode_repeat_fsm.xml` | Operation Mode & Repeat Control (`5.1.3`, `5.5`) | `8,936` | `8,936` | `7ecc8e12c09fb43474b06f8a76ee4507b5128db8a32510cfd592d625e9262693` | **PASS** |
| `FSM-05` | `inputs/fsm/irq_ctrl_fsm.xml` | Sticky Interrupt & EOI Controller (`5.1.5`, `5.6`) | `7,137` | `7,137` | `c1bf594483576f56a1f0ff28008fb6edc0cdfe9a367a488ccb9b925ff96e637b` | **PASS** |

- **Unregistered Files in `inputs/`:** `0`
- **Missing Files:** `0`

---

## 3. XML Well-Formedness & Draw.io Sheet Structure Audit

All `13` XML/Draw.io files under `inputs/` parsed cleanly with valid `<mxfile>`, `<diagram>`, `<mxGraphModel>`, and `<mxCell>` nodes:

| File Path | XML Valid | Root | Diagrams | `mxGraphModel` | `mxCell` | Matching `PWM.drawio` Tab |
| :--- | :---: | :---: | :---: | :---: | :---: | :--- |
| `inputs/PWM.drawio` | **PASS** | `mxfile` | `12` | `12` | `624` | *(Master file containing all 12 tabs)* |
| `inputs/design/Block_diagram.xml` | **PASS** | `mxfile` | `1` | `1` | `82` | `Block_diagram` |
| `inputs/design/Command_Controller.xml` | **PASS** | `mxfile` | `1` | `1` | `62` | `Command_Controller` |
| `inputs/design/PWM_Channel_Array.xml` | **PASS** | `mxfile` | `1` | `1` | `135` | `PWM_Channel_Array` |
| `inputs/design/Status_Aggregation.xml` | **PASS** | `mxfile` | `1` | `1` | `44` | `Status_Aggregation` |
| `inputs/design/pwm_config_decoder.xml` | **PASS** | `mxfile` | `1` | `1` | `25` | `pwm_config_decoder` |
| `inputs/design/Interrupt_Controller.xml` | **PASS** | `mxfile` | `1` | `1` | `26` | `Interrupt_Controller` |
| `inputs/fsm/fsm.xml` | **PASS** | `mxfile` | `1` | `1` | `112` | `FSM` |
| `inputs/fsm/cmd_sync_ctrl_fsm.xml` | **PASS** | `mxfile` | `1` | `1` | `20` | `cmd_sync_ctrl_fsm` |
| `inputs/fsm/config_shadow_fsm.xml` | **PASS** | `mxfile` | `1` | `1` | `32` | `config_shadow_fsm` |
| `inputs/fsm/waveform_timer_fsm.xml` | **PASS** | `mxfile` | `1` | `1` | `29` | `waveform_timer_fsm` |
| `inputs/fsm/mode_repeat_fsm.xml` | **PASS** | `mxfile` | `1` | `1` | `33` | `mode_repeat_fsm` |
| `inputs/fsm/irq_ctrl_fsm.xml` | **PASS** | `mxfile` | `1` | `1` | `24` | `irq_ctrl_fsm` |

---

## 4. Specification & Asset Cross-Check (`inputs/specification.md`)

- **Version:** `v1.6` (`2026-12-04`, `63,035` bytes) — matches `input_manifest.md` and `run_config.yaml` (`1.6.0`).
- **Required Sections:** Sections 1–6 (covering all 5 submodules `6.1`–`6.5`) plus Section 7 (`History`) — **ALL PRESENT**.
- **Embedded Image Links:** `17/17` Markdown image links in `inputs/specification.md` resolve to existing files in `assets/`.

---

## 5. Coding Rules Completeness Audit (`inputs/rtl_coding_rules.md`)

- **Version:** `v2.0` (`25,888` bytes) targeting `PWM_CORE` on AMD/Xilinx VCU118 (`XCVU9P-L2FLGA2104E`).
- **Sections & Rules:** All **9 sections** and **35 rules (`RULE-01`..`RULE-35`)** verified, including the Vivado Built-In RTL Linter compliance table (`ASSIGN-1`..`12`, `INFER-1`..`4`, `CLOCK-1`, `RESET-1`..`3`, `QOR-1`).

---

## 6. Configuration Lock (`inputs/run_config.yaml`)

- **Alignment:** `schema_version: "1.2"`, `project.version: "1.6.0"`, top module `pwm_core`, parameters (`N_CH = 8`, `CNT_W = 32`, `CH_ID_W = 3`), clock/reset (`clk`, `rst_n`), `35` coding rules, all 7 stage directories, and `21/21` referenced `inputs/...` and `assets/...` paths verified (`0` missing).

---

## 7. Non-Blocking Notes (for Stage 02 / Stage 04 Awareness)

- `inputs/specification.md` Section 2 numbering skips `2.2` (`2.1 Hardware Parameters` → `2.3 Clock & Reset Interface`) — purely editorial.
- `inputs/design/Block_diagram.xml` and `inputs/design/Interrupt_Controller.xml` use internal XML tab name `<diagram name="Trang-1">`; Stage 02 (`02_extract/`) should key standalone XML files by filename rather than `<diagram name="...">`.
- `inputs/fsm/fsm.xml` uses lowercase `fsm` while the corresponding `PWM.drawio` tab and PNG use uppercase `FSM` (`FSM.png`) — harmless on Windows/case-insensitive matching.
