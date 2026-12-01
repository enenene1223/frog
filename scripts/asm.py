"""Minimal two-pass assembler for the 16-instruction Weihai MIPS subset.

Usage: python scripts/asm.py <input.asm> <output.mem>
Real instructions only (no pseudoinstructions), matching 开发须知 v1 第五节.
"""
import re
import sys

regs = {'$zero': 0, '$at': 1, '$v0': 2, '$v1': 3, '$a0': 4, '$a1': 5, '$a2': 6, '$a3': 7,
        '$t0': 8, '$t1': 9, '$t2': 10, '$t3': 11, '$t4': 12, '$t5': 13, '$t6': 14, '$t7': 15,
        '$s0': 16, '$s1': 17, '$s2': 18, '$s3': 19, '$s4': 20, '$s5': 21, '$s6': 22, '$s7': 23,
        '$t8': 24, '$t9': 25, '$k0': 26, '$k1': 27, '$gp': 28, '$sp': 29, '$fp': 30, '$ra': 31}

for _i in range(32):
    regs['$%d' % _i] = _i

R_FUNCT = {'add': 0x20, 'and': 0x24, 'or': 0x25, 'xor': 0x26, 'slt': 0x2a}
R_SPECIAL = {'sll': 0x00, 'srl': 0x02}
I_OPCODE = {'addi': 0x08, 'andi': 0x0c, 'ori': 0x0d,
            'beq': 0x04, 'bne': 0x05, 'lw': 0x23, 'lbu': 0x24, 'sw': 0x2b}


def parse_val(s):
    s = s.strip()
    if s.lower().startswith('0x') or s.lower().startswith('-0x'):
        return int(s, 16) if s.startswith(('0x', '-0x', '0X', '-0X')) else int(s.replace('0x', ''), 16)
    return int(s, 0)


def strip_comment(raw):
    return raw.split('#')[0].strip()


def main():
    src, dst = sys.argv[1], sys.argv[2]
    lines = []
    for raw in open(src, encoding='utf-8'):
        line = strip_comment(raw)
        if line:
            lines.append(line)

    # pass 1: labels
    labels = {}
    addr = 0
    for line in lines:
        m = re.match(r'^(\w+):', line)
        if m:
            labels[m.group(1)] = addr
            line = line[m.end():].strip()
            if not line:
                continue
        addr += 4

    # pass 2: encode
    out = []
    addr = 0
    for line in lines:
        m = re.match(r'^(\w+):', line)
        if m:
            line = line[m.end():].strip()
            if not line:
                continue
        parts = line.replace(',', ' ').split()
        op = parts[0]
        if op in R_FUNCT:
            rd, rs, rt = [regs[x] for x in parts[1:4]]
            enc = (rs << 21) | (rt << 16) | (rd << 11) | R_FUNCT[op]
        elif op in R_SPECIAL:
            rd, rt = regs[parts[1]], regs[parts[2]]
            shamt = parse_val(parts[3])
            enc = (rt << 16) | (rd << 11) | (shamt << 6) | R_SPECIAL[op]
        elif op in I_OPCODE:
            if op in ('beq', 'bne'):
                rs, rt = regs[parts[1]], regs[parts[2]]
                tgt = parts[3]
                if tgt in labels:
                    off = (labels[tgt] - (addr + 4)) >> 2
                else:
                    off = parse_val(tgt)
                enc = (I_OPCODE[op] << 26) | (rs << 21) | (rt << 16) | (off & 0xFFFF)
            elif op in ('lw', 'lbu', 'sw'):
                rt = regs[parts[1]]
                mm = re.match(r'^(-?\w+)\((\$\w+)\)$', parts[2])
                off = parse_val(mm.group(1))
                rs = regs[mm.group(2)]
                enc = (I_OPCODE[op] << 26) | (rs << 21) | (rt << 16) | (off & 0xFFFF)
            else:
                rt, rs = regs[parts[1]], regs[parts[2]]
                imm = parse_val(parts[3])
                enc = (I_OPCODE[op] << 26) | (rs << 21) | (rt << 16) | (imm & 0xFFFF)
        elif op == 'j':
            tgt = parse_val(parts[1]) if re.match(r'^\d+$', parts[1]) else labels[parts[1]]
            enc = (0x02 << 26) | ((tgt >> 2) & 0x3FFFFFF)
        else:
            raise SystemExit('unknown op %s at 0x%x: %s' % (op, addr, line))
        out.append(enc)
        addr += 4

    with open(dst, 'w') as f:
        for e in out:
            f.write('%08x\n' % e)
    print('assembled %d instructions -> %s' % (len(out), dst))


if __name__ == '__main__':
    main()
