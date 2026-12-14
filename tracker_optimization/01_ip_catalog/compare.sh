#!/usr/bin/env bash
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd)
out=$root/01_ip_catalog/fifo512
mkdir -p "$out"
work=$(mktemp -d)
cp -r "$root/rtl" "$root/sim" "$work/"
mkdir "$work/vivado"
cp -r "$root/vivado/board" "$root/vivado/"{build.tcl,run.sh,pynq.xdc} "$work/vivado/"
cd "$work"
sed -i 's/CONFIG.FIFO_DEPTH 1024 /CONFIG.FIFO_DEPTH 512 /' vivado/build.tcl
diff -u "$root/vivado/build.tcl" vivado/build.tcl > "$out/change.diff" || test $? = 1
bash vivado/run.sh > "$out/build.log" 2>&1
cp counter/implementation/{hierarchy,route,timing,util,drc}.rpt "$out/"
sed -i 's|out="$root/../evidence/preflight"|out="$root/test"|' sim/run_dma.sh
bash sim/run_dma.sh mapped > "$out/dma.log" 2>&1
grep '^PASS frame=' "$out/dma.log"
