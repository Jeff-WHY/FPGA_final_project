# Tracker demo run record

Add a dated section per hardware session. Store its register dumps, screenshots or measurement files beside this log and link them from the corresponding row.

## Run template

| Setup | Value |
| --- | --- |
| Date and build identifier | |
| PYNQ image, Vivado version, overlay pair | |
| Board address and sender command | |
| Laptop address, port and viewer command | |
| Camera node, delivered dimensions and format | |

| Check | Observation and evidence |
| --- | --- |
| First RGB frame, frame ID and channel order | |
| Known rectangle, expected and observed registers | |
| 60 s processed/displayed counts, drops and payload rate | |
| External-video latency resolution, median and worst | |
| Four presets, target loss and network reconnect | |
| Cold boots 1, 2 and 3 | |

## 13 December 2026 — Direct Ethernet

PYNQ eth0 192.168.2.99/24 reported 1000 Mb/s full duplex. Ubuntu enx9c69d3a3fa5e used temporary NetworkManager profile PYNQ-direct at 192.168.2.1/24 with Wi-Fi still the default route. Local ping was restricted. Board-to-laptop ping returned 3/3 replies averaging 1.544 ms. Laptop received the Jupyter Notebook page and SSH banner from the board. The follow-up test below verified login and image transfer.

## 13 December 2026 — Jupyter camera test

The SSH transcript confirms login as `xilinx` on `pynq`, with `eth0` at `192.168.2.99/24`. The laptop browser connected to Jupyter on port 9090. The supplied screenshot shows OpenCV opening camera index 0, reporting frame shape `(480, 640, 3)` and displaying a JPEG snapshot after ten reads.

This verifies a single image over Ethernet through Jupyter. Continuous display rate, latency, the custom TCP viewer and FPGA tracking remain unverified.

## 13 December 2026 — Continuous Ethernet webcam test

**PASS for continuous TCP reception.** The temporary diagnostic used the ARM processor and FFplay. It bypassed the FPGA tracker and the project sender/viewer templates. No images or footage were stored.

| Connection | Verified configuration |
| --- | --- |
| Webcam to PYNQ-Z2 USB host | Realtek `0bda:5844`, `/dev/video0`, OpenCV 4.2.0 V4L2, YUYV, 640×480 checked on every read. Driver reported 30 fps. |
| Laptop to PROG-UART | `/dev/ttyUSB1`, 115200 baud, launched capture and read final sender count. |
| PYNQ-Z2 to laptop | `eth0` 192.168.2.99 at 1 Gbps to `enx9c69d3a3fa5e` 192.168.2.1, TCP port 46139 on the laptop. |
| Laptop preview | FFplay accepted raw RGB24 at 160×120 with a 640×480 preview window and exited with status 0. |
| HDMI and JTAG | [Previously verified](../camera_hdmi_test/HARDWARE_TEST_RESULTS.md). Neither carried this stream. |

The board resized each frame and converted BGR to RGB. Each TCP record carried a sequence number and CRC32 (two big-endian 32-bit fields) followed by 57,600 bytes. The laptop checked record length, order and checksum before forwarding the frame to FFplay.

- Full run across 63.510 seconds from first to last receipt: 1,056 sent and 1,056 received, IDs 0–1055, zero missing IDs or checksum failures.
- Laptop monotonic clock, seconds [2,62) after the first frame: 995 frames, **16.58 fps**, 7.64 Mbit/s RGB payload. Each checksum differed from the preceding frame’s checksum.
- Successive 10-second counts were 166, 166, 166, 166, 165 and 166. Maximum gap between consecutive receipts within the window was 80.78 ms.

The board released the camera and returned to the shell. Verify actual displayed IDs, physical latency and tracker results separately. TCP sequence continuity cannot quantify camera-side drops or network retransmissions.

## 14 December 2026 — Routing and camera replay

**Build** — Vivado 2025.2, `xc7z020clg400-1`, `system_wrapper`, 100 MHz. PYNQ Python reported 2.7.0 over UART. [Routing](../tracker_optimization/00_baseline/implementation/route.rpt) finished with 4,114 of 4,114 nets routed. [Timing](../tracker_optimization/00_baseline/implementation/timing.rpt) passed with +0.890 ns setup and +0.027 ns hold slack. [Allocation, warnings and GUI captures](prebit/README.md) are saved. No bitstream was generated or loaded.

**Camera** — The laptop wired interface had no carrier. Captured two Realtek 640×480 frames via UART. The [first image](prebit/board.jpg) replayed through [XSim](../tracker_optimization/00_baseline/axi/console.log) with ID 42, 146 hits, center (71,79) and box (65,35)–(129,118). Background matches enlarged the box. A narrower range in Python matched 56 pixels on the first image and zero on the [second image](prebit/second.jpg). These are offline results.

**Next session** — Review the warnings, export the overlay pair and record the [rectangle and empty-frame checks](../RUN_MANUAL.md#8-first-board-test-after-export). Restore the laptop Ethernet route before measuring the integrated viewer.

## 14 December 2026 — Hardware counter revision

[Core and AXI tests, waveforms and routed reports](../tracker_optimization/counter/README.md) confirm 19,218 continuous processing cycles in simulation and timing closure at 100 MHz. The initial wait is excluded from `0x40` and included in `0x44`. The project is `tracker_optimization/vivado/build_counter/tracker.xpr`. Board readback remains pending. The earlier screenshots and reports describe the previous build.

## 14 December 2026 — Pre-bitstream verification

[Verification evidence](preflight/README.md) supports generating a test bitstream from `build_counter`. Clean build and saved run met 100 MHz. Generated DMA and FIFO models delivered both frames correctly with RTL and the extracted routed tracker. The testbench models the PS and memory interfaces. DDR skew and IP warnings remain recorded for hardware checks. No board programming performed.

## 14 December 2026 — Physical tracking and Ethernet

[Hardware test record](live/README.md) · [Run commands](../RUN_MANUAL.md#live-tracker) · [Optimization](../tracker_optimization/01_ip_catalog/README.md)

Realtek 640×480 YUYV → 160×120 RGB → DMA → tracker → direct TCP 46140 → GTK. `sender.py --red --seconds 70` and `viewer.py --seconds 60 --record evidence/live/run2` yielded 1,257 updates. The separate switch-mode test read position 11 and logged 238 updates in 12 s. The firmware, scripts and overlay are installed in `/home/xilinx/tracker_dec14`. End-to-end latency and three cold boots remain open.

## 14 December 2026 — COL2

[Green calibration](colors/README.md) reduced the median green box to 13×5. The 25-second hardware test reached 19.92 fps. Blue passed XSim replay on four images. The new board directory is `~/tracker_colors`.

## 14 December 2026 — Red filter and brighter location

[Physical paired test and Ethernet records](red/README.md). Installed `~/tracker_red`. The 120 brighter frames all passed the pixel reference. The separate live test averaged 21.22 fps.
