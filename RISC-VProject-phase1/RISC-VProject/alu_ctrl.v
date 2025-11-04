module alu_ctrl (
	input [6:0] opcode,	// Immediate value to be added to the program counter in case it's a branch instruction
	input clk,
	input rst,
	output br,
	output mem_read,
	output mem_write,
	output mem_to_reg,
	output reg_write,
	output alu_op,
	output alu_src,
);

	wire [31:0] new_addr, imm_shifted;
	reg [31:0] addr;
	
	assign mem_read = (opcode == 7'b0000011) ? 1 : 0;

	always @(posedge clk) begin
		if (rst == 1'b1) begin
			addr <= 32'b0;
		end else begin
			addr <= new_addr;
		end
	end

	assign inst_addr = addr;

endmodule

