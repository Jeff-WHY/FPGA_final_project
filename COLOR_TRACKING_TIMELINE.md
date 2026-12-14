# Color tracking improvement timeline

[Project home](README.md) · [Run the tracker](RUN_MANUAL.md#live-tracker) · [Current settings](software/README.md#color-presets) · [Open tests](Project_TODO.md)

**14 December 2026 · RED v2** is the latest recorded hardware build. The first RGB tracker could put the center on the cover while drawing a box around the desk. Two changes addressed that problem. Green and blue now require a minimum lead over the other channels. Red also requires a dense patch of matching pixels.

## Development history

Dates are in Hong Kong time. Times identify logged Vivado or XSim runs. The hardware observations in each row belong to that stage. All box sizes use inclusive coordinates on the 160×120 tracker input.

| Date and time | What changed | Evidence and outcome |
|---|---|---|
| 11 Dec | Verified USB capture and HDMI OUT using the stock overlay. | [Camera test](camera_hdmi_test/HARDWARE_TEST_RESULTS.md) recorded 20.6 fps in a five-second 640×480 preview. This established the camera path. |
| 13 Dec, 00:06 | Built the RGB range classifier, pixel count, sums, centroid and bounding box. | [Core XSim](tracker_optimization/00_baseline/xsim/console.log) found 100 pixels at (14,24) for a 10×10 rectangle. Continuous input took 19,218 cycles. |
| 13 Dec | Checked USB capture and Ethernet transport separately. | [TCP diagnostic](evidence/RUN_LOG.md#13-december-2026--continuous-ethernet-webcam-test) received 995 images in 60 s, bypassing the tracker. |
| 14 Dec, 00:40–00:43 | Integrated AXI registers, DMA, a BRAM FIFO and physical controls. Replayed a real red cover image. | [First replay](evidence/prebit/README.md#camera-replay) found center (71,79), but stray matches stretched the box to 65×84. A narrower RGB range gave 56 hits on one capture and zero on another. |
| 14 Dec, 01:05–01:22 | Added processing and elapsed counters, then exercised DMA and FIFO with simulated memory. | [Counter tests](tracker_optimization/counter/README.md) separated initial wait from processing. [RTL and routed simulations](evidence/preflight/README.md#dma-integration-test) agreed on both frames. |
| 14 Dec, 02:31 export | Deployed the [first live build](evidence/live/bitstream.log). The ARM resized frames and median-filtered the image. The FPGA applied RGB limits. | [Physical DMA and viewer](evidence/live/README.md) passed. The viewer logged 1,257 updates in 60 s. Scattered matches still enlarged the box. |
| 14 Dec, 03:25 export | [COL2](evidence/colors/export.log) added programmable green and blue channel margins. A later adjustment capped red at 95 in the green preset. | [Green hardware trials](evidence/colors/README.md) improved localization. [Blue replay](evidence/colors/replay.log) found center (83,60) on four recorded inputs. |
| 14 Dec, 18:58 and 19:11 exports | The [intermediate red build](evidence/red/export.log) was followed by [RED v2](evidence/red/v2/export.log). The deployed version combines wider red limits, channel margins and a 3×3 FPGA filter. | [Paired hardware test](evidence/red/final_test.log) improved from 0/120 to 120/120 valid brighter-cover frames. [Switch-mode viewer](evidence/red/live.log) recorded 382 updates in 18 s. |

## Green and blue · rejecting similar background colors

A single stray pixel could move a box edge even when the target supplied most matches. Raising the minimum area alone cannot remove that pixel once the object passes the area test. COL2 checks whether the selected channel exceeds both others. For green, the final red-channel ceiling removed a remaining background match at (116,14).

| Green trial | Median box | Boxes entirely inside the scene’s reference region |
|---|---:|---:|
| [Original RGB](evidence/colors/before/frames.csv) | 107×96 | 0 / 7,894 |
| [First calibration](evidence/colors/after/frames.csv) | 14×6 | 391 / 537 |
| [Final calibration](evidence/colors/verified/frames.csv) | 13×5 | 498 / 498 |

| Before calibration | After calibration |
|---|---|
| ![Green detection before calibration](evidence/colors/before/view-15394.png) | ![Green detection after calibration](evidence/colors/verified/view-423.png) |

These were separate recordings of a stationary scene. The [analysis script](evidence/colors/check.py) checks whether each box falls within x=50–81 and y=64–78. The FPGA scans the entire frame. The region test does not measure accuracy on arbitrary scenes. Blue was tuned for a bright cyan-blue object and still needs a moving physical target.

## Red · detecting a brighter cover without including the desk

The old limits missed brighter reds. The new preset accepts a wider RGB range, requires R−G ≥ 80 and R−B ≥ 78, then keeps a matching center pixel only if at least seven of its eight neighbors match. The FPGA applies this rule to the binary mask after the ARM’s image median filter. Each of the [paired inputs](evidence/red/README.md) went through both configurations on the board.

| Input | Earlier red settings | RED v2 |
|---|---|---|
| [Original position](evidence/red/scene.png) | 84 hits, 84×42 box | 93 hits, 17×10 box |
| [Brighter position](evidence/red/bright.png) | 1 hit, below the 20-pixel minimum | 108 hits, 17×9 box |
| 120 brighter webcam inputs | 0 valid | 120 valid, median box 17×9 |
| Valid frame at 100 MHz | 19,218 cycles | 19,380 cycles, an extra 1.62 µs |

The [paired test](software/board/check_red.py) compared the combined change against the old preset. It does not isolate the effect of any one setting. The [18-second viewer run](evidence/red/live/frames.csv) was separate. Its 21.22 fps measures viewer updates. The earlier 20.95 fps came from a different 60-second run. Neither measures end-to-end latency.

**Remaining limitation.** All retained pixels still contribute to one box. Two large red objects can merge into one detection, while small or thin targets can disappear. See the [stationary](evidence/red/live/view-249.png) and [moved](evidence/red/live/view-409.png) cover.

## Next tests

This is a proposed schedule. The [project checklist](Project_TODO.md#report-zip-and-live-demo) records the submission deadline of 16 December 2026 at 23:59 HKT and the 17–18 December demo window.

| When | Test | What to save |
|---|---|---|
| 14 Dec, next session | Start with the moving cyan-blue target at `10`, then a yellow target at `11`. Use normal switch mode. | Record a target-present, target-absent and return sequence for each. Check the preset ID, crosshair, box and marker clearing. |
| 15 Dec | Repeat all four presets in demo lighting and a brighter position. Try thin red objects and a second red object. Check BTN0 and LEDs. | Save the input, overlay and CSV for the same IDs. Count misses when present, false detections when absent and boxes enlarged by clutter. |
| 15 Dec | Repeat a 60-second viewer run on RED v2, then test cable recovery and three cold starts. | Record unique displayed IDs, gaps and reconnection behavior. Film target and screen together for median and worst latency against the 200 ms target. |
| 16 Dec | Freeze the tested pair and rehearse from a fresh extraction. | Save the final checksums, test records and [packing checklist](submission/README.md). |

If a preset fails, save the failing input before changing thresholds. Use the [comparison options](software/README.md#comparison-tests) to change one setting at a time and retest on a different capture.
