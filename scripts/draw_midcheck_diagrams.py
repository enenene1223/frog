from pathlib import Path
from html import escape
import xml.etree.ElementTree as ET

ROOT=Path(__file__).resolve().parents[1] if Path(__file__).parent.name=='scripts' else Path('D:/Develop_software/XilinxProjects/frog')
OUT=ROOT/'docs/midcheck'
INK='#263238'; RED='#ad2929'; BLUE='#245c91'; GREY='#c7cdd2'
KINDS=[
 ('01-total-datapath.svg','图 1  多周期 CPU 数据通路','total',''),
 ('02a-rtype.svg','图 1-1  寄存器运算：add、and、or、xor、slt','r','0 → 1 → 8 → 9 → 0'),
 ('02b-shift.svg','图 1-2  移位：sll、srl','shift','0 → 1 → 8 → 9 → 0'),
 ('02c-immediate.svg','图 1-3  立即数运算：addi、andi、ori','imm','0 → 1 → 10 → 11 → 0'),
 ('02d-load.svg','图 1-4  读存储器：lw、lbu','load','lw：0 → 1 → 2 → 3 → 4 → 0；lbu：0 → 1 → 2 → 5 → 6 → 0'),
 ('02e-store.svg','图 1-5  写存储器：sw','store','0 → 1 → 2 → 7 → 0'),
 ('02f-branch.svg','图 1-6  条件分支：beq、bne','branch','0 → 1 → 12 → 0'),
 ('02g-jump.svg','图 1-7  跳转：j','jump','0 → 1 → 13 → 0')]

def txt(x,y,s,size=18,anchor='start',color=INK):
 return f'<text x="{x}" y="{y}" font-size="{size}" text-anchor="{anchor}" fill="{color}">{escape(s)}</text>'

class Drawing:
 def __init__(self,w,h,title):
  self.w=w;self.h=h;self.items=[];self.items.append(txt(35,43,title,27))
 def line(self,points,c=INK,dash=False,arrow=True):
  ps=' '.join(f'{x},{y}' for x,y in points)
  self.items.append(f'<polyline points="{ps}" fill="none" stroke="white" stroke-width="6"/>')
  self.items.append(f'<polyline points="{ps}" fill="none" stroke="{c}" stroke-width="1.8"'+(' stroke-dasharray="7 5"' if dash else '')+(f' marker-end="url(#{c[1:]})"' if arrow else '')+'/>')
 def box(self,x,y,w,h,lines,c=INK,shape='rect'):
  if shape=='mux':
   self.items.append(f'<polygon points="{x},{y} {x+w},{y+18} {x+w},{y+h-18} {x},{y+h}" fill="white" stroke="{c}" stroke-width="1.8"/>')
  elif shape=='alu':
   self.items.append(f'<polygon points="{x},{y} {x+w},{y+55} {x+w},{y+h-55} {x},{y+h} {x},{y+h*.62} {x+22},{y+h*.5} {x},{y+h*.38}" fill="white" stroke="{c}" stroke-width="1.8"/>')
  else:self.items.append(f'<rect x="{x}" y="{y}" width="{w}" height="{h}" fill="white" stroke="{c}" stroke-width="1.8"/>')
  for i,s in enumerate(lines):self.items.append(txt(x+w/2,y+h/2-(len(lines)-1)*12+i*24+6,s,17,'middle',c))
 def save(self,name):
  defs=''.join(f'<marker id="{c[1:]}" markerWidth="7" markerHeight="7" refX="6" refY="3.5" orient="auto"><path d="M0,0 L7,3.5 L0,7" fill="{c}"/></marker>' for c in [INK,RED,BLUE,GREY])
  s=f'<svg xmlns="http://www.w3.org/2000/svg" width="{self.w}" height="{self.h}" viewBox="0 0 {self.w} {self.h}"><defs>{defs}</defs><rect width="100%" height="100%" fill="white"/><g font-family="Microsoft YaHei,Arial,sans-serif">'+''.join(self.items)+'</g></svg>'
  ET.fromstring(s);(OUT/name).write_text(s,encoding='utf-8')

