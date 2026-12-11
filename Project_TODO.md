# Group 25 · PYNQ-Z2 color tracker checklist

Updated 11 December 2026. The webcam-to-monitor test passed. The next milestone is one board-captured 160×120 RGB frame displayed on the Ethernet laptop. Follow the [step-by-step guide](Project_Steps.md) from there through tracker verification and submission. Checked items have evidence in this folder. Open items need work or confirmation.

## Current status and hardware

- [x] Individual Group 25 proposal drafted in [Markdown](Group25_Project_Proposal_Draft.md) and [PDF](Group25_Project_Proposal_Draft.pdf). It identifies the member and covers objectives, module interfaces and block diagram, reused IP, measurable targets, verification and 100% individual responsibility.
- [x] Board selected. In Vivado's **Parts** search, enter **`xc7z020clg400`** and select **`xc7z020clg400-1`**. The full AMD device number is **`XC7Z020-1CLG400C`** (Zynq-7020). [TUL board specifications](https://www.tul.com.tw/images/PYNQ-Z2_PA_v2_pp_20201209_STD.pdf) · [Xilinx Vivado part selection](https://github.com/Xilinx/PYNQ/blob/v2.7.0/boards/Pynq-Z2/base/base.tcl)
- [x] The Realtek webcam (`0bda:5844`) streamed 30 frames on the Ubuntu laptop. The active format and resolution were unrecorded. The working baseline uses one USB camera on the board, FPGA tracking and an Ethernet laptop viewer. [Camera and design notes](Project_Discussion_and_Decisions.md)
- [x] Laptop PROG/UART cable exposed FTDI `0403:6010`, the Linux console at 115200 baud and the Vivado JTAG target `xc7z020_1`. The board enumerated the Realtek webcam and OpenCV read `/dev/video0`. [Hardware results](camera_hdmi_test/HARDWARE_TEST_RESULTS.md)
- [x] Stock `base.bit` drove 1280×720 color bars on **J11 / HDMI OUT** and displayed a live webcam image. The enlarged 160×120 preview reported 16.6 camera fps. Native 640×480 capture and output measured 20.6 camera fps in the first five seconds. Ethernet display rate, tracker correctness and sustained performance still need measurements. [Hardware results](camera_hdmi_test/HARDWARE_TEST_RESULTS.md)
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
| Human–machine interaction | Webcam, two preset switches, reset button, status LEDs and live viewer | Show preset changes, movement, loss and reacquisition on hardware |

### First Ethernet frame

- [ ] Fill in the TCP header widths, offsets, total size, timestamp units and port in the shared worksheet. [Protocol worksheet](software/protocol.md)
- [ ] Implement the first transfer in the two Python templates. On the board, capture at 640×480, convert to 160×120 RGB and send 57,600 payload bytes with a frame ID and invalid detection flag. On the laptop, read the complete message and display it. Confirm a red target appears red. [Board sender](software/board/sender.py) · [Laptop viewer](software/laptop/viewer.py)
- [ ] Save the source image and a laptop screenshot with the same ID. Record the wired addresses, commands and negotiated capture format in a dated run entry. Add the decoded header to the worksheet. [Run log](evidence/RUN_LOG.md) · [Protocol worksheet](software/protocol.md)

### FPGA tracker and live integration

