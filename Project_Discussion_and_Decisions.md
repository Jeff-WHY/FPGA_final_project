# ELEC4320 final project: discussion notes and decisions

For the 14 December 2026 routed design, see the [implementation evidence](evidence/prebit/README.md), [register map](tracker_optimization/vivado/README.md) and [current checklist](Project_TODO.md). Earlier alternatives below are retained as planning history. The Group 25 proposal records the individual workload, RGB baseline, numerical targets and extension order.

These are internal planning and learning notes from our discussion, not a submission-ready proposal or final report. They distinguish user decisions from suggested implementation details and unverified targets.

**Updated:** 17 November 2026. Selected Ethernet transfer from PYNQ-Z2 to a laptop viewer, replacing the earlier standalone HDMI display arrangement. FPGA tracking and physical color selection remain core features.

## 1. Current direction and decision status

**Selected project direction:** a camera-based color-object tracker with target-color selection through onboard physical controls.

**Selected operating arrangement:** a laptop-assisted demonstration. The USB webcam connects to PYNQ-Z2; the onboard ARM prepares frames, the FPGA performs tracking, and the ARM sends images and matching results over Ethernet to a laptop application for annotation and display. This supersedes the earlier preference for standalone operation with minimal laptop involvement. HDMI output is no longer required for the baseline.

**Suggested working title:** FPGA-Based Color Object Tracking with Physical Color Selection and Ethernet Visualization. This is a working title, not a confirmed submission title.

| Item | Status |
|---|---|
| Color-based object tracking | Selected by the user |
| Physical control of target color | Selected by the user |
| One camera for the basic system | Agreed direction |
| Ethernet transfer and laptop display | Selected by the user on 17 November 2026; supersedes standalone HDMI baseline |
| Motion detection of the tracked object | Optional extension requested by the user |
| Sobel edge detection | Optional extension requested by the user; implementation and demonstration mode still to be finalized |
| Two-camera operation | Optional extension requested by the user |
| PYNQ-Z2 | Selected by the user; board availability and peripheral compatibility still need verification |
| Four color presets, 160×120 processing, centroid and bounding box | Proposed baseline specifications; not yet final commitments |
| Frame rate, clock frequency, team allocation | Not decided |

## 2. Why the project evolved this way

We first considered USB-connected logic analyzers, mouse-controlled drawing, keyboard text terminals, digital pattern generators, and USB HID macro-keypad concepts. The discussion moved to cameras because a USB webcam is already available and a RealSense D455 may be borrowed.

Three single-webcam project options were explored:

| Option | Main FPGA computation | Main extra requirement |
|---|---|---|
| A. Image-filter processor | Thresholding, Sobel edges, optionally blur | Neighborhood/row buffers for spatial filters |
| B. General motion detector | Current/previous-frame difference and thresholding | Previous-frame memory |
| C. Color-object tracker | Color classification, pixel counts, coordinate statistics | Color input and position calculation |

All share camera capture, transfer, buffering, controls, and display infrastructure. They do not all require edge detection. The selected direction is C, potentially with movement detection attached to its tracking results.

Stereo depth from two webcams was considered and then set aside. It introduces rigid mounting, calibration, rectification, stereo matching, synchronization limitations, and greater software/integration work. The preferred two-camera extension is independent views doing the same processing, not depth estimation.

The D455 obstacle-monitoring idea is also outside the current core scope.

## 3. External webcams and capture tests

### Realtek USB Camera (USB ID `0bda:5844`)

On 20 November 2026, the Ubuntu laptop identified this external webcam as **Realtek Semiconductor Corp. USB Camera**. Its video capture node during the test was `/dev/video2`.

| Resolution relevant to the project | Advertised YUYV 4:2:2 | Advertised MJPEG |
|---|---:|---:|
| 160×120 | 30 fps | 30 fps |
| 640×480 | 30 fps | 30 fps |
| 1280×720 | 10 fps | 30 fps |

The laptop captured 30 frames with `v4l2-ctl`, which reported 19.30 fps during the short run. The command used the current camera settings and did not record the active resolution or pixel format.

For the first PYNQ-Z2 test, request **160×120 YUYV at 30 fps**. It matches the proposed tracker resolution and lets the ARM convert directly to RGB without resizing or decoding JPEG. Capture and sustained frame rate on the board still need verification.

### Earlier external HD WebCam

The user supplied this device listing:

