# Read-only review of the actual project the user will reopen.
set out [file dirname [file normalize [info script]]]
set v [file normalize $out/../../tracker_optimization/vivado]
set_param board.repoPaths [list $v/board]
open_project -read_only $v/build_counter/tracker.xpr
puts "TOP [get_property TOP [current_fileset]] PART [get_property PART [current_project]]"
foreach run {synth_1 impl_1} {
    puts "$run status=[get_property STATUS [get_runs $run]] needs_refresh=[get_property NEEDS_REFRESH [get_runs $run]]"
}
open_run impl_1
report_route_status -file $out/project_route.rpt
report_timing_summary -delay_type min_max -report_unconstrained -file $out/project_timing.rpt
check_timing -verbose -file $out/project_check.rpt
report_io -file $out/project_io.rpt
report_methodology -file $out/project_methodology.rpt
report_drc -file $out/project_drc.rpt
puts "DRC decks [get_drc_ruledecks]"
if {[llength [get_drc_ruledecks -quiet bitstream_checks]]} {
    report_drc -ruledeck bitstream_checks -file $out/bitstream_checks.rpt
}
report_cdc -details -file $out/cdc.rpt
report_clock_interaction -file $out/clock_interaction.rpt
foreach port [get_ports {sw[*] btn led[*]}] {
    puts "IO $port [get_property PACKAGE_PIN $port] [get_property IOSTANDARD $port]"
}
foreach pin [all_fanout -flat -endpoints_only -from [get_ports {sw[*] btn}]] {
    puts "Async input endpoint $pin ASYNC_REG=[get_property ASYNC_REG [get_cells -of_objects $pin]]"
}
puts "PROJECT CHECK FINISHED"
