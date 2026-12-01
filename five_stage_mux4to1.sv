module proj_mux4x1 #(
	parameter MUXWIDTH = 32
) (

	output logic [MUXWIDTH-1:0] 	muxOut,
	input  logic [MUXWIDTH-1:0] 	muxIn1, muxIn2, muxIn3, muxIn4,
	input  logic [1:0] 		muxSel //{flush, stall}

);

	always_comb begin
		case (muxSel)
			2'b00:	muxOut = muxIn1; 		// inst
			2'b01:	muxOut = muxIn2;		// RegOut
			2'b10:	muxOut = muxIn3;		// nop
			2'b11:	muxOut = muxIn4;		// nop
			default : muxOut = 'h0000033; 		// recheck
		endcase
	end

endmodule
