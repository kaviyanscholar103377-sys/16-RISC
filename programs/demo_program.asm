; demo_program.asm - example program from the project guide (section 5.1)
; Assemble: python tools/assembler.py programs/demo_program.asm programs/demo_program.mem

        ADDI R1, R0, 10      ; R1 = 10
        ADDI R2, R0, 5       ; R2 = 5
        ADD  R3, R1, R2      ; R3 = 15
        SUB  R4, R1, R2      ; R4 = 5
        ST   R3, 0(R0)       ; mem[0] = 15
        LD   R5, 0(R0)       ; R5 = mem[0] = 15
        BEQ  R3, R5, done    ; R3 == R5 -> branch taken (offset +1)
        ADDI R6, R5, 1       ; skipped because the branch is taken
done:   HALT                 ; stop simulation
