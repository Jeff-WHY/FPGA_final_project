"""One immutable result and image per TCP record. See software/protocol.md."""
import struct
import zlib

HEADER = struct.Struct('!4sBBHHHIIQIIIIIII')
SIZE = 160*120*3
PORT = 46140


def encode(rgb, stamp, result, override):
    fid, status, n, center, box, work, elapsed, _ = result
    body = rgb.tobytes()
    if len(body) != SIZE:
        raise ValueError('Expected 160x120 RGB888')
    return HEADER.pack(b'CTRK', 1, int(override), HEADER.size, 160, 120, SIZE,
                       fid, stamp, status, n, center, box, work, elapsed, zlib.crc32(body)) + body


def read_exact(sock, length):
    data = bytearray()
    while len(data) < length:
        part = sock.recv(length-len(data))
        if not part:
            raise EOFError('Stream closed')
        data.extend(part)
    return bytes(data)


def receive(sock):
    raw = read_exact(sock, HEADER.size)
    magic, version, override, size, w, h, length, fid, stamp, status, n, center, box, work, elapsed, crc = HEADER.unpack(raw)
    if (magic, version, size, w, h, length) != (b'CTRK', 1, HEADER.size, 160, 120, SIZE):
        raise ValueError('Unexpected frame format')
    if override > 1 or status & 15 not in (2,6) or status > 255 or n > w*h or not 0 < work <= elapsed:
        raise ValueError('Invalid FPGA result')
    x, y = center & 255, center >> 8
    x0,y0,x1,y1 = box.to_bytes(4, 'little')
    if status & 4 and not (n and x0<=x<=x1<w and y0<=y<=y1<h):
        raise ValueError('Invalid bounds')
    body = read_exact(sock, length)
    if zlib.crc32(body) != crc:
        raise ValueError('CRC mismatch')
    return dict(id=fid, stamp_ns=stamp, status=status, preset=0 if override else (status>>4)&3,
                override=override, hits=n, x=x, y=y, x0=x0, y0=y0, x1=x1, y1=y1,
                cycles=work, elapsed=elapsed, crc=crc), body
