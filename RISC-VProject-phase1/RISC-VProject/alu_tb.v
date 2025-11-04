`timescale 1ns/1ps
`default_nettype none

module alu_tb;

  reg  [3:0]  i_opsel;
  reg         i_unsigned;
  reg  [31:0] i_op1, i_op2;
  wire [31:0] o_result;
  wire        branch;

  integer i;
  integer errors;
  integer seed;
  reg [31:0] exp_result;
  reg exp_branch;

  // Instantiate DUT
  alu dut (
    .i_opsel(i_opsel),
    .i_unsigned(i_unsigned),
    .i_op1(i_op1),
    .i_op2(i_op2),
    .o_result(o_result),
    .branch(branch)
  );

  // Reference model for result
  function [31:0] ref_result;
    input [3:0] op;
    input       unsign;
    input [31:0] a, b;
    reg signed [31:0] sa, sb;
    reg [31:0] shamt;
    begin
      sa = a;
      sb = b;
      shamt = b[4:0];
      case (op)
        4'b0000: ref_result = sa + sb;              // ADD
        4'b0001: ref_result = sa - sb;              // SUB
        4'b0010: ref_result = sa << shamt;          // SLL
        4'b0011: ref_result = unsign ? {31'd0, (a < b)} : {31'd0, (sa < sb)}; // SLT/SLTU
	4'b1101: ref_result = unsign ? {31'd0, (a < b)} : {31'd0, (sa < sb)}; // SLT/SLTU
        4'b0100: ref_result = 32'd0;                // BGE -> result unused
        4'b0101: ref_result = sa ^ sb;              // XOR
        4'b0110: ref_result = sa >> shamt;          // SRL
        4'b0111: ref_result = sa >>> shamt;         // SRA
        4'b1000: ref_result = sa | sb;              // OR
        4'b1001: ref_result = sa & sb;              // AND
        4'b1010: ref_result = b;                    // LUI
        default: ref_result = 32'd0;
      endcase
    end
  endfunction

  // Reference model for branch flag
  function ref_branch;
    input [3:0] op;
    input       unsign;
    input [31:0] a, b;
    reg signed [31:0] sa, sb;
    begin
      sa = a;
      sb = b;
      case (op)
        4'b1011: ref_branch = (a == b);                         // BEQ
        4'b1100: ref_branch = (a != b);                         // BNE
        4'b0011: ref_branch = unsign ? (a < b) : (sa < sb);     // BLT/BLTU
	4'b1101: ref_branch = unsign ? (a < b) : (sa < sb);     // BLT/BLTU
        4'b0100: ref_branch = unsign ? (a >= b) : (sa >= sb);   // BGE/BGEU
        default: ref_branch = 1'b0;
      endcase
    end
  endfunction

  // Main test process
  initial begin
    $display("Starting randomized ALU testbench (Verilog version)...");
    errors = 0;
    seed = 32'hCAFE_BABE;

    for (i = 0; i < 1000; i = i + 1) begin
      // Randomize inputs
      i_opsel    = $random(seed) % 13; // operations 0..12
      i_unsigned = $random(seed) & 1;
      i_op1      = $random(seed);
      i_op2      = $random(seed);
      #1; // settle

      // Compute reference values
      exp_result = ref_result(i_opsel, i_unsigned, i_op1, i_op2);
      exp_branch = ref_branch(i_opsel, i_unsigned, i_op1, i_op2);

      // Check result (only for ops producing o_result)
      if (i_opsel <= 4'b1010) begin
        if (o_result !== exp_result) begin
          $display("FAIL: [res] #%0d op=%b uns=%b a=%h b=%h got=%h exp=%h",
                   i, i_opsel, i_unsigned, i_op1, i_op2, o_result, exp_result);
          errors = errors + 1;
        end
      end

      // Check branch output
      if (branch !== exp_branch) begin
        $display("FAIL: [br]  #%0d op=%b uns=%b a=%h b=%h got=%b exp=%b",
                 i, i_opsel, i_unsigned, i_op1, i_op2, branch, exp_branch);
        errors = errors + 1;
      end
    end

    if (errors == 0)
      $display("ALL 1000 RANDOM TESTS PASSED!");
    else
      $display("%0d TEST(S) FAILED.", errors);

    $finish;
  end

endmodule

`default_nettype wire

