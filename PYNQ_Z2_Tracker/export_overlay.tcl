# Run from a fresh Vivado session, after routing.
set here [file dirname [file normalize [info script]]]
source $here/open.tcl
foreach run {synth_1 impl_1} {
    if {[get_property NEEDS_REFRESH [get_runs $run]] || [get_property PROGRESS [get_runs $run]] ne "100%"} {error "Refresh $run before export"}
}
set out [file normalize [lindex $argv 0]]
if {$argc != 1 || ![file isdirectory $out]} {error "Specify overlay directory"}
foreach ext {bit hwh} {if {[file exists $out/tracker.$ext]} {error "Use an empty output directory"}}
open_run impl_1
foreach field {STATS.WNS STATS.WHS} {
    set slack [get_property $field [get_runs impl_1]]
    if {![string is double -strict $slack] || $slack < 0} {error "Invalid timing: $field $slack"}
}
set hwh $here/tracker.gen/sources_1/bd/system/hw_handoff/system.hwh
if {![file exists $hwh]} {error "Missing hardware handoff"}
write_bitstream $out/tracker.bit
file copy $hwh $out/tracker.hwh
puts "EXPORTED $out"
