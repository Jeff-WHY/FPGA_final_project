set here [file dirname [file normalize [info script]]]
set out $here/../counter/implementation
file mkdir $out
set_param board.repoPaths [list $here/board]
create_project tracker $here/build_counter -part xc7z020clg400-1 -force
set_property board_part tul.com.tw:pynq-z2:part0:1.0 [current_project]
add_files [list $here/../rtl/tracker.v $here/../rtl/tracker_axi.v]
add_files -fileset constrs_1 $here/pynq.xdc
update_compile_order -fileset sources_1
create_bd_design system
proc ip {name type args} {
    set obj [create_bd_cell -type ip -vlnv xilinx.com:ip:$type:* $name]
    if {[llength $args]} {set_property -dict $args $obj}
}
proc link {a b} {connect_bd_intf_net [get_bd_intf_pins $a] [get_bd_intf_pins $b]}
proc fan {src args} {foreach dst $args {connect_bd_net [get_bd_pins $src] [get_bd_pins $dst]}}
ip ps processing_system7
apply_bd_automation -rule xilinx.com:bd_rule:processing_system7 -config {make_external "FIXED_IO, DDR" apply_board_preset "1" Master "Disable" Slave "Disable"} [get_bd_cells ps]
set_property -dict [list CONFIG.PCW_USE_M_AXI_GP0 1 CONFIG.PCW_USE_S_AXI_HP0 1 CONFIG.PCW_FPGA0_PERIPHERAL_FREQMHZ 100] [get_bd_cells ps]
ip rst proc_sys_reset
ip ctrl axi_interconnect CONFIG.NUM_MI 2 CONFIG.NUM_SI 1
ip mem axi_interconnect CONFIG.NUM_MI 1 CONFIG.NUM_SI 1
ip dma axi_dma CONFIG.c_include_sg 0 CONFIG.c_include_s2mm 0 CONFIG.c_sg_length_width 23 CONFIG.c_m_axi_mm2s_data_width 32 CONFIG.c_m_axis_mm2s_tdata_width 32
ip fifo axis_data_fifo CONFIG.FIFO_DEPTH 1024 CONFIG.FIFO_MEMORY_TYPE block CONFIG.HAS_TLAST 1
create_bd_cell -type module -reference tracker_axi tracker_0
puts "Tracker interfaces [get_bd_intf_pins tracker_0/*]"
link ps/M_AXI_GP0 ctrl/S00_AXI
link ctrl/M00_AXI dma/S_AXI_LITE
link ctrl/M01_AXI tracker_0/S_AXI
link dma/M_AXI_MM2S mem/S00_AXI
link mem/M00_AXI ps/S_AXI_HP0
link dma/M_AXIS_MM2S fifo/S_AXIS
link fifo/M_AXIS tracker_0/S_AXIS
fan ps/FCLK_CLK0 rst/slowest_sync_clk ps/M_AXI_GP0_ACLK ps/S_AXI_HP0_ACLK ctrl/ACLK ctrl/S00_ACLK ctrl/M00_ACLK ctrl/M01_ACLK mem/ACLK mem/S00_ACLK mem/M00_ACLK dma/s_axi_lite_aclk dma/m_axi_mm2s_aclk fifo/s_axis_aclk tracker_0/aclk
fan ps/FCLK_RESET0_N rst/ext_reset_in
fan rst/interconnect_aresetn ctrl/ARESETN mem/ARESETN
fan rst/peripheral_aresetn ctrl/S00_ARESETN ctrl/M00_ARESETN ctrl/M01_ARESETN mem/S00_ARESETN mem/M00_ARESETN dma/axi_resetn fifo/s_axis_aresetn tracker_0/aresetn
create_bd_port -dir I -from 1 -to 0 sw
create_bd_port -dir I btn
create_bd_port -dir O -from 3 -to 0 led
foreach name {sw btn led} {connect_bd_net [get_bd_ports $name] [get_bd_pins tracker_0/$name]}
assign_bd_address -offset 0x40400000 -range 64K -target_address_space [get_bd_addr_spaces ps/Data] [get_bd_addr_segs dma/S_AXI_LITE/Reg]
assign_bd_address -offset 0x43C00000 -range 4K -target_address_space [get_bd_addr_spaces ps/Data] [get_bd_addr_segs tracker_0/S_AXI/*]
assign_bd_address -offset 0 -range 512M -target_address_space [get_bd_addr_spaces dma/Data_MM2S] [get_bd_addr_segs ps/S_AXI_HP0/HP0_DDR_LOWOCM]
validate_bd_design
save_bd_design
write_bd_tcl -force $out/system.tcl
set bd [get_files system.bd]
set_property synth_checkpoint_mode None $bd
generate_target all $bd
add_files [make_wrapper -files $bd -top]
set_property top system_wrapper [current_fileset]
update_compile_order -fileset sources_1
report_ip_status -file $out/ip.rpt
launch_runs synth_1 -jobs 2
wait_on_run synth_1
if {[get_property PROGRESS [get_runs synth_1]] ne "100%"} {error "synthesis failed"}
open_run synth_1
report_utilization -hierarchical -file $out/synth_util.rpt
close_design
launch_runs impl_1 -to_step route_design -jobs 2
wait_on_run impl_1
if {[get_property PROGRESS [get_runs impl_1]] ne "100%"} {error "implementation failed"}
open_run impl_1
report_route_status -file $out/route.rpt
report_timing_summary -delay_type min_max -report_unconstrained -file $out/timing.rpt
check_timing -verbose -file $out/check.rpt
report_utilization -file $out/util.rpt
report_utilization -hierarchical -file $out/hierarchy.rpt
report_io -file $out/io.rpt
report_drc -file $out/drc.rpt
report_methodology -file $out/methodology.rpt
report_clock_utilization -file $out/clocks.rpt
report_power -file $out/power.rpt
write_checkpoint -force $out/routed.dcp
puts "ROUTED: [get_property STATS.WNS [get_runs impl_1]] WNS, [get_property STATS.WHS [get_runs impl_1]] WHS"
