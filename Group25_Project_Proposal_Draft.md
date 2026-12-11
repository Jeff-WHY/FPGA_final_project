# ELEC4320 Final Project Proposal — Group 25

## FPGA Color Object Tracker with Physical Color Selection and Ethernet Visualization

| Item | Details |
|---|---|
| Canvas group | Group 25 |
| Team member | WONG Ho Yan |
| Student ID | 21063902 |
| Team size | One student |
| FPGA board | PYNQ-Z2 |

## 1. Objectives and functionality

The proposed project is a camera-based color object tracker implemented on the PYNQ-Z2. A USB webcam will capture a scene containing a colored target. Custom FPGA logic will identify pixels within a selected RGB range and calculate their total area, centroid and bounding box. An Ethernet-connected laptop viewer will show the camera image with a crosshair, bounding box, selected color and detection status.

The system will use the onboard ARM processor for camera capture, image preparation, processor–FPGA transfers and Ethernet transmission. The laptop will annotate and display received images using their matching FPGA results. The FPGA will perform the tracking computation, including threshold comparisons, coordinate generation, accumulation and centroid division. Normal operation will require the PYNQ-Z2, its microSD card and power supply, a webcam connected to the board USB host port, and an Ethernet-connected laptop running the viewer. A direct Ethernet connection with compatible addresses on the same subnet will be used; a router or Internet connection is not required.

**Inputs:** USB camera images, two onboard switches selecting red/green/blue/yellow presets, a reset button, and configuration registers containing RGB limits and minimum matching-pixel count.

**Outputs:** Ethernet messages containing images and matching FPGA tracking metadata for laptop annotation/display; FPGA result registers containing target validity, matching-pixel count, centroid, bounding-box coordinates, frame ID and processing-cycle count; and onboard LED status indicators.

The core demonstration will show a colored object moving within the image, selection among four color presets, target disappearance/reappearance, and consistent updates of the overlay and status. Detection will use all pixels matching the selected color. If several disconnected regions match, their combined centroid and enclosing bounding box will be reported. The controlled demonstration will therefore use one target against a contrasting background.

### Optional extensions

After completing and verifying the core system, the first extension will be selectable grayscale Sobel edge detection. It will use two row buffers and a 3×3 window, calculate signed horizontal and vertical gradients, and compare `|Gx| + |Gy|` with an adjustable threshold. An image-return path will transfer the edge image to the ARM for Ethernet transmission and laptop display.

A second extension will detect image-plane movement using the change between consecutive valid centroids, with a displacement threshold and persistence to suppress jitter. Target loss, reacquisition and color changes will reset movement history. Two-camera operation is a lower-priority stretch task and is excluded from the core completion criteria for this individual project.

## 2. Implementation plan

### Board and hardware/software partition

The selected platform is **PYNQ-Z2**. The ARM/Linux side will capture USB video, convert it to RGB, resize it to **160×120**, prepare DMA buffers, read FPGA results and transmit paired images/results. The laptop Python/OpenCV viewer will draw annotations and display detection status. Initial camera testing will attempt 640×480 YUYV capture; the actual supported capture mode will be established on the board before integration.

The processing interface will carry one RGB pixel per 32-bit word: bits [23:16] are R, [15:8] are G, [7:0] are B, and [31:24] are zero. Each frame contains 19,200 words, or 76,800 transfer bytes. An AXI DMA read channel will send the frame from processor-accessible DDR memory to the custom tracker through AXI4-Stream. DMA transfer-length configuration will accommodate the complete frame.

### Simple block diagram

```text
USB webcam
    |
    v
ARM/Linux: capture -> RGB conversion/resize -> DDR frame buffer
    |                                              |
    | AXI4-Lite control/status                     | AXI DMA
    v                                              v
Configuration/result registers <--- Custom FPGA tracker
                                    BRAM pixel FIFO
                                           |
                                    Coordinate generator
                                           |
                                    RGB range classifier
                                           |
                                    Count/sums/min/max
                                           |
                                    Shared centroid divider
                                           |
                                    Frame control FSM
                                           ^
Switches/buttons -> synchronizers/control --+--> LEDs

Results + corresponding DDR image
    -> ARM frame-ID pairing / TCP sender -> Ethernet -> laptop viewer
    -> annotation and display

Optional: pixel stream -> grayscale/Sobel + row buffers
    -> output DMA -> ARM sender -> Ethernet -> laptop edge-image display
```

