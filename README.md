# PWM Design with Codex Skill Workflow

An automated, stage-gated hardware design repository that converts visual circuit schematics (**Draw.io**) and text specifications (**Markdown**) into verified **SystemVerilog RTL** for a **Pulse Width Modulation (PWM)** controller, powered by **Codex Skills**.

---

## Workflow Overview

Instead of generating RTL directly from raw prompts—which can lead to ambiguity and design bugs—this repository uses a **stage-gated pipeline (Stage 00 to Stage 07)**. Each stage reads artifacts from the previous directory, performs a focused transformation or verification step, and writes structured outputs (JSON, Markdown reports, or SystemVerilog) into its corresponding stage directory.

![Codex Skills Workflow Overview](assets/workflow_png/workflow_overview.png)

```text
[00: inputs/] ──► 01_intake ──► 02_extract ──► 03_design_ir ──► 04_reconcile ──► 05_generate_rtl ──► 06_verify ──► 07_deliver
```

---

## Repository Directory Structure

```text
PWM/
├── inputs/                 # Stage 00: Raw design inputs & pipeline configuration
│   ├── *.drawio            # Detailed circuit schematic (Draw.io)
│   ├── design_spec.md      # Functional & interface specification
│   ├── rtl_coding_rules.md # SystemVerilog coding guidelines & conventions
│   ├── symbol_library/     # Hardware symbol definitions
│   ├── input_manifest.md   # Inventory & version tracking of input files
│   └── run_config.yaml     # Pipeline execution configuration
│
├── 01_intake/              # Stage 01: Input validation & readiness check
│   └── intake_report.md
│
├── 02_extract/             # Stage 02: Raw data extraction from Draw.io & Spec
│   ├── drawio_extract.json
│   ├── spec_extract.json
│   ├── shards/
│   └── extraction_report.md
│
├── 03_design_ir/           # Stage 03: Unified Design Intermediate Representation (IR)
│   ├── design_ir.json
│   ├── module_list.json
│   ├── signal_list.json
│   ├── fsm_list.json
│   ├── coverage_map.md
│   └── ir_report.md
│
├── 04_reconcile/           # Stage 04: Cross-checking IR against Specification
│   ├── consistency_matrix.md
│   ├── open_questions.md
│   ├── resolved_decisions.md
│   ├── reconcile_report.md
│   └── approved_ir.json
│
├── 05_generate_rtl/        # Stage 05: SystemVerilog RTL generation
│   ├── rtl/
│   │   ├── top_module.sv
│   │   └── sub_module.sv
│   ├── generation_report.md
│   └── traceability_map.md
│
├── 06_verify/              # Stage 06: Lint check & functional simulation
│   ├── lint_report.md
│   ├── sim_waveform/
│   ├── simulation_report.md
│   └── verification_report.md
│
└── 07_deliver/             # Stage 07: Final packaged IP deliverable
    ├── design_package/
    │   ├── rtl/
    │   ├── docs/
    │   ├── reports/
    │   └── scripts/
    ├── package_index.md
    ├── summary_report.md
    └── status.md
```

---

## Stage-by-Stage Details

### `inputs/` — Stage 00: Input Preparation & Configuration
* **Goal:** Prepare and organize all raw design source files and configure the pipeline run parameters before starting the automated workflow.
* **Process:** The designer provides the visual circuit schematic, written functional specification, RTL coding guidelines, and symbol libraries, and defines the pipeline execution settings.
* **Key Files:**
  * `*.drawio`: Detailed circuit diagram of the PWM controller.
  * `design_spec.md`: Written specification defining interfaces, registers, timing, and expected behavior.
  * `rtl_coding_rules.md`: SystemVerilog coding standards and synthesis guidelines.
  * `symbol_library/`: Reference library mapping Draw.io visual symbols to hardware primitives/cells.
  * `input_manifest.md`: Inventory, version tracking, and checksums of all supplied input files.
  * `run_config.yaml`: Pipeline configuration (top module name, target clock/reset conventions, lint and simulation tool settings).

