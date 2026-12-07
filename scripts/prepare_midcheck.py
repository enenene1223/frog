from pathlib import Path
import re, html, json, shutil, hashlib
ROOT=Path(__file__).resolve().parents[1] if Path(__file__).parent.name=='scripts' else Path('D:/Develop_software/XilinxProjects/frog')
OUT=ROOT/'docs/midcheck'; OUT.mkdir(parents=True,exist_ok=True)
def esc(s): return html.escape(str(s))
def write(name,s): (OUT/name).write_text(s,encoding='utf-8')
from draw_midcheck_diagrams import generate
DIAGRAMS=generate()
# Native screenshots are snapshots: reject stale source/screenshot sets.
manifest=json.loads((OUT/'native/manifest.json').read_text(encoding='utf-8'))
for rel,digest in manifest['source_files'].items():
 assert hashlib.sha256((ROOT/rel).read_bytes().replace(b'\r\n',b'\n')).hexdigest()==digest, 'Source changed: recapture GUI screenshots: '+rel
for rel,digest in manifest['screenshots'].items():
 assert hashlib.sha256((OUT/rel).read_bytes()).hexdigest()==digest, 'Screenshot changed: '+rel
# Parse actual Vivado VCD, no behavioural replacement CPU.
vcd=ROOT/'build/midcheck/cpu_midcheck.vcd'
paths={}; widths={}; events={}; scope=[]; header=True;t=0
for line in vcd.read_text().splitlines():
 line=line.strip()
 if line.startswith('$scope'):scope.append(line.split()[2])
 elif line.startswith('$upscope'):scope.pop()
 elif line.startswith('$var'):
  a=line.split();path='.'.join(scope+[a[4]]);paths[path]=a[3];widths[path]=int(a[2]);events.setdefault(a[3],[])
 elif line.startswith('#'):t=int(line[1:])
 elif line and not line.startswith('$'):
  if line[0] in 'bB': value,key=line[1:].split()
  elif line[0] in '01xzXZ':value,key=line[0],line[1:]
  else:continue
  if key in events:events[key].append((t,value.lower()))
def seq(path):return events[paths[path]]
def value(path,t):
 a=seq(path);v='x'
 for at,b in a:
  if at>t:break
  v=b
 return int(v,2) if set(v)<=set('01') else None
P='tb_cpu.';D=P+'dut.dp.'
starts=[];old=None
for t,v in seq(P+'state'):
 n=int(v,2) if set(v)<=set('01') else None
 if n==1 and old!=1:starts.append((t,value(P+'pc',t)-4,value(P+'instr',t)))
 old=n
listing={int(a,16):(b,src) for a,b,src in (line.split(None,2) for line in (ROOT/'software/cpu_test.lst').read_text().splitlines())}
targets=[('ori',0,16,0x1000),('addi',4,8,0xffffffff),('add',12,10,6),('and',24,10,7),('or',36,10,0xff07),('xor',48,10,0),('andi',56,10,0x8000),('sll',68,10,112),('srl',80,10,1),('slt',100,10,1),('bne',132,None,None),('beq',136,None,None),('j',148,None,None),('sw',168,None,None),('lw',172,9,0x89abcdef),('lbu',180,9,0xef)]
rows=[];imgs=[]
signals=[('clk',P+'clk'),('PC',P+'pc'),('IR',P+'instr'),('state',P+'state'),('valid',P+'valid'),('ready',P+'ready'),('mem_write',P+'write_access'),('mem_addr',P+'address'),('mem_wdata',P+'wdata'),('mem_rdata',P+'rdata'),('A',D+'a'),('B',D+'b'),('ALUOut',D+'aluout'),('MDR',D+'mdr'),('regwrite',D+'regwrite'),('wa',D+'wa'),('wd',D+'wd')]
for num,(name,addr,reg,want) in enumerate(targets,1):
 idx=next(i for i,(_,a,_) in enumerate(starts) if a==addr)
 begin,_,instr=starts[idx];end=starts[idx+1][0];left=max(0,begin-15000);right=end
 times=sorted({t for _,p in signals for t,_ in seq(p) if begin<=t<end})
 writes=[(t,value(D+'wa',t),value(D+'wd',t)) for t in times if value(D+'regwrite',t)==1]
 if reg is not None:assert any(r==reg and v==want for t,r,v in writes),(name,writes)
 elif name=='sw':assert any(value(P+'valid',t)==1 and value(P+'ready',t)==1 and value(P+'write_access',t)==1 and value(P+'address',t)==0x1004 and value(P+'wdata',t)==0x89abcdef for t in times)
 else:
  expected={'bne':0x80,'beq':0x90,'j':0x9c}[name]
  assert value(P+'pc',end-1)==expected,(name,value(P+'pc',end-1))
 machine,asm=listing[addr];assert int(machine,16)==instr
 outcome=f'R{reg} ← 0x{want:08X}' if reg is not None else ('MEM[0x1004] ← 0x89ABCDEF' if name=='sw' else f'下一 PC = 0x{expected:08X}')
 fn=f'wave-{num:02d}-{name}.png'
 if not (OUT/fn).exists(): raise RuntimeError('Missing native Vivado GUI screenshot: '+fn)
 imgs.append((name,asm,outcome,fn));rows.append(f'| {name} | {addr:08X} | {machine} | {asm} | {outcome} | [原生截图]({fn}) |')
