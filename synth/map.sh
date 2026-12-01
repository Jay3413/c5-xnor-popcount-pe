#!/usr/bin/env bash
# Usage: LIBERTY=/path/to/sky130_fd_sc_hd__tt_025C_1v80.lib ./map.sh
set -eu
: "${LIBERTY:?Set LIBERTY to the SKY130 HD typical Liberty file}"
liberty=$(realpath "$LIBERTY")
cd "$(dirname "$0")"
mkdir -p build
for top in pe_baseline pe_compressor; do
    cat > "build/$top.ys" <<EOF
read_liberty -lib -ignore_miss_func "$liberty"
read_verilog ../rtl/$top.v
hierarchy -check -top $top
synth -top $top -flatten -noabc
abc -liberty "$liberty"
check -assert
tee -o build/$top.stat stat -liberty "$liberty"
write_verilog -noattr build/$top.mapped.v
EOF
    yosys -Q -l "build/$top.log" -s "build/$top.ys" > /dev/null
    tail -n 3 "build/$top.stat"
done
