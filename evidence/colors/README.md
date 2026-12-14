# Green and blue calibration · 14 December 2026

[Before](before/view-15394.png) · [Green on the board](verified/view-423.png) · [Verified CSV](verified/frames.csv) · [Replay results](replay.log) · [Launch instructions](../../RUN_MANUAL.md#live-tracker)

The recorded COL2 deployment used `~/tracker_colors`. [RED v2](../red/README.md) in `~/tracker_red` retains these green and blue settings. The [timeline](../../COLOR_TRACKING_TIMELINE.md) shows when the settings changed. The earlier software in `~/tracker_dec14` and [original runtime archive](runtime_before.zip) are preserved. The original `tracker_optimization` sources and reports describe the earlier design. The new RTL is in [PYNQ_Z2_Tracker](../../PYNQ_Z2_Tracker/README.md).

| Green trial | Frames | Median width × height | Boxes inside the target region |
|---|---:|---:|---:|
| Original | 7,894 | 107 × 96 | 0 |
| First calibration | 537 | 14 × 6 | 391 |
| Final calibration | 498 | 13 × 5 | 498 |

For this stationary scene the analysis region is x=50–81, y=64–78 on the 160×120 input. Only the offline analysis uses this region. The tracker still examines the entire image. The final run lasted 25 seconds and averaged 19.92 fps. The region check measures background rejection in this scene. The box covers the part of the object matching the threshold. Movement, different lighting and the physical blue switch still need testing.

## Presets

Method A applies inclusive RGB limits. Method B additionally requires the selected channel to exceed each other channel by its configured margin. COL2 kept the original red and yellow limits. RED v2 later changed red. The default minimum count remains 20. Use `--rgb-only` for method A alone.

| Preset | R | G | B | Additional differences |
|---|---|---|---|---|
| Green | 0–95 | 100–210 | 55–145 | G−R ≥ 26, G−B ≥ 13 |
| Blue | 0–120 | 165–205 | 200–255 | B−R ≥ 130, B−G ≥ 38 |

Blue is calibrated to the bright cyan-blue object visible in the recorded scene. A dark or saturated blue target may need different RGB limits. [XSim](replay.log) tested both settings on four recorded frames. The selected blue pixels had centroid (83,60). [The Python check](check.py) independently compares green to measured hardware values. [Metrics](metrics.txt) and [replay script](replay.py) are preserved.

## Build and test records

[Rebuild](rebuild.log) · [Bitstream](export.log) · [Current core regression](../../PYNQ_Z2_Tracker/results/xsim/console.log) · [Current AXI regression](../../PYNQ_Z2_Tracker/results/axi/console.log) · [Deployed hashes](SHA256SUMS)

All 4,403 routable nets completed at 100 MHz with setup slack +0.973 ns and hold slack +0.042 ns. AXI tests exercised exact equality, near misses, overflow and mid-frame configuration changes. The physical rectangle returned 100 matches at (14,24) and 19,218 processing cycles. The black frame returned zero and 19,202 cycles. Both returned DMA status 0x1002. The [first calibration CSV](after/frames.csv) records an intermediate run. The first live calibration still admitted a background pixel at (116,14). Capping the red component at 95 in the green preset excluded it. The `final/` directory records a transition before the sender restarted. Use `verified/` for the actual final settings.
