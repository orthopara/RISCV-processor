module pc (
	input [31:0] jump_addr,	// Immediate value to be added to the program counter in case it's a branch instruction
	input clk,
	input rst,
	input branch_select,	// Input to select whether PC should increment by 4 or immediate value
	output [31:0] inst_addr,
	output [31:0] next_addr
);

	wire [31:0] new_addr;
	reg [31:0] addr;
	
	// Separate module to genrate immediate value, no need for left shift or any operation
	// assign jump_addr_shifted = jump_addr << 1;
	assign new_addr = (branch_select == 1) ? jump_addr : addr + 4;
	assign next_addr = new_addr;

	always @(posedge clk) begin
		if (rst == 1'b1) begin
			addr <= 32'b0;
		end else begin
			addr <= new_addr;
		end
	end

	assign inst_addr = addr;

endmodule

