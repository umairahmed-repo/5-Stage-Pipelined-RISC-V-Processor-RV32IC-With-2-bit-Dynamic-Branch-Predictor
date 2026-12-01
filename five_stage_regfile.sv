// `include "five_stage_lib.svh"
`include "five_stage_defines.svh"

module proj_regFile (

	output logic [`RV_RF_WIDTH-1:0] 	rfDataOut1, rfDataOut2,
	input  logic [`RV_RF_WIDTH-1:0] 	rfDataIn,
	input  logic [$clog2(`RV_RF_DEPTH)-1:0] rfReadAddr1, rfReadAddr2, rfWriteAddr,
	input  logic 				rfWriteEn,
	input  logic 				clk,
	input  logic 				rst

);

	logic [`RV_RF_WIDTH-1:0] registerFile [0:`RV_RF_DEPTH-1];
	genvar i;

	generate
		for (i = 0; i < `RV_RF_DEPTH; i = i + 1) begin
			register_w_enable #(`RV_RF_WIDTH) rf(	.din(rfDataIn), 
							.en((rfWriteEn == 1) && (rfWriteAddr == i) && (rfWriteAddr != 0)),
							.clk(clk),
							.rst_l(rst),
							.dout(registerFile[i]));
		end
	endgenerate

	assign rfDataOut1 = (rfReadAddr1 == 0) ? 32'b0 : registerFile[rfReadAddr1];
	assign rfDataOut2 = (rfReadAddr2 == 0) ? 32'b0 : registerFile[rfReadAddr2];

endmodule
