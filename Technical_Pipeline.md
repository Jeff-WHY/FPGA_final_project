# PYNQ-Z2 color tracking from camera to centroid

[Red filter revision](evidence/red/README.md) adds 162 cycles to red detection. Other presets retain the original streaming path.

The current [COL2 FPGA classifier](PYNQ_Z2_Tracker/rtl/tracker.v) adds per-frame channel margins after inclusive thresholds on green and blue. [Settings and verification](evidence/colors/README.md) describe the current design. The original baseline below predates this addition.

**The FPGA answers one question per frame. Where are the pixels that match the selected color?** It visits each pixel once, counts matches, adds their coordinates and records their outer limits. The ARM processor keeps the image so the FPGA only needs to return a few numbers. The laptop uses those numbers to draw a crosshair and a box.

This is an ELEC4320 study guide. Use the [course map](Course_Map.md) for further reading and the [development plan](Project_Steps.md) for integration tasks. Follow the course authorship guidance in the course map when preparing assessed work.

## What has been demonstrated?

| Evidence | What it establishes |
|---|---|
| **Board tested** · [Camera and HDMI test](camera_hdmi_test/HARDWARE_TEST_RESULTS.md) | The Realtek webcam delivered 640×480 video through the stock `base.bit` preview. The first five-second sample measured 20.6 camera frames/s. |
| **Simulated** · [Reference Verilog](tracker_optimization/rtl/tracker.v) and [XSim log](tracker_optimization/counter/xsim/console.log) | The standalone tracker passed 12 checks with synthetic pixels, including stalls, bad lengths and reset. |
| **Simulated** · [AXI replay](tracker_optimization/counter/axi/console.log) | The wrapper passed register and preset checks. Camera frame 42 gave 146 matches and center (71,79). |
| **Original baseline** · [Vivado results](evidence/prebit/README.md) | The PS, DMA, FIFO and tracker reached routing at 100 MHz. Setup and hold slack were +0.890 ns and +0.027 ns. |
| **Board tested** · [Live evidence](evidence/live/README.md) | Physical DMA and register tests passed. The Ethernet viewer displayed 1,257 unique frames in 60 s. |

## 1. Follow one frame through the system

```mermaid
flowchart TD
    Camera[USB webcam] --> ARM[ARM captures and resizes image]
    ARM --> Image[Retained RGB image and frame ID]
    ARM --> DDR[DDR buffer of 32-bit pixels]
    DDR --> DMA[AXI DMA MM2S]
    DMA --> FIFO[BRAM FIFO]
    FIFO --> Core[FPGA tracker]
    ARM -->|AXI4-Lite configuration and start| Reg[Control and result registers]
    Switches[Switches and reset] --> Control[Input synchronization and preset selection]
    Control --> Core
    Reg --> Core
    Core -->|ID, status, count, center and box| Reg
    Core --> LEDs[Activity and validity LEDs]
    Reg -->|ARM reads results| Pair[Pair by frame ID]
    Image --> Pair
    Pair -->|TCP over Ethernet| Viewer[Laptop draws overlay]
```

