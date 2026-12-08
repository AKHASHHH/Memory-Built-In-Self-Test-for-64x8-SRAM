# Verification Notes

## Reading the evidence

Source files show the implemented checks. A pass string in a testbench is not a simulation result. The historical handoff records 24/24 for submodule grading, but the original receipt and final integrated/synthesis reports are not available in this snapshot.

No new simulation, fault-injection experiment, or synthesis run was performed while preparing this repository. Renaming changes were checked separately from functional verification.

## Module-level checks

- **Counter:** load and enable priorities, both directions, zero/maximum values, and two overflow plus two underflow checks starting from different values. The historic refinement avoided expecting carry to clear on cycles not guaranteed by the grading contract.
- **Controller:** RESET/TEST transitions, `rst` overriding other controls, repeated test cycles, and output complementarity.
- **Pattern generator:** expected values for all six defined selectors and output transitions. The invalid-selector test currently rejects the six valid backgrounds; that alone does not prove the output is all X. The uniqueness loop compares expected table entries rather than all observed DUT outputs.
- **Comparator:** equality, ordering, boundary values, and a 0..255 sweep against 127. The saved source also contains a flag-exclusivity expression; confirm its sizing/tool behavior before relying on it.
- **Mux:** widths 6 and 8, select toggles, equal inputs, and boundary patterns.
- **SRAM:** write/read, overwrite, address isolation, chip-select gating, multiple addresses, zero/one backgrounds, and output gating.

## Integration checks and gaps

The top bench performs normal-mode accesses, attempts BIST runs with a cycle limit, checks that `opr=0` suppresses a failure indication, and returns to normal accesses. It does not force/inject a known memory fault and prove that `fail` detects it.

The first completion loop checks its 1200-cycle timeout afterward. The second loop also has a cycle limit, but lacks the corresponding post-loop timeout failure. Do not interpret reaching the end of that loop as proof that BIST completed.

`fail` is a clocked pulse-like status, not a sticky accumulated result. Its expression uses the current read phase and comparison result, so the first read after a write phase and the final read before a pattern transition require particular attention.

## Review findings to resolve

1. Add a defined counter startup path without violating the intended standalone counter contract.
2. Define termination after valid backgrounds, or specify the two remaining selectors.
3. Validate SRAM address/data/comparator alignment with a cycle trace.
4. Strengthen timeout and invalid-selector checks.
5. Demonstrate a fault-free run and a deliberately corrupted-memory run.
6. Record consistent simulator time settings and compile/run commands.

These are planned follow-ups. They are not claimed as completed fixes or measured results.

## Suggested future evidence

| Evidence | What it establishes |
| --- | --- |
| Compile/run logs per testbench | Tool versions, actual execution, pass/fail counts |
| Reset/start waveform | Known counter initialization and mode entry |
| Address/background trace | Complete valid-pattern sequence and termination |
| Injected-memory-error waveform | Checker sensitivity and failure timing |
| Defined coverage model/report | Measured exercised scenarios and remaining holes |
| Synthesis log and reports | Actual constraints, netlist, slack, area, and power |

Pattern backgrounds alone do not establish coverage of a specific SRAM fault model. No commercial fault-coverage figure or named March algorithm is claimed.
