module proj_controlUnit (

	input  logic [31:0] 	cuInstruction,
	input  logic 		cuBrEq,
	input  logic 		cuBrLt,

	output logic 		cuRegWEn,
	output logic 		cuMemRW,
	output logic 		cuBSel,
	output logic 		cuASel,
	output logic 		cuPcSel,
	output logic 		cuBrUnsigned,
	output logic [3:0] 	cuALUSel,
	
	// 00 	lw
	// 01 	wb alu result
	// 10 	pc+4
	output logic [1:0] 	cuWBSel,
	
	// 000 lb 
	// 001 lh 
	// 010 lw 
	// 100 lbu 
	// 101 lhu
	output logic [2:0] 	cuLoadType,
	
	//00 sb
	//01 sh
	//10 sw
	output logic [1:0] 	cuStoreType,

	// 000 R Type
	// 001 I Type 
	// 010 S Type
	// 011 B Type
	// 100 U type
	// 101 J Type
	output logic [2:0] 	cuImmSel

);

	logic [6:0] cuOpcode; 
	logic [2:0] funct3;
	logic [6:0] funct7;

	assign cuOpcode = cuInstruction[6:0];
	assign funct3   = cuInstruction[14:12];
	assign funct7   = cuInstruction[31:25];

	always_comb
	begin

		case (cuOpcode)

			//R Type opcode
			7'b0110011: begin

				cuImmSel = 3'b000;
				cuMemRW = 1'b0;
				cuRegWEn = 1'b1;
				cuBSel = 1'b0;
				cuASel = 1'b0;
				cuPcSel = 1'b0;
				cuWBSel = 2'b01;
				//add
				if (funct3 == 3'b000 && funct7 == 7'b0000000)
					cuALUSel = 4'b0000;
				//sub
				else if (funct3 == 3'b000 && funct7 == 7'b0100000)
					cuALUSel = 4'b0001;
				//xor
				else if (funct3 == 3'b100 && funct7 == 7'b0000000)
					cuALUSel = 4'b0010;
				//or
				else if (funct3 == 3'b110 && funct7 == 7'b0000000)
					cuALUSel = 4'b0011;
				//and
				else if (funct3 == 3'b111 && funct7 == 7'b0000000)
					cuALUSel = 4'b0100;
				//sll
				else if (funct3 == 3'b001 && funct7 == 7'b0000000)
					cuALUSel = 4'b0101;
				//srl
				else if (funct3 == 3'b101 && funct7 == 7'b0000000)
					cuALUSel = 4'b0110;
				//sra
				else if (funct3 == 3'b101 && funct7 == 7'b0100000)
					cuALUSel = 4'b0111;
				//slt
				else if (funct3 == 3'b010 && funct7 == 7'b0000000)
					cuALUSel = 4'b1000;
				//sltu
				else if (funct3 == 3'b011 && funct7 == 7'b0000000)
					cuALUSel = 4'b1001;
				else
					cuALUSel = 4'b0000;

			end

			// I Type opcode
			7'b0010011: begin

				cuMemRW  = 1'b0;
				cuRegWEn = 1'b1;
				cuBSel   = 1'b1;
				cuASel   = 1'b0;
				cuPcSel  = 1'b0;
				cuWBSel  = 2'b01;

				//srai
				if (funct3 == 3'b101 && funct7 == 7'b0100000) begin
					cuALUSel = 4'b0111;
					cuImmSel = 3'b110;		//shift type imm
				end
				//addi
				else if (funct3 == 3'b000) begin
					cuALUSel = 4'b0000;
					cuImmSel = 3'b001; 		//I Type
				end
				//xori
				else if (funct3 == 3'b100) begin
					cuImmSel = 3'b001; 		//I Type
					cuALUSel = 4'b0010;
				end				
				//ori
				else if (funct3 == 3'b110) begin
					cuImmSel = 3'b001; 		//I Type
					cuALUSel = 4'b0011;
				end
				//andi
				else if (funct3 == 3'b111) begin
					cuImmSel = 3'b001; 		//I Type
					cuALUSel = 4'b0100;
				end				
				//slli
				else if (funct3 == 3'b001 && funct7 == 7'b0000000) begin
					cuALUSel = 4'b0101;
					cuImmSel = 3'b110; 		//shift type imm
				end
				//srli
				else if (funct3 == 3'b101 && funct7 == 7'b0000000) begin
					cuALUSel = 4'b0110;
					cuImmSel = 3'b110;		//shift type imm
				end
				//slti
				else if (funct3 == 3'b010) begin
					cuImmSel = 3'b001; 		//I Type
					cuALUSel = 4'b1000;
				end
				//sltiu
				else if (funct3 == 3'b011) begin
					cuImmSel = 3'b001; 		//I Type
					cuALUSel = 4'b1001;
				end			
				else begin
					cuALUSel = 4'b0000;
					cuImmSel = 3'b001;
				end
			end

			// I type (Load instructions)
			7'b0000011: begin

				cuImmSel = 3'b001; 		//I Type
				cuMemRW  = 1'b0;
				cuRegWEn = 1'b1;
				cuBSel   = 1'b1;
				cuASel   = 1'b0;
				cuPcSel  = 1'b0;
				cuWBSel  = 2'b00;
				cuALUSel = 4'b000;
				if (funct3 == 3'b000)
					cuLoadType = 3'b000;		//lb
				else if (funct3 == 3'b001)
					cuLoadType = 3'b001;		//lh
				else if (funct3 == 3'b010)
					cuLoadType = 3'b010;		//lw
				else if (funct3 == 3'b100)
					cuLoadType = 3'b100;		//lbu
				else if (funct3 == 3'b101)
					cuLoadType = 3'b101;		//lhu
				else
					cuLoadType = 3'b010;								
			end

			// S type
			7'b0100011: begin

				cuImmSel = 3'b010; 		//S Type
				cuMemRW  = 1'b1;
				cuRegWEn = 1'b0;
				cuBSel   = 1'b1;
				cuASel   = 1'b0;
				cuPcSel  = 1'b0;
				cuWBSel  = 2'b00;
				cuALUSel = 4'b0000;

				if (funct3 == 3'b000)
					cuStoreType = 2'b00;		//sb
				else if (funct3 == 3'b001)
					cuStoreType = 2'b01;		//sh
				else if (funct3 == 3'b010)
					cuStoreType = 2'b10;		//sw
				else
					cuStoreType = 2'b10;
			end

			// B type
			7'b1100011: begin

				cuImmSel = 3'b011; 		//B Type
				cuMemRW  = 1'b0;
				cuRegWEn = 1'b0;
				cuBSel   = 1'b1;
				cuASel   = 1'b1;
				cuPcSel  = 1'b0;
				cuWBSel  = 2'b00;
				cuALUSel = 4'b0000;

				if (funct3 == 3'b000)				//beq
					cuBrUnsigned = 1'b0;
				else if (funct3 == 3'b001)			//bne
					cuBrUnsigned = 1'b0;
				else if (funct3 == 3'b100)			//blt
					cuBrUnsigned = 1'b0;
				else if (funct3 == 3'b101)			//bge
					cuBrUnsigned = 1'b0;
				else if (funct3 == 3'b110)			//bltu
					cuBrUnsigned = 1'b1;
				else if (funct3 == 3'b111)			//bgeu
					cuBrUnsigned = 1'b1;
				else
					cuBrUnsigned = 1'b0;
			end

			// JALR 
			7'b1100111: begin

				if (funct3 == 3'b000) begin		//jalr		
					cuImmSel     = 3'b001; 		//I Type
					cuMemRW      = 1'b0;
					cuRegWEn     = 1'b1;
					cuBSel       = 1'b1;
					cuASel       = 1'b0;
					cuWBSel      = 2'b10;
					cuALUSel     = 4'b0000;
					cuBrUnsigned = 1'b0;
					cuPcSel      = 1'b1;								
				end
				else begin
					cuImmSel     = 3'b001; 		//I Type
					cuMemRW      = 1'b0;
					cuRegWEn     = 1'b0;
					cuBSel       = 1'b0;
					cuASel       = 1'b0;
					cuWBSel      = 2'b10;
					cuALUSel     = 4'b0000;
					cuBrUnsigned = 1'b0;
					cuPcSel      = 1'b0;	
				end
			end

			// JAL
			7'b1101111: begin
							
				cuImmSel     = 3'b101; 		//J Type
				cuMemRW      = 1'b0;
				cuRegWEn     = 1'b1;
				cuBSel       = 1'b1;
				cuASel       = 1'b1;
				cuWBSel      = 2'b10;
				cuALUSel     = 4'b0000;
				cuBrUnsigned = 1'b0;
				cuPcSel      = 1'b1;								
			end

			// LUI
			7'b0110111: begin		
				cuImmSel     = 3'b100; 		//U Type
				cuMemRW      = 1'b0;
				cuRegWEn     = 1'b1;
				cuBSel       = 1'b1;
				cuASel       = 1'b0;
				cuWBSel      = 2'b01;
				cuALUSel     = 4'b1010;
				cuBrUnsigned = 1'b0;
				cuPcSel      = 1'b0;								
			end

			// AUIPC
			7'b0010111: begin	
				cuImmSel     = 3'b100; 		//U Type
				cuMemRW      = 1'b0;
				cuRegWEn     = 1'b1;
				cuBSel       = 1'b1;
				cuASel       = 1'b1;
				cuWBSel      = 2'b01;
				cuALUSel     = 4'b0000;
				cuBrUnsigned = 1'b0;
				cuPcSel      = 1'b0;								
			end

			default : begin
				cuImmSel = 3'b000; 
				cuMemRW  = 1'b0;
				cuRegWEn = 1'b0;
				cuBSel   = 1'b0;
				cuASel   = 1'b0;
				cuPcSel  = 1'b0;
				cuWBSel  = 2'b01;
				cuALUSel = 4'b0000;
			end
		endcase
	end

endmodule
