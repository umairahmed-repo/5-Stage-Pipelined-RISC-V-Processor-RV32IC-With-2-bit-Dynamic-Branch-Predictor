`include "five_stage_defines.svh"

module proj_decompressor (

	input  logic [`BASE_INST_WIDTH-1:0] dc_inst_in,		// Raw 32 bit input to decompressor
	output logic [`BASE_INST_WIDTH-1:0] dc_inst_out		// Decompressed instruction

);

	logic [`COMP_INST_WIDTH-1:0] dc_inst_raw;
	assign dc_inst_raw = dc_inst_in[15:0];

	// Check if instruction is compressed
	logic dc_is_compressed;
	assign dc_is_compressed = ~(dc_inst_in[1:0] == 2'b11);

	logic [1:0] dc_inst_opcode;
	logic [2:0] dc_inst_funct3;
	logic [3:0] dc_inst_funct4;

	assign dc_inst_opcode = dc_inst_raw[1:0];
	assign dc_inst_funct3 = dc_inst_raw[15:13];
	assign dc_inst_funct4 = dc_inst_raw[15:12];

	logic [2:0] rd_3bit, rs1_3Bit, rs2_3Bit;
	logic [4:0] rs1_5Bit, rs2_5Bit;

	assign rd_3bit  = dc_inst_raw[4:2];
	assign rs1_3Bit = dc_inst_raw[9:7];
	assign rs2_3Bit = dc_inst_raw[4:2];
	assign rs1_5Bit = dc_inst_raw[11:7];
	assign rs2_5Bit = dc_inst_raw[6:2];

	logic [11:0] dc_lw_imm, dc_sw_imm, dc_itype_imm;
	logic [5:0]  dc_slli_imm, dc_srai_imm;
	logic [19:0] dc_lui_imm, dc_jump_imm;
	logic [11:0] dc_branch_imm;

	assign dc_lw_imm     = {5'b0, dc_inst_raw[5], dc_inst_raw[12:10], dc_inst_raw[6], 2'b00};
	assign dc_sw_imm     = {5'b0, dc_inst_raw[5], dc_inst_raw[12:10], dc_inst_raw[6], 2'b00};
	assign dc_slli_imm   = {1'b0, dc_inst_raw[6:2]}; 			// same for srli
	assign dc_srai_imm   = {1'b0, dc_inst_raw[6:2]};
	assign dc_itype_imm  = {{6{dc_inst_raw[12]}}, dc_inst_raw[12], dc_inst_raw[6:2]};
	assign dc_lui_imm    = {{14{dc_inst_raw[12]}}, dc_inst_raw[12], dc_inst_raw[6:2]};
	assign dc_branch_imm = {{4{dc_inst_raw[12]}}, dc_inst_raw[12], dc_inst_raw[6], dc_inst_raw[5], dc_inst_raw[2], dc_inst_raw[11:10], dc_inst_raw[4:3]};
	assign dc_jump_imm   = {{9{dc_inst_raw[12]}}, dc_inst_raw[12], dc_inst_raw[8], dc_inst_raw[10:9], dc_inst_raw[6], dc_inst_raw[7], dc_inst_raw[2], dc_inst_raw[11], dc_inst_raw[5], dc_inst_raw[4:3]};

	always @(*) begin
		if (dc_is_compressed) begin
			case (dc_inst_opcode)

				//CL and CS
				2'b00:	begin
					//lw
					if(dc_inst_funct3 == 3'b010)
						dc_inst_out = {dc_lw_imm, {2'b01, rs1_3Bit}, 3'b010, {2'b01, rd_3bit}, 7'b0000011};
					//sw
					else if(dc_inst_funct3 == 3'b110)
						dc_inst_out = {dc_sw_imm[11:5], {2'b01, rs2_3Bit}, {2'b01, rs1_3Bit}, 3'b010, dc_sw_imm[4:0], 7'b0100011};
					//nop if invalid instruction
					else	
						dc_inst_out = {7'b0000000, 5'b00000, 5'b00000, 3'b000, 5'b00000, 7'b0110011};
				end

				//CR
				2'b10:	begin
					//c.add
					if({dc_inst_raw[15:13], dc_inst_raw[12]} == 4'b1001 && rs2_5Bit != 5'b00000 && rs1_5Bit != 5'b00000)
						dc_inst_out = {7'b0000000, rs2_5Bit, rs1_5Bit, 3'b000, rs1_5Bit, 7'b0110011};
					
					//c.mv
					else if({dc_inst_raw[15:13], dc_inst_raw[12]} == 4'b1000 && rs2_5Bit != 5'b00000)
						dc_inst_out = {7'b0000000, rs2_5Bit, 5'b00000, 3'b000, rs1_5Bit, 7'b0110011};
					
					//c.slli
					else if(dc_inst_raw[15:13] == 3'b000)
						dc_inst_out = {6'b000000, dc_slli_imm, rs1_5Bit, 3'b001, rs1_5Bit, 7'b0010011};

					//c.jalr
					else if({dc_inst_raw[15:13], dc_inst_raw[12]} == 4'b1001 && rs1_5Bit != 5'b00000)
						dc_inst_out = {12'b0, rs1_5Bit, 3'b000, 5'b00001, 7'b1100111};

					//c.jr
					else if({dc_inst_raw[15:13], dc_inst_raw[12]} == 4'b1000 && rs1_5Bit != 5'b00000)
						dc_inst_out = {12'b0, rs1_5Bit, 3'b000, 5'b00000, 7'b1100111};

					//nop if invalid instruction
					else
						dc_inst_out = {7'b0000000, 5'b00000, 5'b00000, 3'b000, 5'b00000, 7'b0110011};
				end

				//CI, CB, CS, CJ
				2'b01:	begin

					//c.sub
					if(dc_inst_raw[15:10] == 6'b100011 && dc_inst_raw[6:5] == 2'b00)
						dc_inst_out = {7'b0100000, {2'b01, rs2_3Bit}, {2'b01, rs1_3Bit}, 3'b000, {2'b01, rs1_3Bit}, 7'b0110011};

					//c.xor
					else if(dc_inst_raw[15:10] == 6'b100011 && dc_inst_raw[6:5] == 2'b01)
						dc_inst_out = {7'b0000000, {2'b01, rs2_3Bit}, {2'b01, rs1_3Bit}, 3'b100, {2'b01, rs1_3Bit}, 7'b0110011};

					//c.or
					else if(dc_inst_raw[15:10] == 6'b100011 && dc_inst_raw[6:5] == 2'b10)
						dc_inst_out = {7'b0000000, {2'b01, rs2_3Bit}, {2'b01, rs1_3Bit}, 3'b110, {2'b01, rs1_3Bit}, 7'b0110011};

					//c.and
					else if(dc_inst_raw[15:10] == 6'b100011 && dc_inst_raw[6:5] == 2'b11)
						dc_inst_out = {7'b0000000, {2'b01, rs2_3Bit}, {2'b01, rs1_3Bit}, 3'b111, {2'b01, rs1_3Bit}, 7'b0110011};

					//c.andi
					else if(dc_inst_funct3 == 3'b100 && dc_inst_raw[11:10] == 2'b10)
						dc_inst_out = {dc_itype_imm, {2'b01, rs1_3Bit}, 3'b111, {2'b01, rs1_3Bit}, 7'b0010011};

					//c.srai
					else if(dc_inst_funct3 == 3'b100 && dc_inst_raw[11:10] == 2'b01)
						dc_inst_out = {6'b010000, dc_srai_imm, {2'b01, rs1_3Bit}, 3'b101, {2'b01, rs1_3Bit}, 7'b0010011};

					//c.srli
					else if(dc_inst_funct3 == 3'b100 && dc_inst_raw[11:10] == 2'b00)
						dc_inst_out = {6'b000000, dc_slli_imm, {2'b01, rs1_3Bit}, 3'b101, {2'b01, rs1_3Bit}, 7'b0010011};

					//c.addi
					else if(dc_inst_funct3 == 3'b000)
						dc_inst_out = {dc_itype_imm, rs1_5Bit, 3'b000, rs1_5Bit, 7'b0010011};

					//c.lui
					else if(dc_inst_funct3 == 3'b011 && {dc_inst_raw[12], dc_inst_raw[6:2]} != 6'b000000 && dc_inst_raw[11:7] != 5'b00010)
						dc_inst_out = {dc_lui_imm, rs1_5Bit, 7'b0110111};

					//c.li
					else if(dc_inst_funct3 == 3'b010)
						dc_inst_out = {dc_itype_imm, 5'b00000, 3'b000, rs1_5Bit, 7'b0010011};

					//c.bnez
					else if(dc_inst_funct3 == 3'b111)
						dc_inst_out = {dc_branch_imm[11], dc_branch_imm[9:4], 5'b00000, {2'b01, rs1_3Bit}, 3'b001, dc_branch_imm[3:0], dc_branch_imm[10], 7'b1100011};

					//c.beqz
					else if(dc_inst_funct3 == 3'b110)
						dc_inst_out = {dc_branch_imm[11], dc_branch_imm[9:4], 5'b00000, {2'b01, rs1_3Bit}, 3'b000, dc_branch_imm[3:0], dc_branch_imm[10], 7'b1100011};

					//c.j
					else if(dc_inst_funct3 == 3'b101)
						dc_inst_out = {dc_jump_imm[19], dc_jump_imm[9:0], dc_jump_imm[10], dc_jump_imm[18:11], 5'b00000, 7'b1101111};

					//c.jal
					else if(dc_inst_funct3 == 3'b001)
						dc_inst_out = {dc_jump_imm[19], dc_jump_imm[9:0], dc_jump_imm[10], dc_jump_imm[18:11], 5'b00001, 7'b1101111};

					//nop if invalid instruction
					else
						dc_inst_out = {7'b0000000, 5'b00000, 5'b00000, 3'b000, 5'b00000, 7'b0110011};

				end
			
				default : dc_inst_out = {7'b0000000, 5'b00000, 5'b00000, 3'b000, 5'b00000, 7'b0110011};

			endcase
		end
		else begin	
			dc_inst_out = dc_inst_in;
		end
	end

endmodule