```text
HD WebCam: HD WebCam (usb-0000:04:00.4-2)
    /dev/video2
    /dev/video3
    /dev/media1
```

The supplied V4L2 format enumeration for `/dev/video2` showed:

| Format | Resolution | Listed maximum frame rate |
|---|---|---:|
| MJPEG | 1280×720 | 30 fps |
| MJPEG | 640×480 | 30 fps |
| YUYV 4:2:2 | 1280×720 | 10 fps |
| YUYV 4:2:2 | 640×480 | 30 fps |

Lower frame-rate modes were also listed. Enumeration confirms available advertised modes on the laptop, not reliable capture on PYNQ or achieved processing performance.

Cheese reported a GDK window-size warning and a Clutter/compositor initialization failure. These messages alone do not establish a camera hardware fault. Successful frame streaming and visual inspection remain to be confirmed in the project record. The exact webcam manufacturer/model and USB identifier have not been established.

Suggested initial capture mode: 640×480 YUYV, followed by onboard software conversion/resizing for the processing engine. This is a recommendation, not a tested configuration.

MJPEG saves USB bandwidth but requires decoding. YUYV is uncompressed and includes luminance/chrominance; color tracking still requires meaningful color information. A grayscale-only pipeline cannot distinguish target colors reliably.

## 4. Board choice and Ethernet laptop display

### PYNQ-Z2: selected platform

PYNQ-Z2 combines an ARM processor and programmable FPGA logic. The user accepted Ethernet transfer to a laptop viewer on 17 November 2026. The intended split is:

```text
USB webcam connected to PYNQ-Z2 USB host port
    ↓
ARM/Linux: capture, pixel-format preparation, resizing, DDR frame buffer
    ↓ AXI/DMA
Custom FPGA Verilog: classify pixels, accumulate statistics, locate target
    ↓ result registers / optional mask or Sobel image returned to ARM
ARM: pair source image and FPGA results using frame ID
    ↓ Ethernet: image + tracking metadata
Laptop Python/OpenCV viewer: receive, annotate and display

Onboard switches/buttons → FPGA configuration and control
FPGA tracking status → onboard LEDs
```

The laptop is the display endpoint. Camera capture remains on PYNQ-Z2, and the classifier, statistics, centroid calculation and tracking control remain in the FPGA. Onboard ARM software handles camera support, processor–FPGA transfers and network transmission. Moving visualization to the laptop removes HDMI video-IP integration from the baseline.

### Why Ethernet rather than direct USB video

- PYNQ-Z2's USB-A connection is a host port suitable for the webcam. Its board USB interface supports host operation only; connecting it to the laptop's USB host does not make it a USB video device.
- The micro-USB PROG/UART port provides programming and USB–UART communication. Serial communication is suitable for coordinates and status, but is not the selected continuous-image transfer path.
- Ethernet provides a network data path for both image frames and FPGA results using ARM and laptop software. No custom FPGA USB-device/video controller is required.
- A direct Ethernet cable can connect the board and laptop without a router or Internet service. Configure compatible addresses on the same subnet. If needed, a USB-to-Ethernet adapter can provide the laptop's network connection.
- Ethernet support does not establish achieved video performance; frame rate, latency and software overhead still require measurement.

### Proposed network and viewer interface

Ethernet and laptop visualization are selected; the exact application protocol is still a design choice. A simple starting proposal is a TCP connection with explicitly framed messages: a header containing payload length, frame ID, image dimensions/format, capture timestamp, selected preset, validity, count, centroid and bounding box, followed by the image payload. TCP is a byte stream, so the receiver must reconstruct complete messages rather than assume one receive call equals one frame. Define byte order and timestamp meaning before implementation.

Start with the proposed 160×120 RGB888 image: 57,600 image bytes per frame, or 576,000 bytes/s at 10 fps before metadata and transport overhead. These are payload calculations, not measured rates or committed targets. This network representation can omit any padding used in the internal DMA pixel words. Higher-resolution or compressed display images can be considered after initial testing.

The viewer should associate each image with its FPGA result using the frame ID, draw the centroid/bounding box only for valid detections, and show the selected color and detection status. If images are resized for display, scale coordinates consistently. Optional mask/Sobel payloads must identify their image type and corresponding frame.

