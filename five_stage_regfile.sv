`include "five_stage_defines.svh"

module proj_regFile (

	output logic [`RV_RF_WIDTH-1:0] 	rf_rddata_a, rf_rddata_b,			// Read data from rs1 and rs2
	input  logic [`RV_RF_WIDTH-1:0] 	rf_wrdata,					// Write data to rd
	input  logic [$clog2(`RV_RF_DEPTH)-1:0] rf_rdaddr_a, rf_rdaddr_b, rf_wraddr,		// rs1, rs2 and rd addr
	input  logic 				rf_wren,					// regfile wren
	input  logic 				clk,
	input  logic 				rst

);

	logic [`RV_RF_WIDTH-1:0] register_file [0:`RV_RF_DEPTH-1];
	genvar i;

	generate
		for (i = 0; i < `RV_RF_DEPTH; i = i + 1) begin
			register_w_enable #(`RV_RF_WIDTH) rf(	.din(rf_wrdata), 
								.en((rf_wren == 1) && (rf_wraddr == i) && (rf_wraddr != 0)),
								.clk(clk),
								.rst_l(rst),
								.dout(register_file[i]));
		end
	endgenerate

	assign rf_rddata_a = (rf_rdaddr_a == 0) ? 32'b0 : register_file[rf_rdaddr_a];
	assign rf_rddata_b = (rf_rdaddr_b == 0) ? 32'b0 : register_file[rf_rdaddr_b];

endmodule
