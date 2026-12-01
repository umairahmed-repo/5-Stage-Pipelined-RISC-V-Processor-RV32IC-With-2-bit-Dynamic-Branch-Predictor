`include "five_stage_defines.svh"

module proj_immGen (

	output logic [`IMM_GEN_WIDTH-1:0] 	igImmOut,
	input  logic [`IMM_GEN_WIDTH-1:0] 	igInstruction,
	input  logic [2:0] 			igImmSel
	// 000 R Type
	// 001 I Type 
	// 010 S Type
	// 011 B Type
	// 100 U type
	// 101 J Type
	// 110 Shift Type

);

	logic [4:0]  shiftTypeImm;
	logic [11:0] iTypeImm, sTypeImm;
	logic [12:0] bTypeImm;
	logic [20:0] jTypeImm;
	logic [19:0] uTypeImm;

	assign iTypeImm = igInstruction[31:20];
	assign sTypeImm = {igInstruction[31:25], igInstruction[11:7]};
	assign bTypeImm = {igInstruction[31], igInstruction[7], igInstruction[30:25], igInstruction[11:8], 1'b0};
	assign jTypeImm = {igInstruction[31], igInstruction[19:12], igInstruction[20], igInstruction[30:21], 1'b0};
	assign uTypeImm = {igInstruction[31:12]};
	assign shiftTypeImm = igInstruction[24:20];

	always @(*)
	begin
		case (igImmSel)

			// R Type
			3'b000:	igImmOut = 32'b0;		// No immediate in R type
			
			//I Type Imm generation
			3'b001:	igImmOut = {{20{iTypeImm[11]}}, iTypeImm};
			
			//S Type Imm generation
			3'b010:	igImmOut = {{20{sTypeImm[11]}}, sTypeImm};

			//B Type Imm generation
			3'b011:	igImmOut = {{19{bTypeImm[12]}}, bTypeImm};

			//J Type Imm generation
			3'b101:	igImmOut = {{11{jTypeImm[20]}}, jTypeImm};

			//U Type Imm generation
			3'b100:	igImmOut = {uTypeImm, 12'b000000000000};

			//Shift Type Imm generation
			3'b110:	igImmOut = {{27{1'b0}}, shiftTypeImm};

			default : igImmOut = 32'b0;
		endcase
	end

endmodule
