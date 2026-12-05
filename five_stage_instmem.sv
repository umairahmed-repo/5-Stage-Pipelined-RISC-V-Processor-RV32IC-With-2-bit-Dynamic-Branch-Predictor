`include "five_stage_defines.svh"

module proj_instructionMemory(

	output logic [`RV_IMEM_WIDTH-1:0] im_instruction,	// Instruction read from inst mem
	input  logic [`RV_IMEM_WIDTH-1:0] im_addr		// Addr

);

	logic [`RV_IMEM_WIDTH-1:0] inst_mem [`RV_IMEM_DEPTH-1:0];

	logic [`RV_IMEM_WIDTH-1:0] im_addr_aligned;
	assign im_addr_aligned = im_addr >> 2;

	always @(*) begin
		if(im_addr[1] == 1'b0)
			im_instruction = inst_mem[im_addr_aligned][31:0];
		else
			im_instruction = {inst_mem[(im_addr_aligned+1)][15:0], inst_mem[im_addr_aligned][31:16]};
	end

endmodule
