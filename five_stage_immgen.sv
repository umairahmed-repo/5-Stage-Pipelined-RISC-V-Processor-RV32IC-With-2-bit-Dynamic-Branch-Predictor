`include "five_stage_defines.svh"

module proj_immGen (

	output logic [`IMM_GEN_WIDTH-1:0] 	ig_imm_out,		// Immediate value based on inst type
	input  logic [`IMM_GEN_WIDTH-1:0] 	ig_instruction,		// Instruction from execute stage
	input  logic [2:0] 			ig_imm_sel		// Immediate type select
	// 000 R Type
	// 001 I Type 
	// 010 S Type
	// 011 B Type
	// 100 U type
	// 101 J Type
	// 110 Shift Type

);

	logic [4:0]  ig_shifttype_imm;
	logic [11:0] ig_itype_imm, ig_stype_imm;
	logic [12:0] ig_btype_imm;
	logic [20:0] ig_jtype_imm;
	logic [19:0] ig_utype_imm;

	assign ig_itype_imm = ig_instruction[31:20];
	assign ig_stype_imm = {ig_instruction[31:25], ig_instruction[11:7]};
	assign ig_btype_imm = {ig_instruction[31], ig_instruction[7], ig_instruction[30:25], ig_instruction[11:8], 1'b0};
	assign ig_jtype_imm = {ig_instruction[31], ig_instruction[19:12], ig_instruction[20], ig_instruction[30:21], 1'b0};
	assign ig_utype_imm = {ig_instruction[31:12]};
	assign ig_shifttype_imm = ig_instruction[24:20];

	always @(*)
	begin
		case (ig_imm_sel)

			// R Type
			3'b000:	ig_imm_out = 32'b0;		// No immediate in R type
			
			//I Type Imm generation
			3'b001:	ig_imm_out = {{20{ig_itype_imm[11]}}, ig_itype_imm};
			
			//S Type Imm generation
			3'b010:	ig_imm_out = {{20{ig_stype_imm[11]}}, ig_stype_imm};

			//B Type Imm generation
			3'b011:	ig_imm_out = {{19{ig_btype_imm[12]}}, ig_btype_imm};

			//J Type Imm generation
			3'b101:	ig_imm_out = {{11{ig_jtype_imm[20]}}, ig_jtype_imm};

			//U Type Imm generation
			3'b100:	ig_imm_out = {ig_utype_imm, 12'b000000000000};

			//Shift Type Imm generation
			3'b110:	ig_imm_out = {{27{1'b0}}, ig_shifttype_imm};

			default : ig_imm_out = 32'b0;
		endcase
	end

endmodule
