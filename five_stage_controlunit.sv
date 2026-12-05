module proj_controlUnit (

	input  logic [31:0] 	cu_instruction,		// Instruction to decode

	output logic 		cu_reg_wren,
	output logic 		cu_mem_rwen,
	output logic 		cu_b_sel,
	output logic 		cu_a_sel,
	output logic 		cu_pc_sel,
	output logic 		cu_br_unsigned,
	output logic [3:0] 	cu_alu_sel,
	
	// 00 	lw
	// 01 	wb alu result
	// 10 	pc+4
	output logic [1:0] 	cu_wb_sel,
	
	// 000 lb 
	// 001 lh 
	// 010 lw 
	// 100 lbu 
	// 101 lhu
	output logic [2:0] 	cu_load_type,
	
	//00 sb
	//01 sh
	//10 sw
	output logic [1:0] 	cu_store_type,

	// 000 R Type
	// 001 I Type 
	// 010 S Type
	// 011 B Type
	// 100 U type
	// 101 J Type
	output logic [2:0] 	cu_imm_sel

);

	logic [6:0] cu_opcode; 
	logic [2:0] cu_funct3;
	logic [6:0] cu_funct7;

	assign cu_opcode = cu_instruction[6:0];
	assign cu_funct3 = cu_instruction[14:12];
	assign cu_funct7 = cu_instruction[31:25];

	always_comb
	begin
		case (cu_opcode)
			//R Type opcode
			7'b0110011: begin
				cu_imm_sel = 3'b000;
				cu_mem_rwen = 1'b0;
				cu_reg_wren = 1'b1;
				cu_b_sel = 1'b0;
				cu_a_sel = 1'b0;
				cu_pc_sel = 1'b0;
				cu_wb_sel = 2'b01;
				//add
				if (cu_funct3 == 3'b000 && cu_funct7 == 7'b0000000)
					cu_alu_sel = 4'b0000;
				//sub
				else if (cu_funct3 == 3'b000 && cu_funct7 == 7'b0100000)
					cu_alu_sel = 4'b0001;
				//xor
				else if (cu_funct3 == 3'b100 && cu_funct7 == 7'b0000000)
					cu_alu_sel = 4'b0010;
				//or
				else if (cu_funct3 == 3'b110 && cu_funct7 == 7'b0000000)
					cu_alu_sel = 4'b0011;
				//and
				else if (cu_funct3 == 3'b111 && cu_funct7 == 7'b0000000)
					cu_alu_sel = 4'b0100;
				//sll
				else if (cu_funct3 == 3'b001 && cu_funct7 == 7'b0000000)
					cu_alu_sel = 4'b0101;
				//srl
				else if (cu_funct3 == 3'b101 && cu_funct7 == 7'b0000000)
					cu_alu_sel = 4'b0110;
				//sra
				else if (cu_funct3 == 3'b101 && cu_funct7 == 7'b0100000)
					cu_alu_sel = 4'b0111;
				//slt
				else if (cu_funct3 == 3'b010 && cu_funct7 == 7'b0000000)
					cu_alu_sel = 4'b1000;
				//sltu
				else if (cu_funct3 == 3'b011 && cu_funct7 == 7'b0000000)
					cu_alu_sel = 4'b1001;
				else
					cu_alu_sel = 4'b0000;

			end

			// I Type opcode
			7'b0010011: begin
				cu_mem_rwen = 1'b0;
				cu_reg_wren = 1'b1;
				cu_b_sel    = 1'b1;
				cu_a_sel    = 1'b0;
				cu_pc_sel   = 1'b0;
				cu_wb_sel   = 2'b01;

				//srai
				if (cu_funct3 == 3'b101 && cu_funct7 == 7'b0100000) begin
					cu_alu_sel = 4'b0111;
					cu_imm_sel = 3'b110;		//shift type imm
				end
				//addi
				else if (cu_funct3 == 3'b000) begin
					cu_alu_sel = 4'b0000;
					cu_imm_sel = 3'b001; 		//I Type
				end
				//xori
				else if (cu_funct3 == 3'b100) begin
					cu_imm_sel = 3'b001; 		//I Type
					cu_alu_sel = 4'b0010;
				end				
				//ori
				else if (cu_funct3 == 3'b110) begin
					cu_imm_sel = 3'b001; 		//I Type
					cu_alu_sel = 4'b0011;
				end
				//andi
				else if (cu_funct3 == 3'b111) begin
					cu_imm_sel = 3'b001; 		//I Type
					cu_alu_sel = 4'b0100;
				end				
				//slli
				else if (cu_funct3 == 3'b001 && cu_funct7 == 7'b0000000) begin
					cu_alu_sel = 4'b0101;
					cu_imm_sel = 3'b110; 		//shift type imm
				end
				//srli
				else if (cu_funct3 == 3'b101 && cu_funct7 == 7'b0000000) begin
					cu_alu_sel = 4'b0110;
					cu_imm_sel = 3'b110;		//shift type imm
				end
				//slti
				else if (cu_funct3 == 3'b010) begin
					cu_imm_sel = 3'b001; 		//I Type
					cu_alu_sel = 4'b1000;
				end
				//sltiu
				else if (cu_funct3 == 3'b011) begin
					cu_imm_sel = 3'b001; 		//I Type
					cu_alu_sel = 4'b1001;
				end			
				else begin
					cu_alu_sel = 4'b0000;
					cu_imm_sel = 3'b001;
				end
			end

			// I type (Load instructions)
			7'b0000011: begin
				cu_imm_sel  = 3'b001; 		//I Type
				cu_mem_rwen = 1'b0;
				cu_reg_wren = 1'b1;
				cu_b_sel    = 1'b1;
				cu_a_sel    = 1'b0;
				cu_pc_sel   = 1'b0;
				cu_wb_sel   = 2'b00;
				cu_alu_sel  = 4'b000;

				if (cu_funct3 == 3'b000)
					cu_load_type = 3'b000;		//lb
				else if (cu_funct3 == 3'b001)
					cu_load_type = 3'b001;		//lh
				else if (cu_funct3 == 3'b010)
					cu_load_type = 3'b010;		//lw
				else if (cu_funct3 == 3'b100)
					cu_load_type = 3'b100;		//lbu
				else if (cu_funct3 == 3'b101)
					cu_load_type = 3'b101;		//lhu
				else
					cu_load_type = 3'b010;								
			end

			// S type
			7'b0100011: begin
				cu_imm_sel  = 3'b010; 		//S Type
				cu_mem_rwen = 1'b1;
				cu_reg_wren = 1'b0;
				cu_b_sel    = 1'b1;
				cu_a_sel    = 1'b0;
				cu_pc_sel   = 1'b0;
				cu_wb_sel   = 2'b00;
				cu_alu_sel  = 4'b0000;

				if (cu_funct3 == 3'b000)
					cu_store_type = 2'b00;		//sb
				else if (cu_funct3 == 3'b001)
					cu_store_type = 2'b01;		//sh
				else if (cu_funct3 == 3'b010)
					cu_store_type = 2'b10;		//sw
				else
					cu_store_type = 2'b10;
			end

			// B type
			7'b1100011: begin
				cu_imm_sel  = 3'b011; 		//B Type
				cu_mem_rwen = 1'b0;
				cu_reg_wren = 1'b0;
				cu_b_sel    = 1'b1;
				cu_a_sel    = 1'b1;
				cu_pc_sel   = 1'b0;
				cu_wb_sel   = 2'b00;
				cu_alu_sel  = 4'b0000;

				if (cu_funct3 == 3'b000)			//beq
					cu_br_unsigned = 1'b0;
				else if (cu_funct3 == 3'b001)			//bne
					cu_br_unsigned = 1'b0;
				else if (cu_funct3 == 3'b100)			//blt
					cu_br_unsigned = 1'b0;
				else if (cu_funct3 == 3'b101)			//bge
					cu_br_unsigned = 1'b0;
				else if (cu_funct3 == 3'b110)			//bltu
					cu_br_unsigned = 1'b1;
				else if (cu_funct3 == 3'b111)			//bgeu
					cu_br_unsigned = 1'b1;
				else
					cu_br_unsigned = 1'b0;
			end

			// JALR 
			7'b1100111: begin
				if (cu_funct3 == 3'b000) begin			//jalr		
					cu_imm_sel     = 3'b001; 		//I Type
					cu_mem_rwen    = 1'b0;
					cu_reg_wren    = 1'b1;
					cu_b_sel       = 1'b1;
					cu_a_sel       = 1'b0;
					cu_wb_sel      = 2'b10;
					cu_alu_sel     = 4'b0000;
					cu_br_unsigned = 1'b0;
					cu_pc_sel      = 1'b1;								
				end
				else begin
					cu_imm_sel     = 3'b001; 		//I Type
					cu_mem_rwen    = 1'b0;
					cu_reg_wren    = 1'b0;
					cu_b_sel       = 1'b0;
					cu_a_sel       = 1'b0;
					cu_wb_sel      = 2'b10;
					cu_alu_sel     = 4'b0000;
					cu_br_unsigned = 1'b0;
					cu_pc_sel      = 1'b0;	
				end
			end

			// JAL
			7'b1101111: begin		
				cu_imm_sel     = 3'b101; 		//J Type
				cu_mem_rwen    = 1'b0;
				cu_reg_wren    = 1'b1;
				cu_b_sel       = 1'b1;
				cu_a_sel       = 1'b1;
				cu_wb_sel      = 2'b10;
				cu_alu_sel     = 4'b0000;
				cu_br_unsigned = 1'b0;
				cu_pc_sel      = 1'b1;								
			end

			// LUI
			7'b0110111: begin		
				cu_imm_sel     = 3'b100; 		//U Type
				cu_mem_rwen    = 1'b0;
				cu_reg_wren    = 1'b1;
				cu_b_sel       = 1'b1;
				cu_a_sel       = 1'b0;
				cu_wb_sel      = 2'b01;
				cu_alu_sel     = 4'b1010;
				cu_br_unsigned = 1'b0;
				cu_pc_sel      = 1'b0;								
			end

			// AUIPC
			7'b0010111: begin	
				cu_imm_sel     = 3'b100; 		//U Type
				cu_mem_rwen    = 1'b0;
				cu_reg_wren    = 1'b1;
				cu_b_sel       = 1'b1;
				cu_a_sel       = 1'b1;
				cu_wb_sel      = 2'b01;
				cu_alu_sel     = 4'b0000;
				cu_br_unsigned = 1'b0;
				cu_pc_sel      = 1'b0;								
			end

			default : begin
				cu_imm_sel  = 3'b000; 
				cu_mem_rwen = 1'b0;
				cu_reg_wren = 1'b0;
				cu_b_sel    = 1'b0;
				cu_a_sel    = 1'b0;
				cu_pc_sel   = 1'b0;
				cu_wb_sel   = 2'b01;
				cu_alu_sel  = 4'b0000;
			end
		endcase
	end

endmodule
