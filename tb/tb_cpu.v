// =============================================================================
// tb_cpu.v - CPU integration testbench
// -----------------------------------------------------------------------------
//  Runs a program on cpu_top, prints a cycle-by-cycle trace, waits for HALT and
//  checks the final registers, data memory and PC.
//
//  Select the program with a compile-time define (default = demo program):
//    iverilog -g2012 -o sim/tb_cpu.vvp rtl/*.v tb/tb_cpu.v
//    iverilog -g2012 -DFULL_TEST -o sim/tb_cpu_full.vvp rtl/*.v tb/tb_cpu.v
// =============================================================================
`timescale 1ns/1ps

module tb_cpu;

`ifdef FULL_TEST
    localparam PROGRAM  = "programs/full_test.mem";
    localparam VCD_FILE = "sim/tb_cpu_full.vcd";
    localparam NAME     = "full_test";
`else
    localparam PROGRAM  = "programs/demo_program.mem";
    localparam VCD_FILE = "sim/tb_cpu.vcd";
    localparam NAME     = "demo_program";
`endif

    reg clk = 0;
    reg reset;
    always #5 clk = ~clk;   // 100 MHz, 10 ns period

    wire [7:0]  pc;
    wire [15:0] instr;
    wire        reg_write;
    wire [2:0]  wb_addr;
    wire [15:0] wb_data;
    wire        mem_write;
    wire [7:0]  mem_addr;
    wire [15:0] mem_wdata;
    wire        halted;

    cpu_top #(.PROGRAM_FILE(PROGRAM)) uut (
        .clk(clk), .reset(reset),
        .pc_out(pc), .instr_out(instr),
        .reg_write_out(reg_write), .wb_addr_out(wb_addr), .wb_data_out(wb_data),
        .mem_write_out(mem_write), .mem_addr_out(mem_addr), .mem_wdata_out(mem_wdata),
        .halted_out(halted)
    );

    integer errors = 0;
    integer cycles = 0;
    integer i;
    reg [7:0]  pc_at_halt;
    reg [15:0] regs_at_halt [0:7];

    // ---------------- checking helpers ----------------
    task check_reg;
        input [2:0]  r;
        input [15:0] expected;
        begin
            if (uut.u_rf.regs[r] !== expected) begin
                $display("FAIL R%0d = 0x%h, expected 0x%h", r, uut.u_rf.regs[r], expected);
                errors = errors + 1;
            end else
                $display("PASS R%0d = 0x%h (%0d)", r, expected, expected);
        end
    endtask

    task check_mem;
        input [7:0]  addr;
        input [15:0] expected;
        begin
            if (uut.u_dmem.mem[addr] !== expected) begin
                $display("FAIL mem[%0d] = 0x%h, expected 0x%h", addr, uut.u_dmem.mem[addr], expected);
                errors = errors + 1;
            end else
                $display("PASS mem[%0d] = 0x%h (%0d)", addr, expected, expected);
        end
    endtask

    task check_pc;
        input [7:0] expected;
        begin
            if (pc !== expected) begin
                $display("FAIL PC = %0d, expected %0d", pc, expected);
                errors = errors + 1;
            end else
                $display("PASS PC = %0d", pc);
        end
    endtask

    // ---------------- cycle trace (sampled mid-cycle) ----------------
    always @(negedge clk) begin
        if (!reset && !halted) begin
            $write("%6t ns | PC=%3d | instr=%h | op=%b", $time, pc, instr, instr[15:12]);
            if (reg_write) $write(" | R%0d <= 0x%h", wb_addr, wb_data);
            if (mem_write) $write(" | mem[%0d] <= 0x%h", mem_addr, mem_wdata);
            if (uut.halt)  $write(" | HALT");
            $write("\n");
        end
    end

    // ---------------- main sequence ----------------
    initial begin
        $dumpfile(VCD_FILE);
        $dumpvars(0, tb_cpu);
        $display("============ CPU TEST: %0s ============", NAME);

        reset = 1;
        repeat (2) @(posedge clk);
        @(negedge clk) reset = 0;

        // run until HALT (with timeout)
        while (!halted && cycles < 1000) begin
            @(posedge clk);
            cycles = cycles + 1;
        end
        #1;
        if (!halted) begin
            $display("FAIL: CPU did not reach HALT within 1000 cycles");
            errors = errors + 1;
        end else
            $display("CPU halted after %0d cycles", cycles);

        $display("------------- final state checks -------------");
`ifdef FULL_TEST
        check_reg(0, 16'h0000);   // R0 write attempted, must stay 0
        check_reg(1, 16'h000C);   // 12  (BNE skipped 'bad', JMP skipped R1=0)
        check_reg(2, 16'h0015);   // 21  loop 3 x 7
        check_reg(3, 16'h0003);   // 3
        check_reg(4, 16'h000C);   // 12  LD mem[5]
        check_reg(5, 16'h0000);   // loop counter reached 0
        check_reg(6, 16'hFFFD);   // 10 - 12 - 1
        check_reg(7, 16'h000C);   // (12 << 1) >> 1
        check_mem(8'd5, 16'h000C);
        check_mem(8'd2, 16'h0015);
        check_mem(8'd3, 16'h0000);
        check_pc(8'd26);
`else
        check_reg(0, 16'h0000);
        check_reg(1, 16'h000A);   // 10
        check_reg(2, 16'h0005);   // 5
        check_reg(3, 16'h000F);   // 15
        check_reg(4, 16'h0005);   // 5
        check_reg(5, 16'h000F);   // 15 loaded from mem[0]
        check_reg(6, 16'h0000);   // skipped by taken BEQ
        check_reg(7, 16'h0000);
        check_mem(8'd0, 16'h000F);
        check_pc(8'd8);
`endif

        // HALT must freeze the architectural state
        pc_at_halt = pc;
        for (i = 0; i < 8; i = i + 1) regs_at_halt[i] = uut.u_rf.regs[i];
        repeat (5) @(posedge clk);
        #1;
        if (pc !== pc_at_halt) begin
            $display("FAIL PC changed after HALT (%0d -> %0d)", pc_at_halt, pc);
            errors = errors + 1;
        end else
            $display("PASS PC frozen after HALT");
        for (i = 0; i < 8; i = i + 1)
            if (uut.u_rf.regs[i] !== regs_at_halt[i]) begin
                $display("FAIL R%0d changed after HALT", i);
                errors = errors + 1;
            end
        $display("PASS register file frozen after HALT");

        if (errors == 0) $display("ALL TESTS PASSED (tb_cpu %0s)", NAME);
        else             $display("TEST FAILED (tb_cpu %0s): %0d error(s)", NAME, errors);
        $finish;
    end

endmodule