def datapath(name,title,kind,states):
 d=Drawing(1800,1190,title)
 def color(groups):
  if kind=='total':return INK
  if kind in groups:return RED
  if 'fetch' in groups or 'decode' in groups:return BLUE
  return GREY
 def wire(points,groups):d.line(points,color(groups),color(groups)==GREY)
 def box(x,y,w,h,lines,groups,shape='rect'):d.box(x,y,w,h,lines,color(groups),shape)
 def label(x,y,s,groups,size=16):d.items.append(txt(x,y,s,size,color=color(groups)))
 def port(x,y,s,groups,length=65):
  label(x,y-9,s,groups,15);wire([(x,y),(x+length,y)],groups)
 if states:d.items.append(txt(35,78,'状态序列：'+states+'（无等待）',18))
 else:d.items.append(txt(35,78,'数据宽度 32 位；寄存器编号 5 位。控制信号从选择器下方接入。',18))
 # Storage, instruction/data registers, and PC selection.
 wire([(1565,240),(1715,240),(1715,105),(105,105),(105,140)],['fetch','branch','jump'])
 box(60,140,90,70,['PC','en: pcen'],['fetch','branch','jump'])
 wire([(150,175),(190,175),(190,150),(230,150)],['fetch'])
 box(230,120,65,150,['IorD'],['fetch','load','store'],'mux')
 label(208,143,'0',['fetch'],14);label(208,232,'1',['load','store'],14)
 port(155,240,'ALUOut',['load','store'],75)
 wire([(295,195),(370,195)],['fetch','load','store'])
 label(305,181,'addr',['fetch','load','store'])
 box(370,120,200,190,['ROM / RAM','统一读写接口','valid / ready'],['fetch','load','store'])
 port(305,275,'B',['store'],65)
 label(375,295,'wdata',['store'],14)
 wire([(570,190),(610,190),(610,150),(650,150)],['fetch'])
 wire([(610,190),(610,290),(650,290)],['load'])
 d.items.append(f'<circle cx="610" cy="190" r="3" fill="{color(["fetch","load"])}"/>')
 box(650,120,100,60,['IR'],['fetch'])
 wire([(750,150),(815,150)],['fetch']);label(765,138,'IR',['fetch'])
 box(650,260,100,60,['MDR'],['load'])
 wire([(750,290),(815,290)],['load']);label(765,315,'MDR',['load'])
 label(650,215,'IRWrite = ready（FETCH）',['fetch'],14)
 label(650,345,'MDRWrite = ready（读数据）',['load'],14)
 wire([(262,305),(262,270)],['fetch','load','store']);label(210,330,'iord',['fetch','load','store'])
 # Separate branch adder and jump concatenation.
 box(870,240,160,60,['sext(imm) << 2'],['branch'])
 port(800,270,'sext',['branch'],70)
 box(1120,190,235,85,['分支加法器','PC + offset×4'],['branch'])
 port(1050,215,'PC',['branch'],70)
 wire([(1030,270),(1080,270),(1080,250),(1120,250)],['branch'])
 box(1120,320,235,65,['拼接跳转地址','{PC[31:28], IR[25:0], 00}'],['jump'])
 box(1500,130,65,220,['PC','Source'],['fetch','branch','jump'],'mux')
 port(1380,160,'aluresult',['fetch'],120)
 wire([(1355,230),(1420,230),(1420,240),(1500,240)],['branch'])
 wire([(1355,352),(1450,352),(1450,320),(1500,320)],['jump'])
 for y,s,g in [(160,'00',['fetch']),(240,'01',['branch']),(320,'10',['jump'])]:label(1475,y-5,s,g,13)
 wire([(1535,395),(1535,350)],['fetch','branch','jump']);label(1490,418,'pcsource',['fetch','branch','jump'])
 label(1450,94,'nextpc',['fetch','branch','jump'])
 # Sign/zero extension is explicit; same-name ports below refer to these nets.
 port(580,410,'IR[15:0]',['imm','load','store','branch'],70)
 box(650,370,170,100,['立即数扩展','sext / zext'],['imm','load','store','branch'])
 wire([(820,395),(885,395)],['imm','load','store','branch']);label(829,383,'sext',['imm','load','store','branch'])
 wire([(820,445),(885,445)],['imm']);label(829,434,'zext',['imm'])
 # Register file and operand buffers.
 box(100,480,240,210,['寄存器堆','32 × 32','两读、一写'],['r','shift','imm','load','store','branch'])
 port(35,520,'IR.rs',['decode'],65);port(35,560,'IR.rt',['decode'],65)
 label(104,515,'ra1',['decode'],13);label(104,555,'ra2',['decode'],13);label(104,615,'wa',['r','shift','imm','load'],13)
 wire([(340,520),(430,520)],['decode','r','imm','load','store','branch'])
 wire([(340,650),(430,650)],['decode','r','shift','store','branch'])
 label(350,507,'rd1',['decode']);label(350,638,'rd2',['decode'])
 box(430,490,110,60,['A'],['decode','r','imm','load','store','branch'])
 box(430,620,110,60,['B'],['decode','r','shift','store','branch'])
 label(365,705,'A、B：DECODE 拍锁存',['decode'],14)
 # Main ALU multiplexers.
 box(650,500,65,120,['ALU','SrcA'],['fetch','r','imm','load','store','branch'],'mux')
 port(585,515,'PC',['fetch'],65);label(625,505,'00',['fetch'],12)
 wire([(540,520),(590,520),(590,590),(650,590)],['r','imm','load','store','branch']);label(625,580,'01',['r','imm','load','store','branch'],12)
 box(770,600,65,180,['ALU','SrcB'],['fetch','r','imm','load','store','branch'],'mux')
 wire([(540,650),(600,650),(600,630),(770,630)],['r','branch'])
 port(700,670,'4',['fetch'],70);port(700,710,'sext',['imm','load','store'],70);port(700,750,'zext',['imm'],70)
 for y,s,g in [(630,'00',['r','branch']),(670,'01',['fetch']),(710,'10',['imm','load','store']),(750,'11',['imm'])]:label(746,y-5,s,g,12)
 box(940,500,190,240,['ALU','算术 / 逻辑','signed slt'],['fetch','r','imm','load','store','branch'],'alu')
 wire([(715,560),(940,560)],['fetch','r','imm','load','store','branch'])
 wire([(835,690),(940,690)],['fetch','r','imm','load','store','branch'])
 wire([(683,647),(683,620)],['fetch','r','imm','load','store','branch']);label(600,675,'alusrca',['fetch','r','imm','load','store','branch'],14)
 wire([(802,802),(802,780)],['fetch','r','imm','load','store','branch']);label(768,827,'alusrcb',['fetch','r','imm','load','store','branch'],14)
 # ALU operation decoding, including logical-immediate override.
 box(940,400,220,70,['ALU 控制','funct / 立即数逻辑'],['fetch','r','imm','load','store','branch'])
 port(900,420,'IR',['r','imm'],40)
 port(900,455,'aluop',['fetch','r','imm','load','store','branch'],40)
 wire([(1050,470),(1050,500)],['fetch','r','imm','load','store','branch'])
 label(1058,485,'alucont',['fetch','r','imm','load','store','branch'],14)
 # Result selection includes a separate shifter.
 box(960,850,210,90,['移位器','B << / >> shamt'],['shift'])
 port(895,875,'B',['shift'],65);port(860,920,'IR.shamt',['shift'],100)
 box(1270,590,65,160,['结果','选择'],['r','shift','imm','load','store'],'mux')
 wire([(1130,620),(1270,620)],['r','imm','load','store'])
 label(1150,605,'aluresult',['fetch','r','imm','load','store'])
 wire([(1170,895),(1225,895),(1225,720),(1270,720)],['shift'])
 label(1248,615,'0',['r','imm','load','store'],12);label(1248,715,'1',['shift'],12)
 wire([(1305,795),(1305,750)],['r','shift','imm','load','store']);label(1255,820,'is_shift',['r','shift','imm','load','store'],14)
 wire([(1335,670),(1420,670)],['r','shift','imm','load','store'])
 box(1420,640,150,70,['ALUOut'],['r','shift','imm','load','store'])
 label(1430,738,'en: aluout_en',['r','shift','imm','load','store'],14)
 wire([(1570,675),(1640,675)],['r','shift','imm','load','store']);label(1580,657,'ALUOut',['r','shift','imm','load','store'])
 # ALU compare flag and PC enable; ordinary pcwrite and branch qualification are explicit.
 box(1190,450,310,80,['PC 写使能','pcwrite | pcwritecond & 条件'],['fetch','branch','jump'])
 wire([(1130,560),(1160,560),(1160,480),(1190,480)],['branch']);label(1140,545,'zero',['branch'],14)
 wire([(1500,490),(1570,490)],['fetch','branch','jump']);label(1510,475,'pcen',['fetch','branch','jump'])
 label(1200,552,'条件：beq 用 zero；bne 用 !zero',['branch'],14)
 # Register write address mux, with named IR field inputs.
 box(430,820,65,130,['Reg','Dst'],['r','shift','imm','load'],'mux')
 port(355,850,'IR.rt',['imm','load'],75);port(355,920,'IR.rd',['r','shift'],75)
 label(407,843,'00',['imm','load'],12);label(407,913,'01',['r','shift'],12)
 wire([(495,885),(565,885),(565,1040),(80,1040),(80,620),(100,620)],['r','shift','imm','load'])
 label(507,871,'wa',['r','shift','imm','load']);wire([(462,970),(462,950)],['r','shift','imm','load']);label(440,990,'regdst',['r','shift','imm','load'],14)
 # Load formatting explicitly selects all four byte lanes and zero-extends lbu.
 box(1110,950,250,85,['读数据选择','lw: MDR','lbu: byte → 零扩展'],['load'])
 port(1030,980,'MDR',['load'],80)
 port(940,1020,'ALUOut[1:0]',['load'],170)
 wire([(1360,990),(1410,990),(1410,960),(1470,960)],['load'])
 box(1470,840,65,150,['Mem','toReg'],['r','shift','imm','load'],'mux')
 wire([(1570,675),(1600,675),(1600,795),(1400,795),(1400,870),(1470,870)],['r','shift','imm'])
 label(1444,862,'00',['r','shift','imm'],12);label(1444,952,'01',['load'],12)
 wire([(1535,915),(1690,915),(1690,1080),(200,1080),(200,690)],['r','shift','imm','load'])
 label(1570,900,'wd',['r','shift','imm','load']);label(204,718,'写数据',['r','shift','imm','load'],14)
 wire([(1502,1010),(1502,990)],['r','shift','imm','load']);label(1450,1035,'memtoreg',['r','shift','imm','load'],14)
 # Short wiring notes are part of a schematic, not a prose explanation.
 if kind=='total':
  foot=['同名端口为同一网络；交叉无实心节点不相连。图中给出有效数据与选择控制，未逐根展开控制器连线。',
        'IR / MDR 分别在取指 / 数据读握手成功时锁存；A / B 在译码拍锁存。寄存器写入由 regwrite 控制。']
 else:
  foot=['红线：本类执行 / 写回通路；蓝线：公共取指 / 译码；灰虚线：本类未使用。不同颜色不表示同一拍同时导通。',
        '同名端口为同一网络。ready=0 延长取指或访存；PC 在取指完成时已加 4。']
 d.items.extend(txt(35,1130+i*27,s,16) for i,s in enumerate(foot))
 d.save(name)

