# Memory Built-In Self-Test for a 64x8 SRAM

<p align="center"><strong>MBIST � SystemVerilog � SRAM � Directed verification � VCS � Design Compiler / SDC</strong></p>

<p align="center"><a href="#project-overview">Overview</a> &nbsp;�&nbsp; <a href="#architecture">Architecture</a> &nbsp;�&nbsp; <a href="#verification">Verification</a> &nbsp;�&nbsp; <a href="#synthesis-flow">Synthesis</a> &nbsp;�&nbsp; <a href="#verification-status">Status</a> &nbsp;�&nbsp; <a href="#author-and-coursework">Author</a></p>

A SystemVerilog **memory built-in self-test (MBIST)** design for a **64-word x 8-bit single-port SRAM**, with directed, self-checking testbenches and a Design Compiler synthesis setup.

The design combines memory-test sequencing, expected-data generation, read-data comparison, and normal/test-mode selection. Verification focuses on the control and datapath components that determine which address is accessed, which pattern is written, and when a mismatch is reported.

## Project Overview

| Feature | Implementation |
| --- | --- |
| Memory under test | Behavioral 64 x 8-bit single-port SRAM |
| Test controller | Two-state Moore FSM |
| Sequence generation | 10-bit counter partitioned into address, read/write phase, and pattern selector |
| Data backgrounds | `AA`, `55`, `F0`, `0F`, `00`, `FF` |
| Normal/test selection | Parameterized address and data multiplexers |
| Read comparison | Combinational equal/greater/less flags |
| Failure reporting | Clocked, non-sticky mismatch flag gated by test mode, read phase, and `opr` |
| Verification | Seven directed, self-checking SystemVerilog testbenches |
| Synthesis | Design Compiler Tcl flow and SDC constraints |

## Architecture

```mermaid
flowchart TD
    CTRL["MBIST controller"] --> COUNT["Address and phase counter"]
    COUNT --> PAT["Pattern generator"]
    COUNT --> MUX["Address, data and control selection"]
    PAT --> MUX
    NORMAL["Normal memory interface"] --> MUX
    MUX --> MEM["64 x 8 SRAM"]
    PAT --> CMP["Expected / actual comparator"]
    MEM --> CMP
    CMP --> FAIL["Gated failure register"]
    COUNT -->|"wrap indication"| CTRL
    CTRL --> MUX
```

### Normal and BIST modes

In **normal mode**, external address, input data, chip select, and read/write control drive the memory.

In **BIST mode**, the internal counter selects the address and read/write phase, the pattern generator supplies the expected background, and the memory is selected internally. `dataout` exposes the SRAM read output in both modes.

### Counter partitioning

| Counter bits | Meaning |
| --- | --- |
| `q[5:0]` | SRAM address, 0 through 63 |
| `q[6]` | Write phase `0` / read phase `1` |
| `q[9:7]` | Expected-data pattern selector |

With a known initial counter value, each 128-count region is intended to write a background across 64 addresses and then read it back. The controller uses the counter's registered wrap indication to exit test mode. See [Verification Status](#verification-status) for initialization and termination limitations in the current RTL.

### Test patterns

| Selector | Pattern | Binary value |
| --- | --- | --- |
| `000` | `AA` | `10101010` |
| `001` | `55` | `01010101` |
| `010` | `F0` | `11110000` |
| `011` | `0F` | `00001111` |
| `100` | `00` | `00000000` |
| `101` | `FF` | `11111111` |
| `110`, `111` | Undefined | `xxxxxxxx` |

These backgrounds exercise different bit values and spatial arrangements. The repository does not claim measured memory-fault coverage or implementation of a named March algorithm.

### SRAM and failure timing

The SRAM captures the address on selected rising edges and writes on `cs && !rwbar`. During a selected read, its output comes from the registered address; otherwise the output is zero.

The top samples the comparison result on the clock edge. `fail` is cleared when its gating condition is false, so it is **a per-cycle indication, not a sticky test summary**. Read-address and comparison alignment must be checked at phase boundaries.

## Verification

The environment uses plain SystemVerilog testbenches with explicit expected-value checks, reusable tasks, and `@@@PASS` / `@@@FAIL` markers.

| Testbench | Checks implemented |
| --- | --- |
| `tb_mbist_counter.sv` | Load, hold, direction, load priority, boundaries, repeated overflow/underflow checks |
| `tb_mbist_controller.sv` | Reset, start, completion, reset priority, repeated state transitions |
| `tb_mbist_pattern_generator.sv` | Six defined backgrounds, selector transitions, invalid-selector checks |
| `tb_mbist_comparator.sv` | Equal/greater/less cases, boundaries, value sweeps, flag exclusivity |
| `tb_mbist_mux.sv` | Normal/BIST selection at 6-bit and 8-bit widths |
| `tb_sram_64x8.sv` | Readback, overwrite, chip-select gating, multiple addresses, output behavior |
| `tb_mbist_top.sv` | Normal accesses, attempted complete BIST runs, fail gating, return to normal operation |

