module zero_sign_extend (
    input  wire [1:0] alu_op,
    input  wire [31:0] i_data,
    input wire [2:0] func3,
    output wire [31:0] o_data
);
    wire [31:0] sign_extended;
    wire [31:0] zero_extended;

    assign o_data = (alu_op == 2'b00) ? (
                            func3 == 3'b000 ? {{24{i_data[7]}}, i_data[7:0]} : // LB, SB
                            func3 == 3'b001 ? {{16{i_data[15]}}, i_data[15:0]} : // LH, SH
                            func3 == 3'b100 ? {{24{1'b0}}, i_data[7:0]} : // LBU
                            func3 == 3'b101 ? {{16{1'b0}}, i_data[15:0]} : // LHU
                            func3 == 3'b010 ? i_data : // LW, SW
			    32'b0
		    ) : i_data;		// Pass data as it is for other alu_op values

endmodule
