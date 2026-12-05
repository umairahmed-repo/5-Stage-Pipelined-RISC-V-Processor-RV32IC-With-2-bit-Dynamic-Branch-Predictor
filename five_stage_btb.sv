`include "five_stage_defines.svh"

module proj_btb (

	input  logic 		clk,
	input  logic 		rst,
	input  logic 		btb_wren,			// BTB wren
	input  logic 		btb_hit_ex,			// BTB hit from execute stage
	output logic		btb_hit,			// Hit in BTB
	output logic [31:0]	btb_predicted_pc,		// Predicted target address if BTB hit
	input  logic [31:0]	btb_calculated_pc,		// Calculated branch target from ALU - write in BTB
	input  logic [31:0]	btb_current_pc,			// Current PC - to read BTB
	input  logic [31:0]	btb_exstage_pc			// PC from execute stage - to write BTB

);
	localparam BTB_NUM_WAYS = 2;				// Associativity
	localparam BTB_NUM_SETS = ((`BTB_SIZE/4)/2);		// Block size is 32

	logic        btb_valid      [BTB_NUM_SETS][BTB_NUM_WAYS];
	logic        btb_lru        [BTB_NUM_SETS][BTB_NUM_WAYS];
	logic [31:0] btb_target_pc  [BTB_NUM_SETS][BTB_NUM_WAYS];
	logic [4:0]  btb_tag        [BTB_NUM_SETS][BTB_NUM_WAYS];

	logic [$clog2(BTB_NUM_SETS)-1:0]	btb_rd_idx;
	logic [$clog2(BTB_NUM_SETS)-1:0]	btb_wr_idx;
	logic [4:0]				btb_hashed_pc_f;	// Hashed PC - Fetch stage
	logic [4:0]				btb_hashed_pc_ex;	// Hashed PC - Execute stage

	assign btb_rd_idx = btb_current_pc[$clog2(BTB_NUM_SETS)-1:0]; 		
	assign btb_wr_idx = btb_exstage_pc[$clog2(BTB_NUM_SETS)-1:0]; 

	//Hasing Pc to 5 bits
	assign btb_hashed_pc_f  = btb_current_pc[31:27] ^ btb_current_pc[26:22] ^ btb_current_pc[21:17] ^ btb_current_pc[16:12] ^ btb_current_pc[11:7] ^ btb_current_pc[6:2] ^ btb_current_pc[1:0];
	assign btb_hashed_pc_ex = btb_exstage_pc[31:27] ^ btb_exstage_pc[26:22] ^ btb_exstage_pc[21:17] ^ btb_exstage_pc[16:12] ^ btb_exstage_pc[11:7] ^ btb_exstage_pc[6:2] ^ btb_exstage_pc[1:0];

	always_comb begin
		if (btb_valid[btb_rd_idx][0] && btb_tag[btb_rd_idx][0] == btb_hashed_pc_f) begin
			btb_hit = 1'b1;
			btb_predicted_pc = btb_target_pc[btb_rd_idx][0];
		end
		else if (btb_valid[btb_rd_idx][1] && btb_tag[btb_rd_idx][1] == btb_hashed_pc_f) begin
			btb_hit = 1'b1;
			btb_predicted_pc = btb_target_pc[btb_rd_idx][1];
		end
		else begin
			btb_hit = 1'b0;
			btb_predicted_pc = '0;
		end
	end


	//==========================
	//	WRITING TO BTB
	//==========================

	always @ (posedge clk, negedge rst) begin
		if(!rst) begin
			for (int i = 0; i < BTB_NUM_SETS; i++) begin
				for (int j = 0; j < BTB_NUM_WAYS; j++) begin
					btb_valid[i][j]       <= 1'b0;
					btb_lru[i][j]         <= 1'b0;
					btb_tag[i][j]         <= 5'b0; 	
					btb_target_pc[i][j]   <= 32'b0;
				end
			end
		end
		else begin
			//writing only if it is a branch instruction
			// AND
			//if BTB was not hit for the branch
			if (btb_wren && btb_hit_ex == 1'b0) begin
				if (btb_lru[btb_wr_idx][0] == 1'b0) begin
					btb_target_pc[btb_wr_idx][1] = btb_calculated_pc;
					btb_tag[btb_wr_idx][1]       = btb_hashed_pc_ex;
					btb_valid[btb_wr_idx][1]     = 1'b1;
					btb_lru[btb_wr_idx][1]       = 1'b0;
					btb_lru[btb_wr_idx][0]       = 1'b1;
				end
				else begin
					btb_target_pc[btb_wr_idx][0] = btb_calculated_pc;
					btb_tag[btb_wr_idx][0]       = btb_hashed_pc_ex;
					btb_valid[btb_wr_idx][0]     = 1'b1;
					btb_lru[btb_wr_idx][0]       = 1'b0;
					btb_lru[btb_wr_idx][1]       = 1'b1;
				end
			end
		end
	end

endmodule