The detailed [verification notes](docs/verification_notes.md) distinguish checks implemented in source from recorded execution results and identify opportunities to strengthen the checkers.

### Running a testbench

The simulation setup requires a licensed **Synopsys VCS** installation. Run from the repository root; for example:

```bash
mkdir -p build && vcs -full64 -sverilog -timescale=1ns/1ps -f sim/mbist_rtl.f tb/tb_mbist_counter.sv -top tb_mbist_counter -o build/simv_counter && ./build/simv_counter
```

For the integrated test, use `tb/tb_mbist_top.sv`, `-top tb_mbist_top`, and a different output executable. The file list contains RTL only, so testbench tops are selected explicitly. Verify timescale compatibility with the installed VCS version and review compile diagnostics. These example commands have not been rerun during repository preparation.

## Synthesis Flow

[synth/run_mbist_synthesis.tcl](synth/run_mbist_synthesis.tcl) reads the renamed RTL, selects `mbist_top`, applies [synth/mbist_top.sdc](synth/mbist_top.sdc), and requests mapped RTL plus timing, area, and power reports under `build/synth/`.

The flow requires an authorized **SAED32 LVT library**. Set `SAED32_LIBRARY` to the local `.db` path; no cell library or PDK is distributed here.

```bash
dc_shell -f synth/run_mbist_synthesis.tcl
```

| Constraint | Saved value |
| --- | --- |
| Clock period | 1.5 ns |
| Input / output delay | 0.1 / 0.15 |
| Output load | 0.1 |
| Input max fanout | 1 |
| Output fanout load | 8 |
| Clock uncertainty / source latency | 0.01 / 0.01 |

Values follow the configured tool/library units. **The clock period is a target, not an achieved timing result.** No final mapped netlist or timing/area/power report is included. The Tcl paths were organized for this repository; the adapted flow has not been executed here.

## Verification Status

| Evidence | Status |
| --- | --- |
| RTL and seven testbenches | Included |
| Historical submodule grading | Handoff records 24/24 for Part 1; original grading receipt not included |
| Integrated simulation result | No final pass log included |
| Synthesis results | Constraint input included; achieved timing not established |
| Memory-fault injection / fault coverage | Not demonstrated by the included top-level bench |
| New regression during repository preparation | Not run |

### Current limitations

- **Counter startup:** load is gated by counter enable, but RESET drives `NbarT=0` and `ld=1` while the top connects enable to `NbarT`. The reset-state load is therefore blocked, leaving no explicit counter initialization path in this version.
- **Pattern termination:** a full counter sweep enters selectors `110` and `111`, whose data is unknown. A valid-pattern stopping rule needs to be defined.
- **Comparison timing:** first/last read boundaries need cycle-level validation against the SRAM's registered address.
- **Checker sensitivity:** the integrated bench lacks a deliberately corrupted-memory test proving detection. Some invalid-selector and timeout checks also need strengthening.
- **Configuration:** only the 64 x 8 datapath is represented; top-level parameters do not make every internal structure generic.

These are source-review findings and verification limits, not newly reproduced simulation failures. The uploaded RTL preserves the saved behavior; repository preparation only standardizes names and packaging.

## Repository Layout

| Directory | Contents |
| --- | --- |
| `rtl/` | MBIST top, controller, counter, pattern generator, comparator, mux, SRAM |
| `tb/` | Seven self-checking module/integration testbenches |
| `sim/` | RTL compilation file list |
| `synth/` | Design Compiler flow and SDC constraints |
| `docs/` | Verification notes and source/naming provenance |

## Tools and Concepts

**SystemVerilog � Synopsys VCS � Synopsys Design Compiler � SDC � SRAM test control � FSMs � expected-data comparison � directed verification � waveform reasoning**

This project provides exposure to MBIST architecture and verification. Scan insertion, ATPG, JTAG, gate-level simulation, silicon bring-up, and production DFT coverage are outside its documented scope.

## Author and Coursework

**D. Akhash Krishna** - [GitHub](https://github.com/AKHASHHH)

The design originated in **ECE-GY 6443: VLSI System and Architecture Design at NYU Tandon**. Development involved AI assistance and peer reference-testbench study; not every line is claimed as independently hand-written. Shared assignment handouts, peer submission folders, licensed training packages, and proprietary library files are not distributed in this repository. The original materials give inconsistent semester labels, so no completion semester is asserted here.
