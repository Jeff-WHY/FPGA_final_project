"""Cross-check the red override run with the deployed RGB limits, area 20."""
import csv, statistics as st, zlib
from pathlib import Path
from PIL import Image
base=Path(__file__).resolve().parent/'run2'
with (base/'frames.csv').open() as f:
    rows=[{k:float(v) if k=='viewer_s' else int(v) for k,v in row.items()} for row in csv.DictReader(f)]
by_id={m['id']:m for m in rows}
assert all(a['id']<b['id'] and a['stamp_ns']<b['stamp_ns'] for a,b in zip(rows,rows[1:]))
assert all(m['override'] and m['status']&15 in (2,6) and m['cycles']<=m['elapsed'] for m in rows)
print('Displayed',len(rows),'in 60s; fps',len(rows)/60,'payload Mbps',len(rows)*57600*8/60e6)
print('ID range',min(by_id),max(by_id),'missing',sorted(set(range(min(by_id),max(by_id)+1))-set(by_id)))
print('Ten-second counts',[sum(t<=m['viewer_s']<t+10 for m in rows) for t in range(0,60,10)])
for valid in [True,False]:
    a=[m['cycles'] for m in rows if bool(m['status']&4)==valid]
    if a: print('valid',valid,len(a),'processing min/median/max',min(a),st.median(a),max(a))
for path in sorted(base.glob('rgb-*.png')):
    m=by_id[int(path.stem.split('-')[1])]
    im=Image.open(path).convert('RGB')
    assert zlib.crc32(im.tobytes())==m['crc']
    hits=[(i%160,i//160) for i,(r,g,b) in enumerate(im.getdata()) if 150<=r<=175 and 60<=g<=85 and 60<=b<=78]
    n=len(hits); assert m['hits']==n and bool(m['status']&4)==(n>=20)
    expected=[0]*6
    if n>=20:
        x,y=zip(*hits);expected=[sum(x)//n,sum(y)//n,min(x),min(y),max(x),max(y)]
    assert expected==[m[k] for k in ('x','y','x0','y0','x1','y1')]
    print('PASS',path.name,n,expected)
