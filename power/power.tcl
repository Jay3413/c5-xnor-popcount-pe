read_liberty $::env(LIBERTY)
read_verilog $::env(GATE_NETLIST)
link_design pe_registered
if {[info exists ::env(SPEF_FILE)] && $::env(SPEF_FILE) ne ""} {
    read_spef $::env(SPEF_FILE)
    report_parasitic_annotation -report_unannotated
}
create_clock -name clk -period $::env(PERIOD_NS) [get_ports clk]
set_clock_uncertainty 0.20 [get_clocks clk]
set_input_delay -clock clk 2 [get_ports {x[*] w[*]}]
set_output_delay -clock clk 2 [get_ports y]
set_input_transition 0.1 [get_ports {x[*] w[*]}]
set_clock_transition 0.1 [get_clocks clk]
set_load 0.01 [get_ports y]
if {[info exists ::env(SPEF_FILE)] && $::env(SPEF_FILE) ne ""} {
    set_propagated_clock [get_clocks clk]
}
read_vcd -scope activity_tb/dut $::env(WAVEFILE)
report_checks -path_delay max -from [all_registers] -to [all_registers]
report_power -digits 7
exit
