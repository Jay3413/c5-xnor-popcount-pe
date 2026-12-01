set out build/$::env(DESIGN)
read_db $out/routed.odb
check_power_grid -net VDD
check_power_grid -net VSS
exit
