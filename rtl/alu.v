// =============================================================================
// alu.v - 16-bit combinational Arithmetic Logic Unit
// -----------------------------------------------------------------------------
//  opcode | operation
//  -------+------------------
//   000   | ADD   A + B
//   001   | SUB   A - B
//   010   | AND   A & B
//   011   | OR    A | B
//   100   | XOR   A ^ B
//   101   | NOT   ~A
//   110   | SHL   A << 1
//   111   | SHR   A >> 1 (logical)
//
// zero = 1 when result == 0 (used by the CPU for BEQ / BNE via SUB).
// =============================================================================
`timescale 1ns/1ps

module alu (
    input  wire [15:0] A,
    input  wire [15:0] B,
    input  wire [2:0]  opcode,
    output reg  [15:0] result,
    output wire        zero
);

    always @(*) begin
        case (opcode)
            3'b000:  result = A + B;
            3'b001:  result = A - B;
            3'b010:  result = A & B;
            3'b011:  result = A | B;
            3'b100:  result = A ^ B;
            3'b101:  result = ~A;
            3'b110:  result = A << 1;
            3'b111:  result = A >> 1;
            default: result = 16'h0000;
        endcase
    end

    assign zero = (result == 16'h0000);

endmodule
