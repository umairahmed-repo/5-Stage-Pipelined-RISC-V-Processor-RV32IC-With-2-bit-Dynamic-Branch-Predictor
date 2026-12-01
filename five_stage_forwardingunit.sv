module proj_forwardingUnit (

	output logic [1:0] 	fuFwdMuxA, 	//ALUsrcA
	// 00 ALUresult
	// 01 MEMresult
	// 10 SrcA
	// 11 PC

	output logic [1:0] 	fuFwdMuxB, 	//ALUsrcB
	// 00 ALUresult
	// 01 MEMresult
	// 10 SrcB
	// 11 Imm
	
	output logic [1:0] 	fuFwdMuxC, 	//Data Mem Data In
	// 00 RF Data Out 2
	// 01 ALUresult
	// 10 MEMresult
	// 11 DontCare
	
	output logic [1:0] 	fuFwdMuxD,	//Branch comparator In1
	// 00 ALUresult
	// 01 MEMresult
	// 10 rfDataOut1
	// 11 DontCare
	
	output logic [1:0] 	fuFwdMuxE,	//Branch comparator In2
	// 00 ALUresult
	// 01 MEMresult
	// 10 rfDataOut2
	// 11 DontCare
	
	output logic 		fuFwdMuxF,	//Pumping mux 1
	//0 Rf dataout1
	//1 MEM Result
	
	output logic 		fuFwdMuxG,	//Pumping Mux 2
	//0 Rf dataout2
	//1 MEM Result

	input logic 		fuAsel,
	input logic 		fuBsel,
	input logic 		fuRegWEnMem,
	input logic 		fuRegWEnWb,
	input logic [31:0] 	fuInstId,
	input logic [31:0] 	fuInstEx,
	input logic [31:0] 	fuInstMem,
	input logic [31:0] 	fuInstWb

);
	
	logic [4:0] rdWb, rdMem, rs1Ex, rs2Ex, rs1Id, rs2Id;
	logic [6:0] opCodeEx;
	
	assign opCodeEx = fuInstEx[6:0];		// current instruction being executed

	assign rdMem = fuInstMem[11:7];			// To forward from memory
	assign rdWb  = fuInstWb[11:7];			// To forward from write back
	assign rs1Ex = fuInstEx[19:15];
	assign rs2Ex = fuInstEx[24:20];

	assign rs1Id = fuInstId[19:15];			//For double pumping, compare rdMem with rs1 and 2 of decode instrudction
	assign rs2Id = fuInstId[24:20];

	logic exUsesRs1, exUsesRs2;

	always_comb
	begin

		// Allow list
		// Forward only for opcodes that really used the operand
		// Not every instruction has a real rs1/rs2 register field.
		// In LUI, AUIPC and JAL, those instruction bits are part of the immediate,
		// so rs1Ex/rs2Ex can hold a meaningless number that accidentally equals the rd of an instruction still in the pipeline.
		// Forward only when the instruction in EX really reads that register:
		// 		usesRs1Ex : R type, I type, LOAD, STORE, JALR   (A input is a register)
		// 		usesRs2Ex : R type only                         (B input is a register; all others use an immediate)

		//=============
		//ALU Src1 MUX
		//=============
		
		exUsesRs1 =	(opCodeEx == 7'b0110011) |		// R type
				(opCodeEx == 7'b0010011) |		// I type
                		(opCodeEx == 7'b0000011) |		// I type - Loads
				(opCodeEx == 7'b0100011) |		// S type - Stores
				(opCodeEx == 7'b1100111);		// I type - Jalr

		if ((rdMem == rs1Ex) && (rdMem != 5'b00000)  && fuRegWEnMem && exUsesRs1)			
			fuFwdMuxA = 2'b00; 		//Mem Fwd
		else if ((rdWb == rs1Ex) && (rdWb != 5'b00000) && fuRegWEnWb && exUsesRs1) 
			fuFwdMuxA = 2'b01;		//Wb Fwd
		else
			fuFwdMuxA = {1'b1, fuAsel};			//else use Asel from main controller
		
		//=============
		//ALU Src2 MUX
		//=============

		exUsesRs2 = (opCodeEx == 7'b0110011);		// R type only

		if ((rdMem == rs2Ex) && (rdMem != 5'b00000) && fuRegWEnMem && exUsesRs2)
			fuFwdMuxB = 2'b00;	//Mem Fwd
		else if ((rdWb == rs2Ex) && (rdWb != 5'b00000) && fuRegWEnWb && exUsesRs2) 
			fuFwdMuxB = 2'b01; 	//Wb Fwd
		else
			fuFwdMuxB = {1'b1, fuBsel}; 		//else use Bsel from main controller

		//==========
		//SW MUX
		//==========

		if ((rdMem == rs2Ex) && (rdMem != 5'b00000) && fuRegWEnMem) 
			fuFwdMuxC = 2'b01;		//Mem Fwd
		else if ((rdWb == rs2Ex) && (rdWb != 5'b00000) && fuRegWEnWb) 
			fuFwdMuxC = 2'b10;		//Wb Fwd
		else
			fuFwdMuxC = 2'b00;		//RF Data out 2

		//==========================
		//Branch comparator In1 MUX
		//==========================

		if ((rdMem == rs1Ex) && (rdMem != 5'b00000)  && fuRegWEnMem)
			fuFwdMuxD = 2'b00; 		//Mem Fwd
		else if ((rdWb == rs1Ex) && (rdWb != 5'b00000) && fuRegWEnWb) 
			fuFwdMuxD = 2'b01;		//Wb Fwd
		else
			fuFwdMuxD = 2'b10;		//rfDataout1

		//==========================
		//Branch comparator In2 MUX
		//==========================

		if ((rdMem == rs2Ex) && (rdMem != 5'b00000)  && fuRegWEnMem)
			fuFwdMuxE = 2'b00; 		//Mem Fwd
		else if ((rdWb == rs2Ex) && (rdWb != 5'b00000) && fuRegWEnWb) 
			fuFwdMuxE = 2'b01;		//Wb Fwd
		else
			fuFwdMuxE = 2'b10;		//rfDataout2

		//==========================
		//Double Pumping Mux 1
		//==========================

		if ((rdWb == rs1Id) && (rdWb != 5'b00000) && fuRegWEnWb) 
			fuFwdMuxF = 1'b1;		//Wb Fwd
		else			
			fuFwdMuxF = 1'b0;		//rfDataout1

		//==========================
		//Double Pumping Mux 2
		//==========================

		if ((rdWb == rs2Id) && (rdWb != 5'b00000) && fuRegWEnWb) 
			fuFwdMuxG = 1'b1;		//Wb Fwd
		else
			fuFwdMuxG = 1'b0;		//rfDataout2
	end

endmodule
