// =============================================================================
// program_counter.v - 8-bit program counter (addresses 256 instructions)
// -----------------------------------------------------------------------------
//  reset = 1 -> pc <= 0 (synchronous, active high)
//  else       -> pc <= next_pc on every rising clock edge
//  The 8-bit value wraps naturally from 255 to 0.
// =============================================================================
`timescale 1ns/1ps

module program_counter (
    input  wire       clk,
    input  wire       reset,
    input  wire [7:0] next_pc,
    output reg  [7:0] pc
);

    always @(posedge clk) begin
        if (reset)
            pc <= 8'd0;
        else
            pc <= next_pc;
    end

endmodule
