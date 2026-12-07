`include "five_stage_defines.svh"

module proj_datapath (

	output logic [31:0] 	instruction_d,			// Decompressed instruction

	input  logic [2:0] 	dp_imm_sel_d,
	input  logic [3:0] 	dp_alu_sel_d,
	input  logic [1:0] 	dp_wb_sel_d,
	input  logic [2:0] 	dp_load_type_d,
	input  logic [1:0] 	dp_store_type_d,
	input  logic 		dp_reg_wren_d,
	input  logic 		dp_mem_rw_d,
	input  logic 		dp_b_sel_d,
	input  logic 		dp_a_sel_d,
	input  logic 		dp_pc_sel_d,
	input  logic 		dp_br_unsigned_d,
	input  logic 		clk,
	input  logic 		rst

);

	logic 					is_compressed;
	logic [`BASE_INST_WIDTH-1:0] 		dc_inst_in;
	logic [31:0] 				pc_f, pc_in_f, pcplus4_f, instruction_f;

	//Register files wires
	logic [`RV_RF_WIDTH-1:0] 		rf_rddata_a, rf_rddata_b;
	logic [`RV_RF_WIDTH-1:0] 		rf_wrdata, rf_wrdata_m;
	logic [$clog2(`RV_RF_WIDTH)-1:0] 	rf_rdaddr_a, rf_rdaddr_b, rf_wraddr;
	logic [4:0] 				rd, rs1, rs2;

	//ALU wires
	logic signed [`ALU_SRC_WIDTH-1:0] 	alu_result_e;

	//data memory wires
	logic [`RV_DMEM_WIDTH-1:0] 		dm_rddata;
	logic [`RV_DMEM_WIDTH-1:0] 		dm_wrdata;
	logic 					dm_wren;

	//Imm generator wires
	logic [`IMM_GEN_WIDTH-1:0] 		ig_imm_out;

	//IF/ID register wires
	logic [31:0] 				inst_pre_decomp_d, pc_d, pcplus4_d, btb_predicted_pc_d;
	logic 					btb_hit_d, bht_taken_d;

	//Id/Ex register wires
	logic  					mem_rw_e, reg_wren_e, b_sel_e, a_sel_e, br_unsigned_e, pc_sel_e, btb_hit_e, bht_taken_e;
	logic [2:0] 				imm_sel_e, load_type_e;
	logic [3:0] 				alu_sel_e;
	logic [1:0] 				wb_sel_e, store_type_e;
	logic [31:0] 				pcplus4_e, pc_e, instruction_e, rf_data_out_2_e, rf_data_out_1_e, btb_predicted_pc_e;

	//Ex/Mem register wires
	logic  					mem_rw_m, reg_wren_m;
	logic [2:0] 				load_type_m;
	logic [1:0] 				wb_sel_m, store_type_m;
	logic [31:0] 				pcplus4_m, pc_m, instruction_m, rf_data_out_2_m, alu_result_m;

	//Mem/Wb register wires
	logic 					reg_wren_wb;
	logic [31:0] 				rf_wrdata_wb, instruction_wb, pc_wb;

	//forwarding unit wires
	logic 					fu_fwdmux_f, fu_fwdmux_g;
	logic [1:0] 				fu_fwdmux_e, fu_fwdmux_d, fu_fwdmux_c, fu_fwdmux_b, fu_fwdmux_a;

	//hazard detection unit and branch controller wires
	logic 					hd_stall, hd_flush;
	logic 					cuj_pc_sel;
	logic 					dp_br_eq, dp_br_lt;

	//BHT and BTB wires
	logic					bht_predict_taken_f;
	logic					btb_hit_f;
	logic [31:0]				btb_predicted_pc_f;

	// Branch predictor
	logic					sel_prediction, sel_alu_result, sel_ex_pcplus4, predict_taken_e;
	logic [1:0]				pc_sel;

/////////////////////////////////////////////////////////////////////////////////////////////
////////////                    PREDICTOR MUX BEFORE PC                     /////////////////
/////////////////////////////////////////////////////////////////////////////////////////////

	assign predict_taken_e = bht_taken_e && btb_hit_e;
	assign sel_prediction  = bht_predict_taken_f && btb_hit_f;
	assign sel_alu_result  = ((instruction_e[6:0] == 7'b1100011) && predict_taken_e && cuj_pc_sel && (btb_predicted_pc_e != alu_result_e)) |	// BTB Conflict - Predicted taken, actual taken, wrong target
				 ((instruction_e[6:0] == 7'b1100011) && cuj_pc_sel && !predict_taken_e) |						// Misprediction - Predicted not taken, actual taken
				 (((instruction_e[6:0] == 7'b1101111) || (instruction_e[6:0] == 7'b1100111)) && pc_sel_e);				// Jump - always jumps to ALU result
	assign sel_ex_pcplus4  = ((instruction_e[6:0] == 7'b1100011) && predict_taken_e && !cuj_pc_sel) |						// Misprediction - Predicted taken, actual not taken
				 ((instruction_e[6:0] != 7'b1100011) && predict_taken_e);								// Alias - Predicted taken, not a branch instruction

	always_comb begin
		if (sel_alu_result)		pc_sel = 2'b11;
		else if (sel_ex_pcplus4)	pc_sel = 2'b10;
		else if (sel_prediction)	pc_sel = 2'b01;
		else				pc_sel = 2'b00;
	end

	proj_mux4x1 #(32) pcMux (	.mux_out(pc_in_f),
					.mux_in1(pcplus4_f),
					.mux_in2(btb_predicted_pc_f),
					.mux_in3(pcplus4_e),
					.mux_in4(alu_result_e),
					.mux_sel(pc_sel));

/////////////////////////////////////////////////////////////////////////////////////////////
////////////                         PROGRAM COUNTER                        /////////////////
/////////////////////////////////////////////////////////////////////////////////////////////

	proj_pcAdder adder(.pc_plus_4(pcplus4_f), .pc_adder_in (pc_f), .pc_is_compressed(is_compressed));

	proj_programCounter pc(	.pc(pc_f), 
				.clk(clk), 
				.rst(rst), 
				.pc_in((hd_stall ? pc_f : pc_in_f)));

/////////////////////////////////////////////////////////////////////////////////////////////
///////////////                     INSTRUCTION MEMORY                      /////////////////
/////////////////////////////////////////////////////////////////////////////////////////////

	proj_instructionMemory imem(	.im_addr(pc_f), 
					.im_instruction(instruction_f));

	// Check if instruction is compressed
	assign is_compressed = ((instruction_f[1:0] == 2'b11) ? 0 : 1);

/////////////////////////////////////////////////////////////////////////////////////////////
///////////////                   BRANCH HISTORY TABLE                      /////////////////
/////////////////////////////////////////////////////////////////////////////////////////////

	proj_bht bhtInit(	.bht_predict_taken(bht_predict_taken_f), 
				.bht_wr_en((instruction_e[6:0] == 7'b1100011)), 
				.bht_current_pc(pc_f), 
				.bht_exstage_pc(pc_e), 
				.actual_branch_outcome(cuj_pc_sel), 
				.clk(clk), 
				.rst(rst));

/////////////////////////////////////////////////////////////////////////////////////////////
///////////////                   BRANCH TARGET BUFFER                      /////////////////
/////////////////////////////////////////////////////////////////////////////////////////////

	proj_btb btbInit(	.btb_hit(btb_hit_f), 
				.btb_predicted_pc(btb_predicted_pc_f), 
				.btb_calculated_pc(alu_result_e), 
				.btb_current_pc(pc_f), 
				.btb_exstage_pc(pc_e), 
				.btb_hit_ex(btb_hit_e), 
				.btb_wren((instruction_e[6:0] == 7'b1100011)), 
				.clk(clk), 
				.rst(rst));

//==========================//
// IF/ID Pipeline Register
//==========================//
	
	logic [129:0] f_d_reg_in;		// Fetch/Decode pipeline register input
	assign f_d_reg_in = hd_flush ? {{32'b0, 2'b0, 64'b0, 32'h0000033}} : {btb_predicted_pc_f, bht_predict_taken_f, btb_hit_f, pcplus4_f, pc_f, instruction_f} ;

	register_w_enable #(130) ifidReg (	.din(f_d_reg_in), 
						.clk(clk), 
						.rst_l(rst), 
						.en(~hd_stall),
						.dout({btb_predicted_pc_d, bht_taken_d, btb_hit_d, pcplus4_d, pc_d, inst_pre_decomp_d}));

/////////////////////////////////////////////////////////////////////////////////////////////
///////////////                         DECOMPRESSOR                        /////////////////
/////////////////////////////////////////////////////////////////////////////////////////////

	proj_decompressor decompressor(	.dc_inst_out(instruction_d), 
					.dc_inst_in(inst_pre_decomp_d));

/////////////////////////////////////////////////////////////////////////////////////////////
///////////////                         REGISTER FILE                       /////////////////
/////////////////////////////////////////////////////////////////////////////////////////////

	assign rd = instruction_wb[11:7];
	assign rs1 = instruction_d[19:15];
	assign rs2 = instruction_d[24:20];

	proj_regFile regFile(	.rf_rdaddr_a(rs1), 
				.rf_rdaddr_b(rs2),
				.rf_wraddr(rd),
				.rf_wrdata(rf_wrdata_wb), 
				.rf_rddata_a(rf_rddata_a),
				.rf_rddata_b(rf_rddata_b),
				.rf_wren(reg_wren_wb),
				.clk(clk),
				.rst(rst));

	// Double Pumping muxes
	logic [31:0] pump_mux_out1, pump_mux_out2;
	assign pump_mux_out1 = (fu_fwdmux_f ? rf_wrdata_wb : rf_rddata_a);
	assign pump_mux_out2 = (fu_fwdmux_g ? rf_wrdata_wb : rf_rddata_b);

//==========================//
// ID/EX Pipeline Register
//==========================//

	logic [193:0] d_e_instreg_in;			// Decode/Execute pipeline register input - Inst
	logic [19:0]  d_e_ctrlreg_in;			// Decode/Execute pipeline register input - Ctrl

	// mux to select either send inst in register, or stall or nop
	// Instruction and data mux
	assign d_e_instreg_in = (hd_flush | hd_stall) ?  {btb_predicted_pc_d, 2'b0, pump_mux_out2, pump_mux_out1, pcplus4_d, pc_d, 32'h0000033} : 
							{btb_predicted_pc_d, bht_taken_d, btb_hit_d, pump_mux_out2, pump_mux_out1, pcplus4_d, pc_d, instruction_d};

	// control signals mux
	assign d_e_ctrlreg_in = (hd_flush | hd_stall) ? 20'b0 : {dp_store_type_d, dp_load_type_d, dp_wb_sel_d, dp_alu_sel_d, dp_reg_wren_d, dp_mem_rw_d, dp_b_sel_d, dp_a_sel_d, dp_br_unsigned_d, dp_pc_sel_d, dp_imm_sel_d} ;

	register_async_rst #(214) idexReg_2 (	.din({d_e_ctrlreg_in, d_e_instreg_in}), 
						.clk(clk), 
						.rst_l(rst), 
						.dout({store_type_e, load_type_e, wb_sel_e, alu_sel_e, reg_wren_e, mem_rw_e, b_sel_e, a_sel_e, br_unsigned_e, pc_sel_e, imm_sel_e, btb_predicted_pc_e, bht_taken_e, btb_hit_e, rf_data_out_2_e, rf_data_out_1_e, pcplus4_e, pc_e, instruction_e}));

/////////////////////////////////////////////////////////////////////////////////////////////
////////////                        FORWARDING UNIT                         /////////////////
/////////////////////////////////////////////////////////////////////////////////////////////

	proj_forwardingUnit forwardingUnit(	.fu_fwdmux_a(fu_fwdmux_a), 
						.fu_fwdmux_b(fu_fwdmux_b),
						.fu_fwdmux_c(fu_fwdmux_c),
						.fu_fwdmux_d(fu_fwdmux_d), 
						.fu_fwdmux_e(fu_fwdmux_e),
						.fu_fwdmux_f(fu_fwdmux_f),
						.fu_fwdmux_g(fu_fwdmux_g),
						.fu_a_sel(a_sel_e), 
						.fu_b_sel(b_sel_e),  
						.fu_reg_wren_m(reg_wren_m),
						.fu_reg_wren_wb(reg_wren_wb),
						.fu_inst_d(instruction_d),
						.fu_inst_e(instruction_e), 
						.fu_inst_m(instruction_m),
						.fu_inst_wb(instruction_wb));

/////////////////////////////////////////////////////////////////////////////////////////////
////////////                     HAZARD DETECTION UNIT                      /////////////////
/////////////////////////////////////////////////////////////////////////////////////////////

	// Send pcSel from main controller, send the branch pcSel only if branch instruction is encountered
	// Branch pcSel is generated from the new controller in execute stage

	proj_hazardDetUnit hazardDetUnit(	.hd_stall(hd_stall), 
						.hd_flush(hd_flush), 
						.hd_pcsel_branch(cuj_pc_sel),
						.hd_pcsel_jump(pc_sel_e), 
						.hd_br_prediction(predict_taken_e),
						.hd_inst_d(instruction_d), 
						.hd_inst_e(instruction_e),
						.hd_alu_result(alu_result_e),
						.hd_predicted_pc(btb_predicted_pc_e));

/////////////////////////////////////////////////////////////////////////////////////////////
///////////////////                           ALU                           /////////////////
/////////////////////////////////////////////////////////////////////////////////////////////
	
	logic [31:0] alu_src_a_fn, alu_src_b_fn;

	proj_mux4x1 #(32) muxAluSrcA (	.mux_out(alu_src_a_fn), 
					.mux_in1(alu_result_m), 
					.mux_in2(rf_wrdata_wb), 
					.mux_in3(rf_data_out_1_e), 
					.mux_in4(pc_e), 
					.mux_sel(fu_fwdmux_a));

	proj_mux4x1 #(32) muxAluSrcB (	.mux_out(alu_src_b_fn), 
					.mux_in1(alu_result_m), 
					.mux_in2(rf_wrdata_wb), 
					.mux_in3(rf_data_out_2_e), 
					.mux_in4(ig_imm_out), 
					.mux_sel(fu_fwdmux_b));

	proj_ALU alu(	.alu_result(alu_result_e),
			.alu_select(alu_sel_e),
			.alu_jalr_inst(instruction_e[6:0] == 7'b1100111),
			.alu_src_a(alu_src_a_fn),
			.alu_src_b(alu_src_b_fn));

/////////////////////////////////////////////////////////////////////////////////////////////
////////////                        IMMEDIATE GENERATOR                     /////////////////
/////////////////////////////////////////////////////////////////////////////////////////////


	proj_immGen immGen(	.ig_imm_out(ig_imm_out), 
				.ig_imm_sel(imm_sel_e), 
				.ig_instruction(instruction_e));


/////////////////////////////////////////////////////////////////////////////////////////////
///////////////////                    BRANCH CONTROLLER                    /////////////////
/////////////////////////////////////////////////////////////////////////////////////////////

	proj_controlUnitJump cuBranch(	.cuj_pc_sel(cuj_pc_sel), 
					.cuj_br_eq(dp_br_eq), 
					.cuj_br_lt(dp_br_lt), 
					.cuj_inst_ex(instruction_e));

/////////////////////////////////////////////////////////////////////////////////////////////
///////////////////                    BRANCH COMPARATOR                    /////////////////
/////////////////////////////////////////////////////////////////////////////////////////////

	logic [31:0] bc_src_a_fn;
	logic [31:0] bc_src_b_fn;

	proj_mux4x1 #(32) muxOutBc1 (	.mux_out(bc_src_a_fn), 
					.mux_in1(alu_result_m), 
					.mux_in2(rf_wrdata_wb), 
					.mux_in3(rf_data_out_1_e), 
					.mux_in4(32'b0), 
					.mux_sel(fu_fwdmux_d));

	proj_mux4x1 #(32) muxOutBc2 (	.mux_out(bc_src_b_fn), 
					.mux_in1(alu_result_m), 
					.mux_in2(rf_wrdata_wb), 
					.mux_in3(rf_data_out_2_e), 
					.mux_in4(32'b0), 
					.mux_sel(fu_fwdmux_e));

	proj_branchComp branchcomp(	.bc_branch_eq(dp_br_eq), 
					.bc_branch_lt(dp_br_lt), 
					.bc_branch_unsigned(br_unsigned_e), 
					.bc_srca(bc_src_a_fn), 
					.bc_srcb(bc_src_b_fn));

//============================//
// EX/MEM Pipeline Register
//============================//
	
	logic [31:0] mem_data_in_fn;

	proj_mux4x1 #(32) muxMemDataIn(	.mux_out(mem_data_in_fn), 
					.mux_in1(rf_data_out_2_e), 
					.mux_in2(alu_result_m), 
					.mux_in3(rf_wrdata_wb), 
					.mux_in4(32'b0), 
					.mux_sel(fu_fwdmux_c));

	register_async_rst #(169) exmemReg_3 (	.din({store_type_e, load_type_e, wb_sel_e, reg_wren_e, mem_rw_e, alu_result_e, mem_data_in_fn, pcplus4_e, pc_e, instruction_e}), 
						.clk(clk), 
						.rst_l(rst), 
						.dout({store_type_m, load_type_m, wb_sel_m, reg_wren_m, mem_rw_m, alu_result_m, rf_data_out_2_m, pcplus4_m, pc_m, instruction_m}));

/////////////////////////////////////////////////////////////////////////////////////////////
////////////                           DATA MEMORY                          /////////////////
/////////////////////////////////////////////////////////////////////////////////////////////

	proj_dataMemory datamem(	.dm_rddata(dm_rddata), 
					.dm_wrdata(rf_data_out_2_m), 
					.dm_addr(alu_result_m), 
					.dm_wren(mem_rw_m),
					.dm_load_type(load_type_m),
					.dm_store_type(store_type_m), 
					.clk(clk),
					.rst(rst));	
	
/////////////////////////////////////////////////////////////////////////////////////////////
////////////                            WRITEBACK                           /////////////////
/////////////////////////////////////////////////////////////////////////////////////////////

	assign rf_wrdata_m = (wb_sel_m == 2'b00) ? dm_rddata : (wb_sel_m == 2'b01) ? alu_result_m :
	        	     (wb_sel_m == 2'b10) ? pcplus4_m : 32'b0;

//===========================//
// MEM/WB Pipeline Register
//===========================//

	register_async_rst #(97) memwbReg_4 (	.din({pc_m, reg_wren_m, rf_wrdata_m, instruction_m}), 
						.clk(clk), 
						.rst_l(rst), 
						.dout({pc_wb, reg_wren_wb, rf_wrdata_wb, instruction_wb}));


endmodule