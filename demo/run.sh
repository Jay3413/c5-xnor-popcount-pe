#!/usr/bin/env bash
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
build=$(mktemp -d)
trap 'rm -rf "$build"' EXIT
extra=()
vvp_extra=()
if [[ -n "${IVERILOG_BASE:-}" ]]; then
    extra+=(-B "$IVERILOG_BASE")
    vvp_extra+=(-M "$IVERILOG_BASE")
fi
for mode in baseline compressor; do
    flags=()
    if [[ "$mode" == compressor ]]; then flags+=(-DUSE_COMPRESSOR); fi
    iverilog "${extra[@]}" "${flags[@]}" -g2012 -s boundary_tb -o "$build/$mode" \
        "$here"/../rtl/*.v "$here/../asic/pe_registered.v" "$here/boundary_tb.sv"
    vvp "${vvp_extra[@]}" "$build/$mode" "+WAVE=$here/$mode.vcd" "+TABLE=$here/$mode.csv"
done
cmp "$here/baseline.csv" "$here/compressor.csv"
MPLCONFIGDIR="$build/mpl" python3 "$here/plot.py"
