# ELEC4320 study map for the PYNQ-Z2 tracker

Use this alongside [Project Steps](Project_Steps.md). Page numbers count PDF pages from 1. The lab manuals teach techniques. The project brief defines assessment, and the [proposal](Group25_Project_Proposal_Draft.md) supplies the performance targets.

**Start with Lecture 8, pp. 18–19 and 42–50.** Sketch two paths. Which transactions configure the accelerator and read its results? Which carry the 19,200 pixels? Then explain how software can observe completion if polling misses a one-clock pulse.

**14 December evidence** — Compare the [AXI register map](tracker_optimization/vivado/README.md#tracker-register-map) with the [simulation log](tracker_optimization/00_baseline/axi/console.log). Use the [device and timing screenshots](evidence/prebit/README.md) for placement and timing. The [board test](RUN_MANUAL.md#8-first-board-test-after-export) remains open.

## Connections and evidence

| Step | Course reading | How the idea transfers | Evidence to collect |
|---|---|---|---|
| 1. Board and camera | [Lab 1](course_source/Lab1-Manual-2026.pdf) pp. 3–10, [Lecture 8](<course_source/Lecture8-Processor Based Design - Tagged.pdf>) pp. 18–19 | Apply the lab’s build and I/O checks to the Zynq board. Use PYNQ-Z2 pin assignments. USB capture and the stock HDMI preview isolate camera and display faults. | [Preview results](camera_hdmi_test/HARDWARE_TEST_RESULTS.md) cover the stock design only. |
| 2. Control registers | Lecture 8 pp. 42–50, [Lab 3](course_source/ELEC4320-LAB3-Manual-2026.pdf) pp. 2–5 | Relate processor reads and writes to a custom peripheral. Identify configuration, commands and results. Decide which status remains readable until acknowledged. | Register table, reset values, configuration readback and a delayed status read with matching ID. |
| 3a. Controller and datapath | Lab 3 pp. 2–3, [Lecture 3](<course_source/Lecture3-Verilog - Tagged.pdf>) pp. 10–13, 29 | Trace the controller separately from the pixel counters, comparators and sums. Ask which registers may advance when a pixel is absent. | State diagram and waveform covering a gap, final transfer and error recovery. |
| 3b. Centroid | Lab 3 pp. 9–10 | Lab 3 assigns points to clusters and updates their means. Here RGB limits select one set of pixels in one pass. Both use integer coordinate sums and counts. An empty frame must hide the old marker. | For the 10×10 rectangle, check 1,450 / 100 and 2,450 / 100 with truncation. Two separated patches test the combined centroid. |
| 3c. Verification | Lecture 3 pp. 30–34, Lab 3 p. 12, Lab 1 pp. 8–9 | Compare the hardware against independent expected values. Separate stimulus and checks from synthesizable logic. | Save your own transcript and annotated waveforms for a valid frame, empty frame, reset and bad length. |
| 4a. On-chip memory | [Lab 2](course_source/Lab2-Manual-2026.pdf) pp. 8–9, Lab 3 p. 11, [Lecture 5](<course_source/Lecture5-Device1 - Tagged.pdf>) pp. 6–16 | The lab uses BRAM for stored data. Here a FIFO buffers incoming words and their frame boundary. Processor DDR is separate. | Show FIFO writes and reads with a paused consumer. Verify order and TLAST. Identify the FIFO’s RAM blocks in hierarchical utilization. |
| 4b. DMA and hardware | Lecture 8 pp. 18–19, 42–50, Lab 1 p. 10 | Apply the processor–accelerator model to the ARM and programmable logic. DMA moves 19,200 four-byte words. The CPU reads compact statistics. | Block diagram, address map, matched bitstream and metadata, and rectangle register dump followed by an empty frame. |
| 5. Display and transport | Lecture 8 pp. 18–19, project proposal §2 | The processor handles presentation. A three-byte RGB image uses 57,600 bytes on Ethernet versus 76,800 for DMA. TCP framing and HDMI are project-specific choices. | Pair a source image and displayed image by ID. Check channel order. Confirm HDMI exists in the loaded design before relying on J11. |
| 6. Interaction and recovery | Lab 1 p. 3, Lab 2 pp. 2–3 | Extend switch-to-LED control to visible preset selection. Check that a mid-frame switch change takes effect at a frame boundary. | Demonstrate four presets, loss, reacquisition and reset. Log reconnects and stale frames separately. |
| 7a. Timing and optimization | Lab 2 pp. 6–7, [Lecture 6](<course_source/Lecture6-mapping-flow - Tagged.pdf>) pp. 56–62, [Lab 4](course_source/Lab4-Manual-2026.pdf) pp. 10–14 | Borrow Lab 4’s baseline comparison method for RTL. Keep the part, clock, image and tool settings fixed. Vary only FIFO depth, for example 512 versus 1,024 words with BRAM selected. | Compare identical results, cycles, routed setup/hold slack, LUTs, FFs and BRAM. Record unchanged results too. Measure live FPS and latency separately. |
| 7b. Submission and demo | Project brief §§2–3, 5–8 | Connect each assessed feature to a demonstration and explain reused IP. | Use the [packing list](submission/README.md), include the Verilog text copy and rehearse cold startup. |

## Scope and authorship

Brief §5 identifies four functional areas. Use step 3 for the FSM, step 4a for memory, steps 2 and 4b for register access, and step 6 for interaction. Keep the color tracker. K-means clustering, an HLS rewrite, Sobel and a second camera are unnecessary for these four checks. Confirm any change to the proposed Ethernet demonstration with the TA.

The working copy of the brief differs from `HEAD:ELEC4320_Final_Project_2026.pdf`. Check the official course copy for the applicable rules. Under §8 of the Git version, AI use is limited to understanding requirements, finding references and background, and preparing slides. Independently author submitted code and report. The earlier AI-generated tracker and testbench are reference experiments only. Keep this study guide out of the submission.
