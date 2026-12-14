#!/usr/bin/env bash
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd)
out=$root/results/axi
mkdir -p "$out"
cd "$(mktemp -d)"
{
    python3 "$root/sim/frame.py"
    xvlog "$root/rtl/tracker.v" "$root/rtl/tracker_axi.v"
    xvlog -sv "$root/sim/tb_axi.sv"
    xelab -debug typical tb_axi -s axi_sim
    printf 'log_wave -r /tb_axi/dut/*\nrun all\nquit\n' > axi.tcl
    xsim axi_sim -wdb "$out/axi.wdb" -tclbatch axi.tcl
} 2>&1 | tee "$out/console.log"
grep -q '^AXI TESTS PASSED' "$out/console.log"
