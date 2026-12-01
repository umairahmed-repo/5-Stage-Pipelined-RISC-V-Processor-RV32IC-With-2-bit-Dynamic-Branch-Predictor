module proj_bht (

	output logic		bhtTaken,
	input  logic		bhtWriteEn,
	input  logic		actualBranchOutcome,
	input  logic		clk,
	input  logic		rst,
	input  logic [31:0]	bhtCurrentPcIn,
	input  logic [31:0]	bhtExStagePcIn

);

	localparam totalEntries = ((`BHT_SIZE*8)/2);

	logic [1:0] bht [0:totalEntries-1];
	logic [1:0] updatedFeedback;
	logic [$clog2(totalEntries)-1:0] bhtWriteIndex, bhtReadIndex;

	assign bhtReadIndex  = bhtCurrentPcIn[$clog2(totalEntries)-1:0];
	assign bhtWriteIndex = bhtExStagePcIn[$clog2(totalEntries)-1:0];
	assign bhtTaken      = (bht[bhtReadIndex] == 2'b10 || bht[bhtReadIndex] == 2'b11);

	genvar i;
	generate
		for (i = 0; i < totalEntries; i++) begin
			register_w_enable #(2) bhtInit (.din(updatedFeedback), 
							.en((bhtWriteEn == 1) && (bhtWriteIndex == i)),
							.clk(clk),
							.rst_l(rst),
							.dout(bht[i]));
		end
	endgenerate

	// Updating BHT combinationally
	always_comb begin
		if (bhtWriteEn) begin
			case ({bht[bhtWriteIndex], actualBranchOutcome})
				3'b00_0: updatedFeedback = 2'b00;
				3'b00_1: updatedFeedback = 2'b01;
				3'b01_0: updatedFeedback = 2'b00;
				3'b01_1: updatedFeedback = 2'b10;
				3'b10_0: updatedFeedback = 2'b01;
				3'b10_1: updatedFeedback = 2'b11;
				3'b11_0: updatedFeedback = 2'b10;
				3'b11_1: updatedFeedback = 2'b11;
				default: updatedFeedback = 2'b11;
			endcase
		end
	end

endmodule
