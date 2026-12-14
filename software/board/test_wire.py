import unittest
from wire import encode, receive, HEADER, SIZE


class Image:
    def tobytes(self):
        return bytes(SIZE)


class Fragmented:
    def __init__(self, data):
        self.data = memoryview(data)

    def recv(self, n):
        n = min(n, 13)
        part = self.data[:n]
        self.data = self.data[n:]
        return part


class ProtocolTest(unittest.TestCase):
    frame = encode(Image(), 100, (1, 6, 100, 0x180e, 0x1d13140a, 19218, 21400, 2), False)

    def test_fragmented_pair(self):
        self.assertEqual(HEADER.size, 56)
        stream = Fragmented(self.frame * 2)
        for _ in range(2):
            m, body = receive(stream)
            self.assertEqual(len(body), SIZE)
            self.assertEqual((m['id'],m['x'],m['y'],m['x1'],m['y1']), (1,14,24,19,29))

    def test_truncated(self):
        for n in [0, 12, 56, len(self.frame)-1]:
            with self.assertRaises(EOFError):
                receive(Fragmented(self.frame[:n]))

    def test_corruption(self):
        for position in [0,4,7,9,11,13,27+4,55,60]:
            data = bytearray(self.frame)
            data[position] ^= 1
            with self.assertRaises(ValueError):
                receive(Fragmented(data))


if __name__ == '__main__':
    unittest.main()
