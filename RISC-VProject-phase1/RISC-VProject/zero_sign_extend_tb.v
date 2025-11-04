`timescale 1ns/1ps
`default_nettype none

module zero_sign_extend_tb;

    reg  [1:0] alu_op;
    reg  [31:0] i_data;
    reg  [2:0] func3;
    wire [31:0] o_data;

    zero_sign_extend dut (
        .alu_op(alu_op),
        .i_data(i_data),
        .func3(func3),
        .o_data(o_data)
    );

    integer total = 0, passed = 0;
    reg [31:0] expected;

    initial begin
        $display("=== zero_sign_extend Self-Checking Testbench ===");

        // Only active for alu_op == 2'b00
        alu_op = 2'b00;

        // LB (sign extend 8 bits)
        i_data = 32'h00000080; func3 = 3'b000; expected = 32'hFFFFFF80; check();
        i_data = 32'h0000007F; func3 = 3'b000; expected = 32'h0000007F; check();

        // LH (sign extend 16 bits)
        i_data = 32'h00008000; func3 = 3'b001; expected = 32'hFFFF8000; check();
        i_data = 32'h00007FFF; func3 = 3'b001; expected = 32'h00007FFF; check();

        // LW (no change)
        i_data = 32'hDEADBEEF; func3 = 3'b010; expected = 32'hDEADBEEF; check();

        // LBU (zero extend 8 bits)
        i_data = 32'hABC070AB; func3 = 3'b100; expected = 32'h000000AB; check();
        i_data = 32'h000000FF; func3 = 3'b100; expected = 32'h000000FF; check();

        // LHU (zero extend 16 bits)
        i_data = 32'h8000ABCD; func3 = 3'b101; expected = 32'h0000ABCD; check();
        i_data = 32'h0000FFFF; func3 = 3'b101; expected = 32'h0000FFFF; check();

        // Non-load (alu_op != 00) ? expect passthrough (if you used the optional improvement)
        alu_op = 2'b10; i_data = 32'hCAFEBABE; func3 = 3'b000; expected = 32'hCAFEBABE; check();

        $display("=== All tests done: %0d / %0d passed ===", passed, total);
        if (passed != total) $display("FAIL: some zero/sign extension results incorrect.");
        else $display("PASS: zero_sign_extend passed all test cases.");
        $finish;
    end

    task check;
        begin
            total = total + 1;
            #1;
            if (o_data !== expected) begin
                $display("ERROR: func3=%b i_data=%h -> got=%h expected=%h", func3, i_data, o_data, expected);
            end else begin
                $display("OK: func3=%b i_data=%h -> o_data=%h", func3, i_data, o_data);
                passed = passed + 1;
            end
        end
    endtask

endmodule

`default_nettype wire

