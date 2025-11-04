module instruction_dec (
	input wire [6:0] opcode,
	output wire [5:0] format
);

	// Signal 'format' is one-hot encoded
	assign format[0] = (opcode == 7'b0110011) ? 1 : 0;		// R
	assign format[1] = (opcode == 7'b0010011 || opcode == 7'b0000011 || opcode == 7'b1100111) ? 1 : 0;  // I/L/JALR
	assign format[2] = (opcode == 7'b0100011) ? 1 : 0;  // S
	assign format[3] = (opcode == 7'b1100011) ? 1 : 0;  // B
	assign format[4] = (opcode == 7'b0110111 || opcode == 7'b0010111) ? 1 : 0;  // U
	assign format[5] = (opcode == 7'b1101111) ? 1 : 0;  // J (JAL only)

endmodule
