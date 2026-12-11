// =============================================================================
// tb_alu.v - Self-checking ALU testbench (guide section 7.1)
// =============================================================================
`timescale 1ns/1ps

module tb_alu;

    reg  [15:0] A, B;
    reg  [2:0]  opcode;
    wire [15:0] result;
    wire        zero;

    integer errors = 0;

    alu uut (
        .A(A), .B(B), .opcode(opcode),
        .result(result), .zero(zero)
    );

    task check;
        input [2:0]   op;
        input [15:0]  a;
        input [15:0]  b;
        input [15:0]  exp_result;
        input         exp_zero;
        input [8*8:1] name;
        begin
            opcode = op; A = a; B = b;
            #10;
            if (result !== exp_result || zero !== exp_zero) begin
                $display("FAIL %0s: A=%0d B=%0d -> result=%0d (expected %0d) zero=%b (expected %b)",
                         name, a, b, result, exp_result, zero, exp_zero);
                errors = errors + 1;
            end else begin
                $display("PASS %0s: A=%0d B=%0d -> result=%0d (0x%h) zero=%b",
                         name, a, b, result, result, zero);
            end
        end
    endtask

    initial begin
        $dumpfile("sim/tb_alu.vcd");
        $dumpvars(0, tb_alu);

        $display("---------------- ALU TEST ----------------");
        check(3'b000, 16'd10, 16'd5,  16'd15,    1'b0, "ADD");
        check(3'b001, 16'd10, 16'd5,  16'd5,     1'b0, "SUB");
        check(3'b010, 16'd10, 16'd5,  16'd0,     1'b1, "AND");
        check(3'b011, 16'd10, 16'd5,  16'd15,    1'b0, "OR");
        check(3'b100, 16'd10, 16'd5,  16'd15,    1'b0, "XOR");
        check(3'b101, 16'd10, 16'd5,  16'hFFF5,  1'b0, "NOT");
        check(3'b110, 16'd10, 16'd5,  16'd20,    1'b0, "SHL");
        check(3'b111, 16'd10, 16'd5,  16'd5,     1'b0, "SHR");
        check(3'b001, 16'd10, 16'd10, 16'd0,     1'b1, "ZERO");
        // extra corner cases
        check(3'b000, 16'hFFFF, 16'd1, 16'd0,    1'b1, "ADDWRAP");
        check(3'b001, 16'd0,  16'd1,  16'hFFFF,  1'b0, "SUBWRAP");
        check(3'b110, 16'h8001, 16'd0, 16'h0002, 1'b0, "SHLMSB");
        check(3'b111, 16'h8000, 16'd0, 16'h4000, 1'b0, "SHRLOG");

        if (errors == 0) $display("ALL TESTS PASSED (tb_alu)");
        else             $display("TEST FAILED (tb_alu): %0d error(s)", errors);
        $finish;
    end

endmodule
