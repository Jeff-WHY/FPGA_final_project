"""Prepare camera replay and an independent RGB reference for tb_axi.sv."""
from pathlib import Path
from PIL import Image, ImageDraw
folder = Path(__file__).resolve().parents[2] / 'evidence/prebit'
source = Image.open(folder / 'board.jpg').convert('RGB')
frame = source.resize((160,120), Image.Resampling.BOX)
pixels = list(frame.getdata())
Path('scene.hex').write_text(''.join('%02x%02x%02x\n' % p for p in pixels))
hits = [(i%160,i//160) for i,(r,g,b) in enumerate(pixels)
        if 140<=r<=175 and 34<=g<=56 and 13<=b<=31]
x,y = zip(*hits)
n = len(hits)
cx,cy = sum(x)//n,sum(y)//n
box = min(x),min(y),max(x),max(y)
print('Reference',n,cx,cy,box)
Path('expected.hex').write_text('%08x\n%08x\n%08x\n' % (n,cy*256+cx,int.from_bytes(bytes(box),'little')))
mask = Image.new('L',frame.size)
ImageDraw.Draw(mask).point(hits,fill=255)
mask.resize(source.size,Image.Resampling.NEAREST).save(folder/'mask.png')
draw = ImageDraw.Draw(source)
draw.rectangle((4*min(x),4*min(y),4*max(x)+3,4*max(y)+3),outline='cyan',width=2)
a,b = cx*4+2,cy*4+2
draw.line((a-10,b,a+10,b),fill='lime',width=2)
draw.line((a,b-10,a,b+10),fill='lime',width=2)
draw.rectangle((0,0,345,23),fill='black')
draw.text((8,5),f'RGB reference | n={n} | center ({cx}, {cy}) | 160 x 120',fill='white')
source.save(folder/'reference.png')
