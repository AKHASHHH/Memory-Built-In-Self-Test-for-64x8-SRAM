# Verification scope and evidence

## Baseline corrections

The earlier top connected the counter enable to test mode while asserting load only in normal/reset mode. The counter's load was therefore blocked during startup. The old counter sweep also entered two undefined pattern selectors, comparison timing depended on a registered memory address, and `fail` was a per-cycle indication.

The revised top uses a dedicated engine with defined synchronous reset, finite algorithm phases, explicit request/retirement timing, sticky done/fail, and first-failure capture. SRAM now has an explicit registered-read contract. The old counter, two-state controller, comparator, mux, and pattern generator remain standalone educational components with their own benches; they do not control the new engine.

Changes are functional, not just naming changes. Historical synthesis does not validate this revision.

## Result interpretation

- `results/fault_results.csv` contains eight clean controls and 4,222 separately injected single-fault cases. `detected=0` for the 63 six-background alias cases is an expected limitation, not a failed regression.
- Per algorithm: 1,024 stuck-at, 1,024 transition, and 63 address-alias cases.
- A fresh deterministic memory image is installed before each fault run. The fault-free model uses four seed values; the main fault sweep uses seed 77. Seeds initialize storage; they are not constrained-random transaction seeds.
- The independent monitor checks the complete requested sequence and first-mismatch address/expected/actual data. Every completed run checks the exact cycle bound, operation count, per-address read/write counts, and status.
- Full fault coverage of a physical memory is not established. No coupling, retention, read-disturb, decoder-open, or multiple-fault coverage is claimed.
- The 12 SVA assertions execute in simulation. Two cover statements provide scenarios, but no assertion-coverage percentage or formal proof result is claimed.
- The Icarus campaign supplies four-state checks. Verilator is a separate assertion-enabled simulation and is not used to validate X-propagation.
- Generic GLS uses a synthesized register/logic memory and external-interface tests. It does not use a technology SRAM macro, timing annotation, or the RTL hierarchical trace monitor.

## Reproduction

Run `python3 scripts/run_regression.py --full --gls --sva --record` from the repository root. Results are written only after all requested stages succeed. Logs remain under `build/`. The script supports explicit tool paths through environment variables.

Five deliberately injected controller defects must be detected after successful compilation. These are checker-robustness experiments, not naturally discovered RTL defects.

## Licensed tools

The current Design Compiler and VCS/SDF flows are provided for a licensed environment. No current mapped SAED32 netlist, SDF annotation result, timing closure, or silicon pattern bring-up result is claimed. The historical 2024 synthesis outputs are unavailable.
