// =============================================================================
// tb_pc_memory.v - Tests program counter, instruction memory and data memory
// =============================================================================
`timescale 1ns/1ps

module tb_pc_memory;

    reg clk = 0;
    always #5 clk = ~clk;

    integer errors = 0;

    task expect_eq;
        input [15:0]   actual;
        input [15:0]   expected;
        input [8*28:1] name;
        begin
            if (actual !== expected) begin
                $display("FAIL %0s: got 0x%h expected 0x%h", name, actual, expected);
                errors = errors + 1;
            end else
                $display("PASS %0s: 0x%h", name, actual);
        end
    endtask

    // ---------------- program counter ----------------
    reg        reset;
    reg  [7:0] next_pc;
    wire [7:0] pc;

    program_counter u_pc (.clk(clk), .reset(reset), .next_pc(next_pc), .pc(pc));

    // ---------------- instruction memory -------------
    reg  [7:0]  iaddr;
    wire [15:0] instr;

    instruction_memory #(.MEM_FILE("programs/demo_program.mem")) u_imem (
        .address(iaddr), .instruction(instr)
    );

    // ---------------- data memory --------------------
    reg         mem_write;
    reg  [7:0]  daddr;
    reg  [15:0] wdata;
    wire [15:0] rdata;

    data_memory u_dmem (
        .clk(clk), .mem_write(mem_write), .address(daddr),
        .write_data(wdata), .read_data(rdata)
    );

    initial begin
        $dumpfile("sim/tb_pc_memory.vcd");
        $dumpvars(0, tb_pc_memory);
        $display("--------- PC / MEMORY TEST ---------");
        iaddr = 8'd0; mem_write = 1'b0; daddr = 8'd0; wdata = 16'h0000;

        // PC: reset -> 0
        reset = 1; next_pc = 8'd77;
        @(posedge clk); #1;
        expect_eq({8'd0, pc}, 16'd0, "PC reset to 0");

        // PC: loads next_pc at the rising edge only
        @(negedge clk) begin reset = 0; next_pc = 8'd1; end
        #1 expect_eq({8'd0, pc}, 16'd0, "PC holds before edge");
        @(posedge clk); #1;
        expect_eq({8'd0, pc}, 16'd1, "PC = next_pc after edge");
        @(negedge clk) next_pc = 8'd200;
        @(posedge clk); #1;
        expect_eq({8'd0, pc}, 16'd200, "PC loads branch target");
        @(negedge clk) next_pc = pc + 8'd56;     // 200 + 56 = 256 -> wraps
        @(posedge clk); #1;
        expect_eq({8'd0, pc}, 16'd0, "PC 8-bit wrap-around");

        // Instruction memory: contents of demo_program.mem
        iaddr = 8'd0; #1 expect_eq(instr, 16'h820A, "IMEM[0] ADDI R1,R0,10");
        iaddr = 8'd2; #1 expect_eq(instr, 16'h0650, "IMEM[2] ADD R3,R1,R2");
        iaddr = 8'd8; #1 expect_eq(instr, 16'hE000, "IMEM[8] HALT");
        iaddr = 8'd200; #1 expect_eq(instr, 16'h0000, "IMEM unused = 0 (NOP)");

        // Data memory
        mem_write = 0; daddr = 8'd10; wdata = 16'hBEEF;
        #1 expect_eq(rdata, 16'h0000, "DMEM initial zero");
        @(negedge clk) mem_write = 1;
        #1 expect_eq(rdata, 16'h0000, "DMEM unchanged before edge");
        @(posedge clk); #1;
        expect_eq(rdata, 16'hBEEF, "DMEM written at edge");
        @(negedge clk) begin mem_write = 0; wdata = 16'h1111; end
        @(posedge clk); #1;
        expect_eq(rdata, 16'hBEEF, "DMEM no write when WE=0");
        daddr = 8'd11; #1;
        expect_eq(rdata, 16'h0000, "DMEM other address intact");

        if (errors == 0) $display("ALL TESTS PASSED (tb_pc_memory)");
        else             $display("TEST FAILED (tb_pc_memory): %0d error(s)", errors);
        $finish;
    end

endmodule
