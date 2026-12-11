// =============================================================================
// instruction_memory.v - 256 x 16-bit instruction ROM
// -----------------------------------------------------------------------------
//  * Combinational (asynchronous) read.
//  * Loaded from a hex file with $readmemh. Unused words are 0x0000, which
//    decodes as ADD R0, R0, R0 (a harmless NOP).
//  * MEM_FILE path is relative to the folder the simulator is run from
//    (the project root).
// =============================================================================
`timescale 1ns/1ps

module instruction_memory #(
    parameter MEM_FILE = "programs/demo_program.mem"
) (
    input  wire [7:0]  address,
    output wire [15:0] instruction
);

    reg [15:0] mem [0:255];
    integer i;

    initial begin
        for (i = 0; i < 256; i = i + 1)
            mem[i] = 16'h0000;
        $readmemh(MEM_FILE, mem);
    end

    assign instruction = mem[address];

endmodule
