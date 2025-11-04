`timescale 1ns/1ps
`default_nettype none

module pc_tb;

    // DUT inputs
    reg  clk;
    reg  rst;
    reg  branch_select;
    reg  [31:0] imm;

    // DUT output
    wire [31:0] inst_addr;

    // Instantiate DUT
    pc dut (
        .clk(clk),
        .rst(rst),
        .branch_select(branch_select),
        .imm(imm),
        .inst_addr(inst_addr)
    );

    // Generate clock (10 ns period)
    initial clk = 0;
    always #5 clk = ~clk;

    // Test procedure
    initial begin
        $display("==== PC Testbench Start ====");
        $display("Time | rst | branch | imm | inst_addr");
        $display("--------------------------------------");

        // Initialize inputs
        rst = 1;
        branch_select = 0;
        imm = 0;

        // Apply reset
        #10;
        rst = 0;  // release reset

        // Check normal increments
        repeat (3) begin
            @(posedge clk);
            #1 $display("%4t |  %b  |   %b   | %h | %h",
                        $time, rst, branch_select, imm, inst_addr);
        end

        // Apply branch with imm = 8
        @(posedge clk);
        branch_select = 1;
        imm = 8; // will be shifted left (8 << 1 = 16)
        @(posedge clk);
        #1 $display("%4t |  %b  |   %b   | %h | %h",
                    $time, rst, branch_select, imm, inst_addr);

        // Back to sequential
        @(posedge clk);
        branch_select = 0;
        imm = 0;
        @(posedge clk);
        #1 $display("%4t |  %b  |   %b   | %h | %h",
                    $time, rst, branch_select, imm, inst_addr);

        // Apply reset again
        @(posedge clk);
        rst = 1;
        @(posedge clk);
        #1 $display("%4t |  %b  |   %b   | %h | %h",
                    $time, rst, branch_select, imm, inst_addr);
        rst = 0;

        $display("==== PC Testbench Complete ====");
        $finish;
    end

endmodule
`default_nettype wire