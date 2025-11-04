`timescale 1ns/1ps
`default_nettype none

module ctrl_unit_tb;
    // DUT inputs
    reg [6:0] opcode;

    // DUT outputs
    wire branch;
    wire mem_read;
    wire mem_write;
    wire mem_to_reg;
    wire reg_write;
    wire [1:0] alu_op;
    wire alu_src;
    wire jump;
    wire pc_load;

    // Instantiate DUT
    ctrl_unit dut (
        .opcode(opcode),
        .branch(branch),
        .mem_read(mem_read),
        .mem_write(mem_write),
        .mem_to_reg(mem_to_reg),
        .reg_write(reg_write),
        .alu_op(alu_op),
        .alu_src(alu_src),
        .jump(jump),
        .pc_load(pc_load)
    );

    // Packed expected vector bit mapping (msb -> lsb):
    // [9]  branch
    // [8]  mem_read
    // [7]  mem_write
    // [6]  mem_to_reg
    // [5]  reg_write
    // [4:3] alu_op (2 bits)
    // [2]  alu_src
    // [1]  jump
    // [0]  pc_load
    reg [9:0] expected;

    integer i;
    integer passed = 0;
    integer total  = 0;

    // Test vectors: opcode and expected control pack
    // Fill according to ctrl_unit logic (as provided).
    initial begin
        $display("=== ctrl_unit self-checking testbench ===");

        // Testcases: {opcode, expected}
        // load  (0000011): mem_read=1, mem_to_reg=1, reg_write=1, alu_src=1, alu_op=00
        test(7'b0000011, pack_expected(1'b0, 1'b1, 1'b0, 1'b1, 1'b1, 2'b00, 1'b1, 1'b0, 1'b0));

        // store (0100011): mem_write=1, alu_src=1, alu_op=00
        test(7'b0100011, pack_expected(1'b0, 1'b0, 1'b1, 1'b0, 1'b0, 2'b00, 1'b1, 1'b0, 1'b0));

        // branch (1100011): branch=1, alu_op=01
        test(7'b1100011, pack_expected(1'b1, 1'b0, 1'b0, 1'b0, 1'b0, 2'b01, 1'b0, 1'b0, 1'b0));

        // I-type ALU (0010011): alu_src=1, reg_write=1, alu_op=10
        test(7'b0010011, pack_expected(1'b0, 1'b0, 1'b0, 1'b0, 1'b1, 2'b10, 1'b1, 1'b0, 1'b0));

        // R-type (0110011): reg_write=1, alu_src=0, alu_op=10
        test(7'b0110011, pack_expected(1'b0, 1'b0, 1'b0, 1'b0, 1'b1, 2'b10, 1'b0, 1'b0, 1'b0));

        // LUI (0110111): reg_write=1, alu_src=1, pc_load=1, alu_op=11
        test(7'b0110111, pack_expected(1'b0, 1'b0, 1'b0, 1'b0, 1'b1, 2'b11, 1'b1, 1'b0, 1'b1));

        // AUIPC (0010111): reg_write=1, alu_src=1, pc_load=1, alu_op=00 (per your mapping)
        test(7'b0010111, pack_expected(1'b0, 1'b0, 1'b0, 1'b0, 1'b1, 2'b00, 1'b1, 1'b0, 1'b1));

        // JAL (1101111): jump=1, reg_write=1, default alu_op=00
        test(7'b1101111, pack_expected(1'b0, 1'b0, 1'b0, 1'b0, 1'b1, 2'b00, 1'b0, 1'b1, 1'b0));

        // JALR (1100111): jump=1, reg_write=1
        test(7'b1100111, pack_expected(1'b0, 1'b0, 1'b0, 1'b0, 1'b1, 2'b00, 1'b0, 1'b1, 1'b0));

        // Unknown/default opcode (e.g., 1111111): expect zeros except default alu_op=00
        test(7'b1111111, pack_expected(1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 2'b00, 1'b0, 1'b0, 1'b0));

        $display("=== All tests done: %0d / %0d passed ===", passed, total);
        if (passed != total) begin
            $display("FAILED: some control encodings are incorrect.");
            $finish;
        end else begin
            $display("PASS: ctrl_unit produced expected control signals for all tested opcodes.");
            $finish;
        end
    end

    // Small helper task to apply opcode, wait, and check outputs
    task test(input [6:0] opcode_in, input [9:0] expected_in);
        begin
            total = total + 1;
            opcode = opcode_in;
            expected = expected_in;
            #1; // allow combinational to settle

            // compare each signal, print debug on mismatch
            if ( expected[9] !== branch ) begin
                $display("ERROR: opcode %b: branch expected=%b got=%b", opcode, expected[9], branch);
                $fatal(1);
            end
            if ( expected[8] !== mem_read ) begin
                $display("ERROR: opcode %b: mem_read expected=%b got=%b", opcode, expected[8], mem_read);
                $fatal(1);
            end
            if ( expected[7] !== mem_write ) begin
                $display("ERROR: opcode %b: mem_write expected=%b got=%b", opcode, expected[7], mem_write);
                $fatal(1);
            end
            if ( expected[6] !== mem_to_reg ) begin
                $display("ERROR: opcode %b: mem_to_reg expected=%b got=%b", opcode, expected[6], mem_to_reg);
                $fatal(1);
            end
            if ( expected[5] !== reg_write ) begin
                $display("ERROR: opcode %b: reg_write expected=%b got=%b", opcode, expected[5], reg_write);
                $fatal(1);
            end
            if ( expected[4:3] !== alu_op ) begin
                $display("ERROR: opcode %b: alu_op expected=%02b got=%02b", opcode, expected[4:3], alu_op);
                $fatal(1);
            end
            if ( expected[2] !== alu_src ) begin
                $display("ERROR: opcode %b: alu_src expected=%b got=%b", opcode, expected[2], alu_src);
                $fatal(1);
            end
            if ( expected[1] !== jump ) begin
                $display("ERROR: opcode %b: jump expected=%b got=%b", opcode, expected[1], jump);
                $fatal(1);
            end
            if ( expected[0] !== pc_load ) begin
                $display("ERROR: opcode %b: pc_load expected=%b got=%b", opcode, expected[0], pc_load);
                $fatal(1);
            end

            $display("OK: opcode %b matched expected controls (mem_read=%b mem_write=%b branch=%b reg_write=%b alu_op=%02b alu_src=%b jump=%b pc_load=%b mem_to_reg=%b)",
                opcode,
                mem_read, mem_write, branch, reg_write, alu_op, alu_src, jump, pc_load, mem_to_reg
            );
            passed = passed + 1;
        end
    endtask

    // helper function to pack expected bits into 10-bit vector
    function [9:0] pack_expected(
        input branch_f,
        input mem_read_f,
        input mem_write_f,
        input mem_to_reg_f,
        input reg_write_f,
        input [1:0] alu_op_f,
        input alu_src_f,
        input jump_f,
        input pc_load_f
    );
        pack_expected = {branch_f, mem_read_f, mem_write_f, mem_to_reg_f, reg_write_f, alu_op_f, alu_src_f, jump_f, pc_load_f};
    endfunction

endmodule

`default_nettype wire

