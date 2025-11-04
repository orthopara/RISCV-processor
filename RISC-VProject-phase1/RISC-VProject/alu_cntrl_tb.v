`timescale 1ns/1ps
`default_nettype none

module alu_cntrl_tb;

  // DUT inputs
  reg  [1:0] alu_op;
  reg  [3:0] instr;      // {funct7_bit, funct3[2:0]}
  reg        is_imm;

  // DUT outputs
  wire [3:0] alu_ctrl;
  wire       i_unsigned;

  // Instantiate DUT
  alu_cntrl dut (
    .alu_op(alu_op),
    .instr(instr),
    .is_imm(is_imm),
    .alu_ctrl(alu_ctrl),
    .i_unsigned(i_unsigned)
  );

  // Locals
  integer aop, f3, f7, imm, fails;
  reg [2:0] funct3;
  reg       funct7;

  // Expected
  reg [3:0] exp_ctrl;
  reg       exp_uns;

  // ---------- Reference model (matches your RTL exactly) ----------
  // We keep this inline (no mid-block declarations, Verilog-2001 safe)
  task compute_expected;
    input [1:0] alu_op_i;
    input [2:0] funct3_i;
    input       funct7_i;
    input       is_imm_i;
    output [3:0] exp_ctrl_o;
    output       exp_uns_o;
    reg [3:0] ctrl;
    reg        uns;
    begin
      ctrl = 4'b1111; // default
      uns  = 1'b0;

      if (alu_op_i == 2'b00) begin
        // Load/store -> ADD (reg + imm/offset)
        ctrl = 4'b0000;
        // You marked unsigned loads in i_unsigned (LBU=100, LHU=101)
        if (funct3_i == 3'b100 || funct3_i == 3'b101)
          uns = 1'b1;
      end
      else if (alu_op_i == 2'b01) begin
        // Branch group
        // 010/011 are reserved ? keep 1111
        if      (funct3_i == 3'b000) ctrl = 4'b1011; // BEQ
        else if (funct3_i == 3'b001) ctrl = 4'b1100; // BNE
        else if (funct3_i == 3'b101) ctrl = 4'b0100; // BGE
        else if (funct3_i == 3'b111) ctrl = 4'b0100; // BGEU  (unsigned)
        else if (funct3_i == 3'b100) ctrl = 4'b0011; // BLT
        else if (funct3_i == 3'b110) ctrl = 4'b0011; // BLTU  (unsigned)
        // unsigned flag for BLTU/BGEU
        if (funct3_i == 3'b110 || funct3_i == 3'b111)
          uns = 1'b1;
      end
      else if (alu_op_i == 2'b10) begin
        // ALU R/I group
        // Your RTL requires (funct7==0 || is_imm==1) for most ops, and
        // for SLL only funct7==0 is allowed (SLLI also funct7==0 in RV32I).
        if      (funct3_i == 3'b000 && (funct7_i == 1'b0 || is_imm_i == 1'b1)) ctrl = 4'b0000; // ADD/ADDI
        else if (funct3_i == 3'b000 &&  funct7_i == 1'b1 && is_imm_i == 1'b0) ctrl = 4'b0001; // SUB (R-type only)
        else if (funct3_i == 3'b001 &&  funct7_i == 1'b0)                      ctrl = 4'b0010; // SLL/SLLI (funct7 must be 0)
        else if (funct3_i == 3'b010 && (funct7_i == 1'b0 || is_imm_i == 1'b1)) ctrl = 4'b0011; // SLT/SLTI
        else if (funct3_i == 3'b011 && (funct7_i == 1'b0 || is_imm_i == 1'b1)) begin
          ctrl = 4'b1101;  // SLTU/SLTIU
          uns  = 1'b1;
        end
        else if (funct3_i == 3'b100 && (funct7_i == 1'b0 || is_imm_i == 1'b1)) ctrl = 4'b0101; // XOR/XORI
        else if (funct3_i == 3'b101 &&  funct7_i == 1'b0)                      ctrl = 4'b0110; // SRL/SRLI
        else if (funct3_i == 3'b101 &&  funct7_i == 1'b1)                      ctrl = 4'b0111; // SRA/SRAI (typo guard)
        else if (funct3_i == 3'b101 &&  funct7_i == 1'b1)                      ctrl = 4'b0111; // (correct) SRA/SRAI
        else if (funct3_i == 3'b110 && (funct7_i == 1'b0 || is_imm_i == 1'b1)) ctrl = 4'b1000; // OR/ORI
        else if (funct3_i == 3'b111 && (funct7_i == 1'b0 || is_imm_i == 1'b1)) ctrl = 4'b1001; // AND/ANDI
        // else stays 1111 (illegal / reserved)
      end
      else if (alu_op_i == 2'b11) begin
        // LUI (per your comment: pass imm path in ALU as 4'b1010)
        ctrl = 4'b1010;
      end

      // outputs
      exp_ctrl_o = ctrl;
      exp_uns_o  = uns;
    end
  endtask
  // ----------------------------------------------------------------

  initial begin
    fails = 0;
    $display("?? Starting exhaustive ALU control test (128 cases)...");

    for (aop = 0; aop < 4; aop = aop + 1) begin
      for (f3 = 0; f3 < 8; f3 = f3 + 1) begin
        for (f7 = 0; f7 < 2; f7 = f7 + 1) begin
          for (imm = 0; imm < 2; imm = imm + 1) begin

            // Drive
            alu_op = aop[1:0];
            instr  = {f7[0], f3[2:0]};
            is_imm = imm[0];

            // Fields
            funct3 = instr[2:0];
            funct7 = instr[3];

            // Expected
            compute_expected(alu_op, funct3, funct7, is_imm, exp_ctrl, exp_uns);
            #1;

            // Compare (use case-inequality to catch X if any)
            if (alu_ctrl !== exp_ctrl || i_unsigned !== exp_uns) begin
              $display("? MISMATCH  alu_op=%b funct3=%03b funct7=%b imm=%b  got ctrl=%b uns=%b  exp ctrl=%b uns=%b",
                       alu_op, funct3, funct7, is_imm, alu_ctrl, i_unsigned, exp_ctrl, exp_uns);
              fails = fails + 1;
            end

          end
        end
      end
    end

    if (fails == 0)
      $display("? ALL TESTS PASSED (128/128)");
    else
      $display("?? %0d TEST(S) FAILED", fails);

    $finish;
  end

endmodule

`default_nettype wire

