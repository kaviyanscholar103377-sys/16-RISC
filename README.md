# 16-bit RISC Processor (Verilog HDL)

A small, fully tested **16-bit single-cycle RISC CPU** written in Verilog and verified
by RTL simulation with **Icarus Verilog + GTKWave**. No FPGA board is needed.

| Item | Specification |
|---|---|
| Data / instruction width | 16 bits |
| Program counter | 8 bits (256 instruction words) |
| Register file | 8 × 16-bit, R0 hardwired to 0, 2 read ports + 1 write port |
| Instruction memory | 256 × 16, combinational read, loaded with `$readmemh` |
| Data memory | 256 × 16, combinational read, synchronous write |
| Execution model | Single-cycle (one instruction per clock) |
| Clock / reset | Rising edge, active-high synchronous reset |
| Instructions | 15 (ADD SUB AND OR XOR NOT SHL SHR ADDI LD ST BEQ BNE JMP HALT) |

## Architecture

![Datapath](docs/architecture.png)

```
PC → Instruction Memory → Decode + Control → Register File → ALU → Data Memory → Write-back
                                                                  ↘ Next-PC logic → PC
```

## Instruction set

### Formats

| Format | Bits |
|---|---|
| R-type | `[15:12] op · [11:9] rd · [8:6] rs · [5:3] rt · [2:0] unused` |
| I-type | `[15:12] op · [11:9] rd · [8:6] rs/base · [5:0] imm6` |
| Branch | `[15:12] op · [11:9] rs · [8:6] rt · [5:0] signed offset` |
| Jump | `[15:12] op · [11:0] target` (PC uses `target[7:0]`) |

`imm6` is sign-extended to 16 bits (range −32…31).

### Opcodes

| Opcode | Mnemonic | Operation |
|---|---|---|
| 0000 | ADD  | rd = rs + rt |
| 0001 | SUB  | rd = rs − rt |
| 0010 | AND  | rd = rs & rt |
| 0011 | OR   | rd = rs \| rt |
| 0100 | XOR  | rd = rs ^ rt |
| 0101 | NOT  | rd = ~rs |
| 0110 | SHL  | rd = rs << 1 |
| 0111 | SHR  | rd = rs >> 1 (logical) |
| 1000 | ADDI | rd = rs + sext(imm6) |
| 1001 | LD   | rd = mem[rs + sext(imm6)] |
| 1010 | ST   | mem[rs + sext(imm6)] = rd |
| 1011 | BEQ  | if rs == rt: PC = PC + 1 + sext(offset) |
| 1100 | BNE  | if rs != rt: PC = PC + 1 + sext(offset) |
| 1101 | JMP  | PC = target[7:0] |
| 1110 | HALT | freeze PC and architectural state |
| 1111 | —    | reserved, executes as NOP |

**Next-PC priority:** reset → HALT (hold) → taken branch → JMP → PC + 1.

## Repository layout

```
rtl/        alu, register_file, program_counter, instruction_memory,
            data_memory, control_unit, cpu_top
tb/         tb_alu, tb_register_file, tb_pc_memory, tb_cpu (demo + full test)
programs/   *.asm source programs and assembled *.mem files
tools/      assembler.py (asm → hex) and isa_sim.py (Python golden model)
docs/       architecture diagram, test results
sim/        generated .vvp / .vcd / .log files (git-ignored)
```

## How to simulate

### 1. Install the tools

| Tool | Purpose | Download |
|---|---|---|
| Icarus Verilog | compiler + simulator (`iverilog`, `vvp`) | https://steveicarus.github.io/iverilog/ (Windows installer: bleyer.org/icarus — tick *"Add to PATH"* and *GTKWave*) |
| GTKWave | waveform viewer | https://gtkwave.sourceforge.net/ |
| VS Code | editor (optional) | https://code.visualstudio.com/ |
| Python 3 | assembler / golden model (optional) | https://www.python.org/ |

Linux: `sudo apt install iverilog gtkwave` · macOS: `brew install icarus-verilog gtkwave`

Check: `iverilog -V` and `gtkwave --version`

### 2. Run the whole regression

```bash
./run_tests.sh        # Linux / macOS / Git Bash
run_tests.bat         # Windows (VS Code terminal or double-click)
```

Every testbench prints `PASS` / `FAIL` lines and ends with `ALL TESTS PASSED` or `TEST FAILED`.

### 3. Run a single testbench by hand

```bash
mkdir sim
iverilog -g2012 -o sim/tb_cpu.vvp rtl/*.v tb/tb_cpu.v
vvp sim/tb_cpu.vvp
gtkwave sim/tb_cpu.vcd
```

Full instruction test: add `-DFULL_TEST` to the `iverilog` command (waveform: `sim/tb_cpu_full.vcd`).
On Windows `cmd`, list the `rtl\*.v` files explicitly if the wildcard is not expanded.

### 4. Signals to add in GTKWave

`clk`, `reset`, `uut.pc`, `uut.instr`, `uut.opcode`, the control signals
(`uut.reg_write`, `uut.mem_write`, `uut.alu_src`, `uut.mem_to_reg`, `uut.branch_eq`,
`uut.branch_ne`, `uut.jump`, `uut.halt`), `uut.rd1`, `uut.rd2`, `uut.alu_result`,
`uut.alu_zero`, `uut.wb_data`, `uut.next_pc`, `uut.halted`.

### Online alternative (no install)

Paste `rtl/*.v` and a testbench into **[EDA Playground](https://www.edaplayground.com/)**,
choose *Icarus Verilog*, tick *Open EPWave after run*. Upload the `.mem` file too, and
use the plain file name as the program path.

## Writing your own program

```bash
python tools/assembler.py programs/my_prog.asm programs/my_prog.mem   # assemble
python tools/isa_sim.py   programs/my_prog.mem                        # expected results
```

Then point `PROGRAM_FILE` of `cpu_top` (in the testbench) at `programs/my_prog.mem`.

## Verification

| Testbench | What it proves |
|---|---|
| `tb_alu` | All 8 ALU operations with the guide's values (A=10, B=5), zero flag, wrap-around and shift corner cases |
| `tb_register_file` | Reset, write/read on both ports, simultaneous reads, R0 protection, write-enable, edge-triggered write |
| `tb_pc_memory` | PC reset, edge update, branch load, 8-bit wrap; instruction ROM contents; data RAM write/read/enable |
| `tb_cpu` (demo) | Guide's example program: ADDI, ADD, SUB, ST, LD, taken BEQ, HALT |
| `tb_cpu` (`-DFULL_TEST`) | Every instruction: all ALU ops, negative immediates, LD/ST with offsets, BEQ/BNE taken and not taken, backward-branch loop, JMP, R0 write ignored, HALT freezes state |

Expected values come from `tools/isa_sim.py` (golden model). Results: [docs/test_results.md](docs/test_results.md).
The GitHub Actions workflow (`.github/workflows/simulate.yml`) reruns the whole regression on every push.

## Possible extensions

5-stage pipeline with hazard detection/forwarding · CALL/RET and a stack pointer · memory-mapped I/O ·
FPGA implementation (Basys3 / DE10-Lite) · UVM-style or cocotb verification.
