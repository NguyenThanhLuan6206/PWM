# Stage 07 Deliverable Package Index (`PWM_CORE` `v1.6.0`)

- **Package Root:** `07_deliver/design_package/`
- **IP Core:** Multi-Channel Pulse Width Modulation Generator (`pwm_core`, `v1.6.0`)
- **Target FPGA:** AMD/Xilinx Virtex UltraScale+ VCU118 (`XCVU9P-L2FLGA2104E` / `xcvu9p-flga2104-2L-e`)
- **Total Packaged Files:** `30` (`7` RTL/filelist, `5` docs, `9` reports, `3` scripts, `6` testbenches)
- **Package Timestamp:** `2026-12-04 18:43 (+07:00)`

---

## 1. Directory Tree

```text
07_deliver/
├── design_package/
│   ├── rtl/        (6 SystemVerilog RTL modules + rtl.f filelist)
│   ├── docs/       (specification, coding rules, traceability map, approved IR, integration guide)
│   ├── reports/    (Stages 01–06 sign-off, lint, simulation, and decision reports)
│   ├── scripts/    (standalone Vivado lint, OOC synthesis, and XSIM simulation runners)
│   └── tb/         (6 portable unit & top-level SystemVerilog testbenches)
├── package_index.md
├── summary_report.md
└── status.md
```

---

## 2. File Manifest & SHA-256 Integrity Ledger

### `rtl/` — Verified SystemVerilog RTL (`bit-exact with 05_generate_rtl/rtl/`)

| Relative Path | Bytes | SHA-256 | Description |
| :--- | ---: | :--- | :--- |
| `rtl/pwm_core.sv` | 6,124 | `59D99EB1D80BDF97485FA5006A7E14EC039F60661DDA197DE7BBA42AD96CA8FB` | Purely structural top-level wrapper (`MOD-00`, `24` ports) |
| `rtl/pwm_config_decoder.sv` | 1,097 | `B460060CD956DE38C137CA5FB1E6016F99EC81C59602CB08762F49D190E5C974` | One-hot configuration write decoder with `RULE-19` guards (`MOD-01`) |
| `rtl/pwm_command_controller.sv` | 2,207 | `E277710B127149469B89FF46742361027AA4483E4AED5312AE244F722C6DC890` | Rising-edge command detector & stop-over-start priority gate (`MOD-02`) |
| `rtl/pwm_channel.sv` | 14,191 | `DBC7E673ABDDD2B532E84DCF00E5F6B9A893A32CB8A8122443E8474AEBE48B99` | Self-contained PWM channel: shadow regs, validator, FSM, timers (`MOD-03`) |
| `rtl/pwm_status_aggregation.sv` | 1,032 | `2D7CD88E3CECB7A69ADBBAE81B9F6387846D4FC6701486C6BC638EE4C8C26126` | Zero-latency combinational status bus aggregation (`MOD-04`) |
| `rtl/pwm_interrupt_controller.sv` | 1,761 | `D4CC6D1C81C634F9CD8643AD281886A1AFEFC847527DAE61E5503B9C3752CB87` | Sticky interrupt controller with new-event-over-EOI priority (`MOD-05`) |
| `rtl/rtl.f` | 259 | `39B6412C65E2A06B07D14A6E7A00CFFD2CCB8A2E21C7CED7A2EA09C071DAE9A6` | Bottom-up SystemVerilog compilation filelist |

### `docs/` — Authoritative Specification, IR & Integration Documentation

| Relative Path | Bytes | SHA-256 | Description |
| :--- | ---: | :--- | :--- |
| `docs/integration_guide.md` | 4,299 | `02BBE66D62A6322238A9BEB5E6E91FC6275AFA4CC0745F9FA5645BC1653C7A0A` | Integrator quick-start, instantiation template, clocking/reset guide |
| `docs/specification.md` | 63,035 | `AA8E3EC08EAD12FB494D597316F887D4AD40EC11002DC3F537F33C71F1B4332D` | Authoritative `PWM_CORE` functional & architectural specification (`v1.6`) |
| `docs/rtl_coding_rules.md` | 25,888 | `C600F8537D23AEFEAD42AD3A963CED9B75DEEAF7D94447555FC7E9D190756ED0` | SystemVerilog coding rules & Vivado lint baseline (`v2.0`, `RULE-01`..`35`) |
| `docs/traceability_map.md` | 8,464 | `73E5E1E315D2AAA64DDB44B283B687ECAF48DADE1B925D214C4CCC82E81531FB` | End-to-end RTL-to-spec-to-schematic traceability mapping |
| `docs/approved_ir.json` | 334,990 | `40699ABCAD9CEEF54E9B1BA73E440C28EC82CA51F56D23CAB60BA5140888B191` | Golden conflict-free Design IR (`status: APPROVED_FOR_RTL`) |

### `reports/` — Stage-Gated Audit & Verification Reports

