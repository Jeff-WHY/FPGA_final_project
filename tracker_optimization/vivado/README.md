# Counter revision · Vivado 2025.2 · 14 December 2026

[Build script](build.tcl) · [Earlier baseline screenshots](../../evidence/prebit/README.md) · [Routed checkpoint](../counter/implementation/routed.dcp)

Vivado 2025.2 targets `xc7z020clg400-1`. The `system` block design has top `system_wrapper`. The board reported PYNQ Python 2.7.0 over UART, with a warning that `xbutil` could not identify the XRT version. The project uses PYNQ Linux for capture and display. The custom PL design contains no HDMI controller.

Use `build_counter/tracker.xpr` only for the earlier counter experiments. The [RED v2 project](../../PYNQ_Z2_Tracker/README.md#color-controls) adds registers at `0x48`–`0x58` for the later presets. The [timeline](../../COLOR_TRACKING_TIMELINE.md) records the change. The older project in `build/` and the `00_baseline/` reports predate the counters. Both projects reference the working RTL. The original routed checkpoint preserves the earlier implementation.

## Reopen or rebuild

If the local build exists, open it from a fresh Vivado Tcl console at the repository root. On a fresh checkout, run the rebuild commands below first.

```tcl
set_param board.repoPaths [list [file normalize tracker_optimization/vivado/board]]
open_project tracker_optimization/vivado/build_counter/tracker.xpr
open_run impl_1
```

To regenerate from source use the following commands in a **fresh copy**. The build replaces the generated `build_counter/` project and reports. Run the simulation separately with Python 3 and Pillow installed. The generated project is ignored by Git. Save it with the sources when moving the project.

```bash
export PATH=/home/j3ff/AMD_FPGA/2025.2/Vivado/bin:$PATH
bash tracker_optimization/sim/run.sh
bash tracker_optimization/sim/run_axi.sh
bash tracker_optimization/vivado/run.sh
```

`build.tcl` stops at `route_design`. The local TUL XML files came from `Xilinx/XilinxBoardStore` branch `2025.2` under `boards/TUL/pynq-z2/A.0/`. The PS preset provides the DDR configuration. The [XDC](pynq.xdc) follows `part0_pins.xml`.

## Data path and address allocation

FCLK0 drives a single 100 MHz domain. PS GP0 reaches the AXI DMA 7.1 control port at `0x40400000` (64 KiB) and the tracker at `0x43C00000` (4 KiB). Simple MM2S reads through HP0 in the 512 MiB DDR window starting at zero. Allocate a contiguous, aligned DMA buffer through PYNQ. Each frame has 19,200 32-bit words `0x00RRGGBB`, or 76,800 bytes. The DMA length field is 23 bits. An AXI4-Stream Data FIFO 2.0 buffers 1,024 words in BRAM, with TLAST only at frame end. Use polling. [IP inventory](../counter/implementation/ip.rpt)

## Tracker register map

Use aligned 32-bit accesses. Writes support byte strobes. Illegal accesses and a start while busy return SLVERR. Read status before issuing a command. Program the desired preset limits, minimum area and frame ID, write START, then submit the DMA frame. Poll with a timeout for DONE, verify the returned ID and ERROR before consuming VALID and coordinates. A missing TLAST requires stream and tracker reset together. BTN0 cannot recover an incomplete packet.

| Offset | Access | Reset | Meaning |
|---|---|---|---|
| 0x00 | W | 0 | Bit 0 START, bit 1 ACK clears sticky DONE. START takes priority. |
| 0x04 | R | 0 before switch sync | Bits 0 busy, 1 done, 2 valid, 3 error, 5–4 selected preset, 7–6 live switches. Interpret valid and error only with done. |
| 0x08 | RW | 0 | Next frame ID |
| 0x0C | RW | 1 | Minimum matching pixels, bits 14–0 |
| 0x10 | R | 0 | Completed ID |
| 0x14 | R | 0 | Pixel count |
| 0x18 | R | 0 | Bytes low to high, center x and y |
| 0x1C | R | 0 | Bytes low to high, xmin, ymin, xmax, ymax |
| 0x20 / 24 | RW | C00000 / FF3030 | Red inclusive min / max RGB888, SW=00 |
| 0x28 / 2C | RW | 00C000 / 30FF30 | Green, SW=01 |
| 0x30 / 34 | RW | 0000C0 / 3030FF | Blue, SW=10 |
| 0x38 / 3C | RW | C0C000 / FFFF30 | Yellow, SW=11 |
| 0x40 | R | 0 | Processing cycles, first pixel handshake through publication, inclusive |
| 0x44 | R | 0 | Elapsed cycles, accepted core START edge to publication edge |

Both 32-bit counters run at FCLK0. Their results latch with the frame ID and DONE. The first pixel counts as one processing cycle. Any subsequent input gaps, division and publication count toward both measurements. Subtract processing from elapsed to measure the extra wait before the first beat. At 100 MHz, divide cycles by 100 for microseconds.

Read after DONE and check the ID and error bit. A malformed packet still publishes diagnostic counts. ACK and a new START preserve the previous pair until the next publication. System reset or the deferred BTN0 clear zeros both results. Writes return SLVERR. A count of `0xFFFFFFFF` indicates saturation. Use a software timeout if no result arrives.

SW0 and SW1 use M20 and M19. BTN0 on D19 clears the core and results after about 10.49 ms debounce, deferred until idle. The settings survive this clear. LED0–3 on R14, P14, N16 and M14 indicate busy, complete, completed valid and completed error. Only the three asynchronous human inputs and four LED outputs have timing exceptions.
