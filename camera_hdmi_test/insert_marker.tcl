# Source once in an open copy of the v2.7.0 Pynq-Z2 base block design.
set rtl [file normalize [file join [file dirname [info script]] camera_marker.v]]
add_files -norecurse $rtl
update_compile_order -fileset sources_1
current_bd_instance /video/hdmi_out
set marker [create_bd_cell -type module -reference camera_marker camera_marker_0]
set src [get_bd_intf_pins pixel_unpack/stream_out_24]
set dst [get_bd_intf_pins axis_register_slice_0/S_AXIS]
set mi [get_bd_intf_pins camera_marker_0/s_axis]
set mo [get_bd_intf_pins camera_marker_0/m_axis]
set net [get_bd_intf_nets -of_objects $src]
disconnect_bd_intf_net $net $dst
connect_bd_intf_net $src $mi
connect_bd_intf_net $mo $dst
connect_bd_net [get_bd_pins clk_142M] [get_bd_pins camera_marker_0/aclk]
connect_bd_net [get_bd_pins periph_resetn_clk142M] [get_bd_pins camera_marker_0/aresetn]
current_bd_instance /
validate_bd_design
save_bd_design
