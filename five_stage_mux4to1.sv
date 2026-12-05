module proj_mux4x1 #(
	parameter MUXWIDTH = 32
) (

	output logic [MUXWIDTH-1:0] 	mux_out,
	input  logic [MUXWIDTH-1:0] 	mux_in1, mux_in2, mux_in3, mux_in4,
	input  logic [1:0] 		mux_sel //{flush, stall}

);

	always_comb begin
		case (mux_sel)
			2'b00:	mux_out = mux_in1;
			2'b01:	mux_out = mux_in2;
			2'b10:	mux_out = mux_in3;
			2'b11:	mux_out = mux_in4;
			default : mux_out = 'h0000033;
		endcase
	end

endmodule
