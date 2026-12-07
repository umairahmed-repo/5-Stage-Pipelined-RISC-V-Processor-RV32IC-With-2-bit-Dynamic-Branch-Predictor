`include "five_stage_defines.svh"

module proj_ALU (

	output logic signed [`ALU_SRC_WIDTH-1:0] 	alu_result,		// ALU result
	input  logic signed [`ALU_SRC_WIDTH-1:0] 	alu_src_a,		// Operand 1
	input  logic signed [`ALU_SRC_WIDTH-1:0] 	alu_src_b,		// Operand 2
	input  logic [3:0] 				alu_select,		// Op select
	input  logic					alu_jalr_inst		// Jalr instruction
	
);

	always @(*) begin
		case (alu_select)
			4'b0000: if(alu_jalr_inst) alu_result = (alu_src_a + alu_src_b) & 32'hFFFF_FFFE;	//JALR: RISC-V requires the jump target (rs1 + imm) to have bit 0 cleared
				 else alu_result = alu_src_a + alu_src_b;					//add, addi
			4'b0001: alu_result = alu_src_a - alu_src_b;						//sub
			4'b0010: alu_result = alu_src_a ^ alu_src_b;						//xor, xori
			4'b0011: alu_result = alu_src_a | alu_src_b;						//or, ori
			4'b0100: alu_result = alu_src_a & alu_src_b;						//and, andi
			4'b0101: alu_result = alu_src_a << alu_src_b[4:0];					//sll, slli
			4'b0110: alu_result = alu_src_a >> alu_src_b[4:0];					//srl, srli
			4'b0111: alu_result = alu_src_a >>> alu_src_b[4:0];					//sra, srai
			4'b1000: alu_result = ((alu_src_a < alu_src_b) ? 1: 0 );				//slt, slti, blt
			4'b1001: alu_result = (($unsigned(alu_src_a) < $unsigned(alu_src_b)) ? 1: 0 );		//sltu, sltiu, bltu
			4'b1010: alu_result = alu_src_b;							//LUI
			default: alu_result = 32'h00000000;
		endcase
	end

endmodule