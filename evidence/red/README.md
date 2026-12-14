# Red cover · 14 December 2026

The [board test](final_test.log) sends each image to the FPGA twice. The first pass uses the original red settings. The second uses the new thresholds and spatial filter. [check_red.py](../../software/board/check_red.py) verifies both against OpenCV for each pixel set, checking count, validity, centroid and box.

| Input | Previous | Updated |
|---|---|---|
| [Earlier location](scene.png) | 84 matches, box 84×42 | 93 matches, box 17×10 |
| [Brighter location](bright.png) | 1 match, below area threshold | 108 matches, box 17×9 |
| 120 paired webcam frames | 0 valid | 120 valid, median box 17×9 |

The [live Ethernet run](live.log) used physical switch position 00. The viewer logged [382 frames](live/frames.csv) in 18 seconds, 21.22 fps. All had valid detections. None had an inclusive box width above 80 or height above 60. [Stationary cover](live/view-249.png) · [Moved cover](live/view-409.png). The cover must have a dense patch of matching red. Small, distant or thin targets may be rejected. Two large matching objects can still share one box.

## Implementation

The deployed build is [v2](v2/build.log) with [bitstream export](v2/export.log) and [verified hashes](SHA256SUMS). All 4,579 nets requiring routing were routed. WNS was +0.874 ns and WHS +0.055 ns at 100 MHz. Red typically took 19,380 cycles. The 162 additional cycles drain the neighborhood buffer. The [AXI checks](../../PYNQ_Z2_Tracker/results/axi/console.log) cover boundaries, stalls, configuration latching and earlier presets. The other presets bypass the new red logic during switch operation. The earlier `overlay/` here is an intermediate experiment. Use the matched pair in `software/board/overlay/`.

To repeat on the board, stop the camera sender and run `sudo -E /usr/local/share/pynq-venv/bin/python3 -u check_red.py --image scene.png --image bright.png` from `~/tracker_red`. The image arguments are optional on a fresh installation. Restart the sender with the [manual](../../RUN_MANUAL.md#live-tracker). The earlier green/blue deployment is in `~/tracker_colors`, with the [previous runtime](previous_runtime.zip) preserved.
