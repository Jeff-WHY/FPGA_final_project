# FIFO optimization · Vivado 2025.2 · 14 December 2026

This experiment changed buffering while keeping the color classifier fixed. It belongs to the counter revision in the [development timeline](../../COLOR_TRACKING_TIMELINE.md). For changes in detection quality, see the [green comparison](../../evidence/colors/README.md) and [red comparison](../../evidence/red/README.md).

[Comparison script](compare.sh) · [Single parameter change](fifo512/change.diff) · [Build log](fifo512/build.log)

Same `xc7z020clg400-1`, tracker counter RTL, 100 MHz clock, XDC, synthesis and implementation settings and DMA test vectors. Only FIFO depth changed. Run `bash tracker_optimization/01_ip_catalog/compare.sh` with Vivado on PATH to regenerate the 512-word reports in this directory. It builds in a temporary copy.

| Routed result | [1,024 words](../counter/implementation/util.rpt) | [512 words](fifo512/util.rpt) |
|---|---:|---:|
| LUTs | 1,841 | 1,850 |
| FFs | 2,677 | 2,673 |
| BRAM tiles | 2.5 | 2 |
| DSPs | 0 | 0 |
| Setup / hold slack (ns) | +2.040 / +0.065 | +1.956 / +0.046 |
| DMA simulation, rectangle cycles | 20,417 | 20,417 |
| DMA simulation, empty cycles | 20,401 | 20,401 |

The [original](../../evidence/preflight/dma_mapped.log) and [variant](fifo512/dma.log) mapped tracker tests returned identical results. The smaller FIFO saved 0.5 BRAM tile (20% of total BRAM use) and four FFs at a cost of nine LUTs. Both met timing. The [512-word implementation](fifo512/timing.rpt) has less buffering for burst stalls. The demo retained the 1,024-word configuration used in the [physical DMA test](../../evidence/live/dma.log). The variant was routed and simulated only.
