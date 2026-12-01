`include "five_stage_defines.svh"

module proj_dataMemory (

	output logic [`RV_DMEM_WIDTH-1:0] 	dmDataOut,
	input  logic [`RV_DMEM_WIDTH-1:0] 	dmDataIn,
	input  logic [`RV_DMEM_WIDTH-1:0] 	dmAddr,
	input  logic [2:0] 			dmLoadType,
	input  logic [1:0] 			dmStoreType,
	input  logic 				dmWriteEn,
	input  logic 				clk,
	input  logic 				rst

);

	logic [7:0]  oneByte;
	logic [15:0] halfWord;
	logic [31:0] oneWord;

	logic [`RV_DMEM_WIDTH-1:0] dataMemory [`RV_DMEM_DEPTH-1:0];

	// STORE OPERATION
	always @ (posedge clk, negedge rst) begin
		if(!rst) begin
			for (int i = 0; i < `RV_DMEM_DEPTH; i++) begin	
				dataMemory[i] <= 0;
			end
		end
		else begin
			if (dmWriteEn) 
			begin
				case (dmStoreType)

					//sb
					2'b00: 	begin
						case (dmAddr[1:0])
							2'b00:	dataMemory[dmAddr[`RV_DMEM_WIDTH-1:2]][7:0]   <= dmDataIn;
							2'b01:	dataMemory[dmAddr[`RV_DMEM_WIDTH-1:2]][15:8]  <= dmDataIn;
							2'b10:	dataMemory[dmAddr[`RV_DMEM_WIDTH-1:2]][23:16] <= dmDataIn;
							2'b11:	dataMemory[dmAddr[`RV_DMEM_WIDTH-1:2]][31:24] <= dmDataIn;
							default : dataMemory[dmAddr[`RV_DMEM_WIDTH-1:2]] <= dmDataIn;
						endcase
					end

					//sh
					2'b01: 	begin
						if (dmAddr[1]) 
							dataMemory[dmAddr[`RV_DMEM_WIDTH-1:2]][31:16] <= dmDataIn;
						else
							dataMemory[dmAddr[`RV_DMEM_WIDTH-1:2]][15:0] <= dmDataIn;
					end

					//sw
					2'b10:	dataMemory[dmAddr[`RV_DMEM_WIDTH-1:2]] <= dmDataIn;
					default : dataMemory[dmAddr[`RV_DMEM_WIDTH-1:2]] <= dmDataIn;

				endcase
			end
		end
	end

	//LOAD OPERATION
	always @(*)
	begin
		case (dmLoadType)

			//lb
			3'b000: begin
				case (dmAddr[1:0])
					2'b00: 	begin
						oneByte = dataMemory[dmAddr[`RV_DMEM_WIDTH-1:2]][7:0];
						dmDataOut = {{24{oneByte[7]}}, oneByte};
					end
					2'b01: 	begin
						oneByte = dataMemory[dmAddr[`RV_DMEM_WIDTH-1:2]][15:8];
						dmDataOut = {{24{oneByte[7]}}, oneByte};
					end
					2'b10: 	begin
						oneByte = dataMemory[dmAddr[`RV_DMEM_WIDTH-1:2]][23:16];
						dmDataOut = {{24{oneByte[7]}}, oneByte};
					end
					2'b11: 	begin
						oneByte = dataMemory[dmAddr[`RV_DMEM_WIDTH-1:2]][31:24];
						dmDataOut = {{24{oneByte[7]}}, oneByte};
					end
					default : dmDataOut = dataMemory[dmAddr];
				endcase
			end

			//lh
			3'b001: begin
				if (dmAddr[1]) begin
					halfWord = dataMemory[dmAddr[`RV_DMEM_WIDTH-1:2]][31:16];
					dmDataOut = {{16{halfWord[15]}}, halfWord};
				end
				else begin
					halfWord = dataMemory[dmAddr[`RV_DMEM_WIDTH-1:2]][15:0];
					dmDataOut = {{16{halfWord[15]}}, halfWord};

				end
			end

			//lw
			3'b010: dmDataOut = dataMemory[dmAddr[`RV_DMEM_WIDTH-1:2]];

			//lbu
			3'b100: begin
				case (dmAddr[1:0])
					2'b00: 	begin
						oneByte = dataMemory[dmAddr[`RV_DMEM_WIDTH-1:2]][7:0];
						dmDataOut = {{24{1'b0}}, oneByte};
					end
					2'b01: 	begin
						oneByte = dataMemory[dmAddr[`RV_DMEM_WIDTH-1:2]][15:8];
						dmDataOut = {{24{1'b0}}, oneByte};
					end
					2'b10: 	begin
						oneByte = dataMemory[dmAddr[`RV_DMEM_WIDTH-1:2]][23:16];
						dmDataOut = {{24{1'b0}}, oneByte};
					end
					2'b11: 	begin
						oneByte = dataMemory[dmAddr[`RV_DMEM_WIDTH-1:2]][31:24];
						dmDataOut = {{24{1'b0}}, oneByte};
					end
					default : dmDataOut = dataMemory[dmAddr];
				endcase
			end

			//lhu
			3'b101: begin
				if (dmAddr[1]) begin
					halfWord = dataMemory[dmAddr[`RV_DMEM_WIDTH-1:2]][31:16];
					dmDataOut = {{16{1'b0}}, halfWord};
				end
				else begin
					halfWord = dataMemory[dmAddr[`RV_DMEM_WIDTH-1:2]][15:0];
					dmDataOut = {{16{1'b0}}, halfWord};
				end
			end
		
			default : dmDataOut = dataMemory[dmAddr[`RV_DMEM_WIDTH-1:2]];
		endcase
	end

endmodule
