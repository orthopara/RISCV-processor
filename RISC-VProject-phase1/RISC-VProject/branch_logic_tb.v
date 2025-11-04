`timescale 1ns/1ps
`default_nettype none

module branch_logic_tb;

    // DUT inputs
    reg  [31:0] inst_addr;
    reg  [31:0] rs1;
    reg  [31:0] imm;
    reg         branch;
    reg         branch_cond;
    reg         jump;
    reg         jalr;

    // DUT output
    wire [31:0] branch_addr;

    // Instantiate DUT
    branch_logic dut (
        .inst_addr(inst_addr),
        .rs1(rs1),
        .imm(imm),
        .branch(branch),
        .branch_cond(branch_cond),
        .jump(jump),
        .jalr(jalr),
        .branch_addr(branch_addr)
    );

    integer total = 0;
    integer passed = 0;
    reg [31:0] expected;

    initial begin
        $display("=== branch_logic Self-Checking Testbench ===");

        // Test 1: Branch not taken
        test_case(32'h1000, 32'h2000, 32'd8, 1'b1, 1'b0, 1'b0, 1'b0, 32'h1000 + 8); // branch_cond=0 but jump=0, jalr=0 (not taken)
        
        // Test 2: Branch taken
        test_case(32'h1000, 32'h2000, 32'd8, 1'b1, 1'b1, 1'b0, 1'b0, 32'h1000 + 8);

        // Test 3: Jump (JAL)
        test_case(32'h2000, 32'h0, 32'd12, 1'b0, 1'b0, 1'b1, 1'b0, 32'h2000 + 12);

        // Test 4: JALR (target = rs1 + imm, LSB forced 0)
        test_case(32'h0, 32'h1234, 32'd5, 1'b0, 1'b0, 1'b1, 1'b1, (32'h1234 + 5) & 32'hFFFFFFFE);

        // Test 5: Branch and jump both asserted (priority ? jump)
        test_case(32'h3000, 32'h0, 32'd16, 1'b1, 1'b1, 1'b1, 1'b0, 32'h3000 + 16);

        // Test 6: JALR with negative imm
        test_case(32'h0, 32'h1000, -32'sd4, 1'b0, 1'b0, 1'b1, 1'b1, (32'h1000 - 4) & 32'hFFFFFFFE);

        // Test 7: Regular branch with negative offset
        test_case(32'h4000, 32'h0, -32'sd12, 1'b1, 1'b1, 1'b0, 1'b0, 32'h4000 - 12);

        // Test 8: No branch/jump active
        test_case(32'h5000, 32'h0, 32'd20, 1'b0, 1'b0, 1'b0, 1'b0, 32'h5000 + 20);

        $display("=== All tests complete: %0d / %0d passed ===", passed, total);
        if (passed != total)
            $display("FAIL: Some branch address computations incorrect.");
        else
            $display("PASS: branch_logic produced correct branch addresses for all cases.");
        $finish;
    end

    // Task for self-checking
    task test_case(
        input [31:0] i_inst_addr,
        input [31:0] i_rs1,
        input [31:0] i_imm,
        input i_branch,
        input i_branch_cond,
        input i_jump,
        input i_jalr,
        input [31:0] expected_addr
    );
        begin
            inst_addr   = i_inst_addr;
            rs1         = i_rs1;
            imm         = i_imm;
            branch      = i_branch;
            branch_cond = i_branch_cond;
            jump        = i_jump;
            jalr        = i_jalr;

            #1; // settle
            total = total + 1;

            if (branch_addr !== expected_addr) begin
                $display("ERROR: inst_addr=%h rs1=%h imm=%0d branch=%b cond=%b jump=%b jalr=%b",
                         inst_addr, rs1, imm, branch, branch_cond, jump, jalr);
                $display("  ? got %h expected %h", branch_addr, expected_addr);
            end else begin
                $display("OK: inst_addr=%h ? branch_addr=%h", inst_addr, branch_addr);
                passed = passed + 1;
            end
        end
    endtask

endmodule

`default_nettype wire