### `01_intake/` — Stage 01: Intake & Validation
* **Goal:** Validate and lock the Stage 00 inputs before extraction begins.
* **Process:** Audits all files referenced in `inputs/`, checking file existence, format validity, version consistency, and completeness of `input_manifest.md` and `run_config.yaml`.
* **Key Outputs:**
  * `intake_report.md`: Validation status report confirming whether all inputs are complete, properly formatted, and ready for Stage 02 extraction.

### `02_extract/` — Stage 02: Extract
* **Goal:** Parse visual diagrams and prose specifications into structured, machine-readable JSON.
* **Process:**
  * **From Draw.io:** Extracts modules, hierarchy, ports, signals, wire connections, logic gates, and flip-flop cells.
  * **From Specification:** Extracts module interfaces, functional behavior, FSM states/transitions, register maps, timing, and constraints.
* **Key Outputs:**
  * `drawio_extract.json` & `spec_extract.json`: Structured extractions from the diagram and spec.
  * `shards/`: Chunked extraction data per module or sheet to keep LLM context focused.
  * `extraction_report.md`: Summary of extracted components and any parsing warnings.

### `03_design_ir/` — Stage 03: Build Design IR
* **Goal:** Construct a unified hardware Intermediate Representation (**Design IR**).
* **Process:** Combines the extracted schematic and specification data into a structured hardware hierarchy (`Top Module` → `Sub-modules` → `Signals`, `Registers`, `FSMs`, and `Connections`).
* **Key Outputs:**
  * `design_ir.json`: Master Intermediate Representation of the PWM design.
  * `module_list.json`, `signal_list.json`, `fsm_list.json`: Dedicated lookup tables for hierarchy, nets, and state machines.
  * `coverage_map.md` & `ir_report.md`: Mapping of specification items and schematic blocks to the IR.

### `04_reconcile/` — Stage 04: Reconcile
* **Goal:** Detect and resolve discrepancies between the Draw.io schematic and the written specification *before* writing RTL.
* **Process:** Cross-checks port widths, signal names, reset/clock behavior, register definitions, and FSM transitions. Flags missing details, conflicts, or unclear behaviors for user decision.
* **Key Outputs:**
  * `consistency_matrix.md`: Side-by-side comparison of Design IR vs. Specification.
  * `open_questions.md` & `resolved_decisions.md`: Tracks ambiguities flagged for the user and the confirmed resolutions.
  * `reconcile_report.md`: Summary of reconciliation findings.
  * `approved_ir.json`: **Golden Design IR**—the verified, conflict-free model used for code generation.

### `05_generate_rtl/` — Stage 05: Generate RTL
* **Goal:** Generate clean, synthesizable SystemVerilog RTL from the approved Design IR.
* **Process:** Translates `04_reconcile/approved_ir.json` into `.sv` modules while strictly enforcing the rules in `inputs/rtl_coding_rules.md`.
* **Key Outputs:**
  * `rtl/*.sv`: Generated SystemVerilog source files (`top_module.sv`, submodules, packages).
  * `generation_report.md`: Summary of generated modules and coding rule adherence.
  * `traceability_map.md`: Maps every generated RTL module, register, and signal back to the spec and Draw.io source.

### `06_verify/` — Stage 06: Verify RTL
* **Goal:** Verify syntax, coding rules, and functional correctness of the generated RTL.
* **Process:**
  * **Lint Check:** Runs static analysis for syntax errors, width mismatches, inferred latches, and rule violations.
  * **Simulation:** Runs functional testbenches to verify PWM duty cycle, period, counter behavior, and register interfaces.
* **Key Outputs:**
  * `lint_report.md`: Linter results and warnings/errors.
  * `sim_waveform/`: Simulation waveform dumps (`.vcd` / `.fst`).
  * `simulation_report.md` & `verification_report.md`: Testbench pass/fail status, coverage, and debugging recommendations.

### `07_deliver/` — Stage 07: Deliver
* **Goal:** Assemble the verified RTL, documentation, scripts, and reports into a release-ready IP package.
* **Key Outputs:**
  * `design_package/`: Clean handoff bundle containing `rtl/`, `docs/`, `reports/`, and `scripts/`.
  * `package_index.md`, `summary_report.md`, `status.md`: Final sign-off status and package manifest.

---