Use bounded queues or a latest-complete-frame policy to avoid accumulating old video when the viewer is slow. Define which frames may be dropped and measure the displayed update rate. On disconnection, show a disconnected/stale indication rather than presenting an old image as live. Verify restart/reconnection behavior. Do not require network reception to stall an in-progress FPGA frame indefinitely.

Automatic board application/overlay startup remains useful, but laptop-free startup/display is no longer a core requirement. The demonstration startup procedure must cover both the board sender and laptop viewer.

### Basys3: earlier alternative

The earlier Basys3 route used a laptop to capture webcam frames and forward them through USB-UART. Accepting a laptop display does not select that architecture: the current choice remains PYNQ-Z2 with board-side webcam capture and Ethernet output. A directly interfaced camera module would introduce different hardware and has not been selected.

## 5. Core tracker behavior

The system selects pixels whose color falls within a configured range. It then calculates where those pixels are located.

It is a **color-based tracker**, not semantic object recognition. It does not know that an object is a cup, ball, or person. An orange card, a colored ball, or a colored marker attached to a multicolored object can be suitable targets.

The object does not need to be mathematically pure red, green, or blue. A preset describes a tolerance range that includes nearby shades. Lighting and camera auto-exposure/white-balance changes can affect classification.

### Proposed per-frame outputs

- Number of matching pixels, N.
- Sum of matching-pixel x coordinates, Sx.
- Sum of matching-pixel y coordinates, Sy.
- Centroid: xc = Sx/N, yc = Sy/N, with an explicitly chosen integer rounding rule.
- Minimum and maximum x/y coordinates for a bounding box.
- Valid/absent status based on a minimum pixel-count threshold.
- Optional binary mask showing classified pixels.

When N is zero, the design must not divide by zero or present stale coordinates as a valid result. Small detections may be rejected as noise using a configurable minimum area.

If several disconnected objects have the target color, a simple accumulator produces their combined centroid and bounding box. It does not automatically choose one object. Connected-component selection would be a separate, more complex extension.

### Color representation

**RGB threshold ranges:** straightforward comparators and a good initial design, but sensitive to lighting.

**HSV threshold ranges:** can make hue selection easier, but require a conversion stage and careful handling of low-saturation colors and hue wraparound. HSV is an option, not an agreed requirement. Decide whether any conversion belongs in ARM preparation or custom FPGA logic and state that clearly.

### Proposed FPGA algorithm: RGB baseline

The following is a design proposal, not tested hardware or a finalized specification. Assume 160×120 RGB888 input, with the ARM preparing pixels and the FPGA carrying out classification and position calculation.

1. **Frame initialization:** snapshot all thresholds and the active color selection. Clear N, Sx and Sy. Set xmin=159, ymin=119, xmax=0 and ymax=0.
2. **Raster scan:** process coordinates from (0,0) to (159,119). Advance only when the input pixel is accepted, for example when valid AND ready is true.
3. **Color classification:** match when Rmin ≤ R ≤ Rmax AND Gmin ≤ G ≤ Gmax AND Bmin ≤ B ≤ Bmax. All limits are inclusive.
4. **Statistics:** for each matching pixel, increment N, add x to Sx and y to Sy, and update all four coordinate extrema. Nonmatching pixels leave statistics unchanged.
5. **Pipeline drain:** after the final input pixel, wait until that pixel has reached and updated the accumulators.
6. **Area validation:** target_valid = (N > 0) AND (N ≥ Nmin). Nmin is configurable. This rejects small total detections but does not remove scattered noise from an otherwise valid detection.
7. **Centroid:** for a valid detection, calculate xc=floor(Sx/N), yc=floor(Sy/N). A shared iterative unsigned divider may calculate the two quotients sequentially. Invalid detections bypass division and must not display stale coordinates as valid.
8. **Publication:** publish a consistent result containing validity, count, centroid and bounding box, together with a frame ID/completion flag. Associate display annotations with the corresponding captured frame.

The inclusive bounding-box dimensions are xmax−xmin+1 and ymax−ymin+1. A rectangle covering x=40…59 and y=30…49 gives N=400, Sx=19,800, Sy=15,800 and the floor-rounded centroid (49,39).

| Quantity | Maximum at 160×120 | Minimum unsigned width |
|---|---:|---:|
| x | 159 | 8 bits |
| y | 119 | 7 bits |
| N | 19,200 | 15 bits |
| Sx | 1,526,400 | 21 bits |
| Sy | 1,142,400 | 21 bits |

