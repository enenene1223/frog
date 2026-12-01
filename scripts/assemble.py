"""Encode the project's real MIPS instructions into a 1024-word ROM image."""
from pathlib import Path
import argparse
import re

REGISTERS = {"zero": 0, "at": 1, "v0": 2, "v1": 3, "gp": 28, "sp": 29, "fp": 30, "ra": 31}
REGISTERS.update({f"a{i}": 4+i for i in range(4)})
REGISTERS.update({f"t{i}": 8+i for i in range(8)})
REGISTERS.update({f"s{i}": 16+i for i in range(8)})
REGISTERS.update({"t8": 24, "t9": 25, "k0": 26, "k1": 27})
FUNCTIONS = {"add": 0x20, "and": 0x24, "or": 0x25, "xor": 0x26, "slt": 0x2A}
IMMEDIATES = {"addi": 8, "andi": 12, "ori": 13}
MEMORY_OPS = {"lbu": 0x24, "lw": 0x23, "sw": 0x2B}

def register(token):
    name = token.removeprefix("$")
    value = int(name) if name.isdecimal() else REGISTERS[name]
    if not 0 <= value < 32:
        raise ValueError("Register out of range")
    return value

def encode(text, pc, labels):
    parts = re.sub(r"[,()]", " ", text).split()
    op, args = parts[0], parts[1:]
    if op in FUNCTIONS:
        rd, rs, rt = map(register, args)
        return rs << 21 | rt << 16 | rd << 11 | FUNCTIONS[op]
    if op in ("sll", "srl"):
        rd, rt = map(register, args[:2])
        shift = int(args[2], 0)
        if not 0 <= shift < 32:
            raise ValueError("Shift out of range")
        return rt << 16 | rd << 11 | shift << 6 | (2 if op == "srl" else 0)
    if op in IMMEDIATES:
        rt, rs = map(register, args[:2])
        immediate = int(args[2], 0)
        low, high = (-32768, 32767) if op == "addi" else (0, 65535)
        if not low <= immediate <= high:
            raise ValueError("Immediate out of range")
        return IMMEDIATES[op] << 26 | rs << 21 | rt << 16 | (immediate & 65535)
    if op in MEMORY_OPS:
        rt = register(args[0])
        immediate = int(args[1], 0)
        rs = register(args[2])
        if not -32768 <= immediate <= 32767:
            raise ValueError("Offset out of range")
        return MEMORY_OPS[op] << 26 | rs << 21 | rt << 16 | (immediate & 65535)
    if op in ("beq", "bne"):
        rs, rt = map(register, args[:2])
        displacement = ((labels[args[2]] - (pc+4)) // 4
                        if args[2] in labels else int(args[2], 0))
        if not -32768 <= displacement <= 32767:
            raise ValueError("Branch out of range")
        return (4 if op == "beq" else 5) << 26 | rs << 21 | rt << 16 | (displacement & 65535)
    if op == "j":
        target = labels[args[0]]
        if target & 3 or (target >> 28) != ((pc+4) >> 28):
            raise ValueError("Jump out of range")
        return 2 << 26 | ((target >> 2) & 0x3FFFFFF)
    raise ValueError(f"Unsupported instruction {op}")

def assemble(source):
    labels, instructions = {}, []
    for line_number, raw in enumerate(source.read_text(encoding="utf-8-sig").splitlines(), 1):
        text = raw.split("#", 1)[0].strip()
        if not text:
            continue
        if ":" in text:
            label, text = text.split(":", 1)
            if label.strip() in labels:
                raise ValueError(f"Duplicate label {label}")
            labels[label.strip()] = len(instructions)*4
            text = text.strip()
        if text:
            instructions.append((line_number, text))
    if len(instructions) > 1024:
        raise ValueError("Program exceeds 4 KiB ROM")
    words = []
    listing = []
    for index, (number, text) in enumerate(instructions):
        try:
            word = encode(text, index*4, labels)
        except (ValueError, KeyError) as error:
            raise ValueError(f"{source.name}:{number}: {error}") from error
        words.append(word)
        listing.append(f"{index*4:08X}  {word:08X}  {text}")
    return words, listing

def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("source", nargs="?", default="software/frog.asm")
    parser.add_argument("--output", default="software/frog.mem")
    options = parser.parse_args()
    words, listing = assemble(Path(options.source))
    image = words + [0]*(1024-len(words))
    output = Path(options.output)
    output.write_text("".join(f"{word:08X}\n" for word in image), encoding="ascii")
    output.with_suffix(".lst").write_text("\n".join(listing)+"\n", encoding="utf-8")
    print(f"Assembled {len(words)} instructions into {output}")

if __name__ == "__main__":
    main()
