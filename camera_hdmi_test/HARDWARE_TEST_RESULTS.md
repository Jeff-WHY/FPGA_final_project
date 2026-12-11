# PYNQ-Z2 webcam-to-HDMI hardware test

**PASS · 11 December 2026.** The monitor showed the live Realtek webcam view through the PYNQ-Z2 stock `base.bit` overlay. This completes the camera-to-monitor hardware check. Custom tracker RTL, Ethernet streaming and long-duration performance remain separate project tests.

## Recorded results

| Check | Evidence from this run |
| --- | --- |
| Laptop → PROG/UART | Laptop `lsusb` showed the FTDI bridge `0403:6010`. Vivado opened the JTAG target and found `xc7z020_1`. The working cable also carried the Linux serial console at 115200 baud. Only the cable used for this run is confirmed. |
| Webcam → board USB-A host | Board `lsusb` showed Realtek `0bda:5844`. Both `/dev/video0` and `/dev/video1` appeared. OpenCV captured frames from `/dev/video0`. |
| FPGA → monitor, camera bypassed | The monitor displayed red, green, blue and white bars at 1280×720 after moving the plug from **J10 / HDMI IN** to **J11 / HDMI OUT**. |
| Live preview | The monitor showed the camera view. The initial script captured 160×120 and enlarged it to 640×480. The console repeatedly reported 16.6 camera frames/s during the first run. |
| Sharper preview | The board confirmed 640×480 capture and 640×480 HDMI output. The first five-second sample measured 20.6 camera frames/s. This figure measures preview throughput, not HDMI refresh rate. |

## Repeat the working setup

1. Boot the PYNQ SD image. Connect the webcam to the board's USB-A host port, the laptop to **PROG/UART**, and the monitor to **J11 / HDMI OUT**. Select the matching input on the monitor.
2. Open the board console from the **laptop**. The stable device link used here was `screen /dev/serial/by-id/usb-Xilinx_TUL_1234-tul-if01-port0 115200`. It resolved to `/dev/ttyUSB1` during this test. Reuse the existing console if one is already open.
3. At the **board** prompt (`xilinx@pynq`), run the persistent VGA preview installed on the tested SD card. Enter the board password if prompted.

   ```bash
   sudo -E /usr/local/share/pynq-venv/bin/python3 -u /home/xilinx/camera_hdmi_test/preview_vga.py --device /dev/video0
   ```

4. Look for `Camera delivered 640x480. Starting HDMI OUT at 640x480.` Move a hand in front of the lens and check for motion on the monitor. Press **Ctrl+C** to stop.

On a fresh PYNQ SD image, copy [preview_vga.py](preview_vga.py) into `/home/xilinx/camera_hdmi_test/` to restore the VGA diagnostic. Copying a separate project folder preserves this script. Stop any running tracker before starting the diagnostic because the preview uses the webcam and loads `base.bit`. Restart the tracker with its project overlay when finished.

## Locate a fault quickly

| Symptom | First check or fix |
| --- | --- |
| Frame rate prints, but monitor sleeps or says “cable not connected” | Read the **board connector label** first. Using HDMI IN produced exactly this symptom while the preview continued counting frames. Move the cable to **J11 / HDMI OUT** and select the correct monitor input. |
| Need to isolate the display from the webcam | Stop the preview. Copy [hdmi_screen_test.py](../diagnostics/hdmi_screen_test.py) to the board. From its directory run `sudo -E /usr/local/share/pynq-venv/bin/python3 -c 'from hdmi_screen_test import test_screen; test_screen(1280, 720, 60)'`. Watch for bars during the 60-second window. The function stops HDMI when it finishes. |
| Board is powered, but Vivado cannot find it | Check **laptop** `lsusb` for `0403:6010` and try the known working data cable. In Vivado use Hardware Manager → Open Target → Auto Connect. “No supported soft debug core(s)” is informational once `xc7z020_1` is visible. |
| Cannot find the external camera | Run `lsusb` and `ls /dev/video*` **on the board**. The laptop's integrated camera is a different device. `v4l2-ctl` was unavailable on this board image. A successful frame read from `/dev/video0` verified the capture node. |
| `OSError: Root permissions required` after the first camera frame | Capture succeeded. Loading the FPGA overlay requires elevated privileges. Use the `sudo -E` command above with the PYNQ Python interpreter. |
| `can't open file` after reboot | The early test script lived under `/tmp/camera-test.…` and disappeared after reboot. Use the script in `/home/xilinx/camera_hdmi_test/`. |
| Live image looks blocky | Read the **delivered camera dimensions** at startup. The original 160×120 preview enlarged each pixel to a 4×4 block. Use the VGA script for native 640×480 capture. |
| `/usr/bin/sudo: Input/output error` or read-only filesystem messages | The board reported storage errors during one run. Check the SD card and filesystem if these recur. The preview ran again after reboot. The cause of the errors was not established. |