The sum maxima assume every pixel matches. Recalculate widths if resolution changes. Proposed sequencing:

```text
IDLE → INITIALIZE → PROCESS_PIXELS → DRAIN_PIPELINE → CHECK_AREA
CHECK_AREA → DIVIDE_X → DIVIDE_Y → PUBLISH_RESULT → IDLE  (valid)
CHECK_AREA → PUBLISH_RESULT → IDLE                        (invalid)
```

Keep coordinates and valid flags aligned with the classifier latency. For a first implementation, finish calculation/publication before accepting the next frame. Define frame-length errors, reset behavior and backpressure explicitly when specifying the interface.

The accumulator does not require a full image buffer. Explicit BRAM buffering can satisfy transfer needs and the course memory requirement: one RGB888 row is 480 bytes; a full RGB888 frame is 57,600 bytes; a full one-bit mask is 2,400 bytes. Actual BRAM allocation depends on port widths and organization and must be checked after synthesis.

## 6. Physical target-color selection

The user selected the ability to change target color using onboard controls.

Suggested initial mapping:

| Switch setting | Preset |
|---|---|
| 00 | Red |
| 01 | Green |
| 10 | Blue |
| 11 | Yellow |

This is a suggested mapping and can be revised. Display the active selection in the laptop viewer. Buttons could provide reset or tolerance adjustment; their final allocation is undecided.

Synchronize physical inputs to the relevant clock and debounce buttons as needed. Apply configuration changes at a frame boundary so one frame is processed consistently. Reset tracking/movement history when the target color changes.

An additional idea was a crosshair-based color-picking mode: press a button to sample the average color of a small image region and track nearby colors. This is optional and lower priority than the agreed preset-based controls.

### Optional custom RGB input

Keyboard entry was discussed as an alternative source of configuration, not a confirmed core requirement. The onboard ARM could parse RGB and tolerance, clamp each channel range to 0…255, and write pending FPGA threshold registers. Use widened arithmetic when forming limits. Apply the complete configuration at the next frame boundary. Presets and custom input use the same classifier. Calibrate values from camera measurements; screen RGB is not automatically equal to measured object RGB.

## 7. Proposed module structure

| Module | Responsibility |
|---|---|
| Board camera/control application | Capture frames, prepare pixels, initiate FPGA transfers, read results and pair them with source frame IDs |
| Ethernet sender | Transmit framed image/metadata messages from onboard ARM; handle buffering and connection state |
| Laptop viewer | Receive frames/results, draw matching overlays, display selected color and live/stale status |
| Transfer interface | Move pixels and expose configuration/results; AXI/DMA is a candidate |
| Pixel buffer | Explicit on-chip RAM storage/buffering and controlled access |
| Coordinate generator | Associate each accepted pixel with x/y coordinates |
| Color classifier | Produce a match flag from the active preset and tolerance |
| Statistics accumulator | Count matches; accumulate coordinates; update bounding-box extrema |
| Result calculation | Calculate centroid, validity, and final frame statistics |
| Control FSM | Coordinate frame initialization, processing, result publication, and reset |
| Register block | Hold selection, thresholds, control/status, coordinates and cycle count |
| Physical-control interface | Synchronize inputs and handle buttons |
| Optional Sobel pipeline | Grayscale conversion, two row buffers, 3×3 window, gradients and edge threshold |
| Display/status integration | Laptop annotation/display and FPGA-driven onboard status indicators |

The proposed tracker FSM and arithmetic widths are described in Section 5. Exact latencies, handshake behavior and error recovery still need interface specifications.

## 8. Optional extension A: movement of the tracked target

This is the preferred first extension because it reuses the centroid output.

For consecutive valid positions, calculate:

```text
movement_score = abs(x_current - x_previous)
               + abs(y_current - y_previous)
```

Declare movement when the score exceeds a threshold, optionally for several frames. Signed changes can indicate left/right/up/down direction. Frame interval affects interpretation: displacement per frame is not automatically physical velocity.

Extra hardware is relatively small: previous-coordinate registers, subtract/absolute-value logic, comparators, persistence counters, and a status FSM.

Important cases:

- Target absent: report LOST, not stationary.
- First valid observation or reacquisition: initialize history.
- Color selection changed: clear history.
- Camera switched: use separate history or initialize again.
- Small centroid jitter: use thresholds/persistence rather than flagging every change.

