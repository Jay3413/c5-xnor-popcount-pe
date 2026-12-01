Registered, routed SKY130 HD block

The ASIC wrapper captures both 64-bit input buses on a rising edge and registers the result on the next rising edge. Both versions use the same wrapper, SDC, 135 x 135 um die, floorplan, 2 CPU threads, PDN, SKY130HD 1.80 V 25 C typical Liberty, LEFs and extraction rules. Time is in ns and capacitance is in pF. Input/output delay is 2 ns, output load is 10 fF, input slew is 100 ps, clock uncertainty is 0.20 ns and the clock target is 20 ns (50 MHz). This flow covers placement, CTS, repair, global/detailed routing and OpenRCX SPEF export. Static timing reads the extracted SPEF with propagated clocks.

Reproduction from this directory (Linux, Yosys 0.52 including yosys-abc and OpenROAD v2.0-17598-ga008522d8 on PATH):

  python3 fetch_platform.py /tmp/c5-sky130hd
  export SKY130HD=/tmp/c5-sky130hd
  export LIBERTY=$SKY130HD/sky130hd.lib
  export MASTERS_CDL=$SKY130HD/sky130hd.cdl
  ./map.sh
  ./route.sh

Build outputs under build/baseline and build/compressor include mapped.v, routed.v, routed.def, routed.odb, routed.spef, routed.cdl, route.log and setup/hold timing path reports. The log reports placed standard-cell design area and the register-to-register minimum period. OpenROAD's route.drc reports detailed-router violations. Foundry deck checks and gate-activity-based power are separate stages. The floorplan is deliberately fixed so routing resources and output loading are comparable.
