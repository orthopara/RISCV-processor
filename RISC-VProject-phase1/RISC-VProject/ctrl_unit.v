module ctrl_unit (
	input wire [6:0] opcode,	// Immediate value to be added to the program counter in case it's a branch instruction
	//input wire clk,
	//input wire rst,
	output wire branch,
	output wire mem_read,
	output wire mem_write,
	output wire mem_to_reg,
	output wire reg_write,
	output wire [1:0] alu_op,
	output wire alu_src,
	output wire jump,
	output wire pc_load,
	output wire jalr,
	output wire halt
);

	wire [31:0] new_addr, imm_shifted;
	reg [31:0] addr;
	
	assign mem_read = (opcode == 7'b0000011) ? 1 : 0;
	assign branch = (opcode == 7'b1100011) ? 1 : 0;
        assign mem_write = (opcode == 7'b0100011) ? 1 : 0;
        assign alu_src = (opcode == 7'b0010011 || opcode == 7'b0000011 || opcode == 7'b0100011 || opcode == 7'b0110111 || opcode == 7'b0010111) ? 1 : 0;
        assign mem_to_reg = (opcode == 7'b0000011) ? 1 : 0;
        assign reg_write = (opcode == 7'b0110011 || opcode == 7'b0010011 || opcode == 7'b0000011 || opcode == 7'b0110111 || opcode == 7'b0010111 || opcode == 7'b1101111 || opcode == 7'b1100111) ? 1 : 0;
        assign jump = (opcode == 7'b1101111 || opcode == 7'b1100111) ? 1 : 0;
	assign pc_load = (opcode == 7'b0110111 || opcode == 7'b0010111) ? 1 : 0;
	//assign load = (opcode == 7'b0000011) ? 1 : 0;
	assign jalr = (opcode == 7'b1100111) ? 1 : 0;
	assign halt = (opcode == 7'b1110011) ? 1 : 0;

	assign alu_op = (opcode == 7'b0000011 || opcode == 7'b0100011 || opcode == 7'b0010111) ? 2'b00 :  // Load/store/AUIPC
                     (opcode == 7'b1100011) ? 2'b01 :  // Branch
                     (opcode == 7'b0110011 || opcode == 7'b0010011) ? 2'b10 :  // R-type or I-type
                     (opcode == 7'b0110111) ? 2'b11 :  // LUI
                     2'b00;

	//always @(posedge clk) begin
	//	if (rst == 1'b1) begin
	//		addr <= 32'b0;
	//	end else begin
	//		addr <= new_addr;
	//	end
	//end

	//assign inst_addr = addr;

endmodule
