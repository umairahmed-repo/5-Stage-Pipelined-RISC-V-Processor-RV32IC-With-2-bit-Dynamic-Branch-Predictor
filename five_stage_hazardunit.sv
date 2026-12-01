module proj_hazardDetUnit (

	output logic 		hdStall,
	output logic 		hdFlush,
	input  logic 		hdPcSelBranch,
	input  logic 		hdPcSelJump,
	input  logic 		hdPrediction,
	input  logic [31:0] 	hdInstId,
	input  logic [31:0] 	hdInstEx,
	input  logic [31:0] 	hdAluResult,
	input  logic [31:0] 	hdPredictedPc

);

	logic [4:0] rdEx, rs1Id, rs2Id;
	logic [6:0] opCodeEx;

	assign opCodeEx = hdInstEx[6:0];
	assign rdEx     = hdInstEx[11:7];
	assign rs1Id    = hdInstId[19:15];
	assign rs2Id    = hdInstId[24:20];

	always_comb begin
		// Nessary stall if lw instruction has a dependency in following instruction
		if (((rdEx == rs1Id) || (rdEx == rs2Id)) && (rdEx != 5'b00000) && (opCodeEx == 7'b0000011)) 
			hdStall = 1'b1;
		else
			hdStall = 1'b0;

		// Flush in case of jump and if branch is taken
		if(hdPrediction && hdPcSelBranch && (hdPredictedPc!=hdAluResult) && opCodeEx == 7'b1100011)
			hdFlush = 1'b1;
		// Flush if prediction is not taken and actual outcome is taken
		else if (hdPcSelBranch && !hdPrediction && opCodeEx == 7'b1100011) 
			hdFlush = 1'b1;
		// Flush if prediction is taken and actual outcome is not taken
		else if(hdPrediction && !hdPcSelBranch && opCodeEx == 7'b1100011)
			hdFlush = 1'b1;
		else
			hdFlush = 1'b0;

		// Flush for jump and jalr instruction
		if (hdPcSelJump && (opCodeEx == 7'b1101111 || opCodeEx == 7'b1100111)) 
			hdFlush = 1'b1;

		// Flush if not a branch instruction and branch is taken
		// WRONG READ FROM BTB BECAUSE TAGS MATCHED
		if (opCodeEx != 7'b1100011 && hdPcSelBranch) 
			hdFlush = 1'b1;

	end

endmodule
