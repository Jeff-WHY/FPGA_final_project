set here [file dirname [file normalize [info script]]]
open_checkpoint $here/../vivado/build_counter/tracker.runs/impl_1/system_wrapper_routed.dcp
write_verilog -mode funcsim -cell system_i/tracker_0 -force mapped.v