This detects image-plane movement of the selected target. It can miss rotation about its center or approach/recession with little centroid shift. Area change can be an additional cue, but is not calibrated distance measurement.

General frame-difference motion detection is different: it compares pixel images and requires previous-frame storage. It is not required merely to determine whether the tracked centroid moves.

## 9. Optional extension B: two independent cameras

The intended direction is two views applying the same tracking algorithm, not stereo depth.

Suggested implementation: reuse one FPGA engine, processing frames from camera 1 and camera 2 in turn. Keep separate per-camera results and persistent state. This reduces hardware duplication but may reduce each camera's update rate.

Potential user-visible features:

- Physical selection of the displayed camera.
- Independent target position/status for each view.
- Side-by-side display, if display integration permits.
- Further extension: obstruction warning and automatic backup-view selection.

A suitable USB hub, camera compatibility, power, and simultaneous capture performance must be verified. No hub/camera combination has been tested for this project yet.

Two 640×480 YUYV streams at 30 fps contain 36.864 MB/s, approximately 295 Mbit/s, of raw image payload before USB overhead. This calculation is not evidence that the board can sustain that mode. Lower rates or compression may be needed. Resizing after USB capture reduces FPGA transfer load, not camera USB bandwidth.

### If one camera is blocked

Simple obstruction indicators could include abnormal brightness, low contrast, or abrupt changes in image statistics. They can be confused by dark scenes, blank walls, or textured obstructions. Treat them as heuristics and define a controlled demonstration.

Automatic switching should use persistence to avoid rapid toggling. If both cameras are unusable, show a warning; any retained old frame must be identified as stale.

Switching preserves a view of roughly the same scene, not the exact same perspective. Seamlessly filling blocked portions requires alignment and handling of different object depths/occlusions. That reconstruction is outside the intended scope.

## 9A. Optional extension C: Sobel edge detection

**Status:** requested by the user as an extended task on 16 November 2026. It remains optional; the baseline tracker must work independently. The proposed purpose is a selectable edge-view mode that demonstrates spatial image processing in custom FPGA logic. It does not automatically improve color recognition or separate same-color objects.

### Proposed algorithm and hardware

```text
Prepared RGB pixels → grayscale → two row buffers + 3×3 window
                    → signed Sobel Gx/Gy → |Gx| + |Gy|
                    → threshold → binary edge image → display
```

A simple proposed grayscale approximation is Y=(R+2G+B)>>2, using a 10-bit intermediate sum and an 8-bit result. This is a low-cost approximation, not a standardized luminance conversion. Keep the RGB path for color tracking.

For a grayscale window:

```text
p00 p01 p02
p10 p11 p12
p20 p21 p22
```

Calculate:

```text
Gx = (p02 + 2*p12 + p22) - (p00 + 2*p10 + p20)
Gy = (p20 + 2*p21 + p22) - (p00 + 2*p01 + p02)
A  = abs(Gx) + abs(Gy)
edge = (A > Tedge)
```

This uses the Sobel kernels [-1,0,1; -2,0,2; -1,0,1] and [-1,-2,-1; 0,0,0; 1,2,1]. Multiplication by two is a shift. The magnitude approximation avoids squaring and square root.

For 8-bit grayscale, each gradient is in −1020…1020 and needs an 11-bit signed representation. Each weighted side sum needs 10 unsigned bits; extend it before signed subtraction. Use an 11-bit unsigned magnitude sum, which safely accommodates the conservative bound 2040, and compare before any conversion to an 8-bit display value.

Two 160-pixel grayscale rows require 320 bytes of logical storage, plus window and pipeline registers. Infer BRAM deliberately if used as course memory evidence; this small buffer could otherwise map to distributed memory. No previous-frame buffer is required.

### Timing, borders and display

- The result belongs to the window center p11. Align output coordinates and valid signals with RAM-read and arithmetic latency.
- Generate valid interior results only after the window is filled. Reset window validity at each frame and prevent row wrapping from becoming a neighborhood.
- Proposed border convention: the outermost row and column of the displayed edge image are zero. At 160×120, the computed interior is 158×118. The output interface must either insert border zeros or return interior results with coordinates for reconstruction.
- On a transfer stall, freeze or correctly backpressure all affected pipeline state. Do not advance row-buffer addresses without accepting the corresponding pixel.
- Add pending mode and Tedge registers; commit them at frame boundaries. Final button/switch allocation is undecided.
- Provide an edge-image output transfer path; centroid result registers alone cannot carry an image. A binary full-frame image is 2,400 bytes if packed, or 19,200 bytes if expanded to one byte per pixel.
- If Sobel and tracking run concurrently, define shared-stream backpressure and frame identity. A selectable mode is the simpler proposed starting point.