### Main modules and specifications

| Module | Planned responsibility and interface |
|---|---|
| Board camera/control application | Capture, convert and resize frames; allocate DMA buffers; start processing; read results and pair them with source images using frame IDs. |
| Ethernet sender | Send framed image/metadata messages from the ARM using TCP; bound queued frames and handle connection state. |
| Laptop viewer | Reconstruct complete messages; match frame IDs; draw valid centroids/bounding boxes; show the selected preset and live/stale status. Scale coordinates when enlarging images. |
| AXI DMA and BRAM FIFO | Transfer 32-bit pixel words from DDR and absorb short transfer stalls using explicitly inferred block RAM. Initial FIFO depth: 512 words (2 KiB logical storage). |
| Coordinate generator | Generate x=0…159 and y=0…119 in raster order, advancing only on an accepted stream transfer. |
| Color classifier | Apply inclusive lower/upper bounds independently to all three 8-bit RGB channels. Snapshot the selected preset at frame start. |
| Statistics accumulator | For matching pixels, update count N, coordinate sums Sx/Sy and coordinate minima/maxima. Use at least 15 bits for N and 21 bits each for Sx/Sy. |
| Result calculation | If N is nonzero and meets the configured minimum area, calculate floor(Sx/N) and floor(Sy/N) using a shared iterative unsigned divider. Otherwise publish an invalid result without division. |
| Frame control FSM | Sequence idle, initialization, pixel processing, pipeline drain, area check, division and result publication. Expose busy, done and error status. |
| Register block | AXI4-Lite registers for start/reset, RGB thresholds, minimum area, frame ID, detection results, errors and cycle count. Publish a consistent result before setting done. |
| Physical controls | Synchronize switches and debounce reset input. Switch values 00/01/10/11 select red/green/blue/yellow. Apply changes at the next frame boundary. LEDs indicate activity and target validity. |

Only one frame will be processed at a time initially. AXI stream state will advance on `TVALID && TREADY`. The input transaction will end with TLAST on the final pixel; an incorrect frame length will raise an error and invalidate the result. Reset will clear partial statistics. The ARM will associate each result with its source frame before transmission. The laptop will annotate only complete, correctly paired frames.

### Ethernet and laptop interface

The initial application protocol will use TCP with explicitly framed messages. A fixed-size, versioned header in network byte order will identify payload length, frame ID, dimensions, RGB888 image type, a board capture timestamp, selected preset, target validity, pixel count, centroid and bounding box. The timestamp will represent capture completion on the board monotonic clock. The viewer will accumulate partial reads until a complete header and payload are available and reject inconsistent lengths or dimensions.

The network image will use packed 160×120 RGB888 pixels: **57,600 bytes per frame**, excluding metadata. At the proposed 10 fps, this is **576,000 image bytes/s** before transport overhead. The internal 32-bit DMA padding will not be transmitted. These are payload calculations, not measured network throughput.

The sender will keep at most one waiting complete frame in addition to any message currently being transmitted, replacing the waiting frame with the newest completed image/result pair when necessary. An in-flight message will finish intact or the connection will be closed. Network work will run separately from FPGA frame processing so a slow receiver does not indefinitely stall an active hardware transaction. The viewer will identify disconnected/stale output, hide invalid tracking overlays and reconnect to obtain fresh frames. Demonstration startup will include both the board sender and laptop viewer.

### Existing designs, IP and libraries

Planned reused infrastructure includes the Zynq processing-system configuration, AXI interconnect, AXI DMA and clock/reset blocks. Ethernet transmission will use the onboard ARM/Linux network stack and socket APIs. PYNQ allocation, overlay and DMA APIs will support processor–FPGA communication. Linux camera support and OpenCV will be used on the board for capture, format conversion and resizing, subject to board-image compatibility testing. Python sockets and OpenCV will implement laptop reception, annotation and display.

The classifier, coordinate generator, accumulators, shared divider, control FSM, register behavior and physical-control logic will be original student Verilog work. Tracking decisions will be computed in the FPGA. Reused infrastructure and any adapted examples will be identified in the final documentation.

## 3. Technical targets and verification

