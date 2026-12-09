# Project description

Use the recorded results for this revision; do not describe the generic netlist as a SAED32 mapped implementation.

- Extended a 64×8 SRAM MBIST design with six-background and March C− algorithms, explicit read-retirement timing, normal/test arbitration, and sticky first-failure diagnostics.
- Verified complete memory-operation sequences with an independent Python-generated trace checker; evaluated 4,222 single-fault cases across stuck-at, transition, and address-alias models, documenting the six-background alias-detection limitation.
- Added 12 simulation SVA checks and five controller-mutation experiments; synthesized the design with Yosys and passed zero-delay functional gate-level tests on the generic netlist.

See the README for exact denominators, algorithm operation counts, simulator scopes, and licensed-flow limitations. No SDF timing-validation or current SAED32 timing-closure result is claimed.
