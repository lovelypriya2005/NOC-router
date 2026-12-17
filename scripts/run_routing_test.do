
if {![file exists work]} {
    vlib work
}

vlog -sv rtl/routing_unit.sv
vlog -sv tb/tb_routing_unit.sv

vsim -voptargs=+acc work.tb_routing_unit
run -all
