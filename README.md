# Group 25 · PYNQ-Z2 color tracker

The board captures a USB webcam frame, resizes it to 160×120 and sends its pixels through the FPGA tracker. The intended laptop viewer displays the image and its matching tracking result over Ethernet. The stock-overlay webcam-to-HDMI diagnostic has passed on hardware. [Recorded hardware results](camera_hdmi_test/HARDWARE_TEST_RESULTS.md)

**Start with one frame.** Use the board sender and laptop viewer templates to bring up the Ethernet path with tracking marked invalid. The starter source files contain prompts for your implementation. Follow step 2 of the [build guide](Project_Steps.md) and record progress in the [project checklist](Project_TODO.md).

## Where files go

```text
tracker_optimization/
  rtl/tracker.v         Tracker RTL entry point
  sim/tb_tracker.sv     Simulation entry point
  vivado/               Vivado project, constraints and block design
  00_baseline/          Reference build measurements
  01_ip_catalog/        FIFO comparison
  02_synthesis/         Synthesis comparison
  03_implementation/    Implementation comparison
software/
  board/sender.py       PYNQ capture, DMA, register reads and TCP sender
  board/overlay/        Matching tracker.bit and tracker.hwh after export
  laptop/viewer.py      TCP receiver and annotated display
  protocol.md           Shared message format
camera_hdmi_test/       Known working webcam and HDMI setup
diagnostics/            Standalone display and JTAG checks
evidence/               End-to-end measurements and demo captures
submission/             Final report and verified submission archive
```

## How to use the template

1. Agree on the wire format before implementing either end. Record field widths and order in the [protocol worksheet](software/protocol.md).
2. Develop RTL and its testbench in `rtl/` and `sim/` under `tracker_optimization/`. Add these files to Vivado by reference so edits and simulations use the same source. Begin with the known rectangle in the [optimization guide](tracker_optimization/README.md).
3. Create the Vivado project under `tracker_optimization/vivado/`. Export the `.bit` and `.hwh` from the same build into `software/board/overlay/`. Copy the `board/` folder to the PYNQ and run the viewer on the laptop. Fill in the tested startup commands in the [demo run record](evidence/RUN_LOG.md).
4. Save routed timing and utilization reports with their optimization run. Save live measurements and captures beside the run record. Link evidence to completed items in the checklist.
5. Assemble the final course deliverables using the [packing list](submission/README.md). Keep the proposal, course brief and planning documents at the project root so their existing links continue to work.
# FPGA_final_project
