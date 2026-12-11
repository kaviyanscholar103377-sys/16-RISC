// =============================================================================
// control_unit.v - Opcode decoder / main control
// -----------------------------------------------------------------------------
//  All opcode decoding lives here, so cpu_top only wires signals together.
//
//  Output signals
//   reg_write   : write the write-back value into register rd
//   mem_write   : store register value into data memory
//   mem_to_reg  : write-back source = data memory (1) or ALU result (0)
//   alu_src     : ALU operand B = sign-extended imm6 (1) or register (0)
//   alu_ctrl    : 3-bit ALU operation (see alu.v)
//   src2_is_rd  : register read port 2 address = instr[11:9] (ST / BEQ / BNE)
//                 instead of instr[5:3] (R-type rt)
//   branch_eq   : BEQ instruction
//   branch_ne   : BNE instruction
//   jump        : JMP instruction
//   halt        : HALT instruction
// =============================================================================
`timescale 1ns/1ps

module control_unit (
    input  wire [3:0] opcode,
    output reg        reg_write,
    output reg        mem_write,
    output reg        mem_to_reg,
    output reg        alu_src,
    output reg  [2:0] alu_ctrl,
    output reg        src2_is_rd,
    output reg        branch_eq,
    output reg        branch_ne,
    output reg        jump,
    output reg        halt
);

    // Opcodes (must match the instruction table in README / assembler)
    localparam OP_ADD  = 4'b0000;
    localparam OP_SUB  = 4'b0001;
    localparam OP_AND  = 4'b0010;
    localparam OP_OR   = 4'b0011;
    localparam OP_XOR  = 4'b0100;
    localparam OP_NOT  = 4'b0101;
    localparam OP_SHL  = 4'b0110;
    localparam OP_SHR  = 4'b0111;
    localparam OP_ADDI = 4'b1000;
    localparam OP_LD   = 4'b1001;
    localparam OP_ST   = 4'b1010;
    localparam OP_BEQ  = 4'b1011;
    localparam OP_BNE  = 4'b1100;
    localparam OP_JMP  = 4'b1101;
    localparam OP_HALT = 4'b1110;
    // 4'b1111 is reserved and behaves as a NOP

    localparam ALU_ADD = 3'b000;
    localparam ALU_SUB = 3'b001;

    always @(*) begin
        // Safe defaults: every output assigned -> no latches
        reg_write  = 1'b0;
        mem_write  = 1'b0;
        mem_to_reg = 1'b0;
        alu_src    = 1'b0;
        alu_ctrl   = ALU_ADD;
        src2_is_rd = 1'b0;
        branch_eq  = 1'b0;
        branch_ne  = 1'b0;
        jump       = 1'b0;
        halt       = 1'b0;

        case (opcode)
            // R-type ALU ops: ALU control equals the low 3 opcode bits
            OP_ADD, OP_SUB, OP_AND, OP_OR,
            OP_XOR, OP_NOT, OP_SHL, OP_SHR: begin
                reg_write = 1'b1;
                alu_ctrl  = opcode[2:0];
            end

            OP_ADDI: begin
                reg_write = 1'b1;
                alu_src   = 1'b1;
                alu_ctrl  = ALU_ADD;
            end

            OP_LD: begin
                reg_write  = 1'b1;
                alu_src    = 1'b1;
                mem_to_reg = 1'b1;
                alu_ctrl   = ALU_ADD;     // address = base + imm6
            end

            OP_ST: begin
                mem_write  = 1'b1;
                alu_src    = 1'b1;
                src2_is_rd = 1'b1;        // store data comes from rd field
                alu_ctrl   = ALU_ADD;
            end

            OP_BEQ: begin
                branch_eq  = 1'b1;
                src2_is_rd = 1'b1;        // compare instr[11:9] with instr[8:6]
                alu_ctrl   = ALU_SUB;     // equal  <=> zero flag
            end

            OP_BNE: begin
                branch_ne  = 1'b1;
                src2_is_rd = 1'b1;
                alu_ctrl   = ALU_SUB;
            end

            OP_JMP:  jump = 1'b1;
            OP_HALT: halt = 1'b1;

            default: ;                    // reserved -> NOP
        endcase
    end

endmodule
