# Source history

The initial repository imported saved integrated coursework RTL and standalone module benches. The original identifiers were standardized as follows:

| Original | Repository identifier |
| --- | --- |
| `bist` | `mbist_top` |
| `controller` | `mbist_controller` |
| `counter` | `mbist_counter` |
| `decoder` | `mbist_pattern_generator` |
| `comparator` | `mbist_comparator` |
| `multiplexer` | `mbist_mux` |
| `sram` | `sram_64x8` |

The December 2026 extension replaces the old top-level sequencing with `mbist_engine`, changes SRAM read timing to an explicit registered interface, adds March C− and first-failure diagnostics, strengthens the benches, and introduces fault simulation, independent traces, assertions, mutation experiments, and generic synthesis/GLS.

The earlier standalone components are retained for component-level study and tests. The current top uses the new engine directly. Original coursework PDFs, private handoff material, and shared reference folders are not distributed.

Historical SAED32 synthesis was performed in 2024; its artifacts are unavailable. Current recorded results are from the tools and commands identified in `results/summary.json` and the regression script.