def controller():
 d=Drawing(1800,1230,'图 2  多周期控制器状态转换图')
 pos={0:(900,145),1:(900,335),8:(150,545),10:(420,545),2:(690,545),12:(1230,545),13:(1530,545),9:(150,780),11:(420,780),3:(690,780),5:(960,780),7:(1230,780),4:(690,1000),6:(960,1000)}
 names={0:('FETCH','取指'),1:('DECODE','锁存 A、B'),2:('MEMADR','计算有效地址'),3:('LWREAD','读字 / 锁存 MDR'),4:('LWWRITE','写回 rt'),5:('LBUREAD','读字 / 锁存 MDR'),6:('LBUWR','选字节并写回 rt'),7:('SWWRITE','写 RAM / I/O'),8:('RTYPEEX','运算 / 移位'),9:('RTYPEWR','写回 rd'),10:('IMMEX','立即数运算'),11:('IMMWR','写回 rt'),12:('BEQEX','比较 / 条件写 PC'),13:('JEX','拼接目标写 PC')}
 R=65
 # Return bus, always outside state circles.
 d.line([(1730,1120),(50,1120),(50,145),(835,145)])
 d.items.append(txt(75,1103,'返回 FETCH',17))
 for n in [9,11,4,6,7]:
  x,y=pos[n];d.line([(x,y+R),(x,1120)])
 for n,xrail in [(12,1400),(13,1730)]:
  x,y=pos[n];d.line([(x+R,y),(xrail,y),(xrail,1120)])
 d.line([(900,210),(900,270)])
 d.items.append(txt(920,245,'ready=1',17))
 d.line([(900,400),(900,440)],arrow=False)
 d.line([(150,440),(1530,440)],arrow=False)
 for n,label in [(8,'R 型'),(10,'addi / andi / ori'),(2,'lw / lbu / sw'),(12,'beq / bne'),(13,'j')]:
  x,y=pos[n];d.line([(x,440),(x,y-R)]);d.items.append(txt(x,466,label,15,'middle'))
 for a,b,label in [(8,9,''),(10,11,''),(2,3,'lw'),(3,4,'ready=1'),(5,6,'ready=1')]:
  x,y=pos[a];u,v=pos[b];d.line([(x,y+R),(u,v-R)]);d.items.append(txt(x+15,(y+v)/2,label,16))
 d.line([(755,545),(960,545),(960,715)]);d.items.append(txt(855,535,'lbu',17))
 d.line([(730,598),(730,655),(1230,655),(1230,715)]);d.items.append(txt(1140,644,'sw',17))
 for x in [150,420,690,900,1230,1530]:
  d.items.append(f'<circle cx="{x}" cy="440" r="3" fill="{INK}"/>')
 for x in [150,420,690,960,1230,1400,1730]:
  d.items.append(f'<circle cx="{x}" cy="1120" r="3" fill="{INK}"/>')
 for n,(x,y) in pos.items():
  d.items.append(f'<circle cx="{x}" cy="{y}" r="65" fill="white" stroke="{INK}" stroke-width="1.8"/>')
  a,b=names[n];d.items.append(txt(x,y-12,f'{n}  {a}',17,'middle'));d.items.append(txt(x,y+17,b,16,'middle'))
 # Self loops at every waiting state.
 for n in [0,3,5,7]:
  x,y=pos[n]
  d.items.append(f'<path d="M{x+46},{y-46} C{x+160},{y-135} {x+160},{y+135} {x+46},{y+46}" fill="none" stroke="{INK}" stroke-width="1.8" marker-end="url({INK})"/>'.replace('url(#263238)','url(#263238)'))
  d.items.append(txt(x+115,y-7,'ready=0',15))
 d.line([(900,65),(900,80)]);d.items.append(txt(820,70,'reset',18))
 d.items.append(txt(1260,1000,'SWWRITE → FETCH：ready=1',17))
 d.items.append(txt(75,1180,'reset 优先返回 0；reset=0 且 fault=1 时保持状态。其余转移在时钟上升沿发生。',18))
 d.items.append(txt(75,1208,'状态编号与 controller.v 一致；故障由 cpu.v 置 fault，本实现没有独立 STOP 状态。',17))
 d.save('03-controller-states.svg')

def generate():
 OUT.mkdir(parents=True,exist_ok=True)
 for args in KINDS:datapath(*args)
 controller()
 return [(name,title) for name,title,_,_ in KINDS]+[('03-controller-states.svg','图 2  控制状态转换图')]

if __name__=='__main__':
 generate();print('Generated 8 datapath diagrams and one controller diagram.')
