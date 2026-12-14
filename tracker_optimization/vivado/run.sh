#!/usr/bin/env bash
set -eu
cd "$(dirname "$0")"
mkdir -p ../counter/implementation
exec vivado -mode batch -source build.tcl -log ../counter/implementation/build.log -nojournal
