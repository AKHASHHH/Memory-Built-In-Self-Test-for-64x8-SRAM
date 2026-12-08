# Source and Naming Provenance

The working RTL was imported from the saved integrated submission. The four standalone module benches came from the saved V4 submodule submission; SRAM, mux, and top-level benches came from the integrated submission. Earlier draft submissions and shared reference folders are not part of the published source tree.

Original file and module identifiers were changed consistently across RTL and testbench instantiations:

| Original identifier | Published identifier |
| --- | --- |
| `bist` | `mbist_top` |
| `controller` | `mbist_controller` |
| `counter` | `mbist_counter` |
| `decoder` | `mbist_pattern_generator` |
| `comparator` | `mbist_comparator` |
| `multiplexer` | `mbist_mux` |
| `sram` | `sram_64x8` |

Each testbench uses the same published identifier with a `tb_` prefix. The saved Part 3 constraint file is published as `synth/mbist_top.sdc`.

RTL naming changes preserve the original logic. They do not fix or validate functional behavior. The synthesis Tcl script was adapted to the new paths, top name, external library environment variable, and output directory; it is provided as an unexecuted flow setup.

The project used AI assistance and peer reference-testbench study. This provenance is retained without publishing private handoff conversations or classmate-named submissions. The README and repository organization were prepared with ChatGPT assistance.
