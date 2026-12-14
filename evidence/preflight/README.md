# PYNQ-Z2 counter build verification · 14 December 2026

**Counter revision, before COL2 and RED v2.** These checks preceded the [first live hardware run](../live/README.md). They apply to the [counter sources](../../tracker_optimization/vivado/README.md). The [timeline](../../COLOR_TRACKING_TIMELINE.md) separates these results from the later color filters. See the [RED v2 build](../red/README.md#implementation) for the deployed design.

## Verification results

| Check | Evidence and scope |
|---|---|
| Saved project | [Vivado read-only session](project.log) shows `xc7z020clg400-1`, top `system_wrapper` and `NEEDS_REFRESH=0` for synthesis and implementation. |
| Independent build | [Clean rebuild](rebuild.log) from [recorded inputs](inputs.sha256) completed block validation, synthesis and routing. Both runs routed 4,267 of 4,267 nets with zero routing errors. [Original](project_route.rpt) · [Rebuild](route.rpt) |
| Timing | Both runs met 100 MHz. WNS +2.040 ns, WHS +0.065 ns, TNS and THS zero. [Saved run](project_timing.rpt) · [Rebuild](timing.rpt) · [Constraint coverage](project_check.rpt) |
| Resources | 1,841 LUTs, 2,677 registers, 2.5 BRAM tiles, no DSPs. [Utilization](util.rpt) · [Hierarchy](hierarchy.rpt) · [IP status](ip.rpt) |
| Pins and CDC | [I/O](project_io.rpt) matches the TUL pins. The three asynchronous inputs each reach one two-stage synchronizer. [CDC](cdc.rpt) has three informational entries. The three switch/button inputs and four LEDs have intentional timing exceptions. Let both switches settle before START. |
| Architecture | [HWH comparison](handoff.log) matched except for the timestamp. GP0 maps DMA at `0x40400000` and tracker at `0x43C00000`. DMA reads via HP0 and streams 32-bit words through a 1,024-word BRAM FIFO. Simple MM2S uses a 23-bit transfer length. |
| Core and wrapper | [Core log](core.log) covers 11 frames and reset. Continuous rectangle 19,218 cycles, empty 19,202 and randomized stalls 23,999. [AXI log](axi.log) covers read/write ordering, strobes, errors, status, presets, counters and camera replay. The camera centroid was (71,79). Background pixels still enlarge the box. |

## DMA integration test

The [testbench](../../tracker_optimization/sim/tb_dma_path.sv) uses Vivado's generated DMA and FIFO simulation models. An AXI memory model supplies one outstanding read burst at a time. A test driver issues register transactions in place of the processor. It checks ordering, full byte enables and final TLAST before and after the FIFO, then reads status, ID, count, center, box and counters. Both transfers comprised 1,200 bursts and 19,200 words each. The second frame contains a non-red ramp to expose stale results and word reordering.

| Frame | Status | Count | Center | Box | Processing / elapsed cycles |
|---|---|---:|---|---|---:|
| 1 · rectangle | 0x6 | 100 | (14,24) | (10,20)–(19,29) | 20,417 / 20,446 |
| 2 · no matches | 0x2 | 0 | (0,0) | cleared | 20,401 / 20,430 |

[RTL log](dma.log) · [RTL waveform](dma.wdb) · [Routed tracker log](dma_mapped.log) · [Routed tracker waveform](dma_mapped.wdb)

The functional simulation of the extracted routed tracker cell matched RTL for both frames. The [first extraction run](initial_extract.log) failed because the isolated cell left the constant-zero AXI response low bits undriven. The [full netlist connections](response_nets.txt) show that Vivado removed those bits across the interface. The mapped test uses weak pulldowns on only those two bits. Driven errors still fail. No production RTL or XDC changed. Static timing covers the complete design. Simulation excludes the physical PS, DDR, AXI interconnects and routing delays. The measured burst gaps depend on the memory model.

## Warning review and board checks

- [Bitstream rule deck](bitstream_checks.rpt) found zero errors, ten warnings and one advisory. Eight REQP-1839 warnings and the write-first advisory involve DMA BRAM. PDCN-1569 concerns an interconnect LUT. RTSTAT-10 includes unused FIFO and interconnect outputs. Use complete 32-bit `0x00RRGGBB` words. The tracker ignores the high byte and has no TKEEP port. The [methodology report](project_methodology.rpt) flags a LUT-driven asynchronous reset in the memory interconnect.
- The [build log](rebuild.log) contains four critical DDR skew warnings, PSU-1 through PSU-4. [Comparison with the board preset](handoff.log) confirms the four negative values come from the TUL XML. That establishes provenance only. No DDR training or physical timing was tested. The GP0 metadata warning also persists. The actual routed PL clock is 100 MHz.
- After export, use the [matched overlay pair](../../software/board/overlay/README.md) and the [two-frame board check](../../RUN_MANUAL.md#8-first-board-test-after-export). Record DMA status, result ID, counters and readback on cold startup. Keep a timeout. Missing TLAST can stall the core indefinitely and BTN0 waits until idle. The custom overlay has no HDMI path. Later runs recorded [Ethernet display](../live/README.md), [green calibration](../colors/README.md) and [red calibration](../red/README.md).

## Repeat from the repository root

The following commands use Vivado 2025.2 and generated IP in `tracker_optimization/vivado/build_counter/`. A fresh clone must first [rebuild the counter project](../../tracker_optimization/vivado/README.md#reopen-or-rebuild). Repeating the simulations replaces their evidence logs and waveforms. The [manual](../../RUN_MANUAL.md#5-vivado-behavioral-simulations) covers the core and AXI tests. Rebuild in a fresh copy to preserve the existing project.

```bash
export PATH=/home/j3ff/AMD_FPGA/2025.2/Vivado/bin:$PATH
sha256sum -c evidence/preflight/inputs.sha256
python3 evidence/preflight/check_handoff.py
vivado -mode batch -nojournal -source evidence/preflight/check_project.tcl
bash tracker_optimization/sim/run_dma.sh
bash tracker_optimization/sim/run_dma.sh mapped
```
