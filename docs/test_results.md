# Test results

Expected values below are produced by the Python golden model (`tools/isa_sim.py`)
and are checked automatically by the Verilog testbenches. Rerun with `./run_tests.sh`
(or `run_tests.bat`) and paste the final lines of each `sim/*.log` here for your report.

## ALU (`tb_alu`)

| Test | A | B | Expected result | zero |
|---|---|---|---|---|
| ADD | 10 | 5 | 15 | 0 |
| SUB | 10 | 5 | 5 | 0 |
| AND | 10 | 5 | 0 | 1 |
| OR  | 10 | 5 | 15 | 0 |
| XOR | 10 | 5 | 15 | 0 |
| NOT | 10 | – | 0xFFF5 (65525) | 0 |
| SHL | 10 | – | 20 | 0 |
| SHR | 10 | – | 5 | 0 |
| SUB (zero flag) | 10 | 10 | 0 | 1 |
| ADD wrap | 0xFFFF | 1 | 0 | 1 |
| SUB wrap | 0 | 1 | 0xFFFF | 0 |
| SHL MSB lost | 0x8001 | – | 0x0002 | 0 |
| SHR logical | 0x8000 | – | 0x4000 | 0 |

## Demo program (`tb_cpu`)

| PC | Hex | Instruction | Effect |
|---|---|---|---|
| 0 | 820A | ADDI R1, R0, 10 | R1 = 10 |
| 1 | 8405 | ADDI R2, R0, 5 | R2 = 5 |
| 2 | 0650 | ADD R3, R1, R2 | R3 = 15 |
| 3 | 1850 | SUB R4, R1, R2 | R4 = 5 |
| 4 | A600 | ST R3, 0(R0) | mem[0] = 15 |
| 5 | 9A00 | LD R5, 0(R0) | R5 = 15 |
| 6 | B741 | BEQ R3, R5, +1 | taken → PC 8 |
| 7 | 8D41 | ADDI R6, R5, 1 | skipped |
| 8 | E000 | HALT | halted |

Final state: R1=10, R2=5, R3=15, R4=5, R5=15, R6=0, mem[0]=15, PC=8, 9 clock cycles.

## Full instruction test (`tb_cpu -DFULL_TEST`)

31 instructions executed (27 in the program, loop runs 3 times).

| Register / memory | Expected | Why |
|---|---|---|
| R0 | 0x0000 | `ADDI R0, R0, 5` ignored |
| R1 | 0x000C | not overwritten (BNE skipped `bad`, JMP skipped `R1 = 0`) |
| R2 | 0x0015 (21) | backward-branch loop 3 × 7 |
| R3 | 0x0003 | ADDI |
| R4 | 0x000C | LD from mem[5] |
| R5 | 0x0000 | loop counter |
| R6 | 0xFFFD | SUB wrap-around then ADDI −1 |
| R7 | 0x000C | SHL then SHR |
| mem[2] | 0x0015 | ST with negative offset |
| mem[5] | 0x000C | ST |
| PC at halt | 26 | |

## Simulation log

_Paste the output of `run_tests.sh` / `run_tests.bat` here, and add GTKWave screenshots to `docs/`._
