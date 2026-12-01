#!/usr/bin/env bash
# Compare the logical data path before and after routing, with tied supply ports.
set -eu
: "${LIBERTY:?Set LIBERTY to the mapped SKY130 HD corner Liberty}"
liberty=$(realpath "$LIBERTY")
cd "$(dirname "$0")"
for design in baseline compressor; do
  out=build/$design
  script=$out/equivalence.ys
  : > "$script"
  for netlist in mapped routed; do
    wrapper=$out/${netlist}_ports.v
    supply=''
    if [ "$netlist" = routed ]; then supply=', .VDD(vdd), .VSS(vss)'; fi
    cat > "$wrapper" <<VERILOG
module ports(input clk, input [63:0] x,w, output y);
  supply1 vdd; supply0 vss;
  pe_registered pe(.clk(clk), .x(x), .w(w), .y(y)$supply);
endmodule
VERILOG
    cat >> "$script" <<YOSYS
read_liberty -ignore_miss_func -ignore_miss_dir -ignore_miss_data_latch "$liberty"
read_verilog $out/$netlist.v $wrapper
hierarchy -check -top ports
flatten
proc
opt -full
check -assert
rename ports $netlist
design -stash $netlist
YOSYS
  done
  cat >> "$script" <<YOSYS
design -copy-from mapped mapped
design -copy-from routed routed
miter -equiv -flatten mapped routed compare
hierarchy -top compare
opt_clean
sat -verify -tempinduct -seq 2 -maxsteps 4 -prove trigger 0 -show-ports compare
YOSYS
  yosys -Q -s "$script" > "$out/equivalence.log"
done
