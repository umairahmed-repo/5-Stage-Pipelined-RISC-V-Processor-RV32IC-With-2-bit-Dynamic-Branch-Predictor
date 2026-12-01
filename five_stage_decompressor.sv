`include "five_stage_defines.svh"

module proj_decompressor (

	output logic [`BASE_INST_WIDTH-1:0] dcInstOut,
	input  logic [`BASE_INST_WIDTH-1:0] dcInstIn32bit

);

	logic [`COMP_INST_WIDTH-1:0] dcInstIn;	
	assign dcInstIn = dcInstIn32bit[15:0];

	//check if instruction is compressed
	logic isCompressed;
	assign isCompressed = ((dcInstIn32bit[1:0] == 2'b11) ? 0 : 1);				

	logic [1:0] dcOpcode;
	logic [2:0] dcFunct3;
	logic [3:0] dcFunct4;

	assign dcOpcode = dcInstIn[1:0];
	assign dcFunct3 = dcInstIn[15:13];
	assign dcFunct4 = dcInstIn[15:12];

	logic [2:0] rd3Bit, rs1_3Bit, rs2_3Bit;
	logic [4:0] rs1_5Bit, rs2_5Bit;

	assign rd3Bit   = dcInstIn[4:2];
	assign rs1_3Bit = dcInstIn[9:7];
	assign rs2_3Bit = dcInstIn[4:2];
	assign rs1_5Bit = dcInstIn[11:7];
	assign rs2_5Bit = dcInstIn[6:2];

	logic [11:0] lwImm, swImm, iTypeImm;
	logic [5:0]  slliImm, sraiImm;
	logic [19:0] luiImm, jumpImm;
	logic [11:0] branchImm;

	assign lwImm     = {5'b0, dcInstIn[5], dcInstIn[12:10], dcInstIn[6], 2'b00};
	assign swImm     = {5'b0, dcInstIn[5], dcInstIn[12:10], dcInstIn[6], 2'b00};
	assign slliImm   = {1'b0, dcInstIn[6:2]}; 			// same for srli
	assign sraiImm   = {1'b0, dcInstIn[6:2]};
	assign iTypeImm  = {{6{dcInstIn[12]}}, dcInstIn[12], dcInstIn[6:2]};
	assign luiImm    = {{14{dcInstIn[12]}}, dcInstIn[12], dcInstIn[6:2]};
	assign branchImm = {{4{dcInstIn[12]}}, dcInstIn[12], dcInstIn[6], dcInstIn[5], dcInstIn[2], dcInstIn[11:10], dcInstIn[4:3]};
	assign jumpImm   = {{9{dcInstIn[12]}}, dcInstIn[12], dcInstIn[8], dcInstIn[10:9], dcInstIn[6], dcInstIn[7], dcInstIn[2], dcInstIn[11], dcInstIn[5], dcInstIn[4:3]};

	always @(*)
	begin
		if (isCompressed) begin
			case (dcOpcode)

				//CL and CS
				2'b00:	begin
					//lw
					if(dcFunct3 == 3'b010)
						dcInstOut = {lwImm, {2'b01, rs1_3Bit}, 3'b010, {2'b01, rd3Bit}, 7'b0000011};
					//sw
					else if(dcFunct3 == 3'b110)
						dcInstOut = {swImm[11:5], {2'b01, rs2_3Bit}, {2'b01, rs1_3Bit}, 3'b010, swImm[4:0], 7'b0100011};
					//nop if invalid instruction
					else	
						dcInstOut = {7'b0000000, 5'b00000, 5'b00000, 3'b000, 5'b00000, 7'b0110011};
				end

				//CR
				2'b10:	begin
					//c.add
					if({dcInstIn[15:13], dcInstIn[12]} == 4'b1001 && rs2_5Bit != 5'b00000 && rs1_5Bit != 5'b00000)
						dcInstOut = {7'b0000000, rs2_5Bit, rs1_5Bit, 3'b000, rs1_5Bit, 7'b0110011};
					
					//c.mv
					else if({dcInstIn[15:13], dcInstIn[12]} == 4'b1000 && rs2_5Bit != 5'b00000)
						dcInstOut = {7'b0000000, rs2_5Bit, 5'b00000, 3'b000, rs1_5Bit, 7'b0110011};
					
					//c.slli
					else if(dcInstIn[15:13] == 3'b000)
						dcInstOut = {6'b000000, slliImm, rs1_5Bit, 3'b001, rs1_5Bit, 7'b0010011};

					//c.jalr
					else if({dcInstIn[15:13], dcInstIn[12]} == 4'b1001 && rs1_5Bit != 5'b00000)
						dcInstOut = {12'b0, rs1_5Bit, 3'b000, 5'b00001, 7'b1100111};

					//c.jr
					else if({dcInstIn[15:13], dcInstIn[12]} == 4'b1000 && rs1_5Bit != 5'b00000)
						dcInstOut = {12'b0, rs1_5Bit, 3'b000, 5'b00000, 7'b1100111};

					//nop if invalid instruction
					else
						dcInstOut = {7'b0000000, 5'b00000, 5'b00000, 3'b000, 5'b00000, 7'b0110011};
				end

				//CI, CB, CS, CJ
				2'b01:	begin

					//c.sub
					if(dcInstIn[15:10] == 6'b100011 && dcInstIn[6:5] == 2'b00)
						dcInstOut = {7'b0100000, {2'b01, rs2_3Bit}, {2'b01, rs1_3Bit}, 3'b000, {2'b01, rs1_3Bit}, 7'b0110011};

					//c.xor
					else if(dcInstIn[15:10] == 6'b100011 && dcInstIn[6:5] == 2'b01)
						dcInstOut = {7'b0000000, {2'b01, rs2_3Bit}, {2'b01, rs1_3Bit}, 3'b100, {2'b01, rs1_3Bit}, 7'b0110011};

					//c.or
					else if(dcInstIn[15:10] == 6'b100011 && dcInstIn[6:5] == 2'b10)
						dcInstOut = {7'b0000000, {2'b01, rs2_3Bit}, {2'b01, rs1_3Bit}, 3'b110, {2'b01, rs1_3Bit}, 7'b0110011};

					//c.and
					else if(dcInstIn[15:10] == 6'b100011 && dcInstIn[6:5] == 2'b11)
						dcInstOut = {7'b0000000, {2'b01, rs2_3Bit}, {2'b01, rs1_3Bit}, 3'b111, {2'b01, rs1_3Bit}, 7'b0110011};

					//c.andi
					else if(dcFunct3 == 3'b100 && dcInstIn[11:10] == 2'b10)
						dcInstOut = {iTypeImm, {2'b01, rs1_3Bit}, 3'b111, {2'b01, rs1_3Bit}, 7'b0010011};

					//c.srai
					else if(dcFunct3 == 3'b100 && dcInstIn[11:10] == 2'b01)
						dcInstOut = {6'b010000, sraiImm, {2'b01, rs1_3Bit}, 3'b101, {2'b01, rs1_3Bit}, 7'b0010011};

					//c.srli
					else if(dcFunct3 == 3'b100 && dcInstIn[11:10] == 2'b00)
						dcInstOut = {6'b000000, slliImm, {2'b01, rs1_3Bit}, 3'b101, {2'b01, rs1_3Bit}, 7'b0010011};

					//c.addi
					else if(dcFunct3 == 3'b000)
						dcInstOut = {iTypeImm, rs1_5Bit, 3'b000, rs1_5Bit, 7'b0010011};

					//c.lui
					else if(dcFunct3 == 3'b011 && {dcInstIn[12], dcInstIn[6:2]} != 6'b000000 && dcInstIn[11:7] != 5'b00010)
						dcInstOut = {luiImm, rs1_5Bit, 7'b0110111};

					//c.li
					else if(dcFunct3 == 3'b010)
						dcInstOut = {iTypeImm, 5'b00000, 3'b000, rs1_5Bit, 7'b0010011};

					//c.bnez
					else if(dcFunct3 == 3'b111)
						dcInstOut = {branchImm[11], branchImm[9:4], 5'b00000, {2'b01, rs1_3Bit}, 3'b001, branchImm[3:0], branchImm[10], 7'b1100011};

					//c.beqz
					else if(dcFunct3 == 3'b110)
						dcInstOut = {branchImm[11], branchImm[9:4], 5'b00000, {2'b01, rs1_3Bit}, 3'b000, branchImm[3:0], branchImm[10], 7'b1100011};

					//c.j
					else if(dcFunct3 == 3'b101)
						dcInstOut = {jumpImm[19], jumpImm[9:0], jumpImm[10], jumpImm[18:11], 5'b00000, 7'b1101111};

					//c.jal
					else if(dcFunct3 == 3'b001)
						dcInstOut = {jumpImm[19], jumpImm[9:0], jumpImm[10], jumpImm[18:11], 5'b00001, 7'b1101111};

					//nop if invalid instruction
					else
						dcInstOut = {7'b0000000, 5'b00000, 5'b00000, 3'b000, 5'b00000, 7'b0110011};

				end
			
				default : dcInstOut = {7'b0000000, 5'b00000, 5'b00000, 3'b000, 5'b00000, 7'b0110011};

			endcase
		end
		else begin	
			dcInstOut = dcInstIn32bit;
		end
	end

endmodule