write('04-instruction-evidence.md','# 16 条指令验证对照\n\n实际 CPU 仿真：2026-12-06，PASS，287 cycles，2905 ns。波形图为 Vivado 2023.2 原生 GUI 截图，仅裁去窗口外围。完整窗口截图保留在 native/full/。所有表内写回/存储/跳转结果已由生成脚本断言核对。\n\n| 指令 | 指令地址 | 机器码 | 测试语句 | 已核对结果 | 波形 |\n| --- | --- | --- | --- | --- | --- |\n'+'\n'.join(rows)+'\n\n完整测试还覆盖分支不成立、负偏移、SLT 正负边界、lbu 四个字节、零寄存器和等待握手，见 software/cpu_test.asm。\n\nPC 在取指完成时已加 4；图标题的指令地址由译码阶段 PC-4 得到。波形中 PC、IR 不应机械地认为始终属于同一地址。state 0/1 是取指/译码，9/11/4/6 分别为 R 型/立即数/lw/lbu 写回。\n')
parts=['<!doctype html><html lang="zh-CN"><meta charset="utf-8"><title>青蛙过河中检材料</title><style>body{font:16px "Microsoft YaHei",sans-serif;max-width:1400px;margin:30px auto;padding:0 20px;color:#142f46}img{width:100%;height:auto}section{break-before:page;margin:40px 0}p{line-height:1.8}.code-note{font-size:13px}table{border-collapse:collapse}td,th{padding:8px;border:1px solid #ccc}@page{size:A4 landscape;margin:12mm}@media print{body{margin:0}section{margin:0}img{max-height:75vh;object-fit:contain}}</style><h1>青蛙过河 · 中期检查材料</h1><p>处理器：32 位 MIPS 子集，32 个通用寄存器，非流水线多周期结构。支持 16 条指令。图 1 为总数据通路，图 1-1 至 1-7 为分类通路，图 2 为控制状态转换图。后附全部指令的功能仿真波形。</p><p>仿真环境：Vivado 2023.2。波形中的 state、wa 按十六进制显示；状态图编号使用十进制。游戏程序见 software/frog.asm、frog.mem、frog.lst；指令测试程序见 software/cpu_test.asm、cpu_test.mem、cpu_test.lst。</p>']
for fn,title in DIAGRAMS:parts.append(f'<section><h2>{title}</h2><img src="{fn}" alt="{title}"></section>')
for name,asm,outcome,fn in imgs:parts.append(f'<section><h2>{esc(name)}：{esc(asm)}</h2><p>{esc(outcome)}</p><img src="{fn}" alt="{esc(name)} 实际指令波形"></section>')
game=(ROOT/'software/frog.asm').read_text(encoding='utf-8')
game_list=(ROOT/'software/frog.lst').read_text(encoding='utf-8')
used=sorted({line.split(None,2)[2].split()[0] for line in game_list.splitlines()})
assert set(used)<=set(t[0] for t in targets)
# Full program text is delivered as actual source files, not pasted into the PDF.
parts.append('</html>');write('中检材料.html','\n'.join(parts))
print('PASS: generated 9 diagrams, 16 verified native Vivado screenshots, evidence table and HTML packet.')

# A separate drawing set omits the packet headings so each figure fills its page.
sheets=['<!doctype html><html lang="zh-CN"><meta charset="utf-8"><title>数据通路与状态图</title><style>@page{size:A4 landscape;margin:6mm}body{margin:0}section{height:197mm;break-after:page}section:last-child{break-after:auto}img{display:block;width:100%;height:100%;object-fit:contain}</style>']
for fn,title in DIAGRAMS:sheets.append(f'<section><img src="{fn}" alt="{title}"></section>')
sheets.append('</html>');write('数据通路与状态图.html','\n'.join(sheets))
