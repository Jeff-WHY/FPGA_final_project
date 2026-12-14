# Run from a fresh Vivado session. This replaces only this copy's generated runs.
set here [file dirname [file normalize [info script]]]
source $here/open.tcl
foreach file [get_files -of_objects [get_filesets {sources_1 constrs_1}]] {
    if {![file exists $file] || [string first "$here/" [file normalize $file]] != 0} {error "Source outside bundle: $file"}
}
foreach run {synth_1 impl_1} {
    if {[string first "$here/" [file normalize [get_property DIRECTORY [get_runs $run]]]] != 0} {error "Unexpected run path"}
}
reset_run synth_1
launch_runs synth_1 -jobs 2
wait_on_run synth_1
if {[get_property PROGRESS [get_runs synth_1]] ne "100%"} {error "Synthesis failed"}
launch_runs impl_1 -to_step route_design -jobs 2
wait_on_run impl_1
if {[get_property PROGRESS [get_runs impl_1]] ne "100%"} {error "Implementation failed"}
open_run impl_1
report_route_status
puts "FINAL WNS [get_property STATS.WNS [get_runs impl_1]] WHS [get_property STATS.WHS [get_runs impl_1]]"
