# Group 25 · PYNQ-Z2 color tracker checklist

- [x] **14 December 2026** — Updated all 16 READMEs and added the [color tracking improvement timeline](COLOR_TRACKING_TIMELINE.md). Cross-checked the live CSV counts, paired red results and runtime hashes. See [next tests](COLOR_TRACKING_TIMELINE.md#next-tests) for the proposed demo schedule.

- [x] **14 December 2026** — Added red-only dominance and a 3×3 FPGA noise filter. [Replayed both lighting conditions and tested 120 paired frames and 382 live updates](evidence/red/README.md). Green, blue and yellow settings preserved.

- [x] **14 December 2026** — Implemented calibrated RGB limits and programmable green/blue dominance in the standalone project. [Green hardware run and blue XSim replay](evidence/colors/README.md) passed. Updated the manual and runtime package.
- [ ] Test SW1/SW0 = 10 with a moving blue object on the board. Recheck green under different lighting and with the target removed.

**Standing rule — Update `Project_TODO.md` after every completed task or modification.** Record the date, what changed and how it was verified. Link available evidence and keep unverified work open.

**14 December 2026 · Live hardware demo verified.** [Run the demo](RUN_MANUAL.md#live-tracker) · [Logs and screenshots](evidence/live/README.md) · [FIFO comparison](tracker_optimization/01_ip_catalog/README.md)

- [x] **14 December 2026** — Generated and deployed the matched overlay, tested MMIO and DMA, recorded the live viewer, compared FIFO variants and updated the manual, protocol and evidence with measured results.

- [x] **14 December 2026** — Packaged the [standalone Vivado project](PYNQ_Z2_Tracker/README.md) and [original ZIP](PYNQ_Z2_Tracker.zip). The [RED v2 archive](PYNQ_Z2_Tracker_RED.zip) supersedes this build. Verified local RTL and XDC paths, reran synthesis and routing, and opened an extracted copy using `open.tcl`. Vivado flagged the relocated runs for refresh. Use `rebuild.tcl` in a fresh session after relocation.

**Next actions** — Sweep all four physical presets under demo lighting, record LED and BTN0 behavior, measure external latency and rehearse three cold starts.

- [x] **14 December 2026** — Updated the [manual](RUN_MANUAL.md), [build steps](Project_Steps.md), [technical pipeline](Technical_Pipeline.md) and [run log](evidence/RUN_LOG.md) against the saved XSim and routed reports.

- [x] **13 December 2026** — Mapped the seven [build steps](Project_Steps.md) to [course readings and checks](Course_Map.md). Checked the lab and lecture pages against local PDFs and §§3–8 against the brief in Git HEAD. Separated the stock HDMI diagnostic from the proposed tracker display.
- [ ] **Submission authorship (§8)** — The checked tracker RTL and simulation items below describe AI-generated reference work only. Independently complete submission code and report, verify your own implementation and retain its development records. Review all helper files before packaging.

## Course goals for the solo PYNQ-Z2 project

- [ ] **Functional design (§5, p. 2).** Demonstrate a meaningful FSM, on-chip memory access, register reads and writes, and human–machine interaction. Collect the four pieces of evidence in the table below. [Build checklist](#build-the-single-camera-demonstration)
- [ ] **Completeness, difficulty and interaction (§§6–7, pp. 2–3).** Demonstrate the proposed tracker end to end by the deadline. Explain what the FPGA implements, what Python handles and how the user changes the tracked color. The brief considers team size and expects greater complexity for PYNQ-Z2 projects. [Course brief](ELEC4320_Final_Project_2026.pdf)
- [ ] **Optimization (§6, p. 2).** Where applicable, show what changed in performance, resource use or power. For this tracker, compare cycles per frame and FPGA utilization on the same input before and after optimization. [Measurement checklist](#verification-and-measurements-from-the-proposal)
- [ ] **Report and presentation quality (§§2–3, 6, pp. 1–3).** Support the written explanation with core waveforms and debugging evidence. Submit the ZIP by **16 December, 23:59 HKT**, and personally demonstrate the working system at the assigned **17–18 December** session. [Deliverables and rehearsal](#report-zip-and-live-demo)

## Current status and hardware

- [x] Individual Group 25 proposal drafted in [Markdown](Group25_Project_Proposal_Draft.md) and [PDF](Group25_Project_Proposal_Draft.pdf). It identifies the member and covers objectives, module interfaces and block diagram, reused IP, measurable targets, verification and 100% individual responsibility.
- [x] Board selected. In Vivado's **Parts** search, enter **`xc7z020clg400`** and select **`xc7z020clg400-1`**. The full AMD device number is **`XC7Z020-1CLG400C`** (Zynq-7020). [TUL board specifications](https://www.tul.com.tw/images/PYNQ-Z2_PA_v2_pp_20201209_STD.pdf) · [Xilinx Vivado part selection](https://github.com/Xilinx/PYNQ/blob/v2.7.0/boards/Pynq-Z2/base/base.tcl)
- [x] The Realtek webcam (`0bda:5844`) streamed 30 frames on the Ubuntu laptop. The active format and resolution were unrecorded. The working baseline uses one USB camera on the board, FPGA tracking and an Ethernet laptop viewer. [Camera and design notes](Project_Discussion_and_Decisions.md)
- [x] Laptop PROG/UART cable exposed FTDI `0403:6010`, the Linux console at 115200 baud and the Vivado JTAG target `xc7z020_1`. The board enumerated the Realtek webcam and OpenCV read `/dev/video0`. [Hardware results](camera_hdmi_test/HARDWARE_TEST_RESULTS.md)
- [x] Stock `base.bit` drove 1280×720 color bars on **J11 / HDMI OUT** and displayed a live webcam image. The enlarged 160×120 preview reported 16.6 camera fps. Native 640×480 capture and output measured 20.6 camera fps in the first five seconds. The [first integrated viewer run](evidence/live/README.md) later recorded 20.95 updates/s. [Hardware results](camera_hdmi_test/HARDWARE_TEST_RESULTS.md)
- [x] Project workspace created with starter files for board software, laptop software, tracker RTL and simulation. The run log and submission packing list are ready to use. [Folder map](README.md) · [Run log](evidence/RUN_LOG.md) · [Packing list](submission/README.md)

## Course and Canvas checks

- [ ] Verify Canvas group membership and proposal receipt. The brief gives **11 November 2026, 23:59 HKT** for joining and proposing. The design notes record a later announcement giving **18 November 2026, 23:59 HKT** for the self-proposed submission only. Both dates have passed. Check Canvas for the receipt, feedback and any scope changes.
- [ ] Record TA feedback on solo scope, PYNQ complexity, permitted IP/software, laptop display and fallback if the camera fails. The ZIP instructions mention Basys3, but the resources explicitly allow PYNQ-Z2. The three Basys3 example rubrics apply to those examples. [Course brief, pp. 1–3](ELEC4320_Final_Project_2026.pdf)

## Build the single-camera demonstration

| Course requirement (brief p. 2) | Group 25 implementation | Evidence to collect |
|---|---|---|
| Meaningful sequential logic | Frame FSM for initialization, stream processing, drain, validity check, division and publication | Annotated waveform from start to done, including reset/error |
| On-chip memory access | Pixel FIFO in programmable-logic BRAM | Write/read simulation and synthesis report identifying BRAM |
| Register reads and writes | ARM writes thresholds, minimum area, frame ID and start, then reads status and results | Register map and a board transaction with known expected results |
| Human–machine interaction | Webcam, two preset switches, result-clear button, status LEDs and live viewer | Show preset changes, movement, loss and reacquisition on hardware |

### Display choice

The [routed design](evidence/prebit/system.svg) has no HDMI pipeline. Use Ethernet for tracked frames. The stock J11 preview remains a separate diagnostic and loading `base.bit` replaces any custom overlay.

### Ethernet camera diagnostic

- [x] **13 December 2026** — Direct Ethernet verified at 1 Gbps with board ping, Jupyter page and SSH banner. [Run log](evidence/RUN_LOG.md)
- [x] **13 December 2026** — Logged in over SSH and displayed a 640×480 webcam snapshot in Jupyter on the laptop. [Test details](evidence/RUN_LOG.md#13-december-2026--jupyter-camera-test)
- [x] **13 December 2026** — Continuous webcam TCP test passed. Received 995 frames in 60 seconds (16.58 fps), with all 1,056 records verified across the full run. [Hardware and measurements](evidence/RUN_LOG.md#13-december-2026--continuous-ethernet-webcam-test)
### Integrated Ethernet verification

- [x] **14 December 2026** — Recorded [CTRK v1](software/protocol.md), validated fragmented reads, truncation and corruption, and observed reconnect after a startup timeout.
- [x] Delivered hardware results and packed RGB pixels over TCP 46140. [Frame 52 input](evidence/live/run2/rgb-52.png) and [viewer](evidence/live/run2/view-52.png) share the same ID. [Frame 812](evidence/live/run2/view-812.png) clears the invalid detection.
- [x] Cross-checked all eight saved samples against independent RGB classification, CRC and geometry. [Analysis](evidence/live/analysis.txt)

### FPGA tracker and live integration

- [x] **13 December 2026** — Implemented the [tracker RTL](tracker_optimization/rtl/tracker.v) with a frame FSM, valid/ready and TLAST checks, latched inclusive RGB limits, minimum area, count, coordinate sums, bounding box, shared centroid divider and frame-tagged results.
- [x] **13 December 2026** — [Vivado XSim 2025.2](tracker_optimization/00_baseline/xsim/console.log) passed all 11 frames and the reset check in the [self-checking testbench](tracker_optimization/sim/tb_tracker.sv). The red rectangle produced 100 hits, centroid (14,24) and box (10,20)–(19,29) in 19,218 cycles with continuous input and 23,999 cycles with 4,781 gaps.
- [x] **14 December 2026** — [AXI4-Lite wrapper and register map](tracker_optimization/vivado/README.md) passed [XSim register and camera replay tests](tracker_optimization/00_baseline/axi/console.log).
- [x] **14 December 2026** — Integrated preset switches, deferred button clear and status LEDs. Verified in XSim and [routed I/O report](tracker_optimization/00_baseline/implementation/io.rpt). Static switch readback passed. Physical sweep pending.
- [x] **14 December 2026** — Built and routed [PS, DMA, BRAM FIFO and tracker](evidence/prebit/system.svg) with Vivado 2025.2. PYNQ Python 2.7.0. [Allocation and warnings](evidence/prebit/README.md).
- [x] **14 December 2026** — Saved [Vivado screenshots and two UART camera captures](evidence/prebit/README.md). XSim frame 42 matched the Python reference with 146 hits and center (71,79). Stray matches enlarged the box.
- [x] **14 December 2026** — Added the [hardware cycle counters](tracker_optimization/counter/README.md) at offsets `0x40` and `0x44`. Core and AXI simulations passed. The continuous rectangle used 19,218 cycles. Rebuilt and routed at 100 MHz with +2.040 ns setup and +0.065 ns hold slack.
- [x] **14 December 2026** — [Preflight](evidence/preflight/README.md) and [bitstream export](evidence/live/bitstream.log) passed. Exported the [matched pair](software/board/overlay/README.md) from `PYNQ_Z2_Tracker` and checked hashes on the board.
- [x] [Physical DMA and register verification](evidence/live/dma.log) passed. The rectangle returned 100 hits at (14,24) in 19,218 processing cycles. The black frame cleared the result in 19,202 cycles. Both used DMASR 0x1002.
- [x] Restored the direct wired route. Implemented and ran the [board sender](software/board/sender.py) and [GTK viewer](software/laptop/viewer.py). Tested red override and the reported SW=11 yellow preset.
- [ ] Calibrate each physical color preset, check button and LED response, and record target movement, removal and reacquisition. Verify clutter does not distort the box under demo lighting.

## Verification and measurements from the proposal

- [x] Verified count, centroid, box and validity against integer expectations for empty/full frames, tiny regions, rectangles, borders, threshold equality and disconnected regions.
- [x] Verified randomized input gaps, short/long frames, mid-frame reset, configuration changes and consecutive frames. Saved the [core waveform](tracker_optimization/00_baseline/xsim/tracker.wdb) and [inspection guide](tracker_optimization/00_baseline/xsim/README.md).
- [ ] Test a slow viewer and physical cable removal/reconnection. Check for dropped, duplicate or mismatched image/result IDs.
- [x] **14 December 2026** — [Synthesis and routing](tracker_optimization/00_baseline/implementation/route.rpt) complete at [100 MHz](tracker_optimization/00_baseline/implementation/timing.rpt). Standalone continuous frame simulation took 19,218 cycles.
- [x] **14 December 2026** — [512 vs 1,024 words](tracker_optimization/01_ip_catalog/README.md) compared under identical settings. The smaller FIFO saved 0.5 BRAM tile. Retained the physically tested 1,024-word build.
- [x] **14 December 2026** — [60-second live test](evidence/live/README.md) exceeded the 10 fps goal with 20.95 fps, 9.654 Mbit/s of displayed RGB payload and two missing IDs. The sender ran separately for 70.04 seconds.
- [ ] Film the target and viewer together for median and worst-case latency against 200 ms. Rehearse three cold boots and record any DDR or startup failures.

- [ ] After the core passes, consider extensions in proposal order. First verify Sobel output against a pixel reference, including zero borders and threshold equality, and measure its cost. Next test movement persistence and reset history on target loss or color change. Two independent cameras are a stretch goal requiring separate state and USB power/bandwidth tests.

## Report, ZIP and live demo

- [ ] Independently write the report PDF. The suggested sections cover background, tools and I/O, core module functions, top/core schematics with port meanings, original versus borrowed work, FSM diagram, debugging with test inputs and outputs, core simulation waveforms, named task allocation and integer contribution (100% individual), and properly formatted references. Include actual timing/resource and optimization results. [Course brief, pp. 1–3](ELEC4320_Final_Project_2026.pdf)
- [ ] Package the complete Xilinx/Vivado project, Verilog sources **also copied to `.txt`**, working `.bit`, laptop viewer, board-side software and report PDF. Include the matching overlay metadata and startup instructions needed to reproduce the demo. Open the ZIP and verify the files. Omitting the Verilog `.txt` copy incurs **10% deduction and resubmission**.
- [ ] Submit through Canvas by **16 December 2026, 23:59 HKT** and verify the receipt. The brief states 20% deduction for delays under 12 hours, 50% for delays under 24 hours, and no acceptance after one day.
- [ ] Confirm the assigned demo slot on **17–18 December 2026**. Rehearse from cold boot with the camera, board, Ethernet cable, laptop and colored targets. Demonstrate all four presets, motion of the overlay, disappearance/reappearance and recovery. Be ready to explain the FSM, memory, registers, measurements and your own contribution. Every member participates.
