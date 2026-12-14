#!/usr/bin/env bash
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd)
out="$root/results/xsim"
mkdir -p "$out"
cd "$(mktemp -d)"
{
    xvlog "$root/rtl/tracker.v"
    xvlog -sv "$root/sim/tb_tracker.sv"
    xelab -debug typical tb_tracker -s tracker_sim
    xsim tracker_sim -wdb "$out/tracker.wdb" -tclbatch "$root/sim/run.tcl"
} 2>&1 | tee "$out/console.log"
grep -q '^ALL TESTS PASSED' "$out/console.log"
