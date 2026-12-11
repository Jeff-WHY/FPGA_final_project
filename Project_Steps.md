# Group 25 · From working webcam to verified tracker

Work through the following steps in order. Use the checkboxes in the [project TODO](Project_TODO.md) to record completion. The processing and display targets come from the [proposal, pp. 2–4](Group25_Project_Proposal_Draft.pdf).

## 1. Start from the tested board setup

1. Connect the Realtek webcam to board USB-A and the laptop to PROG/UART. If you need to reproduce the preview after a hardware change, connect the monitor to J11 / HDMI OUT. On the laptop open the existing serial console or use `screen /dev/serial/by-id/usb-Xilinx_TUL_1234-tul-if01-port0 115200` with the tested cable.
2. On the board, check `lsusb` for `0bda:5844` and `ls /dev/video*` for `/dev/video0`. To repeat the known VGA test, run `sudo -E /usr/local/share/pynq-venv/bin/python3 -u /home/xilinx/camera_hdmi_test/preview_vga.py --device /dev/video0`. Expect a 640×480 startup message and visible motion. Stop with Ctrl+C before using the camera or loading a tracker overlay. Keep the diagnostic in its existing directory. [Fresh-card setup and troubleshooting](camera_hdmi_test/HARDWARE_TEST_RESULTS.md)

## 2. Display one board frame over Ethernet

1. Connect board and laptop directly. Run `ip -br addr` on each Linux host and identify the wired interface. Assign two unused addresses on the same subnet if needed. Ping the board's wired address from the laptop. Record both addresses and the application port for demo startup.
2. On the board, read a frame at 640×480, log its delivered shape and negotiated camera format, and timestamp capture completion with the board monotonic clock. Convert OpenCV BGR to RGB and resize to 160×120. Retain that image and assign it a frame ID.
3. Define a fixed-size, versioned TCP header in network byte order. Document field sizes and order for payload length, frame ID, dimensions, RGB888 type, capture timestamp and units, latched preset, validity, count, centroid and box. Bring up the board sender and connect the laptop viewer. For this first transport test use explicitly invalid detection metadata.
4. Send exactly 57,600 packed RGB bytes after the header. On the laptop accumulate partial reads, validate type, version, dimensions and length before decoding, then convert RGB for OpenCV display. Save a board frame and laptop screenshot with the same ID. Check a red target appears red. If ping works but display fails, compare header bytes and received length before debugging the camera.

## 3. Define the FPGA transaction and expected result

1. Write the AXI4-Lite register map with offsets, widths, read/write access, reset values and done/error clearing rules. Include control, RGB limits per preset, minimum area, input and result frame IDs, status, latched preset, count, centroid, box and cycle count. Specify what reset does to a partial frame.
2. Generate a black 160×120 image with a pure-red rectangle at inclusive x=10…19 and y=20…29. Select red and set minimum area to 1. Save the input and expected valid result: count 100, centroid (14,24), box (10,20)–(19,29). Use this same frame for simulation and board DMA. [Test vector and optimization notes](tracker_optimization/README.md)
3. Make an integer reference that applies inclusive channel thresholds to every pixel and divides coordinate sums by count with floor rounding. Record expected results for empty/full frames, threshold equality, borders, below-minimum area and two disconnected matching regions. The last case produces one combined box and centroid.

## 4. Simulate the original tracking logic

1. Buffer 32-bit words and TLAST in a 512-word BRAM FIFO. Advance input and output state on their respective valid/ready handshakes. Scan the accepted pixels in row-major order and compare R, G and B independently. Latch the synchronized preset at frame start.
2. Accumulate min/max coordinates, count (at least 15 bits) and x/y sums (at least 21 bits each). Sequence initialization, pixel processing, drain, area check, shared iterative division and publication in the FSM. Skip division for zero or below-minimum count. Publish a consistent result and frame ID before raising done.
3. Require TLAST on word 19,200. Exercise early and missing/late TLAST, randomized stalls, reset during processing, preset changes during a frame and back-to-back frames. Verify errors invalidate the result and a subsequent correct frame succeeds. Compare every valid result against the reference. Save waveforms showing accepted pixels, final accumulation, busy/done/error and result ID.

## 5. Run the rectangle through the board overlay

1. Target `xc7z020clg400-1` at 100 MHz in Vivado. Connect PS DDR through the AXI DMA MM2S channel to the stream FIFO and tracker. Connect PS control to DMA and tracker AXI4-Lite registers. Check clocks, resets, addresses and switch/button/LED constraints. Synchronize switches, debounce reset and drive activity and validity LEDs.
2. Configure 32-bit stream words and at least 17 bits of DMA transfer length for 76,800 bytes. Validate the block design, implement it and export the `.bit` with matching `.hwh`. Copy both under the same basename to a separate tracker directory on the board.
3. Load that overlay. Read reset values and write/read back configuration. Allocate a contiguous 19,200-word `uint32` PYNQ buffer. Pack each pixel as `0x00RRGGBB`. Write frame ID and settings, arm the tracker and start one DMA send. Wait for transfer completion and tracker done with a timeout. On timeout record both statuses before resetting.
4. Read all results before starting another frame. Compare the rectangle with step 3 and save a register dump including frame ID and cycles. Repeat with an empty frame and confirm validity clears. If simulation passes but board results differ, check packed words, transfer byte count and overlay/register-map versions first.

## 6. Integrate live tracking and recovery

1. Replace the synthetic input with the resized camera image from step 2. Process one frame at a time. Pair the retained RGB image with the completed FPGA result only when IDs match. Transmit the packed RGB888 image and measured metadata together.
2. Keep socket writes separate from hardware processing. Finish the in-flight message or close the connection. Allow one waiting complete pair and replace it with the newest pair when necessary. Count replacements.
3. On the viewer, scale centroid and box to display coordinates. Hide overlays for invalid targets and show preset and live/stale status. Calibrate under demo lighting with one target against a contrasting background. Exercise switch values 00/01/10/11 for red/green/blue/yellow, move the target, remove it and bring it back. Check that each frame uses one preset throughout.
4. Fragment reads, slow the receiver and disconnect the cable mid-message. Discard incomplete messages on disconnect. Verify bounded queuing, stale indication and fresh paired frames after reconnect. Save IDs and drop counts from both ends.

## 7. Measure, package and rehearse

1. Measure cycles from accepted start through publication under continuous input. Compare with the ≤25,000-cycle target. Check routed timing for nonnegative slack at 100 MHz and verify BRAM inference. Change one buffering or implementation setting and repeat with the same frame, clock and constraints. Tabulate baseline and revised correctness, cycles, slack, LUTs, FFs, BRAMs and DSPs.
2. Over the same 60-second interval, count completed FPGA frames and unique laptop-displayed IDs separately. The target is at least 600 of each. Record payload bytes/s and drops. Film the physical target and laptop display together, count video frames between movement and response, and report median and worst delay with the camera's time resolution against the <200 ms target.
3. Repeat startup on three consecutive cold boots. Record board sender and laptop viewer launch commands, time to live image and switch response for each run. Keep these commands with the matching overlay files.
4. Reserve 14–16 December for the independent report, ZIP check and rehearsal. Prioritize the verified single-camera demo. Attempt Sobel, then centroid movement detection, only after core verification. Two cameras remain a stretch goal. Use the [submission checklist and deadlines](Project_TODO.md#report-zip-and-live-demo).
