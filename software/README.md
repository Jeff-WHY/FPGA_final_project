# PYNQ-Z2 live tracker · RED v2

The [board sender](board/sender.py) runs in `~/tracker_red`. It loads the [matched FPGA files](board/overlay/README.md) automatically. The [viewer](laptop/viewer.py) connects to TCP port 46140. Keep the `board/` and `laptop/` folders together on the laptop because the viewer imports `board/wire.py`.

## Start the demo

Use the board USB host for the Realtek camera and connect Ethernet directly. The tested setup uses `192.168.2.99/24` on the board and `192.168.2.1/24` on the laptop. The board environment includes PYNQ 2.7.0, Python 3.8, NumPy and OpenCV 4.2.0. The laptop uses Python 3, Pillow, PyGObject, GTK 3 and DejaVu fonts.

For a fresh installation, open a laptop terminal in `software/` and copy the files. Skip these commands if the current release is installed.

```bash
ssh xilinx@192.168.2.99 'mkdir -p ~/tracker_red/overlay'
scp board/{tracker,sender,wire,check_red}.py xilinx@192.168.2.99:tracker_red/
scp board/overlay/tracker.{bit,hwh} xilinx@192.168.2.99:tracker_red/overlay/
```

Connect with `ssh xilinx@192.168.2.99`. Stop any existing sender or camera preview first. In the board shell, run the synthetic DMA check and start the camera.

```bash
cd ~/tracker_red
PY=/usr/local/share/pynq-venv/bin/python3
sudo -E "$PY" -u tracker.py
sudo -E "$PY" -u sender.py
```

In a second laptop terminal, from `software/`, run `python3 laptop/viewer.py`. Closing the viewer leaves the sender running. Press Ctrl+C on the board to stop it.

## Color presets

The sender programs these inclusive hexadecimal `RRGGBB` limits after loading the overlay. Each valid detection needs at least 20 retained pixels by default. For each frame, the FPGA returns one box and one centroid across all retained pixels.

| SW1/SW0 | Color | Minimum | Maximum | Extra tests |
|---|---|---|---|---|
| `00` | Red | `8C3737` | `D77875` | R−G ≥ 80 and R−B ≥ 78. A matching center needs at least seven matching neighbors. |
| `01` | Green | `006437` | `5FD291` | G−R ≥ 26 and G−B ≥ 13 |
| `10` | Cyan-blue | `00A5C8` | `78CDFF` | B−R ≥ 130 and B−G ≥ 38 |
| `11` | Yellow | `969600` | `FFFF64` | RGB limits only |

## Comparison tests

Start `sender.py` without flags for switch control. Append options to its command to isolate a change.

| Option | Effect |
|---|---|
| `--red` | Applies red settings at all four switch positions. |
| `--no-red-filter` | Disables both red margins and the red spatial filter. The RGB limits stay the same. |
| `--rgb-only` | Disables all channel margins and FPGA spatial filtering. The ARM median filter still runs. |
| `--red --no-red-filter --red-min 963c3c --red-max af554e --area 20` | Recreates the first live red preset. |

Stop the sender and run `sudo -E "$PY" -u check_red.py` on the board for a [paired test](board/check_red.py) of the earlier and current red settings on 120 identical input pairs. Restart the sender afterward.

To record a timed run, add `--seconds 70` to the sender and `--seconds 60 --record demo1` to the viewer. Choose a fresh output directory. Check `frames.csv` for unique IDs, preset, validity and coordinates. See the [CTRK v1 protocol](protocol.md) for the fields.
