#!/usr/bin/env bash
# Requires Yosys, Icarus Verilog, OpenSTA (with read_vcd), Python 3.
set -euo pipefail
cd "$(dirname "$0")"
: "${LIBERTY:?Set LIBERTY to the SKY130 HD TT liberty file}"
export LIBERTY=$(realpath "$LIBERTY")
stage=${STAGE:-mapped}
build=${POWER_BUILD:-build/$stage}
mkdir -p "$build"
build=$(realpath "$build")
python3 workload.py "$build/vectors.hex"
yosys -Q -p "read_liberty -ignore_miss_func -ignore_miss_data_latch \"$LIBERTY\"; write_verilog -noattr \"$build/cells.v\"" > "$build/cell_model.log"
iv_flags=()
vvp_flags=()
if [[ -n "${IVERILOG_BASE:-}" ]]; then
    iv_flags+=(-B "$IVERILOG_BASE")
    vvp_flags+=(-M "$IVERILOG_BASE")
fi
for design in baseline compressor; do
    out="$build/$design"
    mkdir -p "$out"
    if [[ "$stage" == routed ]]; then
        export GATE_NETLIST=$(realpath "../physical/build/$design/routed.v")
        export SPEF_FILE=$(realpath "../physical/build/$design/routed.spef")
    else
        export GATE_NETLIST=$(realpath "../physical/build/$design/mapped.v")
        unset SPEF_FILE
    fi
    iverilog "${iv_flags[@]}" -g2012 -s activity_tb -o "$out/sim" "$build/cells.v" "$GATE_NETLIST" activity_tb.sv
    for period in ${PERIODS_NS:-5.5 6 10 20 40}; do
        export PERIOD_NS=$period WAVEFILE="$out/current.vcd"
        vvp "${vvp_flags[@]}" "$out/sim" "+VEC=$build/vectors.hex" "+VCD=$WAVEFILE" "+PERIOD=$period" > "$out/$period.sim.log"
        sta -no_init -exit power.tcl > "$out/$period.power.log" 2>&1
        grep -E 'Annotated [[:digit:]]+ pin activities|^Total |slack \(' "$out/$period.power.log"
    done
done
