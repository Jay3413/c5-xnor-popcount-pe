#!/usr/bin/env bash
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
variant=${1:?Use baseline or compressor}
case "$variant" in baseline|compressor) ;; *) exit 2 ;; esac
: "${LIBERTY:?Use the SKY130 HD Liberty file used for synthesis}"
routed="$here/../physical/build/$variant"
out="$here/build/$variant"
mkdir -p "$out"
cat > "$out/mapped_equiv.ys" <<YS
read_liberty -ignore_miss_func "$LIBERTY"
read_verilog "$routed/mapped.v"
rename pe_registered mapped
read_verilog "$routed/routed.v"
rename pe_registered routed
read_verilog "$here/mapped_miter.v"
hierarchy -check -top mapped_miter
proc
flatten
opt -full
check -assert
sat -verify -seq 3 -prove-skip 2 -prove match 1 -timeout 90
YS
yosys -Q -s "$out/mapped_equiv.ys" > "$out/mapped_equiv.log"
