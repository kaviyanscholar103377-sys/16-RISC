// =============================================================================
// tb_register_file.v - Self-checking register file testbench (guide 7.2)
// =============================================================================
`timescale 1ns/1ps

module tb_register_file;

    reg         clk = 0;
    reg         reset;
    reg         write_enable;
    reg  [2:0]  read_addr1, read_addr2, write_addr;
    reg  [15:0] write_data;
    wire [15:0] read_data1, read_data2;

    integer errors = 0;
    integer i;

    register_file uut (
        .clk(clk), .reset(reset), .write_enable(write_enable),
        .read_addr1(read_addr1), .read_addr2(read_addr2),
        .write_addr(write_addr), .write_data(write_data),
        .read_data1(read_data1), .read_data2(read_data2)
    );

    always #5 clk = ~clk;   // 10 ns clock

    task expect_eq;
        input [15:0]   actual;
        input [15:0]   expected;
        input [8*24:1] name;
        begin
            if (actual !== expected) begin
                $display("FAIL %0s: got 0x%h expected 0x%h", name, actual, expected);
                errors = errors + 1;
            end else
                $display("PASS %0s: 0x%h", name, actual);
        end
    endtask

    // write one register at the next rising edge
    task write_reg;
        input [2:0]  addr;
        input [15:0] data;
        begin
            @(negedge clk);
            write_addr = addr; write_data = data; write_enable = 1'b1;
            @(negedge clk);
            write_enable = 1'b0;
        end
    endtask

    initial begin
        $dumpfile("sim/tb_register_file.vcd");
        $dumpvars(0, tb_register_file);
        $display("------------- REGISTER FILE TEST -------------");

        write_enable = 0; write_addr = 0; write_data = 0;
        read_addr1 = 0; read_addr2 = 0;

        // 1. reset clears every register
        reset = 1;
        @(posedge clk); @(posedge clk);
        @(negedge clk) reset = 0;
        for (i = 0; i < 8; i = i + 1) begin
            read_addr1 = i; #1;
            expect_eq(read_data1, 16'h0000, "reset clears register");
        end

        // 2. write R1, read it from both ports
        write_reg(3'd1, 16'h1234);
        read_addr1 = 1; read_addr2 = 1; #1;
        expect_eq(read_data1, 16'h1234, "R1 via port 1");
        expect_eq(read_data2, 16'h1234, "R1 via port 2");

        // 3. two different registers read at the same time
        write_reg(3'd2, 16'hABCD);
        write_reg(3'd7, 16'h00FF);
        read_addr1 = 2; read_addr2 = 7; #1;
        expect_eq(read_data1, 16'hABCD, "R2 simultaneous read");
        expect_eq(read_data2, 16'h00FF, "R7 simultaneous read");

        // 4. writes to R0 are ignored
        write_reg(3'd0, 16'hFFFF);
        read_addr1 = 0; read_addr2 = 0; #1;
        expect_eq(read_data1, 16'h0000, "R0 stays zero (port 1)");
        expect_eq(read_data2, 16'h0000, "R0 stays zero (port 2)");

        // 5. no write when write_enable = 0
        @(negedge clk);
        write_addr = 3'd1; write_data = 16'h5555; write_enable = 1'b0;
        @(negedge clk);
        read_addr1 = 1; #1;
        expect_eq(read_data1, 16'h1234, "no write when WE=0");

        // 6. write happens only at the clock edge (not before)
        @(negedge clk);
        write_addr = 3'd3; write_data = 16'h0F0F; write_enable = 1'b1;
        read_addr1 = 3; #1;
        expect_eq(read_data1, 16'h0000, "R3 unchanged before edge");
        @(posedge clk); #1;
        expect_eq(read_data1, 16'h0F0F, "R3 updated after edge");
        write_enable = 1'b0;

        if (errors == 0) $display("ALL TESTS PASSED (tb_register_file)");
        else             $display("TEST FAILED (tb_register_file): %0d error(s)", errors);
        $finish;
    end

endmodule
