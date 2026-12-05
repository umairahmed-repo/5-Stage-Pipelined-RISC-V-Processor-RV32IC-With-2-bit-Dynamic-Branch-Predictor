module proj_forwardingUnit (

	output logic [1:0] 	fu_fwdmux_a,		// ALUsrcA
	// 00 ALUresult
	// 01 MEMresult
	// 10 ALUsrca
	// 11 PC

	output logic [1:0] 	fu_fwdmux_b,		// ALUsrcB
	// 00 ALUresult
	// 01 MEMresult
	// 10 Alusrcb
	// 11 Imm
	
	output logic [1:0] 	fu_fwdmux_c,		// Data Mem Data In
	// 00 RF Data Out 2
	// 01 ALUresult
	// 10 MEMresult
	// 11 DontCare
	
	output logic [1:0] 	fu_fwdmux_d,		// Branch comparator In1
	// 00 ALUresult
	// 01 MEMresult
	// 10 rfDataOut1
	// 11 DontCare
	
	output logic [1:0] 	fu_fwdmux_e,		// Branch comparator In2
	// 00 ALUresult
	// 01 MEMresult
	// 10 rfDataOut2
	// 11 DontCare
	
	output logic 		fu_fwdmux_f,		// Pumping mux 1
	//0 Rf dataout1
	//1 MEM Result
	
	output logic 		fu_fwdmux_g,		// Pumping Mux 2
	//0 Rf dataout2
	//1 MEM Result

	input logic 		fu_a_sel,
	input logic 		fu_b_sel,
	input logic 		fu_reg_wren_m,		// Reg wren from mem stage
	input logic 		fu_reg_wren_wb,		// Reg wren from wb stage
	input logic [31:0] 	fu_inst_d,		// Instruction from decode stage
	input logic [31:0] 	fu_inst_e,		// Instruction from execute stage
	input logic [31:0] 	fu_inst_m,		// Instruction from mem stage
	input logic [31:0] 	fu_inst_wb		// Instruction from wb stage

);
	
	logic [4:0] fu_rd_wb, fu_rd_mem, fu_rs1_ex, fu_rs2_ex, fu_rs1_d, fu_rs2_d;
	logic [6:0] fu_opcode_ex;
	
	assign fu_opcode_ex = fu_inst_e[6:0];			// instruction being executed currently

	assign fu_rd_mem = fu_inst_m[11:7];			// To forward from memory
	assign fu_rd_wb  = fu_inst_wb[11:7];			// To forward from write back
	assign fu_rs1_ex = fu_inst_e[19:15];
	assign fu_rs2_ex = fu_inst_e[24:20];

	assign fu_rs1_d = fu_inst_d[19:15];			//For double pumping, compare fu_rd_mem with rs1 and 2 of decode instrudction
	assign fu_rs2_d = fu_inst_d[24:20];

	logic fu_ex_uses_rs1, fu_ex_uses_rs2;

	always_comb
	begin

		// Allow list
		// Forward only for opcodes that really used the operand
		// Not every instruction has a real rs1/rs2 register field.
		// In LUI, AUIPC and JAL, those instruction bits are part of the immediate,
		// so fu_rs1_ex/fu_rs2_ex can hold a meaningless number that accidentally equals the rd of an instruction still in the pipeline.
		// Forward only when the instruction in EX really reads that register:
		// 		usesRs1Ex : R type, I type, LOAD, STORE, JALR   (A input is a register)
		// 		usesRs2Ex : R type only                         (B input is a register; all others use an immediate)

		//=============
		//ALU Src1 MUX
		//=============
		
		fu_ex_uses_rs1 = (fu_opcode_ex == 7'b0110011) |		// R type
				 (fu_opcode_ex == 7'b0010011) |		// I type
                		 (fu_opcode_ex == 7'b0000011) |		// I type - Loads
				 (fu_opcode_ex == 7'b0100011) |		// S type - Stores
				 (fu_opcode_ex == 7'b1100111);		// I type - Jalr

		if ((fu_rd_mem == fu_rs1_ex) && (fu_rd_mem != 5'b00000)  && fu_reg_wren_m && fu_ex_uses_rs1)			
			fu_fwdmux_a = 2'b00; 		//Mem Fwd
		else if ((fu_rd_wb == fu_rs1_ex) && (fu_rd_wb != 5'b00000) && fu_reg_wren_wb && fu_ex_uses_rs1) 
			fu_fwdmux_a = 2'b01;		//Wb Fwd
		else
			fu_fwdmux_a = {1'b1, fu_a_sel};			//else use Asel from main controller
		
		//=============
		//ALU Src2 MUX
		//=============

		fu_ex_uses_rs2 = (fu_opcode_ex == 7'b0110011);		// R type only

		if ((fu_rd_mem == fu_rs2_ex) && (fu_rd_mem != 5'b00000) && fu_reg_wren_m && fu_ex_uses_rs2)
			fu_fwdmux_b = 2'b00;	//Mem Fwd
		else if ((fu_rd_wb == fu_rs2_ex) && (fu_rd_wb != 5'b00000) && fu_reg_wren_wb && fu_ex_uses_rs2) 
			fu_fwdmux_b = 2'b01; 	//Wb Fwd
		else
			fu_fwdmux_b = {1'b1, fu_b_sel}; 		//else use Bsel from main controller

		//==========
		//SW MUX
		//==========

		if ((fu_rd_mem == fu_rs2_ex) && (fu_rd_mem != 5'b00000) && fu_reg_wren_m) 
			fu_fwdmux_c = 2'b01;		//Mem Fwd
		else if ((fu_rd_wb == fu_rs2_ex) && (fu_rd_wb != 5'b00000) && fu_reg_wren_wb) 
			fu_fwdmux_c = 2'b10;		//Wb Fwd
		else
			fu_fwdmux_c = 2'b00;		//RF Data out 2

		//==========================
		//Branch comparator In1 MUX
		//==========================

		if ((fu_rd_mem == fu_rs1_ex) && (fu_rd_mem != 5'b00000)  && fu_reg_wren_m)
			fu_fwdmux_d = 2'b00; 		//Mem Fwd
		else if ((fu_rd_wb == fu_rs1_ex) && (fu_rd_wb != 5'b00000) && fu_reg_wren_wb) 
			fu_fwdmux_d = 2'b01;		//Wb Fwd
		else
			fu_fwdmux_d = 2'b10;		//rfDataout1

		//==========================
		//Branch comparator In2 MUX
		//==========================

		if ((fu_rd_mem == fu_rs2_ex) && (fu_rd_mem != 5'b00000)  && fu_reg_wren_m)
			fu_fwdmux_e = 2'b00; 		//Mem Fwd
		else if ((fu_rd_wb == fu_rs2_ex) && (fu_rd_wb != 5'b00000) && fu_reg_wren_wb) 
			fu_fwdmux_e = 2'b01;		//Wb Fwd
		else
			fu_fwdmux_e = 2'b10;		//rfDataout2

		//==========================
		//Double Pumping Mux 1
		//==========================

		if ((fu_rd_wb == fu_rs1_d) && (fu_rd_wb != 5'b00000) && fu_reg_wren_wb) 
			fu_fwdmux_f = 1'b1;		//Wb Fwd
		else			
			fu_fwdmux_f = 1'b0;		//rfDataout1

		//==========================
		//Double Pumping Mux 2
		//==========================

		if ((fu_rd_wb == fu_rs2_d) && (fu_rd_wb != 5'b00000) && fu_reg_wren_wb) 
			fu_fwdmux_g = 1'b1;		//Wb Fwd
		else
			fu_fwdmux_g = 1'b0;		//rfDataout2
	end

endmodule
