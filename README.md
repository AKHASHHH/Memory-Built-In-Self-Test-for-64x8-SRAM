# Memory Built-In Self-Test for a 64×8 SRAM

<p align="center"><strong>MBIST · March C− · SystemVerilog · Fault injection · SVA · Functional gate-level simulation</strong></p>

A synthesizable memory self-test engine with two algorithms, an independently checked SRAM-operation trace, first-failure diagnostics, and reproducible fault-detection experiments.

The project connects RTL design and verification: establish the intended test sequence, check every memory operation, inject modeled memory faults, and rerun functional tests on a synthesized generic netlist.

## Results

The recorded regression contains **4,222 single-fault cases**, eight fault-free controls, reset interruption tests, normal-memory access tests, and five deliberate controller mutations. The complete campaign also runs with **12 concurrent assertions enabled** in Verilator. See [recorded results](results/summary.json) and [per-case data](results/fault_results.csv).

| Injected fault model | Six backgrounds | March C− |
| --- | ---: | ---: |
| Single-bit stuck-at-0 / stuck-at-1 | 1,024 / 1,024 detected | 1,024 / 1,024 detected |
| Single-bit blocked 0→1 / 1→0 transition | 1,024 / 1,024 detected | 1,024 / 1,024 detected |
| One logical address aliases physical address zero | **0 / 63 detected** | **63 / 63 detected** |
| Fault-free controls | 4 / 4 passed | 4 / 4 passed |
| Memory operations per complete run | 768 | 640 |
| Clock cycles from accepted start to completion | 1,536 | 1,280 |

These are detection results for the **specific behavioral fault models and cases in this repository**, not commercial memory-fault coverage or silicon measurements. The six-background algorithm deliberately retains its measured address-alias limitation.

**Additional checks:** six standalone module benches pass; functional GLS passes eight complete clean runs plus control tests; all five controller mutants are detected by the testbench. SVA results are simulation results, not formal proofs. No code-coverage percentage is claimed.

## Architecture

```mermaid
flowchart TD
    HOST["Normal interface / start"] --> TOP["Mode selection"]
    ENGINE["Test sequencer and read checker"] --> TOP
    TOP --> SRAM["64×8 synchronous memory"]
    SRAM --> ENGINE
    ENGINE --> STATUS["Busy / done / first failure"]
```

`mbist_engine.sv` issues one memory operation, then retires it on the following cycle. A read requested at rising edge N updates the SRAM output after that edge; comparison occurs at edge N+1. This explicit two-cycle schedule avoids comparing a new address against stale read data.

The integrated memory is behavioral RTL. Generic synthesis implements it using registers and logic; **there is no foundry SRAM macro**. `mbist_top` supports the default 64×8 integration only. The engine has separate width parameters, but other configurations are outside this recorded regression.

### Algorithms

**Six backgrounds:** for each of `AA`, `55`, `F0`, `0F`, `00`, `FF`, write all 64 addresses in ascending order, then read and compare all 64 addresses in ascending order. This is 12N operations; no undefined selectors are visited.

**Word-oriented March C−:**

| Element | Address direction | Operations at each address |
| --- | --- | --- |
| M0 | Ascending | write 00 |
| M1 | Ascending | read 00, write FF |
| M2 | Ascending | read FF, write 00 |
| M3 | Descending | read 00, write FF |
| M4 | Descending | read FF, write 00 |
| M5 | Ascending | read 00 |

March C− uses 10N operations. The implementation uses full-word zero/one backgrounds; exhaustive coupling-fault detection, intra-word coupling coverage, retention, read-disturb, and analog/timing memory faults are not claimed.

### Interface contract

| Signal | Behavior |
| --- | --- |
| `rst` | Synchronous active-high reset; aborts a run and clears status. Does not clear SRAM contents. |
| `start` | Sampled when idle; clears prior diagnostics and begins a new run. Pulse for one clock. Ignored while busy. |
| `algorithm_march` | 0 selects six backgrounds; 1 selects March C−. Latched on accepted start. |
| `busy` | High throughout request/retirement cycles. Normal host requests are ignored during this interval. |
| `done` | Sticky completion indication until reset or the next accepted start. |
| `opr` | Enables comparison at each read retirement. Setting it to zero suppresses mismatch reporting, not memory operations. |
| `fail` | Sticky mismatch indication until reset or the next accepted start. Testing continues after a mismatch. |
| `fail_addr`, `fail_expected`, `fail_actual` | Capture only the first reported mismatch of the run. |
| `csin`, `rwbarin`, `address`, `datain` | Normal memory access when idle; `rwbarin=0` writes and `1` reads. Reset suppresses access. |
| `dataout` | Registered SRAM read data; holds during writes/deselection. Uninitialized until the first valid read. |

BIST is destructive. There is no content save/restore, host handshake, or memory repair. A start held high can begin another run on the next idle edge.

## Verification

### Independent sequence checking

A Python specification generates complete expected bus traces. The SystemVerilog monitor compares the actual SRAM-port address, operation, and data against every trace entry; it does not read the sequencer's state or phase registers. It also checks exact operation counts, completion cycles, reads/writes at **every address**, known read data, and first-failure diagnostic contents.

