"""Show four vertical bars on the PYNQ-Z2 HDMI OUT using the stock overlay."""

from time import sleep

from pynq.overlays.base import BaseOverlay
from pynq.lib.video import VideoMode


def test_screen(width=640, height=480, seconds=20):
    """Show red, green, blue and white bars, then stop the HDMI output."""
    if (width, height) not in ((640, 480), (1280, 720)) or seconds <= 0:
        raise ValueError("Choose 640x480 or 1280x720 and a positive duration")

    base = BaseOverlay("base.bit")
    output = base.video.hdmi_out
    output.configure(VideoMode(width, height, 24))
    output.start()
    try:
        frame = output.newframe()
        # The default 24-bit PYNQ video buffer uses BGR byte order.
        colors = [(0, 0, 255), (0, 255, 0), (255, 0, 0), (255, 255, 255)]
        for i, color in enumerate(colors):
            frame[:, i * width // 4:(i + 1) * width // 4] = color
        output.writeframe(frame)
        sleep(seconds)
    finally:
        output.stop()
