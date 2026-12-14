# PYNQ-Z2 live demo

For the tested setup, use the Realtek webcam in the board USB host port and a direct Ethernet cable. Use board address `192.168.2.99/24` and laptop `192.168.2.1/24`. The Python 3.8 board environment has PYNQ 2.7.0, NumPy and OpenCV 4.2.0. The Ubuntu laptop uses Python 3, Pillow, PyGObject, GTK 3 and DejaVu fonts. The viewer uses the adjacent `board/wire.py`. Keep both folders together on the laptop.

From this directory on the laptop, deploy if the board files are missing or changed. The tested board already has these files.

```bash
ssh xilinx@192.168.2.99 'mkdir -p ~/tracker_red/overlay'
scp board/{tracker,sender,wire,check_red}.py xilinx@192.168.2.99:tracker_red/
scp board/overlay/tracker.{bit,hwh} xilinx@192.168.2.99:tracker_red/overlay/
ssh xilinx@192.168.2.99
```

In the board shell, stop any webcam preview. The following commands load the PL and run a synthetic test followed by the live camera.

```bash
cd ~/tracker_red
PY=/usr/local/share/pynq-venv/bin/python3
sudo -E "$PY" -u tracker.py
sudo -E "$PY" -u sender.py
```

After the camera opens, use a second laptop terminal in this directory.

```bash
python3 laptop/viewer.py
```

Close the window and press Ctrl+C in the board terminal to stop. Omit `--red` for switch control, with SW1:SW0 00 red, 01 green, 10 blue or 11 yellow. The measured red-cover settings were `--red-min 963c3c --red-max af554e --area 20`. Adjust them for new lighting. Add `--seconds 70` on the sender and `--seconds 60 --record demo1` on the viewer for a timed recording. Use a new directory name each time. See [the protocol](protocol.md) for message layout.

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
