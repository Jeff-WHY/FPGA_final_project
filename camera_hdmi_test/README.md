# PYNQ-Z2 USB webcam to HDMI OUT

**11 December 2026 · Camera diagnostic.** The [hardware test](HARDWARE_TEST_RESULTS.md) established a working webcam and J11 output before color classification. The marker below draws a fixed rectangle. For a box computed from camera pixels, follow the [live tracker manual](../RUN_MANUAL.md#live-tracker) and [development timeline](../COLOR_TRACKING_TIMELINE.md).

Stop `sender.py` before opening the camera here. This preview loads `base.bit` in place of the tracker. Close the preview and restart the sender to restore RED v2.

## Run the live test first

1. Boot the PYNQ-Z2 from its PYNQ SD image. Plug the Realtek webcam into the USB-A host port and the monitor into **HDMI OUT**. Select that HDMI input on the monitor.
2. Copy this folder to the board. In a board terminal with the PYNQ Python environment and OpenCV available, enter the copied folder and run the commands below. Replace `/dev/video0` with the camera’s capture node. The laptop’s node number may differ.

```bash
v4l2-ctl --list-devices
v4l2-ctl -d /dev/video0 --list-formats-ext
python3 camera_preview.py --device /dev/video0
```

The script requests 160×120 YUYV at 30 fps, prints the actual frame dimensions, and scales the camera image to 640×480. Move a hand in front of the lens to check for live updates. The terminal prints the measured rate every five seconds. Stop with Ctrl+C. The stock `base.bit` on the board is sufficient for this test.

If capture fails, first verify the selected node can stream on the board with `v4l2-ctl -d /dev/video0 --set-fmt-video=width=160,height=120,pixelformat=YUYV --stream-mmap --stream-count=30 --stream-to=/dev/null`. If this succeeds but the display stays blank, run the existing `diagnostics/hdmi_screen_test.py` function `test_screen()` on the board to isolate the display path.

## Put the custom Verilog in the live video path

Linux on the ARM receives USB frames. The program writes BGR pixels into the PYNQ framebuffer. The FPGA reads them through video DMA, unpacks them, and sends the stream to HDMI. `camera_marker.v` goes immediately after the pixel unpacker. It paints a 16×8 white rectangle in the upper-left corner and passes every other pixel through. Cover the lens to see the marker against a dark image.

1. Start from a working copy of the Xilinx PYNQ **v2.7.0** `boards/Pynq-Z2/base` Vivado project with its PYNQ IP dependencies. The upstream `base.tcl` specifies **Vivado 2020.2**. The stock-preview step is independent of this build.
2. Open the `base` block design and run `source /absolute/path/to/camera_hdmi_test/insert_marker.tcl` in the Vivado Tcl console. The script adds the Verilog as a module reference, connects its clock/reset and both video stream interfaces, and validates the design. The base project supplies the HDMI pins and timing constraints.
3. Generate the bitstream. Copy the resulting `.bit` and **matching** `.hwh` hardware handoff from the generated block design to the board as `camera.bit` and `camera.hwh`, in the same directory as the script. Keep the stock overlay available for comparison.
4. Run `python3 camera_preview.py --device /dev/video0 --bitfile ./camera.bit`. Expect the same live image with the white marker.

## Simulation

The included `tb_camera_marker.sv` checks every pixel of two synthetic frames, including stalls, end-of-line and start-of-frame. From this directory in a Vivado environment:

```bash
xvlog camera_marker.v
xvlog -sv tb_camera_marker.sv
xelab tb_camera_marker -s marker_test
xsim marker_test -runall
```

Expected output is `PASS: two frames with backpressure`.
