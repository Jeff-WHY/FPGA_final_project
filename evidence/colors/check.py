from pathlib import Path
import csv, statistics, zlib
from PIL import Image
root=Path(__file__).resolve().parent
for stage in ['before','after','verified']:
    with (root/stage/'frames.csv').open() as f:
        m={int(r['id']):{k:int(v) for k,v in r.items() if k!='viewer_s'} for r in csv.DictReader(f)}
    good=[r for r in m.values() if r['status']&4]
    print(stage,len(m),'valid',len(good),'preset',set(r['preset'] for r in m.values()),'median width/height',statistics.median(r['x1']-r['x0']+1 for r in good),statistics.median(r['y1']-r['y0']+1 for r in good),'localized',sum(r['x0']>=50 and r['x1']<=81 and r['y0']>=64 and r['y1']<=78 for r in good))
for f in sorted((root/'verified').glob('rgb-*.png')):
    a=Image.open(f); r=m[int(f.stem[4:])]; assert zlib.crc32(a.tobytes())==r['crc']
    for label,check in [('green',lambda r,g,b:r<=95 and 100<=g<=210 and 55<=b<=145 and g>=r+26 and g>=b+13),('blue replay',lambda r,g,b:r<=120 and 165<=g<=205 and b>=200 and b>=r+130 and b>=g+38)]:
        hits=[(i%160,i//160) for i,c in enumerate(a.getdata()) if check(*c)]
        n=len(hits); x,y=zip(*hits);values=[n,sum(x)//n,sum(y)//n,min(x),min(y),max(x),max(y)]
        print(f.name,label,values)
        if label=='green':assert values==[r[k] for k in ('hits','x','y','x0','y0','x1','y1')]