For every completed checked run, the counters require six reads and six writes at each address for the background algorithm, or five reads and five writes at each address for March C−. This measures defined operation/address coverage, not universal functional completeness.

Control tests cover reset interruption at 24 deterministic offsets across both algorithms, normal-mode read/write and chip-select gating, host interference during BIST, an ignored start while busy, configuration latching, restart without reset, sticky status, and comparison suppression with a known fault.

### Fault campaign

`tb/models/sram_64x8_fault.sv` replaces the memory only in simulation. Each run starts from a fresh deterministic memory image and applies one fault:

- SA0 and SA1: each of 64 addresses × 8 bits × 2 polarities.
- Transition faults: each of 64 addresses × 8 bits × 2 blocked directions.
- Address aliases: each nonzero logical address maps to physical address zero, with both logical addresses sharing that storage.

Faults reside in the behavioral storage model, not in a forced `fail` signal. Fault-free controls check for false alarms. Results include expected misses as well as detections.

### Assertions and checker sensitivity

The 12 concurrent SVA properties check reset, start acceptance, busy/done exclusion, sticky done/fail, stable first-failure diagnostics, request ownership and spacing, request-to-retirement alignment, known status/read data, and mismatch reporting. They execute across the fault campaign in Verilator. Four-state unknown checks run separately in Icarus Verilog.

Five temporary RTL mutants test the checker's sensitivity: skipped address, wrong background, disabled mismatch detection, early completion, and lost sticky failure. All must fail simulation after successful compilation. Mutants are generated under `build/` and are never substituted for the delivered RTL.

## Run locally

Requirements: Python 3, Icarus Verilog (`iverilog`, `vvp`); Yosys for generic synthesis/GLS; Verilator, GNU make, and a C++20 compiler for concurrent SVA.

```bash
# Module benches, clean integration, one injected fault, five controller mutants
python3 scripts/run_regression.py

# Full memory-fault campaign
python3 scripts/run_regression.py --full

# All checks, including generic synthesis/GLS and concurrent assertions
python3 scripts/run_regression.py --full --gls --sva

# Explicitly refresh committed result files after a complete successful run
python3 scripts/run_regression.py --full --gls --sva --record
```

Override executable paths with `IVERILOG`, `VVP`, `YOSYS`, and `VERILATOR`. `YOSYS=yowasp-yosys` is also supported. Build logs, generic netlist, mutation artifacts, and generated traces remain under ignored `build/`.

The Icarus runner treats nonzero exit status, `FATAL`, `@@@FAIL`, a missing pass marker, and timeouts as failures. The optional Verilator pass enables assertions explicitly with `--assert`.

## Synthesis and gate-level simulation

**Executed for this revision:** Yosys generic synthesis, structural `check -assert`, and zero-delay functional simulation of the resulting netlist using the same testbench's external-interface checks. Hierarchical RTL trace checks are excluded from GLS because synthesis can remove internal signal names. This run establishes selected netlist behaviors; it is not exhaustive equivalence checking.

**Licensed flow supplied:** [Design Compiler Tcl](synth/run_mbist_synthesis.tcl) reads the current engine and top, applies [SDC constraints](synth/mbist_top.sdc), and exports a mapped netlist, reports, and SDF. It requires an external authorized SAED32 library:

```bash
SAED32_LIBRARY=/path/to/authorized/library.db dc_shell -f synth/run_mbist_synthesis.tcl

# Functional mapped-netlist simulation; add SDF to request timing annotation
CELL_MODELS=/path/to/cell_models.v NETLIST=/path/to/mbist_top_mapped.v \
  SDF=/path/to/mbist_top_mapped.sdf bash scripts/run_vcs_gls.sh
```

SAED32 synthesis was performed historically, but the 2024 artifacts are unavailable. **The revised RTL has not been rerun through Design Compiler or SDF timing simulation.** The 1.5 ns SDC period is a target, not a measured timing result. Generic synthesis does not establish SAED32 area, power, or timing closure. Libraries are not distributed here.

## Repository layout

| Directory | Contents |
| --- | --- |
| `rtl/` | Current engine, top, SRAM, and retained standalone course components |
| `tb/` | Module/integration benches, concurrent assertions, simulation-only faulty SRAM |
| `scripts/` | Trace generation, regression, fault campaign, mutation checks, licensed GLS entry point |
| `sim/` | RTL compilation file list |
| `synth/` | Design Compiler flow and SDC |
| `results/` | Recorded machine-readable summary and every fault-campaign case |
| `docs/` | Verification scope, changes, source history, and result interpretation |

## Author and coursework

**D. Akhash Krishna** — [GitHub](https://github.com/AKHASHHH)

The original design began in ECE-GY 6443: VLSI System and Architecture Design at NYU Tandon. This revision extends it with explicit read retirement, March C−, sticky diagnostics, fault campaigns, assertion checks, and a reproducible generic synthesis/GLS flow.
