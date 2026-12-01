`include "five_stage_defines.svh"

module proj_TL_riscvProcessor (

	input logic clk,
	input logic rst

);

	logic 				dpRegWEn, dpMemRW, dpBSel, dpASel, dpPcSel, dpBrEq, dpBrLt;
	logic [2:0] 			dpImmSel, cuLoadType;
	logic [3:0] 			dpALUSel;
	logic [1:0] 			dpWBSel, dpInstType, dpStoreType;
	logic [`BASE_INST_WIDTH-1:0]	dcInstOut;

	logic 				cuRegWEn, cuMemRW, cuBSel, cuASel, cuPcSel, cuBrUnsigned;
	logic [3:0] 			cuALUSel;
	logic [2:0] 			cuImmSel, dpLoadType;
	logic [1:0] 			cuWBSel, cuInstType, cuStoreType;
	logic [`BASE_INST_WIDTH-1:0] 	cuInstruction;

	proj_controlUnit cu(	.cuInstruction(dcInstOut),
				.cuBrEq(dpBrEq),
				.cuBrLt(dpBrLt),
				.cuBrUnsigned(cuBrUnsigned), 
				.cuMemRW(cuMemRW), 
				.cuImmSel(cuImmSel), 
				.cuRegWEn(cuRegWEn),
				.cuWBSel(cuWBSel), 
				.cuALUSel(cuALUSel),
				.cuBSel(cuBSel),
				.cuASel(cuASel),
				.cuPcSel(cuPcSel),
				.cuLoadType(cuLoadType),
				.cuStoreType(cuStoreType));

	proj_datapath dp(	.dcInstOut(dcInstOut),
				.dpBrEq(dpBrEq),
				.dpBrLt(dpBrLt),
				.dpBrUnsigned(cuBrUnsigned), 
				.dpImmSel (cuImmSel), 
				.dpRegWEn(cuRegWEn),
				.dpMemRW(cuMemRW),
				.dpALUSel(cuALUSel), 
				.dpWBSel(cuWBSel),
				.dpBSel(cuBSel),
				.dpASel(cuASel),
				.dpPcSel(cuPcSel),
				.dpLoadType(cuLoadType),
				.dpStoreType(cuStoreType),
				.clk(clk),
				.rst(rst));

endmodule
