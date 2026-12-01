`include "five_stage_defines.svh"

module proj_instructionMemory(

	output logic [`RV_IMEM_WIDTH-1:0] imInstruction,
	input  logic [`RV_IMEM_WIDTH-1:0] imAddress

);

	logic [`RV_IMEM_WIDTH-1:0] instMemory [`RV_IMEM_DEPTH-1:0];

	logic [`RV_IMEM_WIDTH-1:0] shiftedAddr;
	assign shiftedAddr = imAddress >> 2;

	always @(*)
	begin
		if(imAddress[1] == 1'b0)
			imInstruction = instMemory[shiftedAddr][31:0];
		else
			imInstruction = {instMemory[(shiftedAddr+1)][15:0], instMemory[shiftedAddr][31:16]};
	end

endmodule
