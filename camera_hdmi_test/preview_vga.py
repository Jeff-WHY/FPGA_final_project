"""Run on the PYNQ-Z2 in the board's PYNQ Python environment."""
import argparse
import time


def preview(device, bitfile):
    import cv2
    from pynq import Overlay
    from pynq.overlays.base import BaseOverlay
    from pynq.lib.video import VideoMode

    cam = cv2.VideoCapture(device, cv2.CAP_V4L2)
    try:
        if not cam.isOpened():
            raise RuntimeError(f'Cannot open {device}. Check v4l2-ctl --list-devices.')
        cam.set(cv2.CAP_PROP_FOURCC, cv2.VideoWriter_fourcc(*'YUYV'))
        cam.set(cv2.CAP_PROP_FRAME_WIDTH, 640)
        cam.set(cv2.CAP_PROP_FRAME_HEIGHT, 480)
        cam.set(cv2.CAP_PROP_FPS, 30)
        ok, image = cam.read()
        if not ok or image is None:
            raise RuntimeError(f'No camera frame from {device}. Check the capture node and supported modes.')
        print(f'Camera delivered {image.shape[1]}x{image.shape[0]}. Starting HDMI OUT at 640x480.')
        overlay = BaseOverlay(bitfile) if bitfile == "base.bit" else Overlay(bitfile)
        output = overlay.video.hdmi_out
        output.configure(VideoMode(640, 480, 24))
        output.start()
        try:
            count, start = 0, time.monotonic()
            while True:
                scaled = cv2.resize(image, (640, 480), interpolation=cv2.INTER_NEAREST)
                frame = output.newframe()
                frame[:] = scaled  # OpenCV and the default PYNQ framebuffer both use BGR.
                output.writeframe(frame)
                count += 1
                elapsed = time.monotonic() - start
                if elapsed >= 5:
                    print(f'{count / elapsed:.1f} camera frames/s', flush=True)
                    count, start = 0, time.monotonic()
                ok, image = cam.read()
                if not ok:
                    raise RuntimeError('Camera stopped delivering frames.')
        finally:
            output.stop()
    finally:
        cam.release()


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--device', default='/dev/video0')
    parser.add_argument('--bitfile', default='base.bit')
    args = parser.parse_args()
    try:
        preview(args.device, args.bitfile)
    except KeyboardInterrupt:
        pass