### Verification and completion evidence

Test a constant image (zero interior gradients), horizontal and vertical intensity steps, a rectangle, threshold equality, maximum-contrast patterns, frame borders, stalls and reset. Compare every interior output with an integer reference using the same grayscale, kernels, threshold and border rules. Demonstrate selectable original/edge views in the laptop viewer via Ethernet and measure additional cycles, LUTs, registers and BRAM. Clock rate and sustained frame rate remain unverified.

A boundary extracted from the binary color mask is a different, simpler possible feature; it should not be described as grayscale Sobel processing.

## 10. Course requirement mapping

| Requirement | Planned evidence |
|---|---|
| Meaningful FSM | Frame/control sequencing and optional movement/lost states |
| On-chip RAM/ROM | Explicit pixel buffering and/or preset storage; optional Sobel row buffers; verify actual inferred resources |
| Register reads/writes | Configuration, control, coordinates, counts, timing/status |
| Human–machine interaction | Camera, onboard switches/buttons and LEDs, Ethernet-connected laptop viewer |
| Complexity appropriate to PYNQ | Custom tracking datapath and control, not merely an ARM/OpenCV application |
| Performance/resource optimization | Measured baseline and at least one justified improvement |

PYNQ projects are expected to have greater complexity according to the brief. Teaching-team assessment is still required; our discussion does not guarantee approval or a particular mark.

## 11. Verification plan and proposed targets

The suggested 160×120 processing size is a starting point, not a measured achievement. No clock-frequency or frame-rate target has been committed yet.

### Simulation

- Known-color rectangles at known coordinates.
- No matching pixels and very small matching regions.
- Objects touching image boundaries.
- Threshold-boundary colors.
- Maximum counts/sums to check arithmetic widths.
- Multiple same-color regions to verify the documented combined-result behavior.
- Mid-frame switch change, reset, and transfer stalls.
- Exact agreement with a reference calculation using the same rounding/border rules.
- If Sobel is implemented, run the pattern, border, threshold and stall tests in Section 9A.

### Hardware

- Test each preset under controlled lighting.
- Confirm center/bounding-box overlay against the image.
- Remove and reintroduce the target.
- Change color selection during operation.
- Test board startup after power cycling and startup of the laptop viewer.
- Test direct Ethernet connectivity, message reconstruction, frame/result pairing, slow-viewer buffering, and disconnection/reconnection. Confirm stale images are identified.
- Measure sustained update rate and end-to-end delay.
- If added, test movement persistence, loss/reacquisition, and two-camera state isolation.
- If Sobel is added, demonstrate edge-view selection, threshold adjustment and alignment with the source frame.

### Performance evidence

- Processing cycles per frame and hardware processing time.
- Clock frequency that meets implementation timing.
- LUT, flip-flop, BRAM and any DSP use.
- Complete capture-to-laptop-display rate/latency, separately from FPGA kernel time; record network payload rate and dropped/displayed frame counts.
- Use a common time base or external observation for end-to-end latency; board/laptop timestamps cannot be subtracted reliably without clock synchronization.
- Baseline versus one optimization, such as pipelining, buffering, or resource sharing.

Define achievable numerical targets after the first camera and transfer experiments. Camera frame rate, FPGA throughput, and monitor refresh rate are different metrics.

## 12. Proposal and submission requirements

The latest user-supplied announcement supersedes the earlier proposal date for self-proposed projects:

**Proposal deadline: Wednesday, 18 November 2026, 23:59 Hong Kong Time.**

- One proposal per group, submitted through Canvas.
- Include Canvas group name/number and team members.
- A module-level design with clear specifications is sufficient.
- Completed code is not required at proposal stage.
- Provide enough detail to evaluate complexity, feasibility, and workload.

Required proposal sections:

1. **Objectives and functionality:** planned system, inputs, outputs, core demonstrations.
2. **Implementation plan:** board, modules, interfaces, simple block diagram, existing designs/IP.
3. **Technical targets and verification:** measurable goals and how they will be demonstrated.
4. **Work distribution:** each member's responsibilities.