| Proposed target | Verification method |
|---|---|
| Process 160×120 RGB frames with four selectable color presets | Feed known images and demonstrate each preset using physical switches. |
| Exact pixel count, floor-rounded centroid, bounding box and validity for deterministic tests | Compare FPGA outputs against an integer reference model using identical thresholds and rounding. Include empty/full frames, boundary-touching rectangles, threshold equality and multiple matching regions. |
| Correct streaming and control behavior | Simulate randomized stalls, mid-frame selection changes, reset, invalid frame lengths and repeated frames. Confirm no dropped/duplicated pixels or stale valid results. |
| Target a 100 MHz tracking clock with nonnegative implementation timing slack | Inspect Vivado post-implementation timing reports; record the achieved frequency. |
| At the target clock, complete a frame within 25,000 cycles under continuous input, including initialization, pipeline drain, division and publication | Use a hardware cycle counter and simulation. This corresponds to 0.25 ms at 100 MHz and excludes camera, software and DMA setup delays. |
| Sustain at least 10 newly processed and displayed frames/s for 60 seconds | Count completed FPGA frames and unique frames displayed by the laptop over the same interval. Record Ethernet payload rate and dropped frames separately from display refresh rate. |
| Target capture-to-laptop-display latency below 200 ms under controlled operation | Record target motion and laptop display response with an external camera; report measurement resolution, median and worst observed delay. Do not subtract unsynchronized board/laptop timestamps. |
| Complete board/viewer startup on three consecutive cold boots | Power-cycle the board, launch the sender and laptop viewer, establish Ethernet connectivity and verify live frames and physical preset selection. |
| Preserve image/result pairing and recover from network interruption | Test fragmented TCP reads, a deliberately slow viewer and cable disconnection/reconnection. Bound the sender queue, drop only complete queued frames, flag stale/disconnected output and resume with fresh paired frames. |
| Demonstrate meaningful FSM, on-chip RAM and register access | Provide FSM simulation traces, synthesis BRAM utilization and register read/write tests. |
| Quantify one optimization | Compare baseline and revised buffering, pipelining or divider sharing using the same input workload; report cycle count, timing, LUTs, flip-flops, BRAM and DSP use. |

These targets will be evaluated rather than presented as guaranteed performance. USB camera compatibility, software conversion overhead and Ethernet/viewer integration will be tested first because they may dominate the complete system's update rate. The core demonstration will use calibrated RGB presets and controlled lighting; robustness to arbitrary lighting is outside the baseline scope.

For the optional Sobel mode, every output pixel will be compared with an integer reference using `Y=(R+2G+B)>>2`, the standard 3×3 Sobel kernels, `|Gx|+|Gy| > Tedge`, and zero-valued outer borders. Tests will include constant images, horizontal/vertical steps, rectangles, maximum contrast, threshold equality, stalls and reset. Additional resource use and frame processing time will be measured separately.

## 4. Work distribution and schedule

This is an individual project. **WONG Ho Yan (SID 21063902) will undertake 100% of the work**, including system architecture, hardware and software implementation, verification, integration, measurements, documentation and demonstration.

| Period | Responsibilities and milestone |
|---|---|
| 16–18 November | Finalize specifications and proposal; check board availability, webcam capture and Ethernet/laptop compatibility. |
| 19–25 November | Establish board camera capture and Ethernet transfer to the laptop viewer; define registers and stream protocol; test DMA and BRAM buffering with known images. |
| 26 November–2 December | Implement and simulate tracking modules, divider and control FSM; integrate configuration and physical inputs. |
| 3–9 December | Demonstrate the complete single-camera tracker; verify board/viewer startup and network recovery; measure timing, throughput and resources; evaluate one optimization. |
| 10–13 December | Attempt Sobel and then movement detection only after core verification; run regression tests and collect demonstration evidence. |
| 14–16 December | Independently complete the final report and submission package; rehearse the demonstration. |

The workload will be controlled by completing the core tracker before optional features. If camera or Ethernet/viewer integration takes longer than expected, extension work will be reduced while preserving the required single-camera tracking demonstration.

## Reference resources

- [PYNQ DMA documentation](https://pynq.readthedocs.io/en/v2.7.0/pynq_libraries/dma.html): memory/stream transfer model, TLAST requirements and transfer-size configuration.
- [PYNQ documentation](https://pynq.readthedocs.io/): platform, overlay and software integration reference. Exact software/IP versions will be recorded after compatibility testing.
