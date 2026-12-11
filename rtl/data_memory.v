// =============================================================================
// data_memory.v - 256 x 16-bit data RAM
// -----------------------------------------------------------------------------
//  * Combinational read.
//  * Synchronous write on the rising clock edge when mem_write = 1.
//  * The address is the low 8 bits of the ALU result (base + offset).
// =============================================================================
`timescale 1ns/1ps

module data_memory (
    input  wire        clk,
    input  wire        mem_write,
    input  wire [7:0]  address,
    input  wire [15:0] write_data,
    output wire [15:0] read_data
);

    reg [15:0] mem [0:255];
    integer i;

    initial begin
        for (i = 0; i < 256; i = i + 1)
            mem[i] = 16'h0000;
    end

    always @(posedge clk) begin
        if (mem_write)
            mem[address] <= write_data;
    end

    assign read_data = mem[address];

endmodule