The new announcement only revises the stated self-proposed-project proposal deadline. It does not explicitly revise any separate group-joining deadline.

Other requirements from the original brief:

- Maximum three students per group.
- Written report due 16 December 2026, 23:59 HKT.
- Presentation/demo dates: 17–18 December 2026; every member participates in the demo.
- Submission ZIP includes source copied to `.txt`, complete Xilinx project, `.bit`, supporting software if any, and PDF report.
- Missing the Verilog `.txt` copy incurs the stated 10% deduction and resubmission requirement.
- Final report includes architecture, FSM/flowchart, debugging and simulation evidence, task allocation/contribution percentages, and references distinguishing original and reused work.

The course AI policy permits AI only for requirement understanding, references/background, and presentation slides. Submitted code and the written report must be independently completed by the team. These notes are a discussion record and planning aid; the team should write its submission in accordance with the course policy.

## 13. Suggested development order

1. Confirm PYNQ-Z2 availability and obtain approval for the project scope.
2. Verify webcam capture on the board and direct Ethernet connectivity to the laptop; display a test frame in the viewer.
3. Specify pixel format, resolution, transfer interface, and register map.
4. Implement/test a known-image transfer and buffer path.
5. Simulate classification and coordinate statistics separately.
6. Integrate centroid, bounding box and validity with frame-ID-paired Ethernet transfer and laptop overlays.
7. Add physical color selection and test frame-boundary changes.
8. Implement and verify board/viewer startup, bounded network buffering, and disconnect/reconnect behavior.
9. Measure and optimize the complete single-camera system.
10. Add tracked-target motion detection if time permits.
11. Implement and verify Sobel edge detection as an optional extended task after the baseline is stable; prioritize it relative to movement detection according to team capacity.
12. Attempt two-camera operation only after the basic system is stable.

## 14. Decisions still required before submission

- Confirm availability of the selected PYNQ-Z2 board.
- Record group name/number, members and work allocation.
- Confirm webcam capture on the board and Ethernet/laptop-viewer compatibility.
- Finalize network protocol, message fields, image encoding, addressing, queue/drop policy and reconnection behavior.
- Choose RGB versus HSV handling and the hardware/software boundary.
- Finalize resolution, pixel format, preset ranges and physical controls.
- Specify buffer organization, interfaces, register fields and FSM behavior.
- Decide whether centroid and bounding box are both guaranteed core outputs.
- Define numerical targets and an initial test plan.
- Identify exact reused IP/libraries and their references.
- Finalize Sobel display mode, grayscale approximation, threshold, output interface and control allocation.
- Confirm which optional extensions are included in the assessed scope; Sobel is requested as an extension, not yet a guaranteed assessed deliverable.

## 15. Sources and reference pointers

- Local assignment brief: [ELEC4320_Final_Project_2026.pdf](ELEC4320_Final_Project_2026.pdf).
- Revised proposal announcement: supplied by the user in this chat; deadline and four required sections transcribed above.
- Webcam capabilities: user-supplied `v4l2-ctl --list-formats-ext` output.
- [PYNQ-Z2 reference manual v1.1](https://dpoauwgwqsy2x.cloudfront.net/Download/PYNQ_Z2_User_Manual_v1.1.pdf): USB host-only connection, PROG/UART bridge and Ethernet hardware.
- [PYNQ-Z2 setup guide](https://pynq.readthedocs.io/en/v3.1/getting_started/pynq_z2_setup.html): direct Ethernet connection to a computer.
- [PYNQ-Z2 manufacturer specifications](https://www.tul.com.tw/images/PYNQ-Z2_PA_v2_pp_20201209_STD.pdf).
- [PYNQ-Z2 base overlay documentation](https://pynq.readthedocs.io/en/latest/pynq_overlays/pynqz2/pynqz2_base_overlay.html).
- [PYNQ DMA documentation](https://pynq.readthedocs.io/en/v2.7.0/pynq_libraries/dma.html).
- [Xilinx PYNQ computer-vision repository](https://github.com/Xilinx/PYNQ-ComputerVision).
- [Basys3 reference manual](https://digilent.com/reference/_media/basys3%3Abasys3_rm.pdf).

These documentation pointers informed the architectural discussion. They do not establish compatibility of this exact webcam, software image, IP combination, or final design, which still requires testing.