| Relative Path | Bytes | SHA-256 | Description |
| :--- | ---: | :--- | :--- |
| `reports/intake_report.md` | 9,937 | `AC11E028F84570B022ED8FD78A63C3FA60435300EFAFB60C31C41550940B0B66` | Stage 01 intake validation & checksum audit (`PASS`) |
| `reports/extraction_report.md` | 10,438 | `62BDE3A92B698384DF2B13FA15216901F3D2033D45500C318C31B246391C4054` | Stage 02 schematic & spec extraction summary (`PASS`) |
| `reports/ir_report.md` | 9,564 | `09544446C71AA7B9CE555180FA64DB7C55E63B3B104819B0973A02DDA3022E01` | Stage 03 Design IR construction report (`PASS`) |
| `reports/reconcile_report.md` | 5,919 | `D084F7025C05AD152FCAE5EDD1D31BBFF51CEB4CBFDE52C791B4D816ECA45122` | Stage 04 cross-source reconciliation report (`PASS`) |
| `reports/resolved_decisions.md` | 9,150 | `68030E5DCA7A9E980A012DC0044147637D82935D6C308201A5BD6E22C9488A9D` | Formal resolution ledger (`DEC-01`..`DEC-10`) |
| `reports/generation_report.md` | 6,702 | `4A773AE99C813265ED14758D0C89B3405084D7A0F6E8B19D9FB790F1EAF87A5F` | Stage 05 RTL generation & rule audit report (`PASS`) |
| `reports/lint_report.md` | 3,612 | `14658CB59A7365ED20E26B922326800835705DEB6E3B97FEAA3145641486CA77` | Stage 06 Vivado RTL lint sign-off (`0` violations) |
| `reports/simulation_report.md` | 3,791 | `E1356B80B2C1507C29D6859AD5AEEFC730BEEA1FA8CCE8E29B9C12FBC3C7FD7D` | Stage 06 XSIM functional simulation results (`6/6` passed) |
| `reports/verification_report.md` | 3,966 | `A7C3BD8A9E988EFB16EF9653826DF01CB5ECD9512E8B5494FDA267C2DF9D828F` | Stage 06 overall verification sign-off (`PASS`) |

### `scripts/` — Standalone Tool Flows

| Relative Path | Bytes | SHA-256 | Description |
| :--- | ---: | :--- | :--- |
| `scripts/run_vivado_lint.tcl` | 1,866 | `7264DD6C7FDBDD1330066EF33F7B5743C1721A8EB87D0B45C3E300CEB120D6C1` | Portable Vivado `synth_design -lint` runner (`RULE-35`) |
| `scripts/run_vivado_synth.tcl` | 2,249 | `BC311BA5FFD4567DDC1334F2B7A44EB9AA01FFFF7EE1DD54D4F7DBD9A09A9977` | Portable Vivado OOC synthesis & QoR report script (`250 MHz`) |
| `scripts/run_xsim.ps1` | 3,447 | `F06605D99562A826A697191AF7E9B157EE004F18569D7549DAC45FC952CC1967` | Portable Vivado XSIM runner executing all `6` testbenches |

### `tb/` — Portable SystemVerilog Testbenches

| Relative Path | Bytes | SHA-256 | Description |
| :--- | ---: | :--- | :--- |
| `tb/tb_pwm_core.sv` | 10,997 | `9B3DECDFBBC8BB6B5EFB3B85C6A7F6A98D9EF9EA8570A41F7B83A51E5CFBEFEE` | Full-chip top-level integration testbench (`30/30` checks) |
| `tb/tb_pwm_channel.sv` | 13,268 | `1C73422FAF8AD91F038383F1812FE891E91409BD22B8AF6583F5817100B04DE7` | Channel unit testbench (`94/94` cycle-accurate checks) |
| `tb/tb_pwm_config_decoder.sv` | 2,219 | `5F475A413F7207A64E4898027C1166A03E51C302E0873FD6910FF5CE464EE4B8` | Exhaustive decoder sweep (`N_CH` ∈ `{1,2,3,4,6,8,16,32}`) |
| `tb/tb_pwm_command_controller.sv` | 5,229 | `7F69D49D4C366AACD8C40D0E7E695AF810E98B6D2F88060CA900BD5E10060175` | Command edge-detect & stop-over-start priority testbench |
| `tb/tb_pwm_status_aggregation.sv` | 2,652 | `18FF826B7867569FC77D24B29BACDE8A82CDBA2E80E638A82D3A78D8D9510A37` | Status aggregation sweep (`N_CH` ∈ `{1,4,8,16,32}`, `1,010` vectors) |
| `tb/tb_pwm_interrupt_controller.sv` | 7,698 | `0F24079F438B532DE3EBC5478028B96C162F4F5DB48C0EBE7BEAF6ECEBD1B8CB` | Sticky IRQ & EOI priority testbench (`17,352` cycles) |
