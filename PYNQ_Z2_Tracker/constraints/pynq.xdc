# TUL PYNQ-Z2 A.0, part0_pins.xml
set_property PACKAGE_PIN M20 [get_ports {sw[0]}]
set_property PACKAGE_PIN M19 [get_ports {sw[1]}]
set_property PACKAGE_PIN D19 [get_ports btn]
set_property PACKAGE_PIN R14 [get_ports {led[0]}]
set_property PACKAGE_PIN P14 [get_ports {led[1]}]
set_property PACKAGE_PIN N16 [get_ports {led[2]}]
set_property PACKAGE_PIN M14 [get_ports {led[3]}]
set_property IOSTANDARD LVCMOS33 [get_ports {sw[*] btn led[*]}]
# Human inputs only reach ASYNC_REG synchronizers. LEDs have no external sample clock.
set_false_path -from [get_ports {sw[*] btn}]
set_false_path -to [get_ports {led[*]}]
