"""Replay captured RGB through the AXI testbench without embedding images in RTL."""
import tempfile,subprocess
from pathlib import Path
from PIL import Image
out=Path(__file__).resolve().parent
root=out.parents[1]/'PYNQ_Z2_Tracker'
tb=(root/'sim/tb_axi.sv').read_text()
body=[]
with tempfile.TemporaryDirectory() as tmp:
    d=Path(tmp)
    for j,f in enumerate(sorted((out/'verified').glob('rgb-*.png'))):
        pixels=list(Image.open(f).getdata());assert len(pixels)==19200
        (d/f'input{j}.hex').write_text(''.join('%02x%02x%02x\n'%c for c in pixels))
        body.append(f'$readmemh("input{j}.hex",scene);')
        for k,lo,hi,margin in [(1,0x006437,0x5fd291,0x11a0d),(2,0x00a5c8,0x78cdff,0x18226)]:
            hits=[]
            for i,(r,g,b) in enumerate(pixels):
                green=r<=95 and 100<=g<=210 and 55<=b<=145 and g-r>=26 and g-b>=13
                blue=r<=120 and 165<=g<=205 and b>=200 and b-r>=130 and b-g>=38
                if (green if k==1 else blue):hits.append((i%160,i//160))
            n=len(hits);assert n>=20
            x,y=zip(*hits); c=sum(x)//n+(sum(y)//n)*256; box=int.from_bytes(bytes([min(x),min(y),max(x),max(y)]),'little')
            body.append(f'''sw={k};wr(12,20); wr({32+k*8},{lo});wr({36+k*8},{hi});wr({68+k*4},{margin});wr(0,1);
            s_axis_tvalid=1;
            for(i=0;i<19200;i++) begin
                s_axis_tdata=scene[i];s_axis_tlast=(i==19199);
                if(s_axis_tready!==1) $fatal(1,"Unexpected stall");tick();
            end
            s_axis_tvalid=0;s_axis_tlast=0;repeat(25) tick();
            rd(4,{k*80+6});rd(20,{n});rd(24,{c});rd(28,{box});rd('h40,19218);
            $display("PASS {f.name} preset={k} hits=%0d center=(%0d,%0d) box=(%0d,%0d)-(%0d,%0d)",dut.count,dut.cx,dut.cy,dut.x0,dut.y0,dut.x1,dut.y1);''')
    assert len(body)==12
    (d/'replay.sv').write_text(tb[:tb.index('        $readmemh')]+'''repeat(4) tick(); aresetn=1;tick();\n'''+ '\n'.join(body)+'''\n$display("REPLAY PASS");$finish;end endmodule\n''')
    for cmd in [['xvlog',root/'rtl/tracker.v',root/'rtl/tracker_axi.v'],['xvlog','-sv','replay.sv'],['xelab','tb_axi','-s','replay'],['xsim','replay','-runall']]:
        log=subprocess.check_output(cmd,cwd=d,text=True,stderr=subprocess.STDOUT); print(log)
    assert 'REPLAY PASS' in log
