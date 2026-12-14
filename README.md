# Group 25 · PYNQ-Z2 color tracker

**Current build · RED v2, 14 December 2026**

[Start the live demo](RUN_MANUAL.md#live-tracker) · [Color tracking timeline](COLOR_TRACKING_TIMELINE.md) · [Project checklist](Project_TODO.md)

A Realtek USB camera supplies 640×480 frames to the PYNQ-Z2. The ARM resizes them to 160×120, applies a median filter and streams pixels through DMA. The FPGA reports a count, centroid, bounding box and cycle counts. The laptop draws the matching result over Ethernet.

## Which files should I use?

| Goal | Open or download |
|---|---|
| Run the demo | [Runtime ZIP](PYNQ_Z2_Tracker_runtime.zip) · [Software setup](software/README.md) · [Tested overlay pair](software/board/overlay/README.md) |
| Edit the FPGA design | [Standalone project](PYNQ_Z2_Tracker/README.md) · [Vivado 2025.2 RED archive](PYNQ_Z2_Tracker_RED.zip) |
| Inspect the design | [Tracker RTL](PYNQ_Z2_Tracker/rtl/tracker.v) · [AXI wrapper](PYNQ_Z2_Tracker/rtl/tracker_axi.v) · [Pin constraints](PYNQ_Z2_Tracker/constraints/pynq.xdc) |
| Trace the experiments | [Color improvement timeline](COLOR_TRACKING_TIMELINE.md) · [Run log](evidence/RUN_LOG.md) · [FIFO comparison](tracker_optimization/01_ip_catalog/README.md) |
| Prepare for assessment | [Course map](Course_Map.md) · [Packing list](submission/README.md) |

Use `~/tracker_red` on the board and omit `--red` to select colors with the switches. The custom design displays tracked frames over Ethernet. The [stock HDMI test](camera_hdmi_test/README.md) loads a different overlay.

## What has been tested?

| SW1/SW0 | Color | Strongest recorded evidence | Next check |
|---|---|---|---|
| `00` | Red | [RED v2 hardware](evidence/red/README.md) detected the bright cover in 120/120 paired frames. | Thin objects and multiple red objects |
| `01` | Green | [COL2 board trial](evidence/colors/README.md) placed 498/498 boxes inside the stationary reference region. | Motion, removal and changed lighting on RED v2 |
| `10` | Blue | [Four XSim replays](evidence/colors/replay.log) found the bright cyan-blue object. | Moving physical target on the board |
| `11` | Yellow | [Switch log](evidence/live/switches.log) recorded position `11`. | Confirm localization and loss with a yellow target |

![RED v2 live viewer showing the tracked cover](evidence/red/live/view-249.png)

The [RED v2 viewer](evidence/red/live.log) logged 382 updates in 18 s (21.22 fps). The [first live build](evidence/live/README.md) logged 1,257 in 60 s (20.95 fps). End-to-end latency and a full RED v2 four-color sweep remain open.

## Earlier versions

`PYNQ_Z2_Tracker.zip` preserves the original counter project. `PYNQ_Z2_Tracker_COL2.zip` adds green and blue channel comparisons. `PYNQ_Z2_Tracker_RED.zip` also includes the red spatial filter. The [optimization workspace](tracker_optimization/README.md) preserves earlier experiments. For current settings use the [sender defaults](software/README.md#color-presets).

The RTL and testbenches include AI-assisted reference work. Check course authorship requirements before submission.
