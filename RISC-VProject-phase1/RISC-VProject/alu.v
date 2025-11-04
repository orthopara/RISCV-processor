`default_nettype none

// The arithmetic logic unit (ALU) is responsible for performing the core
// calculations of the processor. It takes two 32-bit operands and outputs
// a 32 bit result based on the selection operation - addition, comparison,
// shift, or logical operation. This ALU is a purely combinational block, so
// you should not attempt to add any registers or pipeline it in phase 3.
module alu (
    // Major operation selection.
    // NOTE: In order to simplify instruction decoding in phase 4, both 3'b010
    // and 3'b011 are used for set less than (they are equivalent).
    // Unsigned comparison is controlled through the `i_unsigned` signal.
     /*
     4'b0000: addition
     4'b0001: subtraction
     4'b0010: shift left logical
     4'b0011: set less than signed
     4'b0100: greater than or equal signed
     4'b0101: exclusive or
     4'b0110: shift right logical
     4'b0111: shift right arithmetic
     4'b1000: or
     4'b1001: and
     4'b1010: no operation return operand 2 i.e the immediate (used for LUI)
     4'b1011: equality
     4'b1100: inequality
    */
    input  wire [3:0] i_opsel,

    // When asserted, comparison operations should be treated as unsigned.
    // This is only used for branch comparisons and set less than.
    // For branch operations, the ALU result is not used, only the comparison
    // results.
    input  wire        i_unsigned,

    // First 32-bit input operand. //Pc value when needed
    input  wire [31:0] i_op1,
    // Second 32-bit input operand. //immediate value when needed
    input  wire [31:0] i_op2,
    // 32-bit output result. Any carry out (from addition) should be ignored.
    output wire [31:0] o_result,

    //signal used to determine whether branch is taken or not depending on the comparison results
    output wire branch

);
    // Fill in your implementation here.
	wire signed [31:0] sum, diff, exor, o_and, o_or, sll, srl, sra;
	wire signed [31:0] s_op1, s_op2;
	wire [4:0] shamt;
	wire slt, sltu, ge, geu, o_eq, o_neq;

	assign s_op1 = i_op1;
	assign s_op2 = i_op2;

	assign shamt = i_op2[4:0];

	assign sum = s_op1 + s_op2;
	assign diff = s_op1 - s_op2;
	assign exor = s_op1 ^ s_op2;
	assign o_and = s_op1 & s_op2;
	assign o_or = s_op1 | s_op2;
	assign sll = s_op1 << shamt;
	assign srl = s_op1 >> shamt;
	assign sra = s_op1 >>> shamt;

	assign o_eq = (diff == 0) ? 1'b1 : 1'b0;
	assign o_neq = ~o_eq;

	assign sltu = (i_op1 < i_op2) ? 1'b1 : 1'b0;
	assign slt = (s_op1 < s_op2) ? 1'b1 : 1'b0;

	assign geu = (i_op1 >= i_op2) ? 1'b1 : 1'b0;
	assign ge = (s_op1 >= s_op2) ? 1'b1 : 1'b0;


    assign o_result = (i_opsel == 4'b0000) ? sum :
                        (i_opsel == 4'b0001) ? diff :
                        (i_opsel == 4'b0010) ? sll :
                        (i_opsel == 4'b0011 || i_opsel == 4'b1101) ? i_unsigned ? {31'd0, sltu} : {31'd0, slt} :
                        //(i_opsel == 4'b0100) ? i_unsigned ? {31'd0, geu} : {31'd0, ge} :
                        (i_opsel == 4'b0101) ? exor :
                        (i_opsel == 4'b0110) ? srl : 
                        (i_opsel == 4'b0111) ? sra :
                        (i_opsel == 4'b1000) ? o_or :
                        (i_opsel == 4'b1001) ? o_and :
                        (i_opsel == 4'b1010) ? i_op2 :	// For LUI
                        //(i_opsel == 4'b1011) ? o_eq :
                        //(i_opsel == 4'b1100) ? o_neq :
                        32'd0; // default case

    assign branch = (i_opsel == 4'b1011) ? o_eq :
                    (i_opsel == 4'b1100) ? o_neq :
                    (i_opsel == 4'b0011 || i_opsel == 4'b1101) ? (i_unsigned ? sltu : slt) :
                    (i_opsel == 4'b0100) ? (i_unsigned ? geu : ge) :
                    1'b0; // default case


endmodule

`default_nettype wire
