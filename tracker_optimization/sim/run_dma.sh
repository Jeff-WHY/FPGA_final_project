#!/usr/bin/env bash
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd)
ip="$root/vivado/build_counter/tracker.gen/sources_1/bd/system/ip"
out="$root/../evidence/preflight"
mkdir -p "$out"
name=dma
if [[ ${1:-} == mapped ]]; then name=dma_mapped; fi
cd "$(mktemp -d)"
{
  if [[ $name == dma_mapped ]]; then
    vivado -mode batch -nojournal -source "$root/sim/mapped_tracker.tcl"
    xvlog mapped.v
    xvlog -sv -d MAPPED "$root/sim/tb_dma_path.sv"
  else
    xvlog "$(dirname "$(command -v xvlog)")/../data/verilog/src/glbl.v" "$root/rtl/tracker.v" "$root/rtl/tracker_axi.v"
    xvlog -sv "$root/sim/tb_dma_path.sv"
  fi
  xvhdl "$ip/system_dma_0/sim/system_dma_0.vhd"
  xvlog "$ip/system_fifo_0/sim/system_fifo_0.v"
  xelab -debug typical -L axi_dma_v7_1_37 -L axis_data_fifo_v2_0_17 -L axis_infrastructure_v1_1_1 -L xpm -L unisims_ver -L secureip tb_dma_path glbl -s dma_sim
  printf 'log_wave /tb_dma_path/*\nrun all\nquit\n' > dma.tcl
  xsim dma_sim -wdb "$out/$name.wdb" -tclbatch dma.tcl
} 2>&1 | tee "$out/$name.log"
grep -q '^DMA FIFO TESTS PASSED' "$out/$name.log"
