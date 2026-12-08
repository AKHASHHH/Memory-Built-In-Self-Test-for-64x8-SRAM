# Memory Built-In Self-Test for a 64x8 SRAM

Private coursework archive for a SystemVerilog memory built-in self-test (MBIST) design from **ECE-GY 6443: VLSI System and Architecture Design, NYU Tandon**.

The project combines a behavioral single-port SRAM, a test controller, address/control counter, pattern decoder, comparator, and normal/test-mode multiplexers. It includes directed, self-checking testbenches and inputs for Synopsys Design Compiler synthesis.

**Status:** saved implementation and testbench artifacts, with historical coursework notes. The imported sources have been inspected but have not been simulated or synthesized as part of this repository import. The integration issues below remain unresolved in this snapshot. This repository does not claim a clean regression or timing closure.

## Coursework and scope

The assignment has three parts:

1. Implement the comparator, counter, decoder, and controller, with a testbench for each.
2. Integrate the SRAM and multiplexers into a BIST top module, with SRAM, mux, and top-level testbenches.
3. Synthesize the integrated design using Design Compiler and SDC constraints.

The supplied assignment is preserved in [docs/coursework/MBIST_project.pdf](docs/coursework/MBIST_project.pdf). It labels the course **Spring 2025**; the historical handoff labels it **Spring 2026**. That discrepancy has not been resolved, so no definitive completion semester is asserted here.

This is a coursework implementation of memory self-test control. It is not a commercial MBIST insertion flow, an ATPG flow, a scan-chain implementation, or a documented March C- algorithm.

## Architecture

| Module | Purpose | Saved implementation |
| --- | --- | --- |
| `bist` | Integrates the memory-test datapath and control | Defaults to 6 address bits and 8 data bits; internal counter and SRAM remain fixed-size |
| `controller` | Two-state Moore FSM | Synchronous active-high reset; RESET/TEST states; starts on `start`, exits TEST on `cout` |
| `counter` | Address, read/write phase, and pattern selection | 10-bit synchronous load/up/down counter with enable and registered carry/borrow indication |
| `decoder` | Expected memory-test data | Six defined 8-bit patterns selected by three bits |
| `multiplexer` | Normal/test ownership of address and data | Parameterized 2:1 mux; `NbarT=1` selects BIST inputs |
| `sram` | Behavioral memory under test | 64 words x 8 bits; writes and address capture on the rising edge when selected |
| `comparator` | Expected/actual comparison | Combinational unsigned greater/equal/less flags |

### Counter mapping and test sequence

- `q[5:0]`: addresses 0 through 63.
- `q[6]`: write/read phase (`0` writes, `1` reads).
- `q[9:7]`: data-pattern selector.
- `cout`: terminal wrap indication used by the controller.

In normal mode, external address, data, chip select, and read/write inputs drive the SRAM. In BIST mode, counter bits select addresses and read/write phases, decoder data supplies the write pattern, and chip select is asserted internally.

With an initialized counter, each 128-count region is intended to write a background across all 64 addresses and then read it back. The counter wraps after 1024 increments, but only six of the eight pattern selectors are defined. The saved design therefore needs review of its termination condition and invalid-pattern handling; it must not be described as eight valid pattern passes.

### Pattern table

| Selector | Hex | Binary |
| --- | --- | --- |
| `000` | `AA` | `10101010` |
| `001` | `55` | `01010101` |
| `010` | `F0` | `11110000` |
| `011` | `0F` | `00001111` |
| `100` | `00` | `00000000` |
| `101` | `FF` | `11111111` |
| `110`, `111` | unknown | `xxxxxxxx` |

These backgrounds exercise different bit values and arrangements. Their presence alone does not establish stuck-at, transition, coupling, or pattern-sensitive fault coverage. No fault-model coverage percentage is recorded.

### SRAM and failure output semantics

The SRAM writes `ram[ramaddr]` on a selected write edge and captures `ramaddr` into `addr_reg` on selected edges. `ramout` is combinational from `ram[addr_reg]` when `cs && rwbar`; otherwise it is zero. This is a behavioral array, not a transistor-level SRAM macro.

The top registers `fail` from `NbarT`, the selected read phase, `~eq`, and `opr`. It clears `fail` on other cycles. Thus the flag is **not sticky**, has no explicit reset branch, and is not a stored summary of all earlier mismatches. The counter, registered SRAM address, and comparator must be aligned at the sampled edge; the saved files do not establish that this alignment is correct at all phase boundaries.

## Verification artifacts

All testbenches are plain SystemVerilog, not UVM. They contain explicit expected-value checks and `@@@PASS`/`@@@FAIL` markers. These strings in the source are testbench logic, not evidence that a run passed.

| Testbench | Checks present in the saved source |
| --- | --- |
| `tb_counter` | Load, count up/down, enable hold, load priority, maximum/zero boundaries, repeated overflow and underflow checks |
| `tb_controller` | Reset, start, completion transition, reset priority, repeated state transitions, complementary outputs |
| `tb_decoder` | Six valid patterns, invalid-selector checks, expected-table uniqueness, repeated values and transitions |
| `tb_comparator` | Equal/greater/less cases, boundaries, 0..255 sweep against a fixed value, flag exclusivity |
| `tb_multiplexer` | Normal/BIST selection at widths 6 and 8, boundary and equal-input cases |
| `tb_sram` | Readback, overwrite, chip-select gating, write-mode output behavior, multiple addresses and data values |
| `tb_bist` | Normal-mode accesses, chip-select suppression, attempted BIST completion, monitoring for false failures, `opr=0` suppression, return to normal access |

