# PYNQ-Z2 color tracker optimization workspace

This directory preserves the RGB baseline, hardware counters and controlled FIFO comparison. For current FPGA edits use the [standalone RED v2 project](../PYNQ_Z2_Tracker/README.md). The [timeline](../COLOR_TRACKING_TIMELINE.md) links changes in detection quality to the corresponding test data. See the [course map](../Course_Map.md) for authorship guidance.

Use the [counter build](counter/README.md) to reproduce the FIFO comparison. The saved `00_baseline` reports below predate the two cycle registers. Use the same counter RTL in both builds for a new optimization comparison.

## Routed baseline · 14 December 2026

[Build and register map](vivado/README.md) · [Reports and screenshots](../evidence/prebit/README.md) · [Reproduction commands](../RUN_MANUAL.md#5-vivado-behavioral-simulations)

| Scope | Result |
|---|---|
| Core XSim | 19,218 cycles with continuous input, 23,999 with 4,781 input gaps |
| AXI wrapper XSim | Four presets, register transactions and camera replay passed |
| Routed system | 1,815 LUTs, 2,547 FFs, 2.5 BRAM tiles, 0 DSPs. WNS +0.890 ns and WHS +0.027 ns at 100 MHz |

The baseline uses a 1,024-word BRAM FIFO. Keep its reports intact when trying a variant. The simulation cycle count excludes DMA and FIFO delays.

## Camera-free baseline

Select `xc7z020clg400-1` and constrain the processing clock to 100 MHz (10 ns). For a reproducible frame, use 160 × 120 pixels with a red rectangle at inclusive coordinates x = 10…19 and y = 20…29 on a black background. With only red selected and minimum area 1, expect count 100, box (10,20)–(19,29), and floor centroid (14,24). Check the result with continuous input and with stalls. Measure cycles from accepted start to result publication on the continuous-input run for the proposal's 25,000-cycle target.

## Vivado experiments

The baseline and FIFO comparison are recorded below. The two strategy changes are optional future experiments. Compare each new variation to `counter/` using the same RTL revision, top, target part, tool version, clock constraints, and input frame.

| Directory | Setting to investigate | What to compare |
|---|---|---|
| `00_baseline/` | Routed with a 1,024-word FIFO in block RAM. | [Waveform](00_baseline/axi/axi.wdb), [utilization](00_baseline/implementation/hierarchy.rpt) and [timing](00_baseline/implementation/timing.rpt). |
| `01_ip_catalog/` | [Reduced depth from 1,024 to 512 words](01_ip_catalog/README.md) with both FIFOs in BRAM. | Saved 0.5 BRAM tile at a cost of nine LUTs. DMA simulation gave identical results. The deployed demo kept 1,024 words. |
| `02_synthesis/` | Create a synthesis run with the baseline IP and try the area-optimized strategy offered by your Vivado version. Implement with the baseline implementation strategy. | Record the strategy name, LUT and FF usage, and routed timing slack. |
| `03_implementation/` | Create another implementation run from the **baseline synthesis run** and select `Performance_Explore` if available. | Compare post-route setup and hold slack and run time from the same synthesized netlist. |

In each implemented design, use **Report Timing Summary** and **Report Utilization**. Check clock coverage and unconstrained paths before interpreting slack. Record worst setup slack (WNS), worst hold slack (WHS), LUTs, FFs, BRAMs, and DSPs. A change in slack at a fixed clock does not itself change the measured cycles per frame.

Vivado references: [AXI4-Stream Infrastructure IP (PG085)](https://docs.amd.com/r/en-US/pg085-axi4stream-infrastructure), [Synthesis (UG901)](https://docs.amd.com/r/en-US/ug901-vivado-synthesis), [Implementation (UG904)](https://docs.amd.com/r/en-US/ug904-vivado-implementation).
