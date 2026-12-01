set plat $::env(SKY130HD)
set out build/$::env(DESIGN)
read_lef $plat/sky130_fd_sc_hd.tlef
read_lef $plat/sky130_fd_sc_hd_merged.lef
read_liberty $::env(LIBERTY)
read_verilog $out/mapped.v
link_design pe_registered
# OpenDB can create an unconnected implicit constant for unused RTL aliases.
# Remove only a truly empty implicit net, before physical construction.
foreach name {zero_ one_} {
    set net [[ord::get_db_block] findNet $name]
    if {$net ne "NULL" && ![llength [$net getITerms]] && ![llength [$net getBTerms]]} {
        odb::dbNet_destroy $net
    }
}
read_sdc constraints.sdc
initialize_floorplan -die_area {0 0 135 135} -core_area {5 5 130 130} -site unithd
source $plat/make_tracks.tcl
source $plat/global_connect.tcl
global_connect
source $plat/setRC.tcl
set_routing_layers -signal met1-met5 -clock met3-met5
set_global_routing_layer_adjustment met1-met5 0.2
place_pins -hor_layers met3 -ver_layers met2
tapcell -distance 14 -tapcell_master sky130_fd_sc_hd__tapvpwrvgnd_1
global_connect
source $plat/pdn.tcl
pdngen
set_dont_use {sky130_fd_sc_hd__probe* sky130_fd_sc_hd__lpflow*}
repair_tie_fanout sky130_fd_sc_hd__conb_1/HI
repair_tie_fanout sky130_fd_sc_hd__conb_1/LO
global_placement -density 0.50
detailed_placement
estimate_parasitics -placement
repair_design
detailed_placement
clock_tree_synthesis -buf_list {sky130_fd_sc_hd__clkbuf_4 sky130_fd_sc_hd__clkbuf_8} -root_buf sky130_fd_sc_hd__clkbuf_8
set_propagated_clock [all_clocks]
detailed_placement
global_route -congestion_iterations 50
estimate_parasitics -global_routing
repair_timing -setup
repair_timing -hold
detailed_placement
check_placement
filler_placement {sky130_fd_sc_hd__fill_8 sky130_fd_sc_hd__fill_4 sky130_fd_sc_hd__fill_2 sky130_fd_sc_hd__fill_1}
global_connect
global_route -congestion_iterations 50
write_db $out/global.odb
detailed_route -output_drc $out/route.drc
write_db $out/routed.odb
write_def $out/routed.def
if {[info exists ::env(MASTERS_CDL)]} {write_cdl -masters $::env(MASTERS_CDL) $out/routed.cdl}
write_verilog -remove_cells {sky130_fd_sc_hd__fill* sky130_fd_sc_hd__tap*} $out/routed.v
extract_parasitics -ext_model_file $plat/rcx_patterns.rules
write_spef $out/routed.spef
read_spef $out/routed.spef
report_checks -path_delay max > $out/setup.rpt
report_checks -path_delay min > $out/hold.rpt
report_clock_min_period > $out/period.rpt
report_design_area > $out/area.rpt
report_tns > $out/tns.rpt
report_worst_slack -max > $out/slack.rpt
report_worst_slack -min >> $out/slack.rpt
exit
