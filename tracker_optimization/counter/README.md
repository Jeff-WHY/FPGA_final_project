# Hardware cycle counter · 14 December 2026

[Rebuild the counter project](../vivado/README.md#reopen-or-rebuild) · [Register map](../vivado/README.md#tracker-register-map) · [First board test](../../RUN_MANUAL.md#8-first-board-test-after-export)

This [timeline](../../COLOR_TRACKING_TIMELINE.md) stage added measurement registers before the later color filters. [RED v2](../../evidence/red/README.md) retained both counters and added a 162-cycle drain for spatially filtered frames.

Read `0x43C00040` after DONE for processing cycles, including the first pixel transfer and the publication cycle. `0x43C00044` counts from the core START edge to the DONE edge. Both include gaps after the first transfer. The difference measures the initial wait. The counters saturate at `0xFFFFFFFF` and latch alongside the frame ID. ACK leaves both values available. Reset or BTN0 clears them.

## XSim verification

The core test compares both counts to simulation timestamps. The AXI test reads them after a delay, checks that the preceding result survives ACK and a new START, and checks write rejection and reset. At 100 MHz each cycle takes 10 ns.

| Test | Processing | Elapsed | Initial wait |
|---|---:|---:|---:|
| Core rectangle | 19,218 | 19,218 | 0 |
| Core empty | 19,202 | 19,202 | 0 |
| Core rectangle with 4,781 gaps | 23,999 | 23,999 | 0 |
| AXI red rectangle | 19,218 | 19,227 | 9 |
| AXI yellow rectangle with 17 gaps | 19,235 | 19,254 | 19 |
| AXI replay of camera frame 42 | 19,218 | 19,220 | 2 |

The continuous rectangle takes 192.18 µs, 5,782 cycles below the proposal limit. The AXI test drives the wrapper directly. The later [physical rectangle test](../../evidence/live/dma.log) measured 19,218 processing cycles and 21,377 elapsed cycles.

[Core log](xsim/console.log) · [Core waveform](xsim/tracker.wdb) · [AXI log](axi/console.log) · [AXI waveform](axi/axi.wdb)

## Vivado 2025.2 implementation

| Metric | Earlier baseline | Counter build |
|---|---:|---:|
| System LUTs | 1,815 | 1,841 |
| System FFs | 2,547 | 2,677 |
| BRAM tiles | 2.5 | 2.5 |
| DSPs | 0 | 0 |
| Setup slack at 100 MHz | +0.890 ns | +2.040 ns |
| Hold slack | +0.027 ns | +0.065 ns |

All 4,267 routable nets completed with zero routing errors. These are independent implementation runs. The slack change alone does not establish an increase in throughput. The TUL DDR skew and IP warnings remain open. This run stopped at routing. The [first live deployment](../../evidence/live/README.md) followed verification.

[Build log](implementation/build.log) · [Timing](implementation/timing.rpt) · [Routing](implementation/route.rpt) · [Utilization](implementation/util.rpt) · [Hierarchy](implementation/hierarchy.rpt) · [DRC](implementation/drc.rpt) · [Methodology](implementation/methodology.rpt) · [Checkpoint](implementation/routed.dcp)
