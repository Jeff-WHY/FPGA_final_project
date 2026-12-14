# RED v2 overlay · 14 December 2026

Deploy [tracker.bit](tracker.bit) and [tracker.hwh](tracker.hwh) together to `~/tracker_red/overlay/`. Use the matching [board scripts](../../README.md) in `~/tracker_red/`. A sender restart reloads the FPGA. Stop the previous camera process first.

The red revision retains the COL2 feature identifier at `0x50`. The sender also writes `0x54` and `0x58` for the red filter. Check the file hashes when choosing between releases. The following commands run from this folder on Ubuntu.

```bash
sha256sum tracker.bit tracker.hwh
```

| File | Tested SHA-256 |
|---|---|
| `tracker.bit` | `249a7cfb813d7e8ddf2964f0e7a1b4c4aaee4dbba67464c247cd0376a32c9e24` |
| `tracker.hwh` | `530a87470243f11ce300645640e46671998dd6686232e6e4eb9181e01588b3a4` |

The board runs a 100 MHz tracker with a 1,024-word FIFO. Switch mode selects the spatial filter only for red. For a rollback, keep the earlier COL2 scripts and overlay together in `~/tracker_colors`.