- [ ] Specify register addresses, reset values, RGB limits, minimum area and frame/error behavior. Implement raster coordinates, inclusive RGB comparisons, count, coordinate sums and bounding box. Use a shared divider for floor-rounded centroid. Handle zero and below-minimum counts, and publish the complete result with its frame ID before asserting done. [Tracker RTL template](tracker_optimization/rtl/tracker.v)
- [ ] Implement the first self-checking simulation. For a red rectangle at x=10…19 and y=20…29 on black, select red with minimum area 1. Check validity, count 100, centroid (14,24) and inclusive box (10,20)–(19,29), with continuous input and again with stalls. [Testbench template](tracker_optimization/sim/tb_tracker.sv)
- [ ] Integrate the frame FSM, register block and physical controls. Synchronize switches, debounce reset, latch the selected red/green/blue/yellow preset per frame and drive status LEDs. Advance pixels on valid/ready handshakes and check final-pixel TLAST.
- [ ] Create the Vivado project with Zynq PS, clocks/resets, AXI interconnect, AXI DMA, BRAM FIFO and board I/O constraints. Record Vivado/PYNQ/IP versions. Export `tracker.bit` and `tracker.hwh` from the same build. [Vivado workspace](tracker_optimization/vivado/README.md) · [Overlay destination](software/board/overlay/README.md)
- [ ] Load the overlay and send the simulation rectangle by DMA as 19,200 words (`0x00RRGGBB`, 76,800 bytes). Check DMA length capacity and save a register dump showing the matching frame ID and expected rectangle results. [Run log](evidence/RUN_LOG.md)
- [ ] Integrate board capture, RGB conversion, DMA and register reads. Pair each image with its FPGA result. Send framed TCP messages with a version, length, dimensions, timestamp, preset and tracking results. Send packed RGB888 (57,600 bytes/image). Keep at most one waiting complete frame alongside the in-flight message.
- [ ] Complete the laptop viewer. Reassemble partial reads, validate headers, scale overlay coordinates, hide invalid overlays, mark stale/disconnected frames and reconnect. Calibrate all four presets with a single target under demo lighting.

## Verification and measurements from the proposal

- [ ] Compare exact count, centroid, box and validity against an integer reference for empty/full frames, tiny regions, known rectangles, borders, threshold equality and disconnected same-color regions. For the last case expect one combined centroid and box.
- [ ] Exercise randomized stalls, short/long frames, reset, mid-frame preset changes and back-to-back frames. Save core waveforms. Test fragmented TCP messages, a slow viewer and cable removal/reconnection. Check for dropped, duplicate or mismatched image/result IDs.
- [ ] Run synthesis and implementation. Check the proposed **100 MHz** clock for nonnegative slack and **≤25,000 cycles/frame** with continuous input. Save cycle counts, timing, LUT, FF, BRAM and DSP reports in `tracker_optimization/00_baseline/` and the chosen comparison folder. Use identical input and constraints. [Optimization run guide](tracker_optimization/README.md)
- [ ] Over **60 seconds**, measure **≥10 newly processed and displayed frames/s**, payload throughput and drops. Measure the proposed **<200 ms** capture-to-display target with external video, recording resolution, median and worst latency. Repeat startup on **three consecutive cold boots**. These numbers are proposal targets.
- [ ] After the core passes, consider extensions in proposal order. First verify Sobel output against a pixel reference, including zero borders and threshold equality, and measure its cost. Next test movement persistence and reset history on target loss or color change. Two independent cameras are a stretch goal requiring separate state and USB power/bandwidth tests.

## Report, ZIP and live demo

- [ ] Independently write the report PDF. The suggested sections cover background, tools and I/O, core module functions, top/core schematics with port meanings, original versus borrowed work, FSM diagram, debugging with test inputs and outputs, core simulation waveforms, named task allocation and integer contribution (100% individual), and properly formatted references. Include actual timing/resource and optimization results. [Course brief, pp. 1–3](ELEC4320_Final_Project_2026.pdf)
- [ ] Package the complete Xilinx/Vivado project, Verilog sources **also copied to `.txt`**, working `.bit`, laptop viewer, board-side software and report PDF. Include the matching overlay metadata and startup instructions needed to reproduce the demo. Open the ZIP and verify the files. Omitting the Verilog `.txt` copy incurs **10% deduction and resubmission**.
- [ ] Submit through Canvas by **16 December 2026, 23:59 HKT** and verify the receipt. The brief states 20% deduction for delays under 12 hours, 50% for delays under 24 hours, and no acceptance after one day.
- [ ] Confirm the assigned demo slot on **17–18 December 2026**. Rehearse from cold boot with the camera, board, Ethernet cable, laptop and colored targets. Demonstrate all four presets, motion of the overlay, disappearance/reappearance and recovery. Be ready to explain the FSM, memory, registers, measurements and your own contribution. Every member participates.
- [ ] Follow the course AI rule. Permitted uses are understanding requirements, finding references/background and preparing slides. Independently author all submitted code and written report, and retain development records. [Course brief, p. 3](ELEC4320_Final_Project_2026.pdf)
