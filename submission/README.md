# Final submission packing list

The [project checklist](../Project_TODO.md#report-zip-and-live-demo) records the submission deadline of **16 December 2026 at 23:59 HKT** and demo window of 17–18 December. Check the official course brief and authorship guidance before packaging.

## Release to package

Use the [RED v2 Vivado archive](../PYNQ_Z2_Tracker_RED.zip) and [matching runtime](../PYNQ_Z2_Tracker_runtime.zip). The original and COL2 archives document earlier experiments. The [timeline](../COLOR_TRACKING_TIMELINE.md) links the measurements to the release that produced them.

- [x] Working `tracker.bit` and `tracker.hwh`, board sender and laptop viewer are in the runtime package.
- [x] [Startup instructions](../software/README.md) and [hardware evidence](../evidence/red/README.md) are available.
- [ ] Include the independently authored report PDF and required attribution.
- [ ] Include the complete Vivado project with RTL, XDC, IP, block design and simulation sources. Add the required `.txt` copies of submitted Verilog.
- [ ] Open the final ZIP in a fresh directory. Check `open.tcl`, the project sources, the paired overlay hashes and the two-terminal startup steps.
- [ ] Record the Canvas receipt and assigned demo time.

Use the [FIFO study](../tracker_optimization/01_ip_catalog/README.md) for the controlled resource comparison. Keep the RED v2 timing results separate from that earlier experiment.
