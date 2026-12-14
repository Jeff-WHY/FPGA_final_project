# COL2 PYNQ-Z2 overlay

Keep `tracker.bit` and `tracker.hwh` together with the current scripts in `~/tracker_red/overlay` and `~/tracker_red`, respectively. The standalone Vivado project uses a 1,024-word FIFO and programmable green and blue dominance. In the board directory, `sha256sum -c SHA256SUMS` checks the deployed files when the checksum list is present. Use the main software README for startup instructions. The earlier `~/tracker_colors` installation is preserved.

## Red cover under changing light

Use `cd ~/tracker_red` and `sudo -E /usr/local/share/pynq-venv/bin/python3 -u sender.py`. Select SW1/SW0 = 00. The new defaults are `--red-min 8c3737 --red-max d77875 --red-margin 80 78 --area 20`. The FPGA requires R to exceed G by at least 80 and B by at least 78. A matching pixel needs seven matching neighbors in its 3×3 window. Thin edges can shrink. Use `--no-red-filter` to disable the red neighborhood and margin checks. `--red` maps every switch position to red. Stop the current sender before using `check_red.py` for the paired DMA test.
