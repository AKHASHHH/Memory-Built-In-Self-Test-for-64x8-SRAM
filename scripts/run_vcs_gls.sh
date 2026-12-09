#!/usr/bin/env bash
# Licensed SAED32 post-synthesis flow; requires external cell simulation models.
set -euo pipefail
cd "$(dirname "$0")/.."
: "${CELL_MODELS:?Set CELL_MODELS to the SAED32 Verilog cell-model file}"
: "${NETLIST:?Set NETLIST to the mapped mbist_top netlist}"
python3 scripts/generate_traces.py
options=(-full64 -sverilog -timescale=1ns/1ps +define+GLS -top tb_mbist_top)
args=()
if [[ -n "${SDF:-}" ]]; then
    options+=(+define+SDF_GLS)
    args+=("+SDF=$SDF")
fi
vcs "${options[@]}" -v "$CELL_MODELS" "$NETLIST" tb/tb_mbist_top.sv -o build/simv_gls -l build/vcs_gls_compile.log
build/simv_gls "${args[@]}" -l build/vcs_gls.log
grep -q '@@@PASS' build/vcs_gls.log
! grep -Eq '@@@FAIL|FATAL' build/vcs_gls.log
# Review SDF annotation coverage, warnings, and timing violations independently.
