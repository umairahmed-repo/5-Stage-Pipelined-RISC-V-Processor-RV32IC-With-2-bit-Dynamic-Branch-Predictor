`include "five_stage_defines.svh"

// typedef struct packed {

// 	logic		valid;
// 	logic		Lru;
// 	logic [31:0]	predictedPc;
// 	logic [4:0]	tag;

// } structBTB;

module proj_btb (

	input  logic 		clk,
	input  logic 		rst,
	input  logic 		btbWriteEn,
	input  logic 		hitExStage,
	output logic		btbHit,
	output logic [31:0]	btbPredictedPcOut,
	input  logic [31:0]	btbCalculatedPcIn,
	input  logic [31:0]	btbCurrentPcIn,
	input  logic [31:0]	btbExStagePcIn

);
	localparam associativity = 2;
	localparam totalSets     = ((`BTB_SIZE/4)/2);		//block size is 32 and associativity is 2

	// structBTB btb [totalSets][associativity];
	logic        btbValid       [totalSets][associativity];
	logic        btbLru         [totalSets][associativity];
	logic [31:0] btbPredictedPc [totalSets][associativity];
	logic [4:0]  btbTag         [totalSets][associativity];

	logic [$clog2(totalSets)-1:0]	btbReadIndex, btbWriteIndex;
	logic [4:0]			hashedTagIf, hashedTagEx;

	assign btbReadIndex  = btbCurrentPcIn[$clog2(totalSets)-1:0]; 		
	assign btbWriteIndex = btbExStagePcIn[$clog2(totalSets)-1:0]; 

	//Hasing Pc to 5 bits
	assign hashedTagIf = btbCurrentPcIn[31:27] ^ btbCurrentPcIn[26:22] ^ btbCurrentPcIn[21:17] ^ btbCurrentPcIn[16:12] ^ btbCurrentPcIn[11:7] ^ btbCurrentPcIn[6:2] ^ btbCurrentPcIn[1:0];
	assign hashedTagEx = btbExStagePcIn[31:27] ^ btbExStagePcIn[26:22] ^ btbExStagePcIn[21:17] ^ btbExStagePcIn[16:12] ^ btbExStagePcIn[11:7] ^ btbExStagePcIn[6:2] ^ btbExStagePcIn[1:0];

	//===========================
	//	READING FROM BTB
	//===========================

	// always_comb begin
	// 	btbHit = 1'b0;
	// 	btbPredictedPcOut = '0;
	// 	if (btb[btbReadIndex][0].valid && btb[btbReadIndex][0].tag == hashedTagIf) begin
	// 		btbHit = 1'b1;
	// 		btbPredictedPcOut = btb[btbReadIndex][0].predictedPc;
	// 	end
	// 	else if (btb[btbReadIndex][1].valid && btb[btbReadIndex][1].tag == hashedTagIf) begin
	// 		btbHit = 1'b1;
	// 		btbPredictedPcOut = btb[btbReadIndex][1].predictedPc;
	// 	end
	// end
	always_comb begin
		if (btbValid[btbReadIndex][0] && btbTag[btbReadIndex][0] == hashedTagIf) begin
			btbHit = 1'b1;
			btbPredictedPcOut = btbPredictedPc[btbReadIndex][0];
		end
		else if (btbValid[btbReadIndex][1] && btbTag[btbReadIndex][1] == hashedTagIf) begin
			btbHit = 1'b1;
			btbPredictedPcOut = btbPredictedPc[btbReadIndex][1];
		end
		else begin
			btbHit = 1'b0;
			btbPredictedPcOut = '0;
		end
	end


	//==========================
	//	WRITING TO BTB
	//==========================

	always @ (posedge clk, negedge rst) begin
		if(!rst) begin
			for (int i = 0; i < totalSets; i++) begin
				for (int j = 0; j < associativity; j++) begin
					btbValid[i][j]       <= 1'b0;
					btbLru[i][j]         <= 1'b0;
					btbTag[i][j]         <= 5'b0; 	
					btbPredictedPc[i][j] <= 32'b0;
				end
			end
		end
		else begin
			//writing only if it is a branch instruction
			// AND
			//if BTB was not hit for the branch
			if (btbWriteEn && hitExStage == 1'b0) begin
				if (btbLru[btbWriteIndex][0] == 1'b0) begin
					btbPredictedPc[btbWriteIndex][1] = btbCalculatedPcIn;
					btbTag[btbWriteIndex][1]         = hashedTagEx;
					btbValid[btbWriteIndex][1]       = 1'b1;
					btbLru[btbWriteIndex][1]         = 1'b0;
					btbLru[btbWriteIndex][0]         = 1'b1;
				end
				else begin
					btbPredictedPc[btbWriteIndex][0] = btbCalculatedPcIn;
					btbTag[btbWriteIndex][0]         = hashedTagEx;
					btbValid[btbWriteIndex][0]       = 1'b1;
					btbLru[btbWriteIndex][0]         = 1'b0;
					btbLru[btbWriteIndex][1]         = 1'b1;
				end
			end
		end
	end
	// always @ (posedge clk, negedge rst) begin
	// 	if(!rst) begin
	// 		for (int i = 0; i < totalSets; i++) begin
	// 			for (int j = 0; j < associativity; j++) begin
	// 				btb[i][j].valid       <= 1'b0;
	// 				btb[i][j].Lru         <= 1'b0;
	// 				btb[i][j].tag         <= 5'b0; 	
	// 				btb[i][j].predictedPc <= 32'b0;
	// 			end
	// 		end
	// 	end
	// 	else begin
	// 		//writing only if it is a branch instruction
	// 		// AND
	// 		//if BTB was not hit for the branch
	// 		if (btbWriteEn && hitExStage == 1'b0) begin
	// 			if (btb[btbWriteIndex][0].Lru == 1'b0) begin
	// 				btb[btbWriteIndex][1].predictedPc = btbCalculatedPcIn;
	// 				btb[btbWriteIndex][1].tag         = hashedTagEx;
	// 				btb[btbWriteIndex][1].valid       = 1'b1;
	// 				btb[btbWriteIndex][1].Lru         = 1'b0;
	// 				btb[btbWriteIndex][0].Lru         = 1'b1;
	// 			end
	// 			else begin
	// 				btb[btbWriteIndex][0].predictedPc = btbCalculatedPcIn;
	// 				btb[btbWriteIndex][0].tag         = hashedTagEx;
	// 				btb[btbWriteIndex][0].valid       = 1'b1;
	// 				btb[btbWriteIndex][0].Lru         = 1'b0;
	// 				btb[btbWriteIndex][1].Lru         = 1'b1;
	// 			end
	// 		end
	// 	end
	// end

endmodule
