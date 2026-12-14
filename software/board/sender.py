"""PYNQ-Z2 live USB camera -> FPGA -> one directly connected laptop."""
import argparse
from collections import deque
import socket
import threading
import time
import cv2
from tracker import Tracker
from wire import PORT, encode


def stream(args, server, pending, stop):
    client = None
    sent = 0
    try:
        while not stop.is_set():
            try:
                if client is None:
                    try:
                        client,peer=server.accept()
                    except socket.timeout:
                        continue
                    if peer[0]!=args.laptop:
                        client.close()
                        client=None
                        continue
                    client.settimeout(1)
                    client.setsockopt(socket.IPPROTO_TCP,socket.TCP_NODELAY,1)
                    client.setsockopt(socket.SOL_SOCKET,socket.SO_SNDBUF,65536)
                    print('Connected',client.getpeername())
                if not pending:
                    stop.wait(.002)
                    continue
                client.sendall(pending.popleft())
                sent += 1
            except OSError as exc:
                print('Reconnecting',exc)
                if client:
                    client.close()
                    client = None
                stop.wait(.5)
    finally:
        if client:
            client.close()
        print('sent',sent)


def main():
    p=argparse.ArgumentParser()
    p.add_argument('--bind',default='192.168.2.99')
    p.add_argument('--laptop', default='192.168.2.1')
    p.add_argument('--seconds',type=int,default=0,help='0 runs until Ctrl+C')
    p.add_argument('--red',action='store_true',help='Temporarily map all switches to red')
    p.add_argument('--red-min',type=lambda s:int(s,16),default=0x8c3737)
    p.add_argument('--red-max',type=lambda s:int(s,16),default=0xd77875)
    p.add_argument('--green-min',type=lambda s:int(s,16),default=0x006437)
    p.add_argument('--green-max',type=lambda s:int(s,16),default=0x5fd291)
    p.add_argument('--blue-min',type=lambda s:int(s,16),default=0x00a5c8)
    p.add_argument('--blue-max',type=lambda s:int(s,16),default=0x78cdff)
    p.add_argument('--red-margin',nargs=2,type=int,default=(80,78),metavar=('R_G','R_B'))
    p.add_argument('--green-margin',nargs=2,type=int,default=(26,13),metavar=('G_R','G_B'))
    p.add_argument('--blue-margin',nargs=2,type=int,default=(130,38),metavar=('B_R','B_G'))
    p.add_argument('--rgb-only',action='store_true',help='Calibrated RGB limits without dominance')
    p.add_argument('--no-red-filter',action='store_true',help='Disable the red neighborhood and dominance checks')
    p.add_argument('--area',type=int,default=20)
    p.add_argument('--device',type=int,default=0)
    args=p.parse_args()
    if not 1<=args.area<=19200 or args.seconds<0:
        p.error('Invalid area or duration')
    limits=[(args.red_min,args.red_max), (args.green_min,args.green_max),
            (args.blue_min,args.blue_max), (0x969600,0xffff64)]
    for lo,hi in limits:
        if not 0<=lo<=hi<=0xffffff or any(a>b for a,b in zip(lo.to_bytes(3,'big'),hi.to_bytes(3,'big'))):
            p.error('RGB limits must be ordered per channel and fit in 24 bits')
    if any(not 0<=v<=255 for v in (*args.red_margin,*args.green_margin,*args.blue_margin)):
        p.error('Channel margins must be in 0..255')
    server=socket.socket()
    server.setsockopt(socket.SOL_SOCKET,socket.SO_REUSEADDR,1)
    server.bind((args.bind, PORT))
    server.settimeout(.25)
    tracker=Tracker()
    tracker.configure([limits[0]]*4 if args.red else limits,args.area)
    if not (args.rgb_only or args.red):
        tracker.dominance(args.green_margin,args.blue_margin)
    if not (args.no_red_filter or args.rgb_only):
        # With --red, all four threshold banks track red regardless of SW.
        tracker.red_filter(args.red_margin, args.red)
    camera=cv2.VideoCapture(args.device,cv2.CAP_V4L2)
    if not camera.isOpened():
        raise RuntimeError('Webcam unavailable')
    camera.set(3,640); camera.set(4,480)
    print('Camera',camera.get(3),camera.get(4),int(camera.get(6)).to_bytes(4,'little'),args)
    stop=threading.Event()
    pending=deque(maxlen=1)
    worker=threading.Thread(target=stream,args=(args,server,pending,stop),daemon=True)
    try:
        for _ in range(40):
            if not camera.grab():
                raise RuntimeError('Camera warmup failed')
        server.listen(1)
        worker.start()
        start=time.monotonic(); fid=0; valid=0
        while not args.seconds or time.monotonic()-start<args.seconds:
            ok,image=camera.read()
            stamp=time.monotonic_ns()
            if not ok or image.shape!=(480,640,3):
                raise RuntimeError('Camera lost or unexpected frame size')
            small=cv2.resize(image,(160,120),interpolation=cv2.INTER_AREA)
            rgb=cv2.cvtColor(cv2.medianBlur(small,3),cv2.COLOR_BGR2RGB)
            fid+=1
            result=tracker.process(fid,rgb)
            valid+=bool(result[1]&4)
            pending.append(encode(rgb,stamp,result,args.red))
            if fid==1 or fid%100==0:
                print('time=%.3f id=%d valid=%d status=%#x n=%d center=%#x box=%#x work=%d elapsed=%d' %
                      (time.monotonic()-start,fid,valid,*result[1:7]))
        print('complete',fid,'valid',valid,'seconds',time.monotonic()-start)
        time.sleep(.1)
    except KeyboardInterrupt:
        pass
    finally:
        stop.set()
        camera.release()
        if worker.is_alive():
            worker.join(2)
        server.close()

if __name__=='__main__':
    main()
