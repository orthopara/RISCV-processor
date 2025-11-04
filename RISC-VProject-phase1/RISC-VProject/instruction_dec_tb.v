`timescale 1ns/1ps
`default_nettype none

module instruction_dec_tb;

    // DUT inputs
    reg [6:0] opcode;

    // DUT outputs
    wire [5:0] format;

    // Instantiate the DUT
    instruction_dec dut (
        .opcode(opcode),
        .format(format)
    );

    integer total = 0;
    integer passed = 0;

    // Expected vector for each test
    reg [5:0] expected;

    initial begin
        $display("=== instruction_dec Self-Checking Testbench ===");

        // R-type: 0110011
        test(7'b0110011, 6'b000001);

        // I-type: 0010011
        test(7'b0010011, 6'b000010);

        // Load (I/L-type): 0000011
        test(7'b0000011, 6'b000010);

        // S-type: 0100011
        test(7'b0100011, 6'b000100);

        // B-type: 1100011
        test(7'b1100011, 6'b001000);

        // U-type (LUI): 0110111
        test(7'b0110111, 6'b010000);

        // U-type (AUIPC): 0010111
        test(7'b0010111, 6'b010000);

        // J-type (JAL): 1101111
        test(7'b1101111, 6'b100000);

        // J-type (JALR): 1100111
        test(7'b1100111, 6'b100000);

        // Unknown opcode ? all zeros
        test(7'b1111111, 6'b000000);

        $display("=== All tests complete: %0d / %0d passed ===", passed, total);
        if (passed != total) begin
            $display("FAIL: Some instruction format decodings incorrect.");
            $finish;
        end else begin
            $display("PASS: instruction_dec produced correct formats for all opcodes.");
            $finish;
        end
    end

    // Self-checking task
    task test(input [6:0] opcode_in, input [5:0] expected_in);
        reg [5:0] mismatch_mask;
        integer bitcount;
        begin
            opcode = opcode_in;
            expected = expected_in;
            #1; // allow combinational logic to settle
            total = total + 1;

            mismatch_mask = (format ^ expected);

            // Count number of 1 bits in format (only 1 bit should be set for valid opcodes)
            bitcount = format[0] + format[1] + format[2] + format[3] + format[4] + format[5];

            if (mismatch_mask !== 6'b0) begin
                $display("ERROR: opcode %b ? got format=%b expected=%b", opcode, format, expected);
                $fatal(1);
            end else if (bitcount > 1) begin
                $display("ERROR: opcode %b ? multiple format bits asserted (%b)", opcode, format);
                $fatal(1);
            end else begin
                $display("OK: opcode %b ? format %b", opcode, format);
                passed = passed + 1;
            end
        end
    endtask

endmodule

`default_nettype wire

