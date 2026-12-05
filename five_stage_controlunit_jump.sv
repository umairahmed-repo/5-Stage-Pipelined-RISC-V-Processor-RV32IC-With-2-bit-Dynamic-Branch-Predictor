module proj_controlUnitJump (

	output logic 		cuj_pc_sel,		// 1 - Branch is taken, 0 - branch not taken
	input  logic 		cuj_br_eq,		// From branch comparator - operands are equal
	input  logic 		cuj_br_lt,		// From branch comparator - src a is LT src b
	input  logic [31:0] 	cuj_inst_ex		// Instruction from execute stage

);

	logic [6:0] cuj_inst_opcode; 
	logic [2:0] cuj_inst_funct3;

	assign cuj_inst_opcode = cuj_inst_ex[6:0];
	assign cuj_inst_funct3 = cuj_inst_ex[14:12];

	always_comb begin
		case (cuj_inst_opcode)
			// B type
			7'b1100011: begin
				if (cuj_inst_funct3 == 3'b000)				//beq
					cuj_pc_sel = cuj_br_eq ? 1 : 0;
				else if (cuj_inst_funct3 == 3'b001)			//bne
					cuj_pc_sel = cuj_br_eq ? 0 : 1;
				else if (cuj_inst_funct3 == 3'b100)			//blt
					cuj_pc_sel = cuj_br_lt ? 1 : 0;
				else if (cuj_inst_funct3 == 3'b101)			//bge
					cuj_pc_sel = cuj_br_lt ? 0 : 1;
				else if (cuj_inst_funct3 == 3'b110)			//bltu
					cuj_pc_sel = cuj_br_lt ? 1 : 0;
				else if (cuj_inst_funct3 == 3'b111)			//bgeu
					cuj_pc_sel = cuj_br_lt ? 0 : 1;
				else
					cuj_pc_sel = 1'b0;
			end
			default : begin
				cuj_pc_sel = 1'b0;
			end
		endcase
	end

endmodule