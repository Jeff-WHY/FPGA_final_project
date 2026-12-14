"""Check saved HWH against this design and optionally compare a fresh HWH."""
from pathlib import Path
from xml.etree import ElementTree as ET
import sys

root = Path(__file__).resolve().parents[2]
vivado = root / 'tracker_optimization/vivado'
hwh = vivado / 'build_counter/tracker.gen/sources_1/bd/system/hw_handoff/system.hwh'
design = ET.parse(hwh).getroot()
if len(sys.argv)>1:
    fresh = ET.parse(sys.argv[1]).getroot()
    for doc in (design, fresh):
        doc.attrib.pop('TIMESTAMP', None)
    assert ET.tostring(design)==ET.tostring(fresh), 'Handoff differs'
    print('PASS HWH matches fresh build after removing timestamp')
mods = {m.get('INSTANCE'): m for m in design.findall('.//MODULE')}
def params(ip):
    return {e.get('NAME'): e.get('VALUE') for e in mods[ip].findall('./PARAMETERS/PARAMETER')}
for ip, expected in {
    'ps':dict(PCW_USE_S_AXI_HP0=1,PCW_S_AXI_HP0_DATA_WIDTH=64,PCW_FPGA0_PERIPHERAL_FREQMHZ=100),
    'rst':dict(C_EXT_RESET_HIGH=0),
    'dma':dict(C_INCLUDE_SG=0,C_INCLUDE_S2MM=0,C_INCLUDE_MM2S=1,C_SG_LENGTH_WIDTH=23,C_M_AXIS_MM2S_TDATA_WIDTH=32),
    'fifo':dict(C_FIFO_DEPTH=1024,C_FIFO_MEMORY_TYPE='block')}.items():
    for k,v in expected.items():
        assert params(ip)[k]==str(v), (ip,k)
    print('PASS',ip,expected)
for master,slave,base,high in [('ps','dma',0x40400000,0x4040ffff),('ps','tracker_0',0x43c00000,0x43c00fff),('dma','ps',0,0x1fffffff)]:
    seg=mods[master].find(f".//MEMRANGE[@INSTANCE='{slave}']")
    assert int(seg.get('BASEVALUE'),0)==base and int(seg.get('HIGHVALUE'),0)==high
    print('PASS',master,slave,hex(base),hex(high))
def bus(ip,port):
    return mods[ip].find(f".//BUSINTERFACE[@NAME='{port}']").attrib['BUSNAME']
assert bus('dma','M_AXIS_MM2S')==bus('fifo','S_AXIS')
assert bus('fifo','M_AXIS')==bus('tracker_0','s_axis')
print('PASS DMA -> FIFO -> tracker stream connections')
preset=ET.parse(vivado/'board/pynq-z2/1.0/preset.xml')
for i in range(4):
    k='PCW_UIPARAM_DDR_DQS_TO_CLK_DELAY_'+str(i)
    assert preset.find(f".//user_parameter[@name='CONFIG.{k}']").get('value')==params('ps')[k]
    print('WARN TUL preset matches HWH',k,params('ps')[k])
