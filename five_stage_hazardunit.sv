module proj_hazardDetUnit (

	output logic 		hd_stall,			// Stall the pipeline
	output logic 		hd_flush,			// Flush the pipeline
	input  logic 		hd_pcsel_branch,		// Branch is taken 
	input  logic 		hd_pcsel_jump,			// Jump instruction
	input  logic 		hd_br_prediction,		// BHT prediction - T/NT
	input  logic [31:0] 	hd_inst_d,			// Instruction from decode stage
	input  logic [31:0] 	hd_inst_e,			// Instruction from execute stage
	input  logic [31:0] 	hd_alu_result,			// ALU result - correct branchaddr
	input  logic [31:0] 	hd_predicted_pc			// Predicted PC from BTB

);

	logic [4:0] hd_rd_ex, hd_rs1_d, hd_rs2_d;
	logic [6:0] hd_opcode_ex;

	assign hd_opcode_ex = hd_inst_e[6:0];
	assign hd_rd_ex     = hd_inst_e[11:7];
	assign hd_rs1_d     = hd_inst_d[19:15];
	assign hd_rs2_d     = hd_inst_d[24:20];

	always_comb begin
		// Nessary stall if lw instruction has a dependency in following instruction
		if (((hd_rd_ex == hd_rs1_d) || (hd_rd_ex == hd_rs2_d)) && (hd_rd_ex != 5'b00000) && (hd_opcode_ex == 7'b0000011)) 
			hd_stall = 1'b1;
		else
			hd_stall = 1'b0;

		// Flush in case of jump and if branch is taken
		if(hd_br_prediction && hd_pcsel_branch && (hd_predicted_pc!=hd_alu_result) && hd_opcode_ex == 7'b1100011)
			hd_flush = 1'b1;
		// Flush if prediction is not taken and actual outcome is taken
		else if (hd_pcsel_branch && !hd_br_prediction && hd_opcode_ex == 7'b1100011) 
			hd_flush = 1'b1;
		// Flush if prediction is taken and actual outcome is not taken
		else if(hd_br_prediction && !hd_pcsel_branch && hd_opcode_ex == 7'b1100011)
			hd_flush = 1'b1;
		else
			hd_flush = 1'b0;

		// Flush for jump and jalr instruction
		if (hd_pcsel_jump && (hd_opcode_ex == 7'b1101111 || hd_opcode_ex == 7'b1100111)) 
			hd_flush = 1'b1;

		// Flush if not a branch instruction and branch is taken
		// WRONG READ FROM BTB BECAUSE TAGS MATCHED
		if (hd_opcode_ex != 7'b1100011 && hd_pcsel_branch) 
			hd_flush = 1'b1;

	end

endmodule
