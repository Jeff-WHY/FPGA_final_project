"""GTK viewer for the PYNQ color tracker. Run on the directly wired laptop."""
import argparse
import csv
from collections import deque
from pathlib import Path
import socket
import sys
import threading
import time
import gi
gi.require_version('Gtk','3.0')
from gi.repository import Gtk, GLib, GdkPixbuf
from PIL import Image, ImageDraw, ImageFont
sys.path.insert(0,str(Path(__file__).resolve().parents[1]/'board'))
from wire import PORT, receive

FONT='/usr/share/fonts/truetype/dejavu/DejaVuSans'
small=ImageFont.truetype(FONT+'.ttf',14)
medium=ImageFont.truetype(FONT+'-Bold.ttf',18)
large=ImageFont.truetype(FONT+'-Bold.ttf',30)
accent='#53efbd'


def render(meta=None,body=None,fps=0):
    panel=Image.new('RGB',(924,556),'#101b2c')
    pen=ImageDraw.Draw(panel)
    def text(x,y,s,font=small,color='#ecf4ff'):
        pen.text((x,y),s,font=font,fill=color)
    text(20,14,'PYNQ-Z2    /    Color tracker',medium)
    text(686,17,'ETHERNET     •     160 × 120 RGB',small,'#a5b7cc')
    if not meta:
        text(230,245,'Waiting for camera frames',large)
        return panel
    m=meta
    panel.paste(Image.frombytes('RGB',(160,120),body).resize((640,480),Image.Resampling.BILINEAR),(20,54))
    valid=bool(m['status']&4)
    if valid:
        pen.rectangle((20+m['x0']*4,54+m['y0']*4,23+m['x1']*4,57+m['y1']*4),outline=accent,width=3)
        x,y=22+4*m['x'],56+4*m['y']
        for col,w in [('#081123',5),('white',2)]:
            pen.line((x-10,y,x+10,y),fill=col,width=w)
            pen.line((x,y-10,x,y+10),fill=col,width=w)
    color=['Red','Green','Blue','Yellow'][m['preset']]
    text(685,63,color,large)
    text(685,105,'Override' if m['override'] else 'Switch control',small,'#a5b7cc')
    text(685,141,'Target detected' if valid else 'No target',medium,accent if valid else '#ffc761')
    for i,(label,value) in enumerate([
        ('Frame ID',str(m['id'])),('Viewer rate',f'{fps:.1f} fps'),('Matching pixels',str(m['hits'])),
        ('Centroid',f"({m['x']}, {m['y']})" if valid else '—'),
        ('FPGA processing',f"{m['cycles']:,} cycles"),('At 100 MHz',f"{m['cycles']/100:.2f} µs")]):
        text(685,189+i*58,label,small,'#a5b7cc')
        text(685,208+i*58,value,medium)
    return panel


def receiver(args,queue):
    while True:
        try:
            conn=socket.create_connection((args.board,PORT),timeout=2,source_address=(args.bind,0))
        except OSError:
            time.sleep(.5)
            continue
        print('connected',conn.getpeername())
        with conn:
            conn.settimeout(2)
            try:
                last=0
                while True:
                    m,body=receive(conn)
                    if m['id']<=last:
                        raise ValueError('Non-increasing ID')
                    last=m['id']
                    queue.append((time.monotonic(),m,body))
            except (OSError,EOFError,ValueError) as exc:
                print('disconnected',exc)


def main():
    p=argparse.ArgumentParser()
    p.add_argument('--bind',default='192.168.2.1')
    p.add_argument('--board',default='192.168.2.99')
    p.add_argument('--seconds',type=int,default=0,help='Exit after N seconds from first display')
    p.add_argument('--record',type=Path,help='New directory for CSV, RGB frames and viewer images')
    args=p.parse_args()
    if args.record:
        args.record.mkdir(parents=True,exist_ok=False)
        log=(args.record/'frames.csv').open('w',newline='',buffering=1)
    queue=deque(maxlen=1)
    threading.Thread(target=receiver,args=(args,queue),daemon=True).start()
    window=Gtk.Window(title='PYNQ-Z2 Color Tracker')
    window.set_resizable(False)
    widget=Gtk.Image(); window.add(widget)
    def show(panel):
        widget.set_from_pixbuf(GdkPixbuf.Pixbuf.new_from_bytes(GLib.Bytes.new(panel.tobytes()),
             GdkPixbuf.Colorspace.RGB,False,8,924,556,924*3))
    show(render()); window.connect('destroy',Gtk.main_quit); window.show_all()
    times=deque(maxlen=40)
    start=last=writer=None
    count=0
    def draw():
        nonlocal start,last,count,writer
        now=time.monotonic()
        if start is not None and args.seconds and now-start>=args.seconds:
            print('viewer frames',count,'seconds',args.seconds,'fps',count/args.seconds)
            Gtk.main_quit(); return False
        if not queue:
            if last and now-last>.7:
                show(render()); last=None; times.clear()
            return True
        arrival,m,body=queue.popleft()
        if now-arrival>.7:
            return True
        if start is None:
            start=now
        last=now; times.append(now); count+=1
        fps=(len(times)-1)/(now-times[0]) if len(times)>1 else 0
        panel=render(m,body,fps); show(panel)
        if count==1 or count%100==0:
            print('display',count,round(now-start,3),m)
        if args.record:
            if writer is None:
                writer=csv.DictWriter(log,fieldnames=['viewer_s',*m]); writer.writeheader()
            writer.writerow(dict(viewer_s=round(now-start,6),**m))
            if count in (1,40) or count%200==0:
                Image.frombytes('RGB',(160,120),body).save(args.record/f"rgb-{m['id']}.png")
                panel.save(args.record/f"view-{m['id']}.png")
        return True
    GLib.timeout_add(10,draw)
    print('connecting',args.board,PORT); Gtk.main()
    if args.record:
        log.close()

if __name__=='__main__':
    main()
