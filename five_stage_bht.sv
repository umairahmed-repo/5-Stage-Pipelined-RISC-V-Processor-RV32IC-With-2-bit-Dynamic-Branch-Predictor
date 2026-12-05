module proj_bht (

	output logic		bht_predict_taken,		// Predict branch is taken
	input  logic		bht_wr_en,			// BHT write en
	input  logic		actual_branch_outcome,		// Actual branch outcome computed in execute stage
	input  logic [31:0]	bht_current_pc,			// Current PC - read index
	input  logic [31:0]	bht_exstage_pc,			// Ex stage PC - write index
	input  logic		clk,
	input  logic		rst

);

	localparam bht_total_entries = ((`BHT_SIZE*8)/2);

	logic [1:0] bht [0:bht_total_entries-1];
	logic [1:0] feedback_upd;
	logic [$clog2(bht_total_entries)-1:0] bht_wr_Index, bht_rd_Index;

	assign bht_rd_Index      = bht_current_pc[$clog2(bht_total_entries)-1:0];
	assign bht_wr_Index      = bht_exstage_pc[$clog2(bht_total_entries)-1:0];
	assign bht_predict_taken = (bht[bht_rd_Index] == 2'b10 || bht[bht_rd_Index] == 2'b11);

	genvar i;
	generate
		for (i = 0; i < bht_total_entries; i++) begin
			register_w_enable #(2) bhtInit (.din(feedback_upd), 
							.en((bht_wr_en == 1) && (bht_wr_Index == i)),
							.clk(clk),
							.rst_l(rst),
							.dout(bht[i]));
		end
	endgenerate

	// Updating BHT combinationally
	always_comb begin
		if (bht_wr_en) begin
			case ({bht[bht_wr_Index], actual_branch_outcome})
				3'b00_0: feedback_upd = 2'b00;
				3'b00_1: feedback_upd = 2'b01;
				3'b01_0: feedback_upd = 2'b00;
				3'b01_1: feedback_upd = 2'b10;
				3'b10_0: feedback_upd = 2'b01;
				3'b10_1: feedback_upd = 2'b11;
				3'b11_0: feedback_upd = 2'b10;
				3'b11_1: feedback_upd = 2'b11;
				default: feedback_upd = 2'b11;
			endcase
		end
	end

endmodule