> **ELEC4320 · Hardware–software partitioning** — [Lecture 8, pp. 18–19 and 42–50](<course_source/Lecture8-Processor Based Design - Tagged.pdf#page=18>) introduces the Zynq processor, AXI and a custom coprocessor. Trace the high-volume pixel path separately from the short register transactions. Linux handles camera and network drivers. The FPGA handles the same arithmetic on every pixel.

The diagram shows ownership and data flow. Several operations inside the tracker share a clock cycle. Each box in the diagram does not imply an extra pipeline register.

### Capture, resize and pack

The board application reads `/dev/video0` through OpenCV, timestamps capture completion, converts BGR to RGB and resizes 640×480 to 160×120. The smaller image contains one sixteenth as many pixels. Small objects can disappear during resizing, so tune the thresholds using the resized image under demo lighting. The sender uses INTER_AREA followed by a 3×3 median filter and BGR-to-RGB conversion.

| Representation | Calculation | Bytes per frame |
|---|---:|---:|
| Decoded camera image | 640 × 480 × 3 | 921,600 |
| RGB888 retained for the viewer | 160 × 120 × 3 | 57,600 |
| Contiguous DMA buffer in DDR | 160 × 120 × 4 | 76,800 |

One DMA word is `0x00RRGGBB`. Bits 23–16 carry red, 15–8 green and 7–0 blue. A red OpenCV pixel `(B,G,R) = (0,0,255)` must become `0x00FF0000`. Inspecting that word is a quick way to diagnose swapped red and blue channels.

### Configure and start the accelerator

> **ELEC4320 · Register access and physical I/O** — [Lecture 8, pp. 42–50](<course_source/Lecture8-Processor Based Design - Tagged.pdf#page=42>) covers adding and controlling a coprocessor. [Lab 1, pp. 3 and 10](course_source/Lab1-Manual-2026.pdf#page=3) connects switches to visible outputs. The tracker extends this idea by applying a switch selection to a whole frame.

1. Load the tracker `.bit` and matching `.hwh`. Configure the DMA length field for at least 17 bits so it can represent 76,800 bytes.
2. Write the preset limits, minimum count and frame ID through AXI4-Lite. The switch mapping is `00` red, `01` green, `10` blue and `11` yellow. The wrapper synchronizes the inputs and defers a debounced BTN0 clear until idle.
3. Arm the tracker before starting DMA. The [core captures its inputs at start](tracker_optimization/rtl/tracker.v#L51). The wrapper latches the selected preset at START. A switch change during scanning applies to the next frame.
4. Send one buffer using the memory-to-stream channel (MM2S). Wait for both DMA completion and tracker completion. The final pixel must still pass through any queued FIFO words and the arithmetic stages.
5. Read the result before starting another frame. The core pulses `done` for one clock, only 10 ns at 100 MHz. The [register wrapper](tracker_optimization/vivado/README.md#tracker-register-map) holds DONE until ACK, another START or a clear. Read `0x40` for cycles from the first accepted pixel through publication and `0x44` for elapsed cycles since core START. The difference measures the initial input wait. Both counts include mid-frame stalls.

## 2. Move pixels without losing their coordinates

> **ELEC4320 · On-chip memory** — [Lecture 5, pp. 6–16](<course_source/Lecture5-Device1 - Tagged.pdf#page=6>) and [Lab 2, pp. 8–9](course_source/Lab2-Manual-2026.pdf#page=8) cover block RAM and IP configuration. Here BRAM holds an ordered queue of pixels between DMA and the tracker. DDR holds the complete input frame.

The routed FIFO holds **1,024 words** with 4,096 bytes of stream data and a `TLAST` flag per word. The [hierarchy report](tracker_optimization/00_baseline/implementation/hierarchy.rpt) shows one RAMB36 and one RAMB18 in the FIFO. Check end-of-frame alignment during the DMA test.

Each side of the FIFO performs its own transfer when `TVALID && TREADY` is true. The tracker advances only when it accepts a pixel. If the receiver pauses, the sender holds the pending word and `TLAST` stable.

| Clock | Valid | Ready | Offered pixel | Tracker action |
|---:|---:|---:|---|---|
| 1 | 1 | 1 | P158 | Process (158,0) |
| 2 | 1 | 0 | P159 | Hold position |
| 3 | 1 | 1 | P159 | Process (159,0) and wrap to the next row |
| 4 | 1 | 1 | P160 | Process (0,1) |

This illustrates a possible stream stall. The reference core keeps `TREADY` high during normal scanning. Its testbench introduces gaps through `TVALID`.

The raster counters start at `(0,0)` and increment X until 159, then clear X and increment Y. **One DMA packet represents one complete frame.** `TLAST` must coincide with accepted word 19,200 at `(159,119)`.

## 3. Decide which pixels count

> **ELEC4320 · Combinational and sequential logic** — [Lecture 3, pp. 10–13 and 29](<course_source/Lecture3-Verilog - Tagged.pdf#page=10>) explains clocked updates and sequential detection. In the tracker, comparisons produce a combinational `hit`. The clock edge commits the new sums and bounds only for an accepted match.

The [RGB comparator](tracker_optimization/rtl/tracker.v#L24) checks each 8-bit channel independently. A match requires all six inclusive comparisons to pass.

```text
hit = (Rmin ≤ R ≤ Rmax) AND (Gmin ≤ G ≤ Gmax) AND (Bmin ≤ B ≤ Bmax)
```

A single comparison of the packed word would allow a large red value to mask an out-of-range green or blue value. Independent comparisons enforce all three limits.

The [red test preset](tracker_optimization/sim/tb_tracker.sv#L33) spans `(192,0,0)` through `(255,48,48)`. The testbench exercises the following boundary cases.

| RGB | Decision | Reason |
|---|---|---|
| (192,0,0) | Accept | Exactly at the lower limits |
| (255,48,48) | Accept | Exactly at the upper limits |
| (191,0,0) | Reject | Red is one below the minimum |
| (255,49,0) | Reject | Green is one above the maximum |
| (255,0,49) | Reject | Blue is one above the maximum |

A shadow can move red below 192. A reflection can push green or blue above 48. These values define the simulation test. In the [red-cover experiment](evidence/prebit/README.md#camera-replay), stray matches enlarged the box and a narrower range failed on a second capture. Calibrate after exposure and white balance settle.

## 4. Turn matches into a center and a box

> **ELEC4320 · Lab 3B centroid arithmetic** — [Lab 3, pp. 9–10](course_source/ELEC4320-LAB3-Manual-2026.pdf#page=9) updates `xaccu`, `yaccu` and a count for each cluster. Our tracker uses the same sum-and-divide idea for one set of pixels selected by RGB. The thresholds stay fixed while the tracker scans the frame once. K-means repeats assignment and center updates.

The match bit acts as a binary mask. The [accumulators](tracker_optimization/rtl/tracker.v#L63) consume it immediately, so the tracker never needs to save the mask. For each hit the following updates occur in parallel.

| Quantity | Update | Largest value in a 160×120 frame | RTL width |
|---|---|---:|---:|
| Pixel count `n` (moment M₀₀) | Add 1 | 19,200 | 15 bits |
| X sum `sx` (M₁₀) | Add x | 120 × (0 + … + 159) = 1,526,400 | 21 bits |
| Y sum `sy` (M₀₁) | Add y | 160 × (0 + … + 119) = 1,142,400 | 21 bits |
| Left and right | Keep smallest and largest x | 159 | 8 bits each |
| Top and bottom | Keep smallest and largest y | 119 | 8 bits each |

At frame end, a well-formed image with `n > 0` and `n ≥ min_area` produces a target. Its center is `(floor(sx/n), floor(sy/n))`. The inclusive box has width `right − left + 1` and height `bottom − top + 1`. Only matching pixels contribute to `n`, so a hollow shape can have a large box and a small count.

### Worked example from the simulation

The first [test image](tracker_optimization/sim/tb_tracker.sv#L42) has a red rectangle on black at x = 10…19 and y = 20…29. The first match is pixel index `20 × 160 + 10 = 3,210`, counting from zero.

| Step | Calculation | Result |
|---|---|---|
| Count | 10 columns × 10 rows | 100 |
| Sum x | 10 × (10 + … + 19) | 1,450 |
| Sum y | 10 × (20 + … + 29) | 2,450 |
| Divide and truncate | (14.5, 24.5) | **(14,24)** |
| Record extrema | First and last matching rows and columns | **(10,20)–(19,29)** |

**What happens with two objects?** All matching pixels share one count and one box. In the separate-corners test, three isolated hits produce a center at `(106,39)` and a box spanning the frame. The center can fall on the background. Minimum area filters the total count and cannot separate objects or remove isolated hits from a valid frame.

## 5. Control the scan and share the divider

> **ELEC4320 · Controller and datapath** — [Lab 3A, pp. 2–5](course_source/ELEC4320-LAB3-Manual-2026.pdf#page=2) separates control decisions from operations on registers. In the [tracker RTL](tracker_optimization/rtl/tracker.v#L16), the state determines when counters, accumulators and the divider may update.

```mermaid
stateDiagram-v2
    [*] --> IDLE
    IDLE --> SCAN : start and latch configuration
    SCAN --> CHECK : TLAST received
    SCAN --> DROP : final position without TLAST
    DROP --> CHECK : discard through TLAST
    CHECK --> DIV_X : valid target
    CHECK --> PUBLISH : invalid target or frame error
    DIV_X --> DIV_Y : save X quotient
    DIV_Y --> PUBLISH : finish Y quotient
    PUBLISH --> IDLE : publish result and pulse done
```

**Why wait until `CHECK`?** On the last accepted pixel the clock edge updates the sums and count. The following state sees those updated values. The last-pixel test confirms that a lone match at `(159,119)` contributes to the result.

**Why eight cycles per coordinate?** The largest coordinate is 159, so eight quotient bits suffice. The [shared divider](tracker_optimization/rtl/tracker.v#L83) starts with `sx` as the remainder and `n << 7` as the divisor. For each bit from 7 down to 0 it compares, subtracts when possible and shifts the divisor right. It saves X and repeats with `sy`. Sharing this logic costs 16 cycles per valid frame. The actual resource savings require a synthesis comparison.

| Frame condition | Published result or recovery |
|---|---|
| Correct length, enough hits | Valid center, inclusive box, count and matching frame ID |
| Correct length, empty or below minimum | Skip division, retain count, clear validity and coordinates |
| Early `TLAST` | Flag frame error, clear count and coordinates |
| Late `TLAST` | Discard excess words through `TLAST`, then publish an error |
| Stream stops or `TLAST` never arrives | The core can wait indefinitely. The sender raises an error after one second with both statuses. Restart it to reload the overlay. |

## 6. Return the right result to the right image

**Project-specific integration.** The ARM keeps the resized image until its frame ID matches `result_id`. The TCP sender places a 56-byte versioned header before 57,600 RGB bytes. The header identifies the frame, dimensions, format, payload length, capture time, preset, validity, count, center and box. See the [wire format](software/protocol.md).

TCP reads may return partial messages. The viewer collects and validates the complete header, receives the declared payload and displays RGB with Pillow and GTK. To limit latency, the sender finishes the current message and keeps only the newest waiting image/result pair. A disconnect discards the incomplete message. The viewer marks stale data and hides markers when validity clears.

At 640×480 the scale factor is four. A source pixel at x occupies columns `4x` through `4x + 3`. The example box `(10,20)–(19,29)` therefore covers `(40,80)–(79,119)`. The centered crosshair mapping gives `(58,98)` for `(14,24)`. The Ethernet viewer needs 4.608 Mbit/s of image payload at 10 frames/s, before headers and network overhead.

The stock HDMI preview remains a separate diagnostic. Loading the tracker overlay replaces `base.bit`. The routed design has no HDMI pipeline.

## 7. Verify the design at three levels

> **ELEC4320 · Simulation, static timing and optimization** — Use [Lecture 3, pp. 30–34](<course_source/Lecture3-Verilog - Tagged.pdf#page=30>) for testbench work, [Lecture 6, pp. 56–62](<course_source/Lecture6-mapping-flow - Tagged.pdf#page=56>) for timing paths and [Lab 4, pp. 10–14](course_source/Lab4-Manual-2026.pdf#page=10) for controlled baseline comparisons. The project borrows Lab 4’s experimental method for Verilog.

1. **Behavioral simulation.** The [recorded tests](tracker_optimization/counter/xsim/console.log) show `19,200 scan + 1 check + 8 X + 8 Y + 1 publish = 19,218 cycles` for the rectangle. At a simulated 100 MHz this takes 192.18 µs. Adding 4,781 input gaps gives 23,999 cycles. An empty frame takes 19,202 cycles because it skips division.
2. **Implemented hardware.** Target `xc7z020clg400-1` with a 10 ns clock constraint. Inspect routed setup and hold slack and hierarchical LUT, flip-flop, BRAM and DSP counts. Replay the rectangle over DMA, then send an empty frame to check that the marker disappears. One proposed experiment reduces FIFO depth from the 1,024-word baseline to 512 words while holding the image, stalls, clock and tool settings fixed. Check correctness before comparing resources and cycles.
3. **Live system.** The proposal targets at most 25,000 core cycles under continuous input, at least 10 unique displayed frames/s for 60 seconds, latency below 200 ms and three successful cold boots. Count distinct displayed IDs and dropped pairs. Film the physical target and laptop together to estimate response delay without relying on synchronized clocks.

## 8. Optional extensions

The [proposal](Group25_Project_Proposal_Draft.md) also describes Sobel edges and motion detection. Sobel needs two buffered rows and a 3×3 window to compute horizontal and vertical gradients. Thresholding `abs(Gx) + abs(Gy)` produces an image that needs a return path to ARM. Motion detection can reuse consecutive valid centers and require persistent displacement. Reset that history on target loss, reacquisition or preset changes. Both extensions remain outside the tested baseline.
