// =============================================================================
// cpu_top.v - 16-bit single-cycle educational RISC CPU
// -----------------------------------------------------------------------------
//  Instruction formats (16 bits)
//   R-type : [15:12] op | [11:9] rd | [8:6] rs | [5:3] rt | [2:0] unused
//   I-type : [15:12] op | [11:9] rd | [8:6] rs(base) | [5:0] imm6
//   Branch : [15:12] op | [11:9] rs | [8:6] rt | [5:0] signed offset
//   Jump   : [15:12] op | [11:0] target  (PC uses target[7:0])
//
//  Register read ports
//   port 1 address = instr[8:6]                         (always)
//   port 2 address = instr[11:9] for ST / BEQ / BNE     (src2_is_rd = 1)
//                  = instr[5:3]  otherwise              (R-type rt)
//
//  Next-PC priority (highest first)
//   1. reset            -> 0                (inside program_counter)
//   2. HALT / halted    -> PC holds
//   3. taken BEQ / BNE  -> PC + 1 + sign-extended offset
//   4. JMP              -> target[7:0]
//   5. otherwise        -> PC + 1
// =============================================================================
`timescale 1ns/1ps

module cpu_top #(
    parameter PROGRAM_FILE = "programs/demo_program.mem"
) (
    input  wire        clk,
    input  wire        reset,
    // ---- debug outputs (for testbench / GTKWave) ----
    output wire [7:0]  pc_out,
    output wire [15:0] instr_out,
    output wire        reg_write_out,
    output wire [2:0]  wb_addr_out,
    output wire [15:0] wb_data_out,
    output wire        mem_write_out,
    output wire [7:0]  mem_addr_out,
    output wire [15:0] mem_wdata_out,
    output wire        halted_out
);

    // ------------------------------------------------------------ fetch
    wire [7:0]  pc;
    wire [7:0]  next_pc;
    wire [15:0] instr;

    program_counter u_pc (
        .clk     (clk),
        .reset   (reset),
        .next_pc (next_pc),
        .pc      (pc)
    );

    instruction_memory #(.MEM_FILE(PROGRAM_FILE)) u_imem (
        .address     (pc),
        .instruction (instr)
    );

    // ------------------------------------------------------------ decode
    wire [3:0]  opcode      = instr[15:12];
    wire [2:0]  f_rd        = instr[11:9];
    wire [2:0]  f_rs        = instr[8:6];
    wire [2:0]  f_rt        = instr[5:3];
    wire [5:0]  imm6        = instr[5:0];
    wire [15:0] imm_ext     = {{10{imm6[5]}}, imm6};   // sign extension
    wire [7:0]  jump_target = instr[7:0];

    wire       reg_write, mem_write, mem_to_reg, alu_src;
    wire [2:0] alu_ctrl;
    wire       src2_is_rd, branch_eq, branch_ne, jump, halt;

    control_unit u_ctrl (
        .opcode     (opcode),
        .reg_write  (reg_write),
        .mem_write  (mem_write),
        .mem_to_reg (mem_to_reg),
        .alu_src    (alu_src),
        .alu_ctrl   (alu_ctrl),
        .src2_is_rd (src2_is_rd),
        .branch_eq  (branch_eq),
        .branch_ne  (branch_ne),
        .jump       (jump),
        .halt       (halt)
    );

    // Halted flag: set by HALT, cleared only by reset
    reg halted;
    always @(posedge clk) begin
        if (reset)
            halted <= 1'b0;
        else if (halt)
            halted <= 1'b1;
    end

    // ------------------------------------------------------------ register file
    wire [2:0]  read_addr2 = src2_is_rd ? f_rd : f_rt;
    wire [15:0] rd1, rd2;
    wire [15:0] wb_data;
    wire        rf_we = reg_write & ~halted;

    register_file u_rf (
        .clk          (clk),
        .reset        (reset),
        .write_enable (rf_we),
        .read_addr1   (f_rs),
        .read_addr2   (read_addr2),
        .write_addr   (f_rd),
        .write_data   (wb_data),
        .read_data1   (rd1),
        .read_data2   (rd2)
    );

    // ------------------------------------------------------------ execute
    wire [15:0] alu_b = alu_src ? imm_ext : rd2;
    wire [15:0] alu_result;
    wire        alu_zero;

    alu u_alu (
        .A      (rd1),
        .B      (alu_b),
        .opcode (alu_ctrl),
        .result (alu_result),
        .zero   (alu_zero)
    );

    // ------------------------------------------------------------ memory
    wire [15:0] mem_rdata;
    wire        dm_we = mem_write & ~halted;

    data_memory u_dmem (
        .clk        (clk),
        .mem_write  (dm_we),
        .address    (alu_result[7:0]),
        .write_data (rd2),
        .read_data  (mem_rdata)
    );

    // ------------------------------------------------------------ write back
    assign wb_data = mem_to_reg ? mem_rdata : alu_result;

    // ------------------------------------------------------------ next PC
    wire [7:0] pc_plus1      = pc + 8'd1;
    wire [7:0] branch_target = pc_plus1 + imm_ext[7:0];
    wire       branch_taken  = (branch_eq & alu_zero) | (branch_ne & ~alu_zero);

    assign next_pc = (halt | halted) ? pc            :
                     branch_taken    ? branch_target :
                     jump            ? jump_target   :
                                       pc_plus1;

    // ------------------------------------------------------------ debug
    assign pc_out        = pc;
    assign instr_out     = instr;
    assign reg_write_out = rf_we && (f_rd != 3'd0);
    assign wb_addr_out   = f_rd;
    assign wb_data_out   = wb_data;
    assign mem_write_out = dm_we;
    assign mem_addr_out  = alu_result[7:0];
    assign mem_wdata_out = rd2;
    assign halted_out    = halted;

endmodule
