"""A/B check of red speckle suppression on identical DMA inputs."""
import argparse
import cv2
import numpy as np
from tracker import Tracker


def check(tracker, frame_id, rgb, verbose=False):
    mask = cv2.inRange(rgb, (150, 60, 60), (175, 85, 78)) // 255
    r,g,b = rgb.astype(np.int16).transpose(2,0,1)
    red = cv2.inRange(rgb, (140,55,55), (215,120,117)) // 255
    red &= (r-g>=80) & (r-b>=78)
    votes = cv2.boxFilter(red, -1, (3, 3), normalize=False, borderType=cv2.BORDER_CONSTANT)
    results = []
    for phase, binary in enumerate((mask, red & (votes >= 8))):
        if phase:
            tracker.configure([(0x8c3737,0xd77875)]*4,20)
            tracker.red_filter((80,78), True)
        else:
            tracker.setreg(0x54,0)
            tracker.configure([(0x963c3c,0xaf554e)]*4,20)
        fid, status, n, c, b, work, elapsed, ds = tracker.process(2*frame_id+phase, rgb)
        y, x = np.nonzero(binary)
        valid = len(x) >= 20
        expected = (len(x), 0, 0)
        if valid:
            center = int(x.sum()//len(x)) + 256*int(y.sum()//len(y))
            box = int.from_bytes(bytes(map(int, (min(x), min(y), max(x), max(y)))), 'little')
            expected = len(x), center, box
        if (n,c,b) != expected or bool(status&4) != valid:
            raise RuntimeError((fid, expected, (n,c,b), status))
        if verbose:
            print('filtered',phase,'count',n,'center',(c&255,c>>8),'box',list(b.to_bytes(4,'little')),'cycles',work)
        x0,y0,x1,y1 = b.to_bytes(4,'little')
        results.append((int(valid),x1-x0+1 if valid else 0,y1-y0+1 if valid else 0,work))
    return results


def main():
    p=argparse.ArgumentParser()
    p.add_argument('--image', action='append', default=[])
    p.add_argument('--frames',type=int,default=120)
    args=p.parse_args()
    tracker=Tracker()
    for idx, path in enumerate(args.image):
        print(path)
        check(tracker,idx,cv2.cvtColor(cv2.imread(path),cv2.COLOR_BGR2RGB),True)
    camera=cv2.VideoCapture(0,cv2.CAP_V4L2)
    try:
        camera.set(3,640); camera.set(4,480)
        for _ in range(40):
            camera.grab()
        results=[]
        for i in range(1,args.frames+1):
            ok,image=camera.read()
            if not ok:
                raise RuntimeError('Camera read failed')
            small=cv2.resize(image,(160,120),interpolation=cv2.INTER_AREA)
            rgb=cv2.cvtColor(cv2.medianBlur(small,3),cv2.COLOR_BGR2RGB)
            results.append(check(tracker,i+len(args.image),rgb,i==1))
        for phase in (0,1):
            data=np.array(results)[:,phase,:]
            print('filtered',phase,'valid',data[:,0].sum(),'median width height cycles',np.median(data[:,1:],axis=0),
                  'boxes over half width or height',np.sum((data[:,1]>80)|(data[:,2]>60)))
        print('PASS',len(results),'paired frames vs pixel reference')
    finally:
        camera.release()
        tracker.setreg(0x54,0)

if __name__=='__main__':
    main()
