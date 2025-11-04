module branch_logic (
	input [31:0] inst_addr,	// Immediate value to be added to the program counter in case it's a branch instruction
	input [31:0] rs1,
	input [31:0] imm,
	input branch,	// Input to select whether PC should increment by 4 or immediate value
	input branch_cond,
	input jump,
	input jalr,
	output [31:0] branch_addr
);

	//wire branch_taken;
	wire signed [31:0] new_addr;
	wire signed [31:0] s_inst_addr = inst_addr;
	wire signed [31:0] s_rs1 = rs1;
	wire signed [31:0] s_imm = imm;
	
	//assign branch_taken = jump | (branch & branch_cond);
	assign new_addr = (jalr == 1) ? s_rs1 + s_imm : s_inst_addr + s_imm;
	assign branch_addr = (jalr == 1) ? new_addr & 32'hFFFFFFFE : new_addr;

endmodule
