module alu_cntrl (
    input  [1:0] alu_op,
    input  [3:0] instr,
    input is_imm,	// Indicates that the instruction is immediate type

    output [3:0] alu_ctrl,
    output i_unsigned
    );

    wire [2:0] funct3 = instr[2:0]; // Assuming instr[2:0] corresponds to funct3, and instr[3] corresponds to func7
    wire funct7 = instr[3];

    // Changes implemented: If instruction is immediate type and instruction[30] == 1, then this needs
    // to be handled as it will lead to subtraction which is unsupported for subtraction. Another control
    // signal for immediate type is taken as input which determines if the instruction is immediate type
    assign alu_ctrl = (alu_op == 2'b00) ? 4'b0000 : // ADD for load/store
                       (alu_op == 2'b01) ? (
                                            (funct3 == 3'b000) ? 4'b1011 : 	// Branch on equal
                                            (funct3 == 3'b001) ? 4'b1100 : 	// Branch on unequal
                                            (funct3 == 3'b101 || funct3 == 3'b111) ? 4'b0100 :	// Branch on greater than or equal
					    (funct3 == 3'b100 || funct3 == 3'b110) ? 4'b0011 :	// Branch on less than
                                             4'b1111
                                            ) :
                       (alu_op == 2'b10) ? (
                                            (funct3 == 3'b000 && (funct7 == 1'b0 || is_imm == 1'b1)) ? 4'b0000 : // ADD
                                            (funct3 == 3'b000  && funct7 == 1'b1 && is_imm == 1'b0) ? 4'b0001 : // SUB (No subtract if its immediate instruction)
                                            (funct3 == 3'b001 && funct7 == 1'b0) ? 4'b0010 : // SLL
                                            (funct3 == 3'b010 && (funct7 == 1'b0 || is_imm == 1'b1)) ? 4'b0011 : // SLT
                                            (funct3 == 3'b011 && (funct7 == 1'b0 || is_imm == 1'b1)) ? 4'b1101 : // SLTU
                                            (funct3 == 3'b100 && (funct7 == 1'b0 || is_imm == 1'b1)) ? 4'b0101 : // XOR
                                            (funct3 == 3'b101 && funct7 == 1'b0) ? 4'b0110 : // SRL
                                            (funct3 == 3'b101 && funct7 == 1'b1) ? 4'b0111 : // SRA
                                            (funct3 == 3'b110 && (funct7 == 1'b0 || is_imm == 1'b1)) ? 4'b1000 : // OR
                                            (funct3 == 3'b111 && (funct7 == 1'b0 || is_imm == 1'b1)) ? 4'b1001 : // AND
                                             4'b1111
                                           ) :
                       (alu_op == 2'b11) ? 4'b1010  :	//No op (For LUI)
                       4'b1111;

    assign i_unsigned = (alu_op == 2'b10 && funct3 == 3'b011) ? 1'b1 :
                        (alu_op == 2'b01 && (funct3 == 3'b110 || funct3 == 3'b111)) ? 1'b1 :
			(alu_op == 2'b00 && (funct3 == 3'b100 || funct3 == 3'b101)) ? 1'b1 :	// Required for unsigned loading
                         1'b0;
        
endmodule
