#!/usr/bin/env bash
set -eu
: "${LIBERTY:?Set LIBERTY to SKY130 HD typical Liberty}"
liberty=$(realpath "$LIBERTY")
cd "$(dirname "$0")"
for design in baseline compressor; do
  out="build/$design"
  mkdir -p "$out"
  define=''
  if [ "$design" = compressor ]; then define=-DUSE_COMPRESSOR; fi
  cat > "$out/map.ys" <<YOSYS
read_liberty -lib -ignore_miss_func "$liberty"
read_verilog $define ../rtl/pe_$design.v ../asic/pe_registered.v
hierarchy -check -top pe_registered
synth -top pe_registered -flatten -noabc
dfflibmap -liberty "$liberty"
abc -liberty "$liberty"
hilomap -singleton -hicell sky130_fd_sc_hd__conb_1 HI -locell sky130_fd_sc_hd__conb_1 LO
check -assert
tee -o $out/area.stat stat -liberty "$liberty"
write_verilog -noattr -noexpr -nohex -simple-lhs $out/mapped.v
YOSYS
  yosys -Q -l "$out/map.log" -s "$out/map.ys" > /dev/null
done
