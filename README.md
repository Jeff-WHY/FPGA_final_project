# Group 25 · PYNQ-Z2 color tracker

**14 December update** · [Red cover in two lighting conditions](evidence/red/README.md) · [Latest FPGA project](PYNQ_Z2_Tracker_RED.zip) · [Current runtime](PYNQ_Z2_Tracker_runtime.zip)

**Earlier COL2 release** — [Green and blue results](evidence/colors/README.md) · [Run switch mode](RUN_MANUAL.md#live-tracker) · [Updated Vivado archive](PYNQ_Z2_Tracker_COL2.zip) · [Updated runtime](PYNQ_Z2_Tracker_runtime.zip)

**14 December 2026 · Physical tracking verified.** The PYNQ-Z2 processed the webcam feed and the Ethernet viewer displayed 1,257 unique frames in 60 seconds. [Start the live tracker](RUN_MANUAL.md#live-tracker) · [See the results](evidence/live/README.md) · [FIFO comparison](tracker_optimization/01_ip_catalog/README.md)

The [standalone Vivado project](PYNQ_Z2_Tracker/README.md) generated the deployed [bitstream and HWH](software/board/overlay/README.md). The [runtime ZIP](PYNQ_Z2_Tracker_runtime.zip) contains the tested software and overlay. The earlier `PYNQ_Z2_Tracker.zip` contains the design backup.

| Goal | Start here |
|---|---|
| Check priorities and deadlines | [TODO](Project_TODO.md) · [Integration steps](Project_Steps.md) |
| Reproduce a preview or simulation | [Running manual](RUN_MANUAL.md) · [Run log](evidence/RUN_LOG.md) |
| Inspect the design | [Counter build](tracker_optimization/counter/README.md) · [Earlier Vivado screenshots](evidence/prebit/README.md) · [Register map](tracker_optimization/vivado/README.md#tracker-register-map) |
| Understand the tracker | [Technical pipeline](Technical_Pipeline.md) · [Course map](Course_Map.md) |

The stock [HDMI preview](camera_hdmi_test/HARDWARE_TEST_RESULTS.md) and Ethernet camera diagnostic both ran on the board. The custom tracker uses Ethernet. The stock HDMI overlay is a separate camera test.

The RTL and testbenches include AI-assisted reference work. Check the course authorship requirements before preparing a submission.

## Where files go

```text
tracker_optimization/
  rtl/                  tracker.v core and tracker_axi.v register wrapper
  sim/                  Core and AXI testbenches, camera replay and runners
  vivado/               Vivado project, constraints and block design
  00_baseline/          Original measurements before counter integration
  counter/              Current simulation logs, waveforms and implementation reports
  01_ip_catalog/        FIFO comparison
  02_synthesis/         Synthesis comparison
  03_implementation/    Implementation comparison
software/
  board/sender.py       USB capture, FPGA DMA and TCP service
  board/overlay/        Tested tracker.bit and tracker.hwh
  laptop/viewer.py      GTK live viewer and recorder
  protocol.md           CTRK v1 protocol
camera_hdmi_test/       Known working webcam and HDMI setup
diagnostics/            Standalone display and JTAG checks
evidence/               End-to-end measurements and demo captures
submission/             Final report and verified submission archive
```

## Remaining checks

Verify each preset with a physical target, demonstrate loss and reacquisition, measure external latency and rehearse three cold starts. Use the [checklist](Project_TODO.md) and [packing list](submission/README.md).
