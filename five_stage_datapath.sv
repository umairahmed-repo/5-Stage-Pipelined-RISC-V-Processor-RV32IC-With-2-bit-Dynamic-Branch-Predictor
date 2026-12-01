`include "five_stage_defines.svh"

module proj_datapath (

	output logic [31:0] 	dcInstOut,
	output logic 		dpBrEq,
	output logic 		dpBrLt,

	input  logic [2:0] 	dpImmSel,
	input  logic 		dpRegWEn,
	input  logic 		dpMemRW,
	input  logic 		dpBSel,
	input  logic 		dpASel,
	input  logic 		dpPcSel,
	input  logic 		dpBrUnsigned,
	input  logic [3:0] 	dpALUSel,
	input  logic [1:0] 	dpWBSel,
	input  logic [2:0] 	dpLoadType,
	input  logic [1:0] 	dpStoreType,
	input  logic 		clk,
	input  logic 		rst

);

	logic 					isCompressed;
	logic [`BASE_INST_WIDTH-1:0] 		dcInstIn32bit;
	logic [31:0] 				pcOut, pcIn, pcPlus4, dpInstruction;

	//Register files wires
	logic [`RV_RF_WIDTH-1:0] 		rfDataOut1, rfDataOut2;
	logic [`RV_RF_WIDTH-1:0] 		rfDataIn;
	logic [$clog2(`RV_RF_WIDTH)-1:0] 	rfReadAddr1, rfReadAddr2, rfWriteAddr;
	logic 					rfWriteEn;
	logic [4:0] 				rd, rs1, rs2;

	//ALU wires
	logic signed [`ALU_SRC_WIDTH-1:0] 	aluResult;
	logic [4:0] 				aluSelect;

	//data memory wires
	logic [`RV_DMEM_WIDTH-1:0] 		dmDataOut;
	logic [`RV_DMEM_WIDTH-1:0] 		dmDataIn;
	logic 					dmWriteEn;

	//Imm generator wires
	logic [`IMM_GEN_WIDTH-1:0] 		igImmOut;

	//IF/ID register wires
	logic [31:0] 				ifidInstOut, ifidPcOut, ifidPcPlus4, ifidBtbPredictedPcOut;
	logic 					ifidBtbHit, ifidBhtTaken;

	//Id/Ex register wires
	logic  					idexMemRW, idexRegWEn, idexBSel, idexASel, idexBrUnsigned, idexPcSel, idexBtbHit, idexBhtTaken;
	logic [2:0] 				idexImmSel, idexLoadType;
	logic [3:0] 				idexALUSel;
	logic [1:0] 				idexWBSel, idexStoreType;
	logic [31:0] 				idexPcPlus4, idexPcOut, idexInstOut, idexRfDataOut2, idexRfDataOut1, idexBtbPredictedPcOut;

	//Ex/Mem register wires
	logic  					exmemMemRW, exmemRegWEn;
	logic [2:0] 				exmemLoadType;
	logic [1:0] 				exmemWBSel, exmemStoreType;
	logic [31:0] 				exmemPcPlus4, exmemPcOut, exmemInstOut, exmemRfDataOut2, exmemAluResult;

	//Mem/Wb register wires
	logic 					memwbRegWEn;
	logic [31:0] 				memwbFinalWb, memwbInstOut, memwbPcOut;

	//forwarding unit wires
	logic 					fuFwdMuxF, fuFwdMuxG;
	logic [1:0] 				fuFwdMuxE, fuFwdMuxD, fuFwdMuxC, fuFwdMuxB, fuFwdMuxA;

	//hazard detection unit and branch controller wires
	logic 					hdStall, hdFlush;
	logic 					cujPcSel;

	//BHT and BTB wires
	logic					bhtTaken;
	logic					btbHit;
	logic [31:0]				btbPredictedPcOut;

	//PC wires
	logic [31:0] 				finalWb;
	logic [`PC_WIDTH-1:0] 			finalPc; 

	// Branch predictor
	logic					selPrediction, selAluResult, selExPcPlus4, exStagePrediction;
	logic [1:0]				pcSel;

/////////////////////////////////////////////////////////////////////////////////////////////
////////////                    PREDICTOR MUX BEFORE PC                     /////////////////
/////////////////////////////////////////////////////////////////////////////////////////////

	assign exStagePrediction = idexBhtTaken && idexBtbHit;
	assign selPrediction     = bhtTaken && btbHit;
	assign selAluResult      = ((idexInstOut[6:0] == 7'b1100011) && exStagePrediction && cujPcSel && (idexBtbPredictedPcOut != aluResult)) |	// BTB Conflict - Predicted taken, actual taken, wrong target
				   ((idexInstOut[6:0] == 7'b1100011) && cujPcSel && !exStagePrediction) |						// Misprediction - Predicted not taken, actual taken
				   (((idexInstOut[6:0] == 7'b1101111) || (idexInstOut[6:0] == 7'b1100111)) && idexPcSel);				// Jump - always jumps to ALU result
	assign selExPcPlus4      = ((idexInstOut[6:0] == 7'b1100011) && exStagePrediction && !cujPcSel) |						// Misprediction - Predicted taken, actual not taken
				   ((idexInstOut[6:0] != 7'b1100011) && exStagePrediction);								// Alias - Predicted taken, not a branch instruction

	always_comb begin
		if (selAluResult)		pcSel = 2'b11;
		else if (selExPcPlus4)		pcSel = 2'b10;
		else if (selPrediction)		pcSel = 2'b01;
		else				pcSel = 2'b00;
	end

	proj_mux4x1 #(32) pcMux (	.muxOut(finalPc), 
					.muxIn1(pcPlus4), 
					.muxIn2(btbPredictedPcOut), 
					.muxIn3(idexPcPlus4),
					.muxIn4(aluResult),
					.muxSel(pcSel));

/////////////////////////////////////////////////////////////////////////////////////////////
////////////                         PROGRAM COUNTER                        /////////////////
/////////////////////////////////////////////////////////////////////////////////////////////

	proj_pcAdder adder(.pcPlus4(pcPlus4), .adderIn (pcOut), .pcIsCompressed(isCompressed));

	proj_programCounter pc(	.pcOut(pcOut), 
				.clk(clk), 
				.rst(rst), 
				.pcIn((hdStall ? pcOut : finalPc)));

/////////////////////////////////////////////////////////////////////////////////////////////
///////////////                     INSTRUCTION MEMORY                      /////////////////
/////////////////////////////////////////////////////////////////////////////////////////////

	proj_instructionMemory imem(	.imAddress(pcOut), 
					.imInstruction(dpInstruction));

	//check if instruction is compressed
	assign isCompressed = ((dpInstruction[1:0] == 2'b11) ? 0 : 1);	

/////////////////////////////////////////////////////////////////////////////////////////////
///////////////                   BRANCH HISTORY TABLE                      /////////////////
/////////////////////////////////////////////////////////////////////////////////////////////

	proj_bht bhtInit(	.bhtTaken(bhtTaken), 
				.bhtWriteEn((idexInstOut[6:0] == 7'b1100011)), 
				.bhtCurrentPcIn(pcOut), 
				.bhtExStagePcIn(idexPcOut), 
				.actualBranchOutcome(cujPcSel), 
				.clk(clk), 
				.rst(rst));

/////////////////////////////////////////////////////////////////////////////////////////////
///////////////                   BRANCH TARGET BUFFER                      /////////////////
/////////////////////////////////////////////////////////////////////////////////////////////

	proj_btb btbInit(	.btbHit(btbHit), 
				.btbPredictedPcOut(btbPredictedPcOut), 
				.btbCalculatedPcIn(aluResult), 
				.btbCurrentPcIn(pcOut), 
				.btbExStagePcIn(idexPcOut), 
				.hitExStage(idexBtbHit), 
				.btbWriteEn((idexInstOut[6:0] == 7'b1100011)), 
				.clk(clk), 
				.rst(rst));

//==========================//
// IF/ID Pipeline Register
//==========================//
	
	logic [129:0] ifidRegIn;
	assign ifidRegIn = hdFlush ? {{32'b0, 2'b0, 64'b0, 32'h0000033}} : {btbPredictedPcOut, bhtTaken, btbHit, pcPlus4, pcOut, dpInstruction} ;

	register_w_enable #(130) ifidReg_1 (	.din(ifidRegIn), 
						.clk(clk), 
						.rst_l(rst), 
						.en(~hdStall),
						.dout({ifidBtbPredictedPcOut, ifidBhtTaken, ifidBtbHit, ifidPcPlus4, ifidPcOut, ifidInstOut}));

/////////////////////////////////////////////////////////////////////////////////////////////
///////////////                         DECOMPRESSOR                        /////////////////
/////////////////////////////////////////////////////////////////////////////////////////////

	proj_decompressor decompressor(	.dcInstOut(dcInstOut), 
					.dcInstIn32bit(ifidInstOut));

/////////////////////////////////////////////////////////////////////////////////////////////
///////////////                         REGISTER FILE                       /////////////////
/////////////////////////////////////////////////////////////////////////////////////////////

	assign rd = memwbInstOut[11:7];
	assign rs1 = dcInstOut[19:15];
	assign rs2 = dcInstOut[24:20];

	proj_regFile regFile(	.rfReadAddr1(rs1), 
				.rfReadAddr2(rs2),
				.rfWriteAddr(rd),
				.rfDataIn   (memwbFinalWb), 
				.rfDataOut1 (rfDataOut1),
				.rfDataOut2 (rfDataOut2),
				.rfWriteEn  (memwbRegWEn),
				.clk        (clk),
				.rst        (rst));

	// Double Pumping muxes
	logic [31:0] pumpMuxOut1, pumpMuxOut2;
	assign pumpMuxOut1 = (fuFwdMuxF ? memwbFinalWb : rfDataOut1);
	assign pumpMuxOut2 = (fuFwdMuxG ? memwbFinalWb : rfDataOut2);

//==========================//
// ID/EX Pipeline Register
//==========================//

	logic [193:0] idexRegInstin;
	logic [19:0]  idexRegCtrlin;

	// mux to select either send inst in register, or stall or nop
	// Instruction and data mux
	assign idexRegInstin = (hdFlush | hdStall) ? {ifidBtbPredictedPcOut, 2'b0, pumpMuxOut2, pumpMuxOut1, ifidPcPlus4, ifidPcOut, 32'h0000033} : 
						     {ifidBtbPredictedPcOut, ifidBhtTaken, ifidBtbHit, pumpMuxOut2, pumpMuxOut1, ifidPcPlus4, ifidPcOut, dcInstOut};

	// control signals mux
	assign idexRegCtrlin = (hdFlush | hdStall) ? 20'b0 : {dpStoreType, dpLoadType, dpWBSel, dpALUSel, dpRegWEn, dpMemRW, dpBSel, dpASel, dpBrUnsigned, dpPcSel, dpImmSel} ;

	register_async_rst #(214) idexReg_2 (	.din({idexRegCtrlin, idexRegInstin}), 
						.clk(clk), 
						.rst_l(rst), 
						.dout({idexStoreType, idexLoadType, idexWBSel, idexALUSel, idexRegWEn, idexMemRW, idexBSel, idexASel, idexBrUnsigned, idexPcSel, idexImmSel, idexBtbPredictedPcOut, idexBhtTaken, idexBtbHit, idexRfDataOut2, idexRfDataOut1, idexPcPlus4, idexPcOut, idexInstOut}));

/////////////////////////////////////////////////////////////////////////////////////////////
////////////                        FORWARDING UNIT                         /////////////////
/////////////////////////////////////////////////////////////////////////////////////////////

	proj_forwardingUnit forwardingUnit(	.fuFwdMuxA(fuFwdMuxA), 
						.fuFwdMuxB(fuFwdMuxB),
						.fuFwdMuxC(fuFwdMuxC),
						.fuFwdMuxD(fuFwdMuxD), 
						.fuFwdMuxE(fuFwdMuxE),
						.fuFwdMuxF(fuFwdMuxF),
						.fuFwdMuxG(fuFwdMuxG),
						.fuAsel(idexASel), 
						.fuBsel(idexBSel),  
						.fuRegWEnMem(exmemRegWEn),
						.fuRegWEnWb(memwbRegWEn),
						.fuInstId(dcInstOut),
						.fuInstEx(idexInstOut), 
						.fuInstMem(exmemInstOut),
						.fuInstWb(memwbInstOut));

/////////////////////////////////////////////////////////////////////////////////////////////
////////////                     HAZARD DETECTION UNIT                      /////////////////
/////////////////////////////////////////////////////////////////////////////////////////////

	// Send pcSel from main controller, send the branch pcSel only if branch instruction is encountered
	// Branch pcSel is generated from the new controller in execute stage

	proj_hazardDetUnit hazardDetUnit(	.hdStall(hdStall), 
						.hdFlush(hdFlush), 
						.hdPcSelBranch(cujPcSel),
						.hdPcSelJump(idexPcSel), 
						.hdPrediction(exStagePrediction),
						.hdInstId(dcInstOut), 
						.hdInstEx(idexInstOut),
						.hdAluResult(aluResult),
						.hdPredictedPc(idexBtbPredictedPcOut));

/////////////////////////////////////////////////////////////////////////////////////////////
///////////////////                           ALU                           /////////////////
/////////////////////////////////////////////////////////////////////////////////////////////
	
	logic [31:0] muxOutAluSrcA, muxOutAluSrcB;

	proj_mux4x1 #(32) muxAluSrcA (	.muxOut(muxOutAluSrcA), 
					.muxIn1(exmemAluResult), 
					.muxIn2(memwbFinalWb), 
					.muxIn3(idexRfDataOut1), 
					.muxIn4(idexPcOut), 
					.muxSel(fuFwdMuxA));

	proj_mux4x1 #(32) muxAluSrcB (	.muxOut(muxOutAluSrcB), 
					.muxIn1(exmemAluResult), 
					.muxIn2(memwbFinalWb), 
					.muxIn3(idexRfDataOut2), 
					.muxIn4(igImmOut), 
					.muxSel(fuFwdMuxB));

	proj_ALU alu(	.aluResult(aluResult),
			.aluSelect(idexALUSel),
			.srcA(muxOutAluSrcA),
			.srcB(muxOutAluSrcB));

/////////////////////////////////////////////////////////////////////////////////////////////
////////////                        IMMEDIATE GENERATOR                     /////////////////
/////////////////////////////////////////////////////////////////////////////////////////////


	proj_immGen immGen(	.igImmOut(igImmOut), 
				.igImmSel(idexImmSel), 
				.igInstruction(idexInstOut));


/////////////////////////////////////////////////////////////////////////////////////////////
///////////////////                    BRANCH CONTROLLER                    /////////////////
/////////////////////////////////////////////////////////////////////////////////////////////

	proj_controlUnitJump cuBranch(	.cujPcSel(cujPcSel), 
					.cujBrEq(dpBrEq), 
					.cujBrLt(dpBrLt), 
					.cujInstEx(idexInstOut));

/////////////////////////////////////////////////////////////////////////////////////////////
///////////////////                    BRANCH COMPARATOR                    /////////////////
/////////////////////////////////////////////////////////////////////////////////////////////

	logic [31:0] muxOutBcIn1;
	logic [31:0] muxOutBcIn2;

	proj_mux4x1 #(32) muxOutBc1 (	.muxOut(muxOutBcIn1), 
					.muxIn1(exmemAluResult), 
					.muxIn2(memwbFinalWb), 
					.muxIn3(idexRfDataOut1), 
					.muxIn4(32'b0), 
					.muxSel(fuFwdMuxD));

	proj_mux4x1 #(32) muxOutBc2 (	.muxOut(muxOutBcIn2), 
					.muxIn1(exmemAluResult), 
					.muxIn2(memwbFinalWb), 
					.muxIn3(idexRfDataOut2), 
					.muxIn4(32'b0), 
					.muxSel(fuFwdMuxE));

	proj_branchComp branchcomp(	.bcBrEq(dpBrEq), 
					.bcBrLt(dpBrLt), 
					.bcBrUnsigned(idexBrUnsigned), 
					.bcInput1(muxOutBcIn1), 
					.bcInput2(muxOutBcIn2));

//============================//
// EX/MEM Pipeline Register
//============================//
	
	logic [31:0] muxOutMemDataIn;

	proj_mux4x1 #(32) muxMemDataIn(	.muxOut(muxOutMemDataIn), 
					.muxIn1(idexRfDataOut2), 
					.muxIn2(exmemAluResult), 
					.muxIn3(memwbFinalWb), 
					.muxIn4(32'b0), 
					.muxSel(fuFwdMuxC));

	register_async_rst #(169) exmemReg_3 (	.din({idexStoreType, idexLoadType, idexWBSel, idexRegWEn, idexMemRW, aluResult, muxOutMemDataIn, idexPcPlus4, idexPcOut, idexInstOut}), 
						.clk(clk), 
						.rst_l(rst), 
						.dout({exmemStoreType, exmemLoadType, exmemWBSel, exmemRegWEn, exmemMemRW, exmemAluResult, exmemRfDataOut2, exmemPcPlus4, exmemPcOut, exmemInstOut}));

/////////////////////////////////////////////////////////////////////////////////////////////
////////////                           DATA MEMORY                          /////////////////
/////////////////////////////////////////////////////////////////////////////////////////////

	proj_dataMemory datamem(	.dmDataOut(dmDataOut), 
					.dmDataIn(exmemRfDataOut2), 
					.dmAddr(exmemAluResult), 
					.dmWriteEn(exmemMemRW),
					.dmLoadType(exmemLoadType),
					.dmStoreType(exmemStoreType), 
					.clk(clk),
					.rst(rst));	
	
/////////////////////////////////////////////////////////////////////////////////////////////
////////////                            WRITEBACK                           /////////////////
/////////////////////////////////////////////////////////////////////////////////////////////

	assign finalWb = (exmemWBSel == 2'b00) ? dmDataOut : (exmemWBSel == 2'b01) ? exmemAluResult :
	        	 (exmemWBSel == 2'b10) ? exmemPcPlus4 : 32'b0;

//===========================//
// MEM/WB Pipeline Register
//===========================//

	register_async_rst #(97) memwbReg_4 (	.din({exmemPcOut, exmemRegWEn, finalWb, exmemInstOut}), 
						.clk(clk), 
						.rst_l(rst), 
						.dout({memwbPcOut, memwbRegWEn, memwbFinalWb, memwbInstOut}));


endmodule