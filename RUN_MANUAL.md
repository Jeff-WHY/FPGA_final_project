# PYNQ-Z2 running manual

14 December 2026 · Ubuntu laptop and Group 25 PYNQ-Z2

## Just use it with these

> **If `sender.py` is already running on the board, skip to Terminal 2.** Otherwise, open two terminals on your laptop. Start with the PYNQ-Z2 powered on, the webcam plugged into the board and Ethernet connected to the laptop.

### Terminal 1 — Start tracking on the PYNQ-Z2

Connect from the laptop first.

```bash
ssh xilinx@192.168.2.99
```

Once you see `xilinx@pynq`, run these commands in the same terminal.

```bash
cd ~/tracker_red
sudo -E /usr/local/share/pynq-venv/bin/python3 -u sender.py
```

**Leave Terminal 1 running.** The sender loads the bitstream automatically. Use SW1/SW0 = `01` for green and `10` for blue. Add `--red` only for red override.

### Terminal 2 — Show the live image on the laptop

```bash
cd ~/UST/FPGA_final_project
python3 software/laptop/viewer.py
```

Close the viewer window to stop only the display. Rerun Terminal 2 whenever you want to watch again. To stop tracking, press **Ctrl+C in Terminal 1**.

If SSH cannot connect, see [Connect and check the board](#1-connect-and-check-the-board). For the optional DMA check and recording commands, see [Live tracker](#live-tracker).

## Live tracker

**Tested 14 December 2026.** The [bitstream and hardware description](software/board/overlay/README.md) and board scripts are installed in `/home/xilinx/tracker_red`. The custom overlay uses the laptop display. No Vivado session is needed to run it. The [recorded trial](evidence/live/README.md) reached 20.95 viewer updates/s. Stop any other camera program first.

**Laptop terminal 1.** Connect the Realtek webcam to the PYNQ USB host and Ethernet directly to the laptop. Follow section 1 for address setup. If necessary, activate the tested wired profile with `nmcli connection up PYNQ-direct ifname enx9c69d3a3fa5e`. Check that the route uses the wired interface and source `192.168.2.1`.

```bash
ip route get 192.168.2.99
ssh xilinx@192.168.2.99
```

**Inside SSH.** The first script checks DMA and registers. The second reloads the same FPGA overlay and starts the webcam. Use the board password if prompted.

```bash
cd ~/tracker_red
PY=/usr/local/share/pynq-venv/bin/python3
sudo -E "$PY" -u tracker.py
sudo -E "$PY" -u sender.py
```

Expect `PASS physical MMIO readback` and then a camera line. Allow the camera to warm up. Use `--red` to reproduce the red-cover run regardless of switch position. Omit `--red` for physical selection. SW1/SW0 values 00, 01, 10, 11 select red, green, blue, yellow. BTN0 clears the current result when idle.

**Laptop terminal 2.** Keep terminal 1 running.

```bash
cd ~/UST/FPGA_final_project
python3 software/laptop/viewer.py
```

The viewer connects to the board at TCP 46140. It clears stale frames and retries on disconnect. Close the viewer and press Ctrl+C in terminal 1 when done. Use [deployment instructions](software/README.md) if the board directory is missing or has changed. The laptop needs GTK 3, PyGObject, Pillow and DejaVu fonts.

**Reproduce the measured trial.** Add `--seconds 70` to the sender and `--seconds 60 --record evidence/live/repeat1` to the viewer. Choose a new directory each run. The viewer saves RGB images and annotated panels together with a CSV. See [measurement details](evidence/live/README.md). For the historical trial use `--red --no-red-filter --red-min 963c3c --red-max af554e --area 20` on the sender to specify the measured red limits explicitly. Retune after lighting changes. All matches contribute to the box.

## Other diagnostics

**For a repeat Ethernet preview**, connect the board, check the addresses in section 1 and run section 2 on the laptop. Use one camera test at a time.

| Goal | Where to run | Section |
|---|---|---|
| Connect or recover after reboot | Laptop | 1 |
| Watch the webcam over Ethernet for 64 seconds | Laptop | 2 |
| Check Python and take one snapshot | Board shell and Jupyter | 3 |
| Show color bars or live video on a monitor | Board shell | 4 |
| Simulate the color tracker or HDMI marker | Laptop | 5 |
| Troubleshoot and shut down | Both | 6 |
| Inspect the routed design and warnings | Laptop | 7 |
| Verify DMA and read tracker results after export | Board | 8 |

The Ethernet and stock HDMI previews use the webcam without the custom tracker. Run the [live tracker](#live-tracker) for FPGA results.

## 1. Connect and check the board

Boot from the tested microSD card. Connect the webcam to the board’s USB-A port, Ethernet directly to the laptop and PROG-UART to the laptop by USB. For HDMI, use **J11 OUT**. Power on and allow Linux to boot.

**Laptop terminal** (`j3ff@…`). Use this directory for laptop commands.

```bash
cd ~/UST/FPGA_final_project
ip -br -4 addr
ip route get 192.168.2.99
ls -l /dev/serial/by-id/
```

Expect `dev enx9c69d3a3fa5e src 192.168.2.1` in the route. If correct, skip network setup. Otherwise check the wired link and available profiles.

```bash
nmcli device status
nmcli connection show
```

If `PYNQ-direct` exists, activate it with `nmcli connection up PYNQ-direct`. If it disappeared after reboot, recreate the temporary profile below. Check that the adapter name matches first. This profile keeps Wi-Fi as the default route.

```bash
nmcli connection add save no type ethernet ifname enx9c69d3a3fa5e \
  con-name PYNQ-direct connection.autoconnect no \
  ipv4.method manual ipv4.addresses 192.168.2.1/24 \
  ipv4.never-default yes ipv6.method link-local
nmcli connection up PYNQ-direct
ip route get 192.168.2.99
```

**Laptop → board shell**. Open a second laptop terminal and log in.

```bash
ssh xilinx@192.168.2.99
```

**Board shell** (`xilinx@pynq:~$`). Check for `eth0` at `192.168.2.99/24`, camera `/dev/video0` and replies from the laptop.

```bash
hostname
ip -br addr
ls /dev/video*
ping -c 3 192.168.2.1
```

## 2. Live Ethernet preview and FPS test

**Laptop desktop terminal**. Keep the USB cable attached. The diagnostic launches capture through the board’s **serial shell** and receives video over TCP port 46139. SSH alone cannot launch this particular test.

1. Stop other camera applications. Check that `readlink -f /dev/serial/by-id/usb-Xilinx_TUL_1234-tul-if01-port0` gives `/dev/ttyUSB1`.
2. If the serial shell needs login, run `screen /dev/ttyUSB1 115200`, press Enter and log in until you see `xilinx@pynq:~$`. Close Screen with **Ctrl+A**, then **K**, then **Y**. Detaching leaves the port occupied. Skip Screen if the serial shell is already logged in and free.
3. Check prerequisites and run the test. Use the recovery block below if the temporary file is missing.

```bash
command -v ffplay
python3 -c 'import serial'
python3 /tmp/pynq13_stream_diag.py
```

Move a hand in view. FFplay should show a 640×480 window with a 160×120 RGB stream. Let the test finish automatically. Closing the window alone can leave the receiver running. For an early stop press **Ctrl+C** in the laptop terminal and check that the board released the camera.

**Read the result.** Compare `sent` with `total`. `fps` counts complete frames received between seconds 2 and 62. `maxgap` is in seconds. The [recorded run](evidence/RUN_LOG.md) received 1,056 of 1,056 frames and averaged 16.58 fps in that window. Display FPS and physical latency require separate measurements.

### Recover the diagnostic after a reboot

The appendix preserves the temporary diagnostic. Run this from the project root on the laptop to extract it into a private temporary directory and run it. Keep the Markdown fences unchanged.

```bash
cd ~/UST/FPGA_final_project
preview_dir=$(mktemp -d) &&
  sed -n '/^<!-- preview-start -->$/,/^<!-- preview-end -->$/p' RUN_MANUAL.md | sed '1,2d;$d' | sed '$d' > "$preview_dir/preview.py" &&
  python3 "$preview_dir/preview.py"
```

## 3. Python environment and Jupyter snapshot

**Board shell**. The tested versions were Python 3.8.2, OpenCV 4.2.0 and PYNQ 2.7.0. The snapshot succeeded despite the `xbutil` warning. These checks do not need `v4l2-ctl`.

```bash
python3 --version
python3 -c 'import cv2, pynq; print(cv2.__version__, pynq.__version__)'
```

**Laptop browser**. Open [PYNQ Jupyter](http://192.168.2.99:9090/tree). Open the previous notebook or choose **New → Python 3**. Run the cell below with **Shift+Enter**. It runs on the board and releases the camera after capture.

```python
import cv2
from IPython.display import Image, display
camera = cv2.VideoCapture(0)
try:
    assert camera.isOpened(), 'Camera unavailable'
    camera.set(cv2.CAP_PROP_FRAME_WIDTH, 640)
    camera.set(cv2.CAP_PROP_FRAME_HEIGHT, 480)
    for _ in range(10):
        ok, frame = camera.read()
    assert ok, 'Capture failed'
    print(frame.shape)
    encoded, jpeg = cv2.imencode('.jpg', frame)
    assert encoded
    display(Image(data=jpeg.tobytes()))
finally:
    camera.release()
```

Expect `(480, 640, 3)` and one image. Rerun the cell to refresh it.

## 4. HDMI diagnostics

The stock tests load `base.bit`, replacing the current FPGA design. Stop other overlay users first. The tested SD card already has `preview_vga.py`. If files are missing, copy the diagnostics from the **laptop** into a new directory to keep existing board files intact.

```bash
cd ~/UST/FPGA_final_project
ssh xilinx@192.168.2.99 'mkdir -p ~/preview_tests'
scp camera_hdmi_test/{preview_vga,camera_preview}.py diagnostics/hdmi_screen_test.py xilinx@192.168.2.99:~/preview_tests/
```

**Board shell**. Set the interpreter in each new session. Use the installed VGA path below or change it to `~/preview_tests/preview_vga.py` after copying.

```bash
PY=/usr/local/share/pynq-venv/bin/python3
sudo -E "$PY" -u ~/camera_hdmi_test/preview_vga.py --device /dev/video0
```

Expect 640×480 motion on J11. Stop with **Ctrl+C**. For the following tests, use the copied files in `~/preview_tests`.

**Color bars** run without the webcam and stop after 20 seconds.

```bash
cd ~/preview_tests && sudo -E "$PY" -c 'from hdmi_screen_test import test_screen; test_screen(1280,720,20)'
```

**Enlarged 160×120 preview** runs until **Ctrl+C**.

```bash
sudo -E "$PY" -u ~/preview_tests/camera_preview.py --device /dev/video0
```

For the optional **white marker**, follow the [custom overlay build guide](camera_hdmi_test/README.md). Only after installing matching `camera.bit` and `camera.hwh` in `~/preview_tests` run the following. The expected marker is 16×8 pixels at upper left.

```bash
sudo -E "$PY" -u ~/preview_tests/camera_preview.py --device /dev/video0 --bitfile ~/preview_tests/camera.bit
```

## 5. Vivado behavioral simulations

**Laptop terminal**. No board required. Set the Vivado path in the current shell.

```bash
cd ~/UST/FPGA_final_project
export PATH=/home/j3ff/AMD_FPGA/2025.2/Vivado/bin:$PATH
command -v xvlog xelab xsim
```

**Tracker**. The runner replaces `console.log` and `tracker.wdb` under `tracker_optimization/counter/xsim/`. Preserve previous results before rerunning if needed.

```bash
bash tracker_optimization/sim/run.sh
```

Expect `ALL TESTS PASSED`. The reference rectangle has count 100, center (14,24) and 19,218 cycles. Open [the counter waveform](tracker_optimization/counter/xsim/tracker.wdb) and inspect `processing_cycles`, `elapsed_cycles`, `done` and `result_id` at 192,215 ns. The [original waveform guide](tracker_optimization/00_baseline/xsim/README.md) describes the unchanged first-frame timing.

**AXI wrapper and saved webcam frame**. Run with the same PATH and Python 3 with Pillow. This regenerates `mask.png` and `reference.png` in `evidence/prebit/` and replaces the AXI log and waveform. Save previous results first if needed.

```bash
python3 -c 'from PIL import Image, ImageDraw'
bash tracker_optimization/sim/run_axi.sh
```

Expect `AXI TESTS PASSED` and frame ID 42 with 146 matches, center (71,79) and box (65,35)–(129,118). The [testbench](tracker_optimization/sim/tb_axi.sv) feeds pixels directly into the AXI wrapper. The [log](tracker_optimization/counter/axi/console.log) and [waveform](tracker_optimization/counter/axi/axi.wdb) cover the registers and core. The board test in section 8 covers DMA and the BRAM FIFO.

**HDMI marker**. Run from the repository root with the same Vivado path.

```bash
(
  set -e
  source_dir="$PWD/camera_hdmi_test"
  cd "$(mktemp -d)"
  xvlog "$source_dir/camera_marker.v"
  xvlog -sv "$source_dir/tb_camera_marker.sv"
  xelab tb_camera_marker -s marker_test
  xsim marker_test -runall
)
```

Expect `PASS: two frames with backpressure`.

## 6. Troubleshooting and shutdown

| Symptom | Action |
|---|---|
| Laptop has no wired address | Check cable and board power, then repeat section 1. |
| SSH fails | Use the serial console in section 2 and check `ip -br addr` on the board. |
| Serial port busy | On the laptop run `fuser /dev/ttyUSB1` and close the owning terminal session. |
| `no stream` | Check serial login, camera availability, laptop address and whether the wired interface permits inbound TCP 46139. |
| Camera busy | Stop the previous preview. On the board use `fuser /dev/video0` to identify the owner. |
| Blank HDMI | Verify J11 and the monitor input, then run the color bars. See [hardware diagnostics](camera_hdmi_test/HARDWARE_TEST_RESULTS.md). |

To disconnect SSH while leaving the board running, type `exit`. To power down after all tests, save notebooks, stop previews and run `sudo shutdown -h now` in the board shell. Wait for Linux to halt before switching off power.

## 7. Review the routed design

See the [pre-bitstream checks and repeat commands](evidence/preflight/README.md) for the clean rebuild, rule deck, handoff comparison and two-frame DMA simulations.

**Laptop, Vivado 2025.2 Tcl console**. Open a fresh session and use the repository root so the local TUL board definition resolves.

```tcl
cd ~/UST/FPGA_final_project
set_param board.repoPaths [list [file normalize PYNQ_Z2_Tracker/board]]
open_project PYNQ_Z2_Tracker/tracker.xpr
open_bd_design [get_files system.bd]
open_run impl_1
report_route_status
report_timing_summary -delay_type min_max
report_utilization
report_drc
```

Compare with the [counter build reports](tracker_optimization/counter/README.md). The [earlier screenshots](evidence/prebit/README.md) predate the counter registers. Check the TUL DDR skew warnings, DMA RAMB36 controls and interconnect reset warnings before export. Record the review in the [run log](evidence/RUN_LOG.md).

If the standalone runs are stale, use the [project rebuild instructions](PYNQ_Z2_Tracker/README.md). The build script regenerates the project and reports through routing. To inspect placement without rebuilding, open `tracker_optimization/counter/implementation/routed.dcp` in a separate Vivado session.

## 8. First board test after export

**Hardware test passed on 14 December.** See the [actual register dump](evidence/live/dma.log). The routed checkpoint and generated `system.hwh` alone cannot program the FPGA. After generating a bitstream, stage the [matched overlay files](software/board/overlay/README.md). Stop camera diagnostics before loading the tracker. The custom design has no HDMI output. Use the board console for this test.

1. Load the matched pair on the board. Select `SW1:SW0 = 00` and check the [register map](tracker_optimization/vivado/README.md#tracker-register-map). The DMA base is `0x40400000` and the tracker base is `0x43C00000`. All offsets below are relative to the tracker.
2. Allocate a contiguous 19,200-element `uint32` DMA buffer. Set it to black. In the 120-row by 160-column view, set rows 20–29 and columns 10–19 inclusive to `0x00FF0000`. Use raster order and send exactly 76,800 bytes.
3. Write red limits `0xC00000` and `0xFF3030` at `0x20` and `0x24`, minimum area 1 at `0x0C` and ID 1 at `0x08`. Check readback. When idle, write 1 to `0x00` to arm the tracker **before** starting MM2S.
4. Wait with a timeout for DMA completion and sticky DONE. Save both statuses on timeout. A missing TLAST requires coordinated recovery of DMA, FIFO and tracker. BTN0 defers clearing until idle.
5. Read the results before acknowledging DONE with a write of 2 to `0x00`. Repeat with a black frame and ID 2. Compare with these expected values and save the actual register dumps.

| Register | Red rectangle | Empty frame |
|---|---|---|
| `0x04` status, low nibble | `0x6` DONE + VALID | `0x2` DONE |
| `0x10` result ID | `1` | `2` |
| `0x14` count | `100` | `0` |
| `0x18` center | `0x0000180E` | `0` |
| `0x1C` box | `0x1D13140A` | `0` |
| `0x40` processing cycles with continuous pixels | `19218` | `19202` |
| `0x44` elapsed cycles | At least `0x40` register value | At least `0x40` register value |

Read both counters after checking DONE, frame ID and ERROR, before ACK or another START. For a loaded PYNQ overlay, `tracker` below is the tracker MMIO instance at `0x43C00000`.

```python
processing = tracker.read(0x40)
elapsed = tracker.read(0x44)
if 0xFFFFFFFF in (processing, elapsed):
    raise OverflowError('Cycle counter saturated')
print('processing us', processing / 100, 'initial wait cycles', elapsed - processing)
```

Record both numbers. The proposal’s 25,000-cycle comparison assumes continuous input. DMA startup can raise elapsed time. Gaps after the first pixel raise both values. A higher processing count warrants checking the stream for gaps.

After both tests pass, verify switches and LEDs, then prepare the [Ethernet viewer](Project_Steps.md#5-check-local-display-and-bring-up-ethernet). The diagnostic in section 2 bypasses tracking.

## Appendix — Ethernet diagnostic used on 13 December 2026

The following laptop script assumes the exact serial device and addresses in sections 1–2. It sends a capture command to the logged-in board shell. Use it only on your direct board connection.

<!-- preview-start -->
```python
import serial,socket,time,struct,zlib,subprocess,base64
code='''import cv2,socket,time,struct,zlib
c=cv2.VideoCapture(0,cv2.CAP_V4L2)
assert c.isOpened()
c.set(3,640);c.set(4,480)
print('camera',cv2.__version__,int(c.get(6)).to_bytes(4,'little'),c.get(5),flush=True)
s=socket.create_connection(('192.168.2.1',46139),5)
t=time.monotonic();i=0
while time.monotonic()-t<64:
 ok,f=c.read();assert ok and f.shape==(480,640,3)
 b=cv2.cvtColor(cv2.resize(f,(160,120)),cv2.COLOR_BGR2RGB).tobytes()
 s.sendall(struct.pack('!II',i,zlib.crc32(b))+b);i+=1
c.release();s.close();print('sent',i)
'''
u=serial.Serial('/dev/ttyUSB1',115200,timeout=.25,exclusive=True)
l=socket.socket();l.setsockopt(socket.SOL_SOCKET,socket.SO_REUSEADDR,1);l.bind(('192.168.2.1',46139));l.listen(1);l.settimeout(.25)
u.write(b'python3 -c "import base64;exec(base64.b64decode(\''+base64.b64encode(code.encode())+b'\'))"\r')
for _ in range(40):
 try:s,a=l.accept();break
 except socket.timeout:print(u.read(4096).decode(errors='replace')[-210:].strip(),end=' ')
else:raise RuntimeError('no stream')
assert a[0]=='192.168.2.99';l.close();s.settimeout(6);r=s.makefile('rb');print('peer',a,u.read(4096))
p=subprocess.Popen('ffplay -loglevel error -autoexit -window_title PYNQ-Ethernet-test -f rawvideo -pixel_format rgb24 -video_size 160x120 -framerate 60 -x 640 -y 480 -i -'.split(),stdin=subprocess.PIPE)
n=0;times=[];bins=[0]*6;changes=0;last=None
while True:
 packet=r.read(57608)
 if not packet:break
 i,crc=struct.unpack('!II',packet[:8]);b=packet[8:];assert len(b)==57600 and i==n and crc==zlib.crc32(b)
 now=time.monotonic();n+=1
 if i==0:t0=now
 dt=now-t0
 if 2<=dt<62:
  bins[int((dt-2)//10)]+=1;times.append(dt);changes+=crc!=last
 last=crc
 if p.poll() is None:
  try:p.stdin.write(b)
  except BrokenPipeError:pass
 if n%200==0:print(n,round(dt,3),bins)
p.stdin.close();print('exit',p.wait(timeout=8),'total',n,'elapsed',dt,'bins',bins,'measured',len(times),'fps',len(times)/60,'changes',changes,'maxgap',max(y-x for x,y in zip(times,times[1:])),u.read(4096))
```
<!-- preview-end -->

## Green and blue controls

The COL2 overlay uses calibrated RGB limits and FPGA channel comparisons by default. In the board terminal run `cd ~/tracker_red` and then `sudo -E /usr/local/share/pynq-venv/bin/python3 -u sender.py`. The switches select 00 red, 01 green, 10 blue or 11 yellow. The viewer reconnects after a sender restart. Only one sender can use the camera at a time.

Use `--rgb-only` to disable dominance. The adjustable arguments below show the defaults. Limits use hexadecimal RRGGBB and margins use decimal channel differences.

```bash
sudo -E /usr/local/share/pynq-venv/bin/python3 -u sender.py \
  --green-min 006437 --green-max 5fd291 --green-margin 26 13 \
  --blue-min 00a5c8 --blue-max 78cdff --blue-margin 130 38
```

The green margins are G−R and G−B. The blue margins are B−R and B−G. Blue is tuned for a bright cyan-blue object. Recheck under your demonstration lighting. Yellow retains its previous settings. For rollback, stop the current sender and start the earlier version from `~/tracker_colors`.

## Red cover under changing light

Use `cd ~/tracker_red` and `sudo -E /usr/local/share/pynq-venv/bin/python3 -u sender.py`. Select SW1/SW0 = 00. The new defaults are `--red-min 8c3737 --red-max d77875 --red-margin 80 78 --area 20`. The FPGA requires R to exceed G by at least 80 and B by at least 78. A matching pixel needs seven matching neighbors in its 3×3 window. Thin edges can shrink. Use `--no-red-filter` to disable the red neighborhood and margin checks. `--red` maps every switch position to red. Stop the current sender before using `check_red.py` for the paired DMA test.
