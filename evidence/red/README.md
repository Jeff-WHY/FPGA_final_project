# RED v2 · Red cover in two lighting conditions · 14 December 2026

[Improvement timeline](../../COLOR_TRACKING_TIMELINE.md) · [Current settings](../../software/README.md#color-presets) · [Vivado project](../../PYNQ_Z2_Tracker/README.md)

The original red range admitted isolated background pixels and missed a brighter cover. RED v2 uses the inclusive RGB range `8C3737`–`D77875`, then checks R−G ≥ 80 and R−B ≥ 78. A matching center needs at least seven of its eight neighbors. The 20-pixel area check follows this filter. The test compares the complete change with the previous configuration.

The [board test](final_test.log) sends each image to the FPGA twice. The first pass uses the original red settings. The second uses the new thresholds and spatial filter. [check_red.py](../../software/board/check_red.py) verifies both against OpenCV for each pixel set, checking count, validity, centroid and box.

| Input | Previous | Updated |
|---|---|---|
| [Earlier location](scene.png) | 84 matches, box 84×42 | 93 matches, box 17×10 |
| [Brighter location](bright.png) | 1 match, below area threshold | 108 matches, box 17×9 |
| 120 paired webcam frames | 0 valid | 120 valid, median box 17×9 |

These are same-input hardware comparisons. A separate [live Ethernet run](live.log) used physical switch position 00. The viewer logged [382 frames](live/frames.csv) in 18 seconds, 21.22 fps. All had valid detections. None had an inclusive box width above 80 or height above 60. [Stationary cover](live/view-249.png) · [Moved cover](live/view-409.png). The cover must have a dense patch of matching red. Small, distant or thin targets may be rejected. Two large matching objects can still share one box.

## Implementation

The deployed build is [v2](v2/build.log) with [bitstream export](v2/export.log) and [verified hashes](SHA256SUMS). All 4,579 nets requiring routing were routed. WNS was +0.874 ns and WHS +0.055 ns at 100 MHz. Red typically took 19,380 cycles. The 162 additional cycles drain the neighborhood buffer. The [AXI checks](../../PYNQ_Z2_Tracker/results/axi/console.log) cover boundaries, stalls, configuration latching and earlier presets. The other presets bypass the new red logic during switch operation. The earlier `overlay/` here is an intermediate experiment. Use the matched pair in `software/board/overlay/`.

## Repeat the comparison

Stop the camera sender. From the repository root on the laptop, copy the saved inputs if needed. The runtime ZIP omits the camera images.

```bash
scp evidence/red/{scene,bright}.png xilinx@192.168.2.99:tracker_red/
```

In the board shell, run the two saved images followed by 120 paired webcam inputs. Omit both `--image` options for the webcam alone.

```bash
cd ~/tracker_red
sudo -E /usr/local/share/pynq-venv/bin/python3 -u check_red.py --image scene.png --image bright.png
```
 Restart the sender with the [manual](../../RUN_MANUAL.md#live-tracker). The earlier green/blue deployment is in `~/tracker_colors`, with the [previous runtime](previous_runtime.zip) preserved.
