# First routed tracker and camera replay · 14 December 2026

This record covers the initial build before the cycle counters. The first replay showed why a correct centroid could still produce an oversized box. Follow the [timeline](../../COLOR_TRACKING_TIMELINE.md) to the [paired red-cover test](../red/README.md). The screenshots and resource counts below belong to this early build.

[Project and register map](../../tracker_optimization/vivado/README.md) · [Build log](../../tracker_optimization/00_baseline/implementation/build.log) · [Capture log](capture.log)

## Vivado views

[Block design](block_design.png) · [Zoomable schematic](system.svg) · [Placed device](device.png) · [Timing](timing.png) · [Allocation](resources.png)

![Vivado block design](block_design.png)

![Vivado timing after routing](timing.png)

![Resource allocation](resources.png)

## Implementation checks

| Measurement | Evidence |
|---|---|
| 1,920 LUTs and 2,550 registers after synthesis | [Synthesis hierarchy](../../tracker_optimization/00_baseline/implementation/synth_util.rpt) |
| 1,815 LUTs, 2,547 registers, 2.5 BRAM tiles and 0 DSPs routed | [Utilization](../../tracker_optimization/00_baseline/implementation/util.rpt) |
| Tracker wrapper and core use 571 LUTs and 723 FFs. FIFO uses 1 RAMB36 and 1 RAMB18. DMA uses 1 RAMB36. | [Hierarchy](../../tracker_optimization/00_baseline/implementation/hierarchy.rpt) |
| 4,114 of 4,114 routable nets complete, zero routing errors | [Route status](../../tracker_optimization/00_baseline/implementation/route.rpt) |
| FCLK0 100 MHz, WNS +0.890 ns, WHS +0.027 ns, TNS and THS 0. No missing register clocks. | [Timing summary](../../tracker_optimization/00_baseline/implementation/timing.rpt) · [Coverage](../../tracker_optimization/00_baseline/implementation/check.rpt) |
| Three human inputs and four LEDs assigned LVCMOS33 | [Pin allocation](../../tracker_optimization/00_baseline/implementation/io.rpt) |
| 1.414 W vectorless estimate, low confidence | [Estimated power](../../tracker_optimization/00_baseline/implementation/power.rpt) |

### Review before programming

- [DRC](../../tracker_optimization/00_baseline/implementation/drc.rpt) reports zero errors, ten warnings and one advisory. Review eight DMA RAMB36 asynchronous control checks, an interconnect LUT equation and unused loads. [Methodology](../../tracker_optimization/00_baseline/implementation/methodology.rpt) flags a LUT-driven asynchronous reset in the memory interconnect.
- Vivado flags all four negative DQS-to-clock values from the unmodified TUL DDR preset. No board DDR test was performed. Verify the intended PS configuration and test DMA on hardware before relying on it. The read-only reset configuration warning was checked against the generated reset IP, which propagated active-low correctly. FCLK0 timing is confirmed in the routed report despite GP0 frequency metadata warnings.
- Only the generated PL design was routed. At this stage no bitstream had been generated. Later [physical DMA and Ethernet tests](../live/README.md) used the counter revision.

## Camera replay

The laptop wired interface had no carrier. Two single 640×480 JPEGs were transferred via PYNQ UART with SHA-256 verification from the Realtek 0bda:5844 webcam. These files show the scene in native camera orientation. No live Ethernet session was recorded during this build.

[Capture 1](board.jpg) · [Capture 2](second.jpg) · [Binary mask](mask.png) · [Reference rendering](reference.png)

![First frame with software reference overlay](reference.png)

[Python reference](../../tracker_optimization/sim/frame.py) downsamples the JPEG to 160×120 with BOX filtering. [XSim](../../tracker_optimization/00_baseline/axi/console.log) replayed this frame through the AXI wrapper with red limits `8C220D` to `AF381F`, area 20 and ID 42. The 146 matches give center (71,79) and box (65,35)–(129,118). The center falls on the cover. Separate background matches enlarge the box. The rendering above uses the matching Python calculation. [Waveform](../../tracker_optimization/00_baseline/axi/axi.wdb)

A separate Python check of `96280E` to `AF321D` gave 56 matches and a tight box (66,69)–(75,87) on capture 1, then zero matches on capture 2. The color balance changed noticeably. Leave presets programmable and calibrate after exposure and white balance stabilize. The hardware computes one box across all matches, so an area threshold alone cannot exclude stray pixels.

The [AXI testbench](../../tracker_optimization/sim/tb_axi.sv) also exercises independent address/data arrival, strobes, response stalls, illegal requests, switch latching, four presets, LEDs, short packets and button bounce. Simulation shortens debounce to eight cycles. DMA and FIFO IP are outside this testbench.
