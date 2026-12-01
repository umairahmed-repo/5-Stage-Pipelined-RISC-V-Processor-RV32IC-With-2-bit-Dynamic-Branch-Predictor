`include "five_stage_defines.svh"
// `include "five_stage_lib.svh"

module proj_programCounter (

	output logic [`PC_WIDTH-1:0] 	pcOut,
	input  logic [`PC_WIDTH-1:0] 	pcIn,
	input  logic 			clk,
	input  logic 			rst

);

	register_async_rst #(`PC_WIDTH) pc (.din(pcIn), .clk(clk), .rst_l(rst), .dout(pcOut));

endmodule 
