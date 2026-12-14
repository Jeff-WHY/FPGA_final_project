# PYNQ-Z2 color tracker · RED v2

This is the standalone Vivado 2025.2 design for `xc7z020clg400-1`. It includes the original cycle counters, COL2 green and blue comparisons, and the red neighborhood filter exported on 14 December 2026. The camera and Ethernet programs run separately on the ARM processor and laptop.

## Open the design

In a fresh Vivado session, select **Tools → Run Tcl Script** and choose [open.tcl](open.tcl). It registers the bundled TUL board files and opens [tracker.xpr](tracker.xpr). Keep the entire folder together. If Vivado marks the runs out of date after moving it, run [rebuild.tcl](rebuild.tcl) in a fresh session. This replaces the generated runs and stops after routing.

| File | Purpose |
|---|---|
| [rtl/tracker.v](rtl/tracker.v) | RGB classification, spatial filtering, area, centroid, box and counters |
| [rtl/tracker_axi.v](rtl/tracker_axi.v) | AXI4-Lite register interface, switches, button and LEDs |
| [constraints/pynq.xdc](constraints/pynq.xdc) | Physical pins and asynchronous control exceptions |
| [system.bd](tracker.srcs/sources_1/bd/system/system.bd) | Zynq PS, DMA, interconnect, BRAM FIFO and tracker |
| [system_wrapper.v](tracker.gen/sources_1/bd/system/hdl/system_wrapper.v) | Generated top-level wrapper |

## Color controls

The sender programs four RGB banks and minimum area 20. In switch mode, `00` selects red, `01` green, `10` blue and `11` yellow. START snapshots the selected settings. The 100 MHz clock comes from PS FCLK0. The custom design displays tracked images through the laptop viewer.

| Offset from `0x43C00000` | Meaning |
|---|---|
| `0x00`, `0x04` | START or ACK command, then status with busy, done, valid, error and preset |
| `0x08`, `0x0C` | Input ID and minimum area |
| `0x10`–`0x1C` | Result ID, count, center and bounding box |
| `0x20`–`0x3C` | Minimum and maximum RGB for each of the four banks |
| `0x40`, `0x44` | Processing cycles from the first pixel and elapsed cycles from START |
| `0x48`, `0x4C` | Green and blue dominance. Normal sender values are `0x11A0D` and `0x18226`. |
| `0x50` | COL2 feature identifier `0x434F4C32`, retained by RED v2 |
| `0x54`, `0x58` | Four-bit red filter mask and red margins. The sender sets mask `1` in switch mode or `15` with `--red`, and margins `0x1504E`. |

Each margin register uses bit 16 to enable comparisons. The next two bytes specify the two channel differences. The logic uses nine-bit sums to prevent overflow. Green and blue compare first against red, then against the other channel. Red compares against green and blue. Yellow uses RGB limits alone in normal switch mode.

For red, a matching center also needs at least seven matching neighbors in the 3×3 window. The 323-bit history advances on accepted pixels and drains for 162 clocks. A typical valid frame takes 19,380 processing cycles with filtering and 19,218 without it. Two separate dense patches can still produce one combined box.

## Simulation

With Vivado 2025.2 on PATH, run from this directory. The AXI replay uses Python 3 and Pillow with a two-color test vector. The DMA tests use the generated IP. The mapped test also needs the routed checkpoint.

```bash
bash sim/run.sh
bash sim/run_axi.sh
bash sim/run_dma.sh
bash sim/run_dma.sh mapped
```

See the saved [core](results/xsim/console.log) and [AXI](results/axi/console.log) results. The AXI test includes channel boundaries and filtered frames. The board sender supplies the calibrated thresholds during operation.

## Overlay export

Run from this folder after checking timing. Use an empty output directory so the previous pair stays available.

```bash
mkdir overlay_new
vivado -mode batch -source export_overlay.tcl -tclargs overlay_new
```

The [export script](export_overlay.tcl) checks run freshness and slack, then writes `tracker.bit` and `tracker.hwh`. Deploy both together with the matching runtime. In the full repository, see `COLOR_TRACKING_TIMELINE.md` for measurements and `software/README.md` for deployment.
