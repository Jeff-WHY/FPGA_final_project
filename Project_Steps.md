# Group 25 · From working webcam to verified tracker

Use the [course map](Course_Map.md) for readings and evidence at each step. Follow the independent authorship rules in §8 before preparing submission work. Use the checkboxes in the [project TODO](Project_TODO.md) to record completion. The processing and display targets come from the [proposal, pp. 2–4](Group25_Project_Proposal_Draft.pdf).

## 1. Start from the tested board setup

1. Connect the Realtek webcam to board USB-A and the laptop to PROG/UART. If you need to reproduce the preview after a hardware change, connect the monitor to J11 / HDMI OUT. On the laptop open the existing serial console or use `screen /dev/serial/by-id/usb-Xilinx_TUL_1234-tul-if01-port0 115200` with the tested cable.
2. On the board, check `lsusb` for `0bda:5844` and `ls /dev/video*` for `/dev/video0`. To repeat the known VGA test, run `sudo -E /usr/local/share/pynq-venv/bin/python3 -u /home/xilinx/camera_hdmi_test/preview_vga.py --device /dev/video0`. Expect a 640×480 startup message and visible motion. Stop with Ctrl+C before using the camera or loading a tracker overlay. Keep the diagnostic in its existing directory. [Fresh-card setup and troubleshooting](camera_hdmi_test/HARDWARE_TEST_RESULTS.md)

## 2. Define the FPGA transaction and expected result

The [register map](tracker_optimization/vivado/README.md#tracker-register-map) and [AXI wrapper](tracker_optimization/rtl/tracker_axi.v) define the control transaction. Use a 160×120 black frame with a pure red rectangle at inclusive x=10…19 and y=20…29. With SW=00 and minimum area 1 expect 100 hits, centroid (14,24) and box (10,20)–(19,29). Check `0x40` for 19,218 processing cycles with continuous pixels. Record `0x44` for elapsed cycles including the initial wait. See [counter tests](tracker_optimization/counter/README.md).

## 3. Simulate the original tracking logic

The [core tests](tracker_optimization/counter/xsim/console.log), [AXI tests](tracker_optimization/counter/axi/console.log) and [DMA preflight](evidence/preflight/README.md) passed. See [manual section 5](RUN_MANUAL.md#5-vivado-behavioral-simulations) to rerun.

## 4. Run the rectangle through the board overlay

The [standalone project](PYNQ_Z2_Tracker/README.md) produced the [tested pair](software/board/overlay/README.md). Follow the [physical test](RUN_MANUAL.md#8-first-board-test-after-export) with `tracker.py`. [Register dumps](evidence/live/dma.log) confirm rectangle and empty results.

## 5. Check local display and bring up Ethernet

Use the [live launch commands](RUN_MANUAL.md#live-tracker). The laptop connects to `192.168.2.99:46140` and uses the [CTRK protocol](software/protocol.md). The legacy stock HDMI preview replaces the tracker.

## 6. Integrate live tracking and recovery

The [live experiment](evidence/live/README.md) verified capture, FPGA results, display and startup reconnection. Recheck all four presets, physical cable loss, a slow receiver, LEDs and button behavior. Recalibrate the demo lighting before the final run.

## 7. Measure, package and rehearse

1. The [FIFO comparison](tracker_optimization/01_ip_catalog/README.md) is complete. Keep the tested 1,024-word overlay with the demo.

2. Over the same 60-second interval, count completed FPGA frames and unique laptop-displayed IDs separately. The target is at least 600 of each. Record payload bytes/s and drops. Film the physical target and laptop display together, count video frames between movement and response, and report median and worst delay with the camera's time resolution against the <200 ms target.
3. Repeat startup on three consecutive cold boots. Record board sender and laptop viewer launch commands, time to live image and switch response for each run. Keep these commands with the matching overlay files.
4. Reserve 14–16 December for the independent report, ZIP check and rehearsal. Prioritize the verified single-camera demo. Attempt Sobel, then centroid movement detection, only after core verification. Two cameras remain a stretch goal. Use the [submission checklist and deadlines](Project_TODO.md#report-zip-and-live-demo).
