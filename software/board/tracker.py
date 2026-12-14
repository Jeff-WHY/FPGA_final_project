"""One PYNQ-Z2 overlay instance. Direct MMIO allows bounded wait on MM2S."""
from pathlib import Path
import time
import numpy as np
from pynq import MMIO, Overlay, allocate


class Tracker:
    def __init__(self):
        self.overlay = Overlay(str(Path(__file__).resolve().parent / 'overlay/tracker.bit'), download=False)
        for name, addr in [('tracker_0', 0x43c00000), ('dma', 0x40400000)]:
            if self.overlay.ip_dict[name]['phys_addr'] != addr:
                raise RuntimeError('Wrong HWH or address map')
        self.overlay.download()
        self.reg = MMIO(0x43c00000, 4096)
        self.dma = MMIO(0x40400000, 4096)
        self.buf = allocate(shape=(120,160), dtype=np.uint32)
        self.bytes = self.buf.view(np.uint8).reshape(120,160,4)
        self.buf[:] = 0
        self.dma.write(0, 1)
        deadline = time.monotonic()+1
        while self.dma.read(4) & 1:
            if time.monotonic() > deadline:
                raise TimeoutError('MM2S halted')

    def dominance(self, green, blue):
        if self.reg.read(0x50) != 0x434f4c32:
            raise RuntimeError('COL2 overlay required for channel dominance')
        for offset,(red,other) in ((0x48,green),(0x4c,blue)):
            self.setreg(offset, 0x10000 | (red<<8) | other)
        print('COL2 green=%#x blue=%#x' % (self.reg.read(0x48),self.reg.read(0x4c)))

    def red_filter(self, margins, override=False):
        green, blue = margins
        self.setreg(0x58, 0x10000 | (green << 8) | blue)
        self.setreg(0x54, 15 if override else 1)

    def configure(self, limits, area):
        for k,(lo,hi) in enumerate(limits):
            self.setreg(32+8*k,lo)
            self.setreg(36+8*k,hi)
        self.setreg(12,area)

    def setreg(self, offset, value):
        self.reg.write(offset, value)
        if self.reg.read(offset) != value:
            raise RuntimeError('Readback failed at '+hex(offset))

    def process(self, frame_id, rgb):
        # The stream words are 0x00RRGGBB on this little-endian board.
        self.bytes[:,:,:3] = rgb[:,:,::-1]
        self.buf.flush()
        r,d = self.reg,self.dma
        if r.read(4)&1 or d.read(4)&0x71:
            raise RuntimeError('Tracker busy or MM2S error')
        self.setreg(8,frame_id)
        d.write(0x18,int(self.buf.physical_address))
        r.write(0,1)
        d.write(0x28,self.buf.nbytes)
        deadline=time.monotonic()+1
        while True:
            ds=d.read(4)
            status=r.read(4)
            if ds&0x70 or time.monotonic()>deadline:
                raise RuntimeError('Transfer failed: DMASR=%#x STATUS=%#x' % (ds,status))
            if ds&2 and status&2:
                break
        fid,n,c,b,work,elapsed = [r.read(a) for a in (16,20,24,28,64,68)]
        if fid!=frame_id or status&9 or work==0 or elapsed<work:
            raise RuntimeError('Invalid result: ID=%d status=%#x' % (fid,status))
        r.write(0,2)
        return (fid,status,n,c,b,work,elapsed,ds)

    def verify(self):
        from pynq import Clocks
        print('FCLK0 MHz',Clocks.fclk0_mhz,'buffer bytes',self.buf.nbytes)
        print('reset', [hex(self.reg.read(i)) for i in (4,8,12,32,36)])
        # Any switch position selects red during the diagnostic only.
        self.configure([(0xc00000,0xff3030)]*4,1)
        rgb = np.zeros((120,160,3),dtype=np.uint8)
        rgb[20:30,10:20,0]=255
        for fid, expected in [(1,(6,100,0x180e,0x1d13140a)),(2,(2,0,0,0))]:
            result=self.process(fid,rgb)
            i,s,n,c,b,w,e,d=result
            print('frame=%d status=%#x hits=%d center=%#x box=%#x work=%d elapsed=%d DMASR=%#x'%result)
            if (s&15,n,c,b)!=expected or self.reg.read(4)&2:
                raise RuntimeError('Unexpected hardware result or ACK failure')
            rgb.fill(0)
        self.configure([(0xc00000,0xff3030),(0x00c000,0x30ff30),(0xc0,0x3030ff),(0xc0c000,0xffff30)],1)
        print('PASS physical MMIO readback, rectangle, empty, ID, ACK')

if __name__=='__main__':
    Tracker().verify()
