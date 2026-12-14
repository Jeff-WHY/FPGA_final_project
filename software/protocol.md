# CTRK version 1

[Board sender](board/sender.py) listens on `192.168.2.99` TCP port **46140**. The [viewer](laptop/viewer.py) connects from `192.168.2.1`. The endpoints use a direct, trusted Ethernet cable. This stream is unencrypted. The legacy port 46139 is reserved for the earlier diagnostic.

[wire.py](board/wire.py) uses `!4sBBHHHIIQIIIIIII` in network byte order. Each record has a 56-byte header followed by exactly 57,600 RGB888 bytes (row-major, no stride padding). The DMA buffer instead uses 76,800 bytes. No padding bytes are transmitted.

| Offset | Bytes | Field |
|---:|---:|---|
| 0 | 4 | ASCII `CTRK` |
| 4 | 1 | Version 1 |
| 5 | 1 | 1 for red override, 0 for switches |
| 6 | 2 | Header length 56 |
| 8, 10 | 2 each | Width 160, height 120 |
| 12 | 4 | RGB payload length 57,600 |
| 16 | 4 | ID checked against FPGA result |
| 20 | 8 | Board monotonic nanoseconds after camera read |
| 28 | 4 | Tracker status. Bit 1 DONE, bit 2 VALID, bits 5–4 latched switch preset |
| 32 | 4 | Matching pixel count |
| 36 | 4 | Center packed as `(y << 8) + x` |
| 40 | 4 | Inclusive box bytes, most significant first, ymax, xmax, ymin, xmin |
| 44, 48 | 4 each | Processing and elapsed FCLK0 cycles |
| 52 | 4 | CRC32 of RGB payload |

First recorded ID 12 had timestamp 7843359241133 ns, status `0xF6`, red override, 73 matches, center (73,78), box (69,69)–(102,116), 19,236 processing cycles, 21,246 elapsed cycles and CRC32 1342976450. Board time cannot be subtracted from the laptop clock to measure latency.

Each end keeps one latest pending frame. A newer frame can replace a pending frame. The receiver handles partial reads, verifies CRC and increasing IDs per connection, and clears the image after 0.7 seconds without updates. A closed connection discards incomplete data. Run `python3 software/board/test_wire.py -v` to check framing and corruption handling.
