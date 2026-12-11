# Sender and viewer protocol worksheet

Send one fixed-size versioned header in network byte order followed by 57,600 bytes of packed RGB888 for a 160×120 image. Each image and result share a frame ID. The DMA buffer uses an extra padding byte per pixel which the sender omits on the wire.

Fill in the exact header layout before implementing the two endpoints. Give each field its own row when assigning offsets.

| Required fields | Width and offset | Meaning |
| --- | --- | --- |
| Version, payload length | TBD | Format revision and payload bytes |
| Frame ID, width, height, image type | TBD | Identify and decode the source image |
| Capture timestamp | TBD | Board monotonic clock at capture completion. Specify units |
| Preset, validity, pixel count | TBD | FPGA result for this frame |
| Centroid x/y, box min/max x/y | TBD | Integer coordinates in the 160×120 image |

Record the final header size, TCP port and one decoded example from the first successful transfer here.
