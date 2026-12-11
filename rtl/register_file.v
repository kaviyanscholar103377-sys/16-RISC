// =============================================================================
// register_file.v - 8 x 16-bit register file
// -----------------------------------------------------------------------------
//  * Two combinational read ports, one synchronous write port.
//  * R0 is hardwired to zero: reads return 0, writes are ignored.
//  * Active-high synchronous reset clears all registers.
// =============================================================================
`timescale 1ns/1ps

module register_file (
    input  wire        clk,
    input  wire        reset,
    input  wire        write_enable,
    input  wire [2:0]  read_addr1,
    input  wire [2:0]  read_addr2,
    input  wire [2:0]  write_addr,
    input  wire [15:0] write_data,
    output wire [15:0] read_data1,
    output wire [15:0] read_data2
);

    reg [15:0] regs [0:7];
    integer i;

    always @(posedge clk) begin
        if (reset) begin
            for (i = 0; i < 8; i = i + 1)
                regs[i] <= 16'h0000;
        end else if (write_enable && (write_addr != 3'd0)) begin
            regs[write_addr] <= write_data;
        end
    end

    assign read_data1 = (read_addr1 == 3'd0) ? 16'h0000 : regs[read_addr1];
    assign read_data2 = (read_addr2 == 3'd0) ? 16'h0000 : regs[read_addr2];

endmodule
