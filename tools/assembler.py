#!/usr/bin/env python3
"""
assembler.py - Assembler for the 16-bit educational RISC CPU.

Usage:
    python tools/assembler.py programs/demo_program.asm programs/demo_program.mem
    python tools/assembler.py programs/demo_program.asm            # prints to screen

Syntax (one instruction per line, ';' starts a comment, 'label:' defines a label):
    ADD  rd, rs, rt        SUB / AND / OR / XOR same form
    NOT  rd, rs            SHL / SHR same form
    ADDI rd, rs, imm       imm in -32..31
    LD   rd, imm(rs)       rd = mem[rs + imm]
    ST   rd, imm(rs)       mem[rs + imm] = rd
    BEQ  rs, rt, target    target = label or signed offset (-32..31)
    BNE  rs, rt, target
    JMP  target            target = label or address 0..255
    HALT
    NOP                    encoded as 0x0000 (ADD R0, R0, R0)

Output is a $readmemh-compatible file: one 4-digit hex word per line followed
by a // comment with the original source.
"""
import re
import sys

OPCODES = {
    "ADD": 0x0, "SUB": 0x1, "AND": 0x2, "OR": 0x3,
    "XOR": 0x4, "NOT": 0x5, "SHL": 0x6, "SHR": 0x7,
    "ADDI": 0x8, "LD": 0x9, "ST": 0xA, "BEQ": 0xB,
    "BNE": 0xC, "JMP": 0xD, "HALT": 0xE,
}
R3 = {"ADD", "SUB", "AND", "OR", "XOR"}
R2 = {"NOT", "SHL", "SHR"}


class AsmError(Exception):
    pass


def reg(tok):
    m = re.fullmatch(r"[Rr]([0-7])", tok.strip())
    if not m:
        raise AsmError(f"bad register '{tok}' (use R0..R7)")
    return int(m.group(1))


def num(tok):
    tok = tok.strip()
    try:
        return int(tok, 0)
    except ValueError:
        raise AsmError(f"bad number '{tok}'")


def imm6(value):
    if not -32 <= value <= 31:
        raise AsmError(f"immediate/offset {value} out of range -32..31")
    return value & 0x3F


def parse(lines):
    """First pass: strip comments, collect labels -> list of (addr, mnemonic, args, src)."""
    labels, items, addr = {}, [], 0
    for lineno, raw in enumerate(lines, 1):
        text = raw.split(";", 1)[0].strip()
        while True:
            m = re.match(r"([A-Za-z_]\w*)\s*:\s*(.*)", text)
            if not m:
                break
            name = m.group(1)
            if name in labels:
                raise AsmError(f"line {lineno}: duplicate label '{name}'")
            labels[name] = addr
            text = m.group(2).strip()
        if not text:
            continue
        parts = text.split(None, 1)
        mnem = parts[0].upper()
        args = [a.strip() for a in parts[1].split(",")] if len(parts) > 1 else []
        items.append((addr, mnem, args, text, lineno))
        addr += 1
    if addr > 256:
        raise AsmError("program longer than 256 instructions")
    return labels, items


def encode(addr, mnem, args, labels):
    def need(n):
        if len(args) != n:
            raise AsmError(f"{mnem} expects {n} operand(s), got {len(args)}")

    if mnem == "NOP":
        need(0)
        return 0x0000
    if mnem not in OPCODES:
        raise AsmError(f"unknown instruction '{mnem}'")
    op = OPCODES[mnem] << 12

    if mnem in R3:
        need(3)
        return op | reg(args[0]) << 9 | reg(args[1]) << 6 | reg(args[2]) << 3
    if mnem in R2:
        need(2)
        return op | reg(args[0]) << 9 | reg(args[1]) << 6
    if mnem == "ADDI":
        need(3)
        return op | reg(args[0]) << 9 | reg(args[1]) << 6 | imm6(num(args[2]))
    if mnem in ("LD", "ST"):
        need(2)
        m = re.fullmatch(r"\s*(-?\w*)\s*\(\s*([Rr][0-7])\s*\)\s*", args[1])
        if not m:
            raise AsmError(f"{mnem} expects 'rd, imm(rs)'")
        off = num(m.group(1)) if m.group(1) else 0
        return op | reg(args[0]) << 9 | reg(m.group(2)) << 6 | imm6(off)
    if mnem in ("BEQ", "BNE"):
        need(3)
        tgt = args[2]
        offset = labels[tgt] - (addr + 1) if tgt in labels else num(tgt)
        return op | reg(args[0]) << 9 | reg(args[1]) << 6 | imm6(offset)
    if mnem == "JMP":
        need(1)
        tgt = labels[args[0]] if args[0] in labels else num(args[0])
        if not 0 <= tgt <= 255:
            raise AsmError(f"jump target {tgt} out of range 0..255")
        return op | tgt
    if mnem == "HALT":
        need(0)
        return op
    raise AsmError(f"unhandled '{mnem}'")


def assemble(text):
    labels, items = parse(text.splitlines())
    out = []
    for addr, mnem, args, src, lineno in items:
        try:
            word = encode(addr, mnem, args, labels)
        except AsmError as e:
            raise AsmError(f"line {lineno}: {e}") from None
        out.append((addr, word, src))
    return out


def to_mem(words):
    return "".join(f"{w:04X}  // {a:3d}: {s}\n" for a, w, s in words)


def main():
    if len(sys.argv) not in (2, 3):
        print(__doc__)
        sys.exit(1)
    with open(sys.argv[1]) as f:
        try:
            words = assemble(f.read())
        except AsmError as e:
            sys.exit(f"assembler error: {e}")
    mem = to_mem(words)
    if len(sys.argv) == 3:
        with open(sys.argv[2], "w") as f:
            f.write(mem)
        print(f"wrote {len(words)} instructions to {sys.argv[2]}")
    else:
        sys.stdout.write(mem)


if __name__ == "__main__":
    main()
