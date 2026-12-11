# PYNQ-Z2 color tracker optimization workspace

Use `rtl/` for your independently authored Verilog and `sim/` for your testbench. Section 8 of the [course brief](../ELEC4320_Final_Project_2026.pdf) requires independent authorship of the submitted code and report. The existing camera marker and HDMI diagnostics are separate experiments.

## Camera-free baseline

Select `xc7z020clg400-1` and constrain the processing clock to 100 MHz (10 ns). For a reproducible frame, use 160 × 120 pixels with a red rectangle at inclusive coordinates x = 10…19 and y = 20…29 on a black background. With only red selected and minimum area 1, expect count 100, box (10,20)–(19,29), and floor centroid (14,24). Check the result with continuous input and with stalls. Measure cycles from accepted start to result publication on the continuous-input run for the proposal's 25,000-cycle target.

## Vivado experiments

These directories hold settings and reports for four runs. Compare each variation to `00_baseline` using the same RTL revision, top, target part, tool version, clock constraints, and input frame.

| Directory | Setting to investigate | What to compare |
|---|---|---|
| `00_baseline/` | Record the initial FIFO configuration and default synthesis and implementation strategies. Run through routing. | Save the reference waveform, hierarchical utilization and routed timing summary. |
| `01_ip_catalog/` | In the AXI4-Stream Data FIFO customization dialog, compare block RAM with distributed RAM at the same supported depth, data width, and TLAST setting. Regenerate output products and rebuild with baseline strategies. | Check exact frame results and compare FIFO LUT and BRAM usage. Keep the BRAM build for the proposed BRAM FIFO requirement. |
| `02_synthesis/` | Create a synthesis run with the baseline IP and try the area-optimized strategy offered by your Vivado version. Implement with the baseline implementation strategy. | Record the strategy name, LUT and FF usage, and routed timing slack. |
| `03_implementation/` | Create another implementation run from the **baseline synthesis run** and select `Performance_Explore` if available. | Compare post-route setup and hold slack and run time from the same synthesized netlist. |

In each implemented design, use **Report Timing Summary** and **Report Utilization**. Check clock coverage and unconstrained paths before interpreting slack. Record worst setup slack (WNS), worst hold slack (WHS), LUTs, FFs, BRAMs, and DSPs. A change in slack at a fixed clock does not itself change the measured cycles per frame.

Vivado references: [AXI4-Stream Infrastructure IP (PG085)](https://docs.amd.com/r/en-US/pg085-axi4stream-infrastructure), [Synthesis (UG901)](https://docs.amd.com/r/en-US/ug901-vivado-synthesis), [Implementation (UG904)](https://docs.amd.com/r/en-US/ug904-vivado-implementation).