The top-level bench does not inject a memory fault to demonstrate that `fail` detects corruption. It primarily tests normal/fault-free behavior. There are no saved SVA suites, functional coverage databases, code coverage reports, or random-seed regression results for MBIST in this import.

## Historical evidence and provenance

- The historical [handoff document](docs/provenance/MBIST_Part2_Context.docx) records **24/24 for Part 1** and describes changes made to improve counter overflow/underflow checks and avoid checks beyond the grading contract.
- That document marks Part 2 in progress and Part 3 not started at the time it was written. Later Part 2 and Part 3 source files exist, but this import contains no final autograder receipt or tool report proving their completion.
- No new simulation, fault-injection experiment, synthesis run, or autograder submission was performed during import.
- The project used AI assistance and peer reference material. The handoff explicitly records use of a friend's testbenches. This repository does not assert that every RTL/testbench line was independently hand-written.
- Classmate-named reference folders were excluded. `archive/part1/V1` through `V4` preserve the user's versioned submission folders; `rtl/` uses the Part 2 integration copy and `tb/` combines Part 1 V4 benches with the Part 2 benches.
- The original sources are preserved without repair. Comments may contain aspirational descriptions or historical inaccuracies; the implementation and the limitations here take precedence.
- ChatGPT prepared this README and organized the import after inspecting the saved files. This documentation is distinct from the original coursework artifacts.

File sizes and SHA-256 hashes for imported artifacts are recorded in [import_manifest.json](docs/provenance/import_manifest.json).

## Synthesis inputs

`synth/original_script1.tcl` is the supplied Design Compiler script. It reads the seven RTL files, selects `bist`, reads `constraint.sdc`, links and compiles the design, and requests timing, area, and power reports. It references a university SAED32 LVT library installation, which is **not included**.

Two constraint versions are retained:

| File | Clock period | Interpretation |
| --- | --- | --- |
| `synth/original_constraint.sdc` | 120.0 ns | Preserved supplied constraint file; differs from the PDF's 6 ns example |
| `synth/bist_constraint.sdc` | 1.5 ns | Saved Part 3 constraint target, not an achieved timing result |

The Part 3 file also specifies input delay 0.1, output delay 0.15, load 0.1, max fanout 1, output fanout load 8, clock uncertainty 0.01, and source latency 0.01. Interpret values in the configured tool/library units.

The original script assumes flat source paths and the name `constraint.sdc`. This repository organizes RTL under `rtl/`; adapt the read paths and explicitly choose the constraint file before running. No generated netlist, `timing.rpt`, `area.rpt`, or `power.rpt` is included, and no timing-closure, area, or power result is claimed.

## Known issues from source inspection

1. **Counter initialization conflict:** the counter only loads inside `if (cen)`. The top connects `cen=NbarT`, while RESET drives `NbarT=0` and `ld=1`. Therefore the reset-state load is blocked, and no direct counter reset initializes `q`. This can prevent a meaningful BIST run. This is a static finding, not a reproduced simulation result.
2. **Undefined selector phases:** a full 10-bit sweep enters selectors 6 and 7, whose patterns are X. Define an explicit stopping rule or invalid-pattern behavior before claiming a valid complete test.
3. **Read/compare edge alignment:** inspect the first and last read of each background, since SRAM address capture and failure registration occur on the same rising edge.
4. **Failure-checking gap:** `tb_bist` does not demonstrate detection of deliberately corrupted memory. Its second completion-monitoring loop also lacks the explicit post-loop timeout failure used for the first run.
5. **Invalid-decoder test gap:** rejecting the six valid values does not prove the output is all X. The uniqueness loop checks the expected table rather than storing and comparing all observed DUT outputs.
6. **Tool setup:** explicit timescales appear in some RTL files but not all testbenches/modules. The historical handoff reports VCS compatibility problems; select and document a consistent simulation time setup before rerunning.
7. **Limited parameterization:** top-level parameters do not make the fixed 64x8 SRAM, counter slices, or 8-bit pattern logic generic.

## Reproducing and extending the work

Use licensed Synopsys VCS for simulation and licensed Design Compiler with the authorized SAED32 libraries for synthesis. Compile each bench with its corresponding DUT; compile the integrated bench with all seven RTL modules. Review the issues above before interpreting a pass marker.

Suggested next evidence to capture:

- Exact simulator/tool versions, compile commands, and logs for every bench.
- Reset-to-start trace proving the counter begins at a known value.
- Address/pattern/read-phase trace and an explicit valid-pattern completion check.
- A memory-corruption experiment showing failure detection, plus a fault-free comparison.
- Defined coverage goals and results, with precise denominators.
- Synthesis logs, mapped netlist, timing/area/power reports, and the exact SDC used.

Do not label any suggested extension as completed until its artifacts are added.

## Related VLSI coursework

VLSI 1 coursework includes CMOS schematics, 6T SRAM cell retention/read/write simulations, and an 8-bit-to-256-wordline SRAM decoder with sizing, delay, and power analysis. VLSI 2 labs include SystemVerilog combinational/sequential designs, FSMs, synthesis constraints, and inverter characterization. These support digital and memory fundamentals but are separate from this behavioral MBIST implementation. Their full solutions are not duplicated here.

## Privacy and course materials

Keep this repository private. Course materials remain attributed to NYU/their original authors. No open-source license is asserted for the assignment, shared reference material, or coursework. PDK files, cell libraries, licensed training/tool packages, credentials, and classmates' reference submissions are excluded. Review instructor permission and ownership before any future public release.