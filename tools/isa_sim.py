#!/usr/bin/env python3
"""
isa_sim.py - Instruction-level reference model ("golden model") of the CPU.

It executes a .mem file exactly the way the RTL should, and prints a trace and
the final register / memory state. Use it to work out the expected values for
a testbench, and to compare against the Verilog simulation log.

Usage:
    python tools/isa_sim.py programs/demo_program.mem
"""
import re
import sys

NAMES = ["ADD", "SUB", "AND", "OR", "XOR", "NOT", "SHL", "SHR",
         "ADDI", "LD", "ST", "BEQ", "BNE", "JMP", "HALT", "RSVD"]
M16 = 0xFFFF


def sext6(v):
    return v - 64 if v & 0x20 else v


def load_mem(path):
    words = []
    with open(path) as f:
        for line in f:
            line = line.split("//", 1)[0].strip()
            if line:
                words.extend(int(tok, 16) for tok in line.split())
    return words + [0] * (256 - len(words))


def alu(ctrl, a, b):
    return [
        (a + b) & M16, (a - b) & M16, a & b, a | b, a ^ b,
        (~a) & M16, (a << 1) & M16, a >> 1,
    ][ctrl]


def run(imem, max_cycles=1000, trace=True):
    R = [0] * 8
    D = [0] * 256
    pc, cycles = 0, 0
    while cycles < max_cycles:
        ins = imem[pc]
        op, rd, rs, rt = ins >> 12, (ins >> 9) & 7, (ins >> 6) & 7, (ins >> 3) & 7
        imm = sext6(ins & 0x3F)
        nxt = (pc + 1) & 0xFF
        note = ""
        if op <= 7:
            val = alu(op, R[rs], R[rt])
            if rd:
                R[rd] = val
            note = f"R{rd} <= {val:#06x} ({val})"
        elif op == 8:
            val = (R[rs] + imm) & M16
            if rd:
                R[rd] = val
            note = f"R{rd} <= {val:#06x} ({val})"
        elif op == 9:
            addr = (R[rs] + imm) & 0xFF
            if rd:
                R[rd] = D[addr]
            note = f"R{rd} <= mem[{addr}] = {D[addr]}"
        elif op == 10:
            addr = (R[rs] + imm) & 0xFF
            D[addr] = R[rd]
            note = f"mem[{addr}] <= {R[rd]}"
        elif op in (11, 12):
            # branch: rs field = [11:9] (rd position), rt field = [8:6]
            eq = R[rd] == R[rs]
            if (op == 11 and eq) or (op == 12 and not eq):
                nxt = (pc + 1 + imm) & 0xFF
                note = f"branch taken -> {nxt}"
            else:
                note = "branch not taken"
        elif op == 13:
            nxt = ins & 0xFF
            note = f"jump -> {nxt}"
        elif op == 14:
            if trace:
                print(f"cycle {cycles:3d}  PC={pc:3d}  {ins:04X}  HALT")
            return R, D, pc, cycles + 1
        if trace:
            print(f"cycle {cycles:3d}  PC={pc:3d}  {ins:04X}  {NAMES[op]:5s} {note}")
        pc = nxt
        cycles += 1
    raise RuntimeError("program did not HALT")


def main():
    if len(sys.argv) != 2:
        print(__doc__)
        sys.exit(1)
    R, D, pc, cycles = run(load_mem(sys.argv[1]))
    print(f"\nHALT at PC={pc} after {cycles} instructions")
    for i in range(8):
        print(f"  R{i} = {R[i]:#06x} ({R[i]})")
    used = [(a, v) for a, v in enumerate(D) if v]
    for a, v in used:
        print(f"  mem[{a}] = {v:#06x} ({v})")


if __name__ == "__main__":
    main()
