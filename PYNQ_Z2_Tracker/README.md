# PYNQ-Z2 color tracker · Vivado 2025.2

The red revision adds a four-bit filter mask at `0x54`, normally 1 for red alone or 15 for forced red, and relative thresholds at `0x58`. Bit 16 enables the R−G and R−B checks using margins in bits 15–8 and 7–0. Both registers reset to zero. START snapshots all settings. Filtered pixels need a matching center and seven matching neighbors. The 323-bit shift register advances on accepted transfers and a final 162-cycle drain. The sender programs `0x1504E` and mask 1 in switch mode.

In a fresh Vivado session, use **Tools → Run Tcl Script** and choose `open.tcl`. This loads the included TUL board files and opens `tracker.xpr`. If you already have the board installed you can open `tracker.xpr` directly. Keep the whole folder together when moving the project.

- `rtl/tracker.v` contains the color tracker and cycle counters.
- `rtl/tracker_axi.v` connects the AXI4-Lite registers, switches, button and LEDs.
- `constraints/pynq.xdc` assigns board pins and asynchronous I/O exceptions.
- `tracker.srcs/sources_1/bd/system/system.bd` contains the Zynq PS, DMA, interconnects, FIFO and tracker.
- `tracker.gen/sources_1/bd/system/hdl/system_wrapper.v` is the generated top. Edit the block design or RTL for changes.
- `tracker.runs/impl_1` contains the routed checkpoint. The deployed overlay was exported from this project on 14 December 2026.
- `board/` holds the TUL PYNQ-Z2 board files from XilinxBoardStore 2025.2.

This folder is an independent snapshot of the counter build. Edits here stay in this copy. Use Vivado to launch future runs so it regenerates run scripts for the current location. Old logs can refer to the original build directory.

If Vivado marks runs out of date after moving or extracting the folder, rerun synthesis and implementation. The included `rebuild.tcl` does this in a fresh Vivado session and stops after routing. It replaces generated run results in this copy.

## Simulation

The `sim/` testbenches run separately from the synthesis project. From this folder with Vivado 2025.2 on the PATH, run `bash sim/run.sh`, `bash sim/run_axi.sh`, `bash sim/run_dma.sh` or `bash sim/run_dma.sh mapped`. The AXI test uses Python 3 and Pillow. Its bundled vector reproduces the original 146 matching pixel positions using two colors to keep the webcam photo private. The DMA tests use the generated IP and the mapped test uses the routed checkpoint.

## Overlay export

Run from the repository root with Vivado 2025.2 on PATH. Supply a new directory so the tested files remain intact.

```bash
mkdir overlay_new
vivado -mode batch -source PYNQ_Z2_Tracker/export_overlay.tcl -tclargs overlay_new
```

The script checks the runs and timing and writes `tracker.bit` and `tracker.hwh` together. The tested pair is already in `software/board/overlay/` in the parent workspace.

## COL2 channel dominance

The AXI wrapper has three additional registers at base `0x43C00000`. Green at `0x48` and blue at `0x4C` each use bit 16 to enable dominance, bits 15–8 for the minimum lead over red and bits 7–0 for the minimum lead over the other channel. Both reset to zero. `0x50` reads `0x434F4C32`. The sender programs `0x11A0D` and `0x18226` for green and blue. START latches the selected threshold and margin values for a complete frame. The comparisons use 9-bit sums to prevent wraparound. Red and yellow bypass this logic.
