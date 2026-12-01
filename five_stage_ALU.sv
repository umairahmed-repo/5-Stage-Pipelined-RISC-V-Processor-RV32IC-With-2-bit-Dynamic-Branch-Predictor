`include "five_stage_defines.svh"

module proj_ALU (

	output logic signed [`ALU_SRC_WIDTH-1:0] 	aluResult,
	input  logic signed [`ALU_SRC_WIDTH-1:0] 	srcA,
	input  logic signed [`ALU_SRC_WIDTH-1:0] 	srcB,
	input  logic [3:0] 				aluSelect
	
);

	always @(*) begin
		case (aluSelect)
			4'b0000: aluResult = srcA + srcB;						//add, addi	
			4'b0001: aluResult = srcA - srcB;						//sub
			4'b0010: aluResult = srcA ^ srcB;						//xor, xori
			4'b0011: aluResult = srcA | srcB;						//or, ori
			4'b0100: aluResult = srcA & srcB;						//and, andi
			4'b0101: aluResult = srcA << srcB[4:0];						//sll, slli
			4'b0110: aluResult = srcA >> srcB[4:0];						//srl, srli
			4'b0111: aluResult = srcA >>> srcB[4:0];					//sra, srai
			4'b1000: aluResult = ((srcA < srcB) ? 1: 0 );					//slt, slti, blt
			4'b1001: aluResult = (($unsigned(srcA) < $unsigned(srcB)) ? 1: 0 );		//sltu, sltiu, bltu
			4'b1010: aluResult = srcB;							//LUI
			default: aluResult = 32'h00000000;
		endcase
	end

endmodule