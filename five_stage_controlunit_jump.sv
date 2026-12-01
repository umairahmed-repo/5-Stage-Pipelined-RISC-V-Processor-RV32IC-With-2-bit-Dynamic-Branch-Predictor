module proj_controlUnitJump (

	output logic 		cujPcSel,
	input  logic 		cujBrEq,
	input  logic 		cujBrLt,
	input  logic [31:0] 	cujInstEx

);

	logic [6:0] cuOpcode; 
	logic [2:0] funct3;

	assign cuOpcode = cujInstEx[6:0];
	assign funct3   = cujInstEx[14:12];

	always_comb begin
		case (cuOpcode)
			// B type
			7'b1100011: begin
				if (funct3 == 3'b000)				//beq
					cujPcSel = cujBrEq ? 1 : 0;
				else if (funct3 == 3'b001)			//bne
					cujPcSel = cujBrEq ? 0 : 1;
				else if (funct3 == 3'b100)			//blt
					cujPcSel = cujBrLt ? 1 : 0;
				else if (funct3 == 3'b101)			//bge
					cujPcSel = cujBrLt ? 0 : 1;
				else if (funct3 == 3'b110)			//bltu
					cujPcSel = cujBrLt ? 1 : 0;
				else if (funct3 == 3'b111)			//bgeu
					cujPcSel = cujBrLt ? 0 : 1;
				else
					cujPcSel = 1'b0;
			end
			default : begin
				cujPcSel = 1'b0;
			end
		endcase
	end

endmodule