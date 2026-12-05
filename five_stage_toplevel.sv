`include "five_stage_defines.svh"

module proj_TL_riscvProcessor (

	input logic clk,
	input logic rst

);

	logic 				cu_reg_wren, cu_mem_rwen, cu_b_sel, cu_a_sel, cu_pc_sel, cu_br_unsigned;
	logic [2:0] 			cu_load_type;
	logic [3:0] 			cu_alu_sel;
	logic [2:0] 			cu_imm_sel;
	logic [1:0] 			cu_wb_sel, cu_store_type;
	logic [`BASE_INST_WIDTH-1:0]	instruction_d;

	proj_controlUnit cu(	.cu_instruction(instruction_d),
				.cu_br_unsigned(cu_br_unsigned), 
				.cu_mem_rwen(cu_mem_rwen), 
				.cu_imm_sel(cu_imm_sel), 
				.cu_reg_wren(cu_reg_wren),
				.cu_wb_sel(cu_wb_sel), 
				.cu_alu_sel(cu_alu_sel),
				.cu_b_sel(cu_b_sel),
				.cu_a_sel(cu_a_sel),
				.cu_pc_sel(cu_pc_sel),
				.cu_load_type(cu_load_type),
				.cu_store_type(cu_store_type));

	proj_datapath dp(	.instruction_d(instruction_d),
				.dp_br_unsigned_d(cu_br_unsigned), 
				.dp_imm_sel_d (cu_imm_sel), 
				.dp_reg_wren_d(cu_reg_wren),
				.dp_mem_rw_d(cu_mem_rwen),
				.dp_alu_sel_d(cu_alu_sel), 
				.dp_wb_sel_d(cu_wb_sel),
				.dp_b_sel_d(cu_b_sel),
				.dp_a_sel_d(cu_a_sel),
				.dp_pc_sel_d(cu_pc_sel),
				.dp_load_type_d(cu_load_type),
				.dp_store_type_d(cu_store_type),
				.clk(clk),
				.rst(rst));

endmodule
