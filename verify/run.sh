#!/usr/bin/env bash
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
build=$(mktemp -d)
trap 'rm -rf "$build"' EXIT
python3 "$here/reference.py" "$build/vectors.txt"
extra=()
vvp_extra=()
if [[ -n "${IVERILOG_BASE:-}" ]]; then
    extra+=(-B "$IVERILOG_BASE")
    vvp_extra+=(-M "$IVERILOG_BASE")
fi
iverilog "${extra[@]}" -g2012 -s tb -o "$build/tb.vvp" "$here"/../rtl/*.v "$here/tb.sv"
vvp "${vvp_extra[@]}" "$build/tb.vvp" "+VECTORS=$build/vectors.txt"
