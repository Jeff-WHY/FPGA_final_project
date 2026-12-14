# First live PYNQ-Z2 tracker · 14 December 2026

**Original RGB reference.** This 60-second run used red override. Its wide boxes motivated the [green and blue calibration](../colors/README.md) and [red filter](../red/README.md). See the [timeline](../../COLOR_TRACKING_TIMELINE.md) for the separate test intervals. The recorded rate belongs to the original build.

To reproduce the earlier limits with the current sender, append `--red --no-red-filter --red-min 963c3c --red-max af554e --area 20`. The current default red configuration enables both margins and spatial filtering.

[Run instructions](../../RUN_MANUAL.md#live-tracker) · [Vivado export](bitstream.log) · [File hashes](overlay.sha256) · [Physical DMA log](dma.log) · [Optimization](../../tracker_optimization/01_ip_catalog/README.md)

The laptop activated `PYNQ-direct` on `enx9c69d3a3fa5e`. The exported hardware handoff matched the verified design. PYNQ 2.7.0 on the board recognized `ps`, `dma` and `tracker_0`. Both overlay hashes matched the laptop. FCLK0 measured through PYNQ was 100 MHz.

| Board test | ID | Status | Matches | Center | Box | Processing / elapsed |
|---|---:|---|---:|---|---|---|
| Red rectangle | 1 | 0xF6 | 100 | (14,24) | (10,20)–(19,29) | 19,218 / 21,377 |
| Black frame | 2 | 0xF2 | 0 | cleared | cleared | 19,202 / 21,365 |

Each transfer was 76,800 bytes. DMASR was `0x1002` after each. The diagnostic temporarily set all four threshold banks to red. Switches were at 11. Physical readback, frame IDs and ACK passed.

## Live results

The initial board-initiated connection timed out. With the laptop initiating TCP to the board, the first attempt during camera warmup timed out and reconnected. The [board log](board.log) covers 70.04 s, 1,461 processed frames and 1,261 sends. The [viewer](run2.log) measured a separate 60 s interval starting at its first display update. It logged **1,257 distinct updates, 20.95 fps and 9.654 Mbit/s of displayed image payload**. IDs 13 and 1213 were absent within IDs 12–1270. These gaps can result from queue replacement. They cannot identify camera-side loss. The rate counts GTK image updates. External capture-to-display latency remains unmeasured.

[Per-frame CSV](run2/frames.csv) · [Independent RGB checks](analysis.txt) · [Actual window capture](window.png) · [Protocol tests](protocol_test.log)

The Realtek camera supplied 640×480 YUYV. The ARM resized to 160×120 and applied a 3×3 median filter. FPGA comparisons used R 150–175, G 60–85 and B 60–78 inclusive, minimum area 20. In that release `--red` selected these limits for all positions. Of 1,257 updates, 727 met the threshold and 530 cleared the marker. These counts describe detector output. There were no ground-truth labels for accuracy. Median valid-frame processing was 19,218 cycles. All eight saved RGB samples matched CRC, pixel count, validity, centroid and box in `python3 evidence/live/analyze.py`.

### Frame 52 · 83 matches and center (72,76)

[Input pixels](run2/rgb-52.png) · [Rendered image](run2/view-52.png)

![Live frame 52](run2/view-52.png)

The [wide box on frame 612](run2/view-612.png) illustrates disconnected matches. [Frame 812](run2/view-812.png) illustrates marker removal. Recalibrate when the lighting changes. The [second mode](switches.log) displayed 238 updates in 12 seconds with the hardware switches at 11, yellow. A manual switch sweep, LED/button demonstration, cold boots and prolonged cable interruption still need separate checks. Camera images are kept here for local review and excluded from the runtime ZIP.
