module hart #(
    // After reset, the program counter (PC) should be initialized to this
    // address and start executing instructions from there.
    parameter RESET_ADDR = 32'h00000000
) (
    // Global clock.
    input  wire        i_clk,
    // Synchronous active-high reset.
    input  wire        i_rst,
    // Instruction fetch goes through a read only instruction memory (imem)
    // port. The port accepts a 32-bit address (e.g. from the program counter)
    // per cycle and combinationally returns a 32-bit instruction word. This
    // is not representative of a realistic memory interface; it has been
    // modeled as more similar to a DFF or SRAM to simplify phase 3. In
    // later phases, you will replace this with a more realistic memory.
    //
    // 32-bit read address for the instruction memory. This is expected to be
    // 4 byte aligned - that is, the two LSBs should be zero.
    output wire [31:0] o_imem_raddr,
    // Instruction word fetched from memory, available on the same cycle.
    input  wire [31:0] i_imem_rdata,
    // Data memory accesses go through a separate read/write data memory (dmem)
    // that is shared between read (load) and write (stored). The port accepts
    // a 32-bit address, read or write enable, and mask (explained below) each
    // cycle. Reads are combinational - values are available immediately after
    // updating the address and asserting read enable. Writes occur on (and
    // are visible at) the next clock edge.
    //
    // Read/write address for the data memory. This should be 32-bit aligned
    // (i.e. the two LSB should be zero). See `o_dmem_mask` for how to perform
    // half-word and byte accesses at unaligned addresses.
    output wire [31:0] o_dmem_addr,
    // When asserted, the memory will perform a read at the aligned address
    // specified by `i_addr` and return the 32-bit word at that address
    // immediately (i.e. combinationally). It is illegal to assert this and
    // `o_dmem_wen` on the same cycle.
    output wire        o_dmem_ren,
    // When asserted, the memory will perform a write to the aligned address
    // `o_dmem_addr`. When asserted, the memory will write the bytes in
    // `o_dmem_wdata` (specified by the mask) to memory at the specified
    // address on the next rising clock edge. It is illegal to assert this and
    // `o_dmem_ren` on the same cycle.
    output wire        o_dmem_wen,
    // The 32-bit word to write to memory when `o_dmem_wen` is asserted. When
    // write enable is asserted, the byte lanes specified by the mask will be
    // written to the memory word at the aligned address at the next rising
    // clock edge. The other byte lanes of the word will be unaffected.
    output wire [31:0] o_dmem_wdata,
    // The dmem interface expects word (32 bit) aligned addresses. However,
    // WISC-25 supports byte and half-word loads and stores at unaligned and
    // 16-bit aligned addresses, respectively. To support this, the access
    // mask specifies which bytes within the 32-bit word are actually read
    // from or written to memory.
    //
    // To perform a half-word read at address 0x00001002, align `o_dmem_addr`
    // to 0x00001000, assert `o_dmem_ren`, and set the mask to 0b1100 to
    // indicate that only the upper two bytes should be read. Only the upper
    // two bytes of `i_dmem_rdata` can be assumed to have valid data; to
    // calculate the final value of the `lh[u]` instruction, shift the rdata
    // word right by 16 bits and sign/zero extend as appropriate.
    //
    // To perform a byte write at address 0x00002003, align `o_dmem_addr` to
    // `0x00002000`, assert `o_dmem_wen`, and set the mask to 0b1000 to
    // indicate that only the upper byte should be written. On the next clock
    // cycle, the upper byte of `o_dmem_wdata` will be written to memory, with
    // the other three bytes of the aligned word unaffected. Remember to shift
    // the value of the `sb` instruction left by 24 bits to place it in the
    // appropriate byte lane.
    output wire [3:0] o_dmem_mask,
    // The 32-bit word read from data memory. When `o_dmem_ren` is asserted,
    // this will immediately reflect the contents of memory at the specified
    // address, for the bytes enabled by the mask. When read enable is not
    // asserted, or for bytes not set in the mask, the value is undefined.
    input  wire [31:0] i_dmem_rdata,
	// The output `retire` interface is used to signal to the testbench that
    // the CPU has completed and retired an instruction. A single cycle
    // implementation will assert this every cycle; however, a pipelined
    // implementation that needs to stall (due to internal hazards or waiting
    // on memory accesses) will not assert the signal on cycles where the
    // instruction in the writeback stage is not retiring.
    //
    // Asserted when an instruction is being retired this cycle. If this is
    // not asserted, the other retire signals are ignored and may be left invalid.
    output wire        o_retire_valid,
    // The 32 bit instruction word of the instrution being retired. This
    // should be the unmodified instruction word fetched from instruction
    // memory.
    output wire [31:0] o_retire_inst,
    // Asserted if the instruction produced a trap, due to an illegal
    // instruction, unaligned data memory access, or unaligned instruction
    // address on a taken branch or jump.
    output wire        o_retire_trap,
    // Asserted if the instruction is an `ebreak` instruction used to halt the
    // processor. This is used for debugging and testing purposes to end
    // a program.
    output wire        o_retire_halt,
    // The first register address read by the instruction being retired. If
    // the instruction does not read from a register (like `lui`), this
    // should be 5'd0.
    output wire [ 4:0] o_retire_rs1_raddr,
    // The second register address read by the instruction being retired. If
    // the instruction does not read from a second register (like `addi`), this
    // should be 5'd0.
    output wire [ 4:0] o_retire_rs2_raddr,
    // The first source register data read from the register file (in the
    // decode stage) for the instruction being retired. If rs1 is 5'd0, this
    // should also be 32'd0.
    output wire [31:0] o_retire_rs1_rdata,
    // The second source register data read from the register file (in the
    // decode stage) for the instruction being retired. If rs2 is 5'd0, this
    // should also be 32'd0.
    output wire [31:0] o_retire_rs2_rdata,
    // The destination register address written by the instruction being
    // retired. If the instruction does not write to a register (like `sw`),
    // this should be 5'd0.
    output wire [ 4:0] o_retire_rd_waddr,
    // The destination register data written to the register file in the
    // writeback stage by this instruction. If rd is 5'd0, this field is
    // ignored and can be treated as a don't care.
    output wire [31:0] o_retire_rd_wdata,
    // The current program counter of the instruction being retired - i.e.
    // the instruction memory address that the instruction was fetched from.
    output wire [31:0] o_retire_pc,
    // the next program counter after the instruction is retired. For most
    // instructions, this is `o_retire_pc + 4`, but must be the branch or jump
    // target for *taken* branches and jumps.
    output wire [31:0] o_retire_next_pc

`ifdef RISCV_FORMAL
    ,`RVFI_OUTPUTS,
`endif
);

  // Fill in your implementation here.
  // ---------------------------------------------------------------------
 // Program Counter and Instruction Fetch
 // ---------------------------------------------------------------------
 wire [31:0] pc_current;
 wire [31:0] pc_next_target;
 wire [31:0] pc_next_i_addr;
 wire pc_branch_select;

 pc pc_inst (
 .jump_addr (pc_next_target),
 .clk (i_clk),
 .rst (i_rst),
 .branch_select(pc_branch_select),
 .inst_addr (pc_current),
 .next_addr (pc_next_i_addr)
 );

 assign o_imem_raddr = pc_current;

 // Fetch the instruction word
 wire [31:0] inst_word = i_imem_rdata;

 // ---------------------------------------------------------------------
 // Instruction Format Decode and Immediate Generation
 // ---------------------------------------------------------------------
 wire [6:0] inst_opcode = inst_word[6:0];
 wire [2:0] inst_funct3 = inst_word[14:12];
 wire inst_funct7b5 = inst_word[30];
 wire [4:0] inst_rs1 = inst_word[19:15];
 wire [4:0] inst_rs2 = inst_word[24:20];
 wire [4:0] inst_rd = inst_word[11:7];

 wire [5:0] inst_format;
 instruction_dec instruction_dec_inst (
 .opcode (inst_opcode),
 .format (inst_format)
 );

 wire [31:0] imm_value;
 imm imm_inst (
 .i_inst (inst_word),
 .i_format (inst_format),
 .o_immediate(imm_value)
 );

 // Immediate type indicator (I/L/JALR) (Used to indicate ALU control about immediate instructions to avoid subtraction for even if func7 bit is 1)
 wire is_imm_instruction = inst_format[1];

 // ---------------------------------------------------------------------
 // Control Signals
 // ---------------------------------------------------------------------
 wire ctrl_branch;
 wire ctrl_mem_read;
 wire ctrl_mem_write;
 wire ctrl_mem_to_reg;
 wire ctrl_reg_write;
 wire [1:0] ctrl_alu_op;
 wire ctrl_alu_src;
 wire ctrl_jump;
 wire ctrl_pc_load;
 wire ctrl_jalr;
 wire ctrl_halt;
 wire [31:0] wb_data_mem_or_alu;
 wire [31:0] wb_data;

 ctrl_unit ctrl_inst (
 .opcode (inst_opcode),
 .branch (ctrl_branch),
 .mem_read (ctrl_mem_read),
 .mem_write (ctrl_mem_write),
 .mem_to_reg (ctrl_mem_to_reg),
 .reg_write (ctrl_reg_write),
 .alu_op (ctrl_alu_op),
 .alu_src (ctrl_alu_src),
 .jump (ctrl_jump),
 .jalr (ctrl_jalr),
 .pc_load (ctrl_pc_load),
 .halt (ctrl_halt)
 );

 // ---------------------------------------------------------------------
 // Register File
 // ---------------------------------------------------------------------
 wire [31:0] rf_rs1_data;
 wire [31:0] rf_rs2_data;
 rf #(.BYPASS_EN(0)) rf (
 .i_clk (i_clk),
 .i_rst (i_rst),
 .i_rs1_raddr(inst_rs1),
 .o_rs1_rdata(rf_rs1_data),
 .i_rs2_raddr(inst_rs2),
 .o_rs2_rdata(rf_rs2_data),
 .i_rd_wen (ctrl_reg_write),
 .i_rd_waddr(inst_rd),
 .i_rd_wdata(wb_data)
 );

 // ---------------------------------------------------------------------
 // ALU Control
 // ---------------------------------------------------------------------
 wire [3:0] alu_instr_nib = {inst_funct7b5, inst_funct3};
 wire [3:0] alu_ctrl_sel;
 wire alu_i_unsigned;
 alu_cntrl alu_cntrl_inst (
 .alu_op (ctrl_alu_op),
 .instr (alu_instr_nib),
 .is_imm (is_imm_instruction),
 .alu_ctrl (alu_ctrl_sel),
 .i_unsigned(alu_i_unsigned)
 );

 // ---------------------------------------------------------------------
 // ALU Execution
 // ---------------------------------------------------------------------
 // Determine operands: op2 uses immediate when alu_src is asserted.
 wire [31:0] alu_op2 = ctrl_alu_src ? imm_value : rf_rs2_data;
 // For AUIPC (pc_load), ALU op1 should be PC; otherwise rs1.
 wire [31:0] alu_op1 = ctrl_pc_load ? pc_current : rf_rs1_data;
 wire [31:0] alu_result;
 wire alu_branch_taken;
 
 alu alu_inst (
 .i_opsel (alu_ctrl_sel),
 .i_unsigned(alu_i_unsigned),
 .i_op1 (alu_op1),
 .i_op2 (alu_op2),
 .o_result (alu_result),
 .branch (alu_branch_taken)
 );

 // ---------------------------------------------------------------------
 // Branch and Jump Target
 // ---------------------------------------------------------------------
 wire [31:0] branch_target;
 branch_logic branch_logic_inst (
 .inst_addr (pc_current),
 .rs1 (rf_rs1_data),
 .imm (imm_value),
 .branch (ctrl_branch),
 .branch_cond (alu_branch_taken),
 .jump (ctrl_jump),
 .jalr (ctrl_jalr),
 .branch_addr (branch_target)
 );

 // Branch select: take branch if jump is asserted or branch condition is true.
 assign pc_branch_select = ctrl_jump | (ctrl_branch & alu_branch_taken);
 assign pc_next_target = branch_target;

 // ---------------------------------------------------------------------
 // Data Memory Interface
 // ---------------------------------------------------------------------
 assign o_dmem_addr = {alu_result[31:2], 2'b00};  // Always force zero the last 2 bits of data memory address for word alignment
 // Compute byte mask for stores/loads
 wire [1:0] dmem_off = alu_result[1:0];
 reg [3:0] dmem_mask;
 always @(*) begin
  case (inst_funct3)
    // Byte loads/stores (LB, LBU, SB)
    //3'b000, 3'b100: dmem_mask[o_dmem_addr[1:0]] = 1'b1;
    3'b000, 3'b100: dmem_mask = 4'b0001 << dmem_off;
    // Halfword loads/stores (LH, LHU, SH)
    3'b001, 3'b101: begin
      case (dmem_off)
        2'b00: dmem_mask = 4'b0011;
        2'b10: dmem_mask = 4'b1100;
        default: dmem_mask = 4'b0000; // misaligned halfword access
      endcase
    end

    // Word loads/stores (LW, SW)
    3'b010: begin
      dmem_mask = (dmem_off == 2'b00) ? 4'b1111 : 4'b0000; // misaligned word
    end

    default: dmem_mask = 4'b0000;
  endcase
 end

 // Store data to memory from rf_rs2_data, shifted to correct byte lanes
 wire [4:0] store_shift_amt = {dmem_off, 3'b000};
 wire [31:0] store_shifted = rf_rs2_data << store_shift_amt;

 assign o_dmem_mask = dmem_mask;
 assign o_dmem_ren = ctrl_mem_read;
 assign o_dmem_wen = ctrl_mem_write;
 assign o_dmem_wdata = store_shifted;

 // ---------------------------------------------------------------------
 // Load Data Alignment and Extension
 // ---------------------------------------------------------------------
 // Shift the read data based on byte offset, then extend using
 // zero_sign_extend. The shift amount is 8 * offset.
 wire [4:0] load_shift_amt = {dmem_off, 3'b000};
 wire [31:0] load_shifted = i_dmem_rdata >> load_shift_amt;
 wire [31:0] load_extended;
 zero_sign_extend zero_sign_extend_inst (
 .alu_op (ctrl_alu_op),
 .i_data (load_shifted),
 .func3 (inst_funct3),
 .o_data (load_extended)
 );

 // ---------------------------------------------------------------------
 // Writeback Selection
 // ---------------------------------------------------------------------
 // Data from ALU or memory. For loads, mem_to_reg selects the extended
 // memory data; otherwise use ALU result.
 assign wb_data_mem_or_alu = ctrl_mem_to_reg ? load_extended : alu_result;
 // For JAL/JALR, write PC4 into rd
 assign wb_data = ctrl_jump ? (pc_current + 32'd4) : wb_data_mem_or_alu;

 // ---------------------------------------------------------------------
 // Retire and Register Writeback
 // ---------------------------------------------------------------------
 // Retire every instruction after reset
 assign o_retire_valid = ~i_rst;
 assign o_retire_inst = inst_word;
 assign o_retire_trap = 1'b0;
 assign o_retire_halt = ctrl_halt;
 assign o_retire_rs1_raddr = inst_rs1;
 assign o_retire_rs2_raddr = inst_rs2;
 assign o_retire_rs1_rdata = rf_rs1_data;
 assign o_retire_rs2_rdata = rf_rs2_data;
 assign o_retire_rd_waddr = (ctrl_reg_write) ? inst_rd : 5'b0;
 assign o_retire_rd_wdata = wb_data;
 assign o_retire_pc = pc_current;
 assign o_retire_next_pc = pc_next_i_addr;	//Advait fix: This can be branch/jump target as well (Not pc_current + 4)

 // Connect writeback data to register file
 // (The rf module uses o_retire_rd_wdata via output port in instantiation)
    

endmodule

`default_nettype wire

