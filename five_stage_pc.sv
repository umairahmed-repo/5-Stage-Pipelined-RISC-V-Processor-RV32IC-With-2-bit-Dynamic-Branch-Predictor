`include "five_stage_defines.svh"

module proj_programCounter (

	output logic [`PC_WIDTH-1:0] 	pc,
	input  logic [`PC_WIDTH-1:0] 	pc_in,
	input  logic 			clk,
	input  logic 			rst

);

	register_async_rst #(`PC_WIDTH) pc_regff (.din(pc_in), .clk(clk), .rst_l(rst), .dout(pc));

endmodule 
