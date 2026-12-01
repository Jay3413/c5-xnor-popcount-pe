Preliminary combinational standard-cell mapping

Run from this directory with Yosys 0.52 and yosys-abc on PATH.
Fetch the following SKY130 HD Liberty file and verify its SHA-256.
https://raw.githubusercontent.com/The-OpenROAD-Project/OpenROAD-flow-scripts/master/flow/platforms/sky130hd/lib/sky130_fd_sc_hd__tt_025C_1v80.lib
ec0e1067a35c8bf20b11e58d1e8ac53326067e4dac84a125cc1b917a3518d0d9

LIBERTY=/your/path/to/sky130_fd_sc_hd__tt_025C_1v80.lib ./map.sh

Standard-cell area sum in square micrometres, TT 1.80 V 25 C library
pe_baseline       2625.0176
pe_compressor     2927.8080
Delta versus baseline  +11.53%

These preliminary runs use the unregistered PE combinational cores. They have no placement, routing, or clock constraint. Physical area, power, energy and timing need the downstream ASIC flow. Yosys optimizes both designs; see the baseline log's ALUMACC pass for reassociation of the additions. All structural check passes report zero problems. A common registered harness is appropriate for downstream timing comparisons.
