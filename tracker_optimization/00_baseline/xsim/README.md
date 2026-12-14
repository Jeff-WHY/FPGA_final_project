# Tracker behavioral simulation | 13 December 2026

Vivado XSim 2025.2: **11 frames and one reset check passed**. See the
[console transcript](console.log) and [native waveform](tracker.wdb).
The elaborator warned about LIBRARY_PATH but built the snapshot successfully.

From the repository root, rerun with `PATH=/home/j3ff/AMD_FPGA/2025.2/Vivado/bin:$PATH bash tracker_optimization/sim/run.sh`.
This replaces the log and WDB. The script compiles Verilog and SystemVerilog
with xvlog, elaborates tb_tracker with xelab, then records the DUT with xsim.

## Inspect the first frame

In the Vivado Tcl console, from the repository root, run
`open_wave_database tracker_optimization/00_baseline/xsim/tracker.wdb`.
Select `tb_tracker/dut` and add signals to the wave window in unsigned decimal.

| Time (ns) | Signals and expected observation |
|---|---|
| 35 | `start` sampled; frame ID 1 and RGB limits latched. |
| 32145 | First red pixel at x=10, y=20; `hit` increments `n`. |
| 192035 | Last accepted beat, `s_axis_tlast` high. CHECK (2): n=100, sx=1450, sy=2450. |
| 192045 to 192125 | DIV_X (3): eight steps produce cx=14. |
| 192125 to 192205 | DIV_Y (4): eight steps produce quotient=24. PUBLISH (5) follows. |
| 192215 | `done` high for one cycle, result_id=1, target_valid=1, center=(14,24), box=(10,20)-(19,29). |

The console TRACE samples falling edges, 5 ns after each rising edge.
The internal quotient is unused until CHECK initializes it.
The start-to-done interval is 19,218 cycles (192.18 us at the simulated
10 ns period). The same rectangle with 4,781 valid gaps and changed live
configuration took 23,999 cycles with unchanged results. This is core latency,
not routed timing, DMA performance or camera throughput.

## Integration contract

Pulse start for one clock when idle. Provide 19,200 raster words (0x00RRGGBB),
TLAST on the final word. Results hold until the next publication or synchronous
active-high reset. Capture done in a sticky status bit for software polling.
Empty and below-area frames clear coordinates but retain count. Early TLAST
invalidates the frame; late TLAST drains through DROP (6) before reporting
error. Reset the stream source and core together if TLAST never arrives.
