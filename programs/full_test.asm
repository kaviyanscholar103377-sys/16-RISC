; full_test.asm - exercises every instruction of the ISA
; Assemble: python tools/assembler.py programs/full_test.asm programs/full_test.mem

; ---------- immediate + all ALU operations ----------
        ADDI R1, R0, 12      ; R1 = 12  (0x000C)
        ADDI R2, R0, 10      ; R2 = 10  (0x000A)
        AND  R3, R1, R2      ; R3 = 8
        OR   R4, R1, R2      ; R4 = 14
        XOR  R5, R1, R2      ; R5 = 6
        NOT  R6, R1          ; R6 = 0xFFF3
        SHL  R7, R1          ; R7 = 24
        SHR  R7, R7          ; R7 = 12
        SUB  R6, R2, R1      ; R6 = 10 - 12 = 0xFFFE (wrap-around)
        ADDI R6, R6, -1      ; R6 = 0xFFFD (negative immediate)

; ---------- memory ----------
        ST   R1, 5(R0)       ; mem[5] = 12
        ADDI R3, R0, 3       ; R3 = 3
        LD   R4, 2(R3)       ; R4 = mem[3 + 2] = 12

; ---------- branches (taken and not taken) ----------
        BEQ  R1, R2, bad     ; 12 != 10 -> NOT taken
        BNE  R1, R4, bad     ; 12 == 12 -> NOT taken
        BNE  R1, R2, skip    ; 12 != 10 -> taken (forward)
bad:    ADDI R1, R0, 31      ; must never execute
skip:   ADDI R5, R0, 3       ; loop counter R5 = 3
        ADDI R2, R0, 0       ; accumulator R2 = 0
loop:   ADDI R2, R2, 7       ; R2 += 7
        ADDI R5, R5, -1      ; R5 -= 1
        BNE  R5, R0, loop    ; backward branch, runs 3 times -> R2 = 21

; ---------- jump, R0 protection, negative offset store ----------
        JMP  end
        ADDI R1, R0, 0       ; skipped by JMP
end:    ADDI R0, R0, 5       ; write to R0 must be ignored
        ST   R2, -1(R3)      ; mem[3 - 1] = mem[2] = 21
        HALT
