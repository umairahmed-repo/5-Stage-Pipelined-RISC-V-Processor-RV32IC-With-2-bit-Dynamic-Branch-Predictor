`include "five_stage_defines.svh"

module proj_dataMemory (

	output logic [`RV_DMEM_WIDTH-1:0] 	dm_rddata,		// Read data from mem
	input  logic [`RV_DMEM_WIDTH-1:0] 	dm_wrdata,		// Write data to mem
	input  logic [`RV_DMEM_WIDTH-1:0] 	dm_addr,		// address
	input  logic [2:0] 			dm_load_type,		// Load op sel
	input  logic [1:0] 			dm_store_type,		// Store op sel
	input  logic 				dm_wren,		// Mem wren
	input  logic 				clk,
	input  logic 				rst

);

	logic [7:0]  dm_one_byte;
	logic [15:0] dm_halfword;

	logic [`RV_DMEM_WIDTH-1:0] data_memory [`RV_DMEM_DEPTH-1:0];

	// STORE OPERATION
	always @ (posedge clk, negedge rst) begin
		if(!rst) begin
			for (int i = 0; i < `RV_DMEM_DEPTH; i++) begin	
				data_memory[i] <= 0;
			end
		end
		else begin
			if (dm_wren) begin
				case (dm_store_type)
					//sb
					2'b00: 	begin
						case (dm_addr[1:0])
							2'b00:	data_memory[dm_addr[`RV_DMEM_WIDTH-1:2]][7:0]   <= dm_wrdata;
							2'b01:	data_memory[dm_addr[`RV_DMEM_WIDTH-1:2]][15:8]  <= dm_wrdata;
							2'b10:	data_memory[dm_addr[`RV_DMEM_WIDTH-1:2]][23:16] <= dm_wrdata;
							2'b11:	data_memory[dm_addr[`RV_DMEM_WIDTH-1:2]][31:24] <= dm_wrdata;
							default : data_memory[dm_addr[`RV_DMEM_WIDTH-1:2]] <= dm_wrdata;
						endcase
					end

					//sh
					2'b01: 	begin
						if (dm_addr[1]) 
							data_memory[dm_addr[`RV_DMEM_WIDTH-1:2]][31:16] <= dm_wrdata;
						else
							data_memory[dm_addr[`RV_DMEM_WIDTH-1:2]][15:0] <= dm_wrdata;
					end

					//sw
					2'b10:	data_memory[dm_addr[`RV_DMEM_WIDTH-1:2]] <= dm_wrdata;
					default : data_memory[dm_addr[`RV_DMEM_WIDTH-1:2]] <= dm_wrdata;

				endcase
			end
		end
	end

	//LOAD OPERATION
	always @(*) begin
		case (dm_load_type)

			//lb
			3'b000: begin
				case (dm_addr[1:0])
					2'b00: 	begin
						dm_one_byte = data_memory[dm_addr[`RV_DMEM_WIDTH-1:2]][7:0];
						dm_rddata = {{24{dm_one_byte[7]}}, dm_one_byte};
					end
					2'b01: 	begin
						dm_one_byte = data_memory[dm_addr[`RV_DMEM_WIDTH-1:2]][15:8];
						dm_rddata = {{24{dm_one_byte[7]}}, dm_one_byte};
					end
					2'b10: 	begin
						dm_one_byte = data_memory[dm_addr[`RV_DMEM_WIDTH-1:2]][23:16];
						dm_rddata = {{24{dm_one_byte[7]}}, dm_one_byte};
					end
					2'b11: 	begin
						dm_one_byte = data_memory[dm_addr[`RV_DMEM_WIDTH-1:2]][31:24];
						dm_rddata = {{24{dm_one_byte[7]}}, dm_one_byte};
					end
					default : dm_rddata = data_memory[dm_addr];
				endcase
			end

			//lh
			3'b001: begin
				if (dm_addr[1]) begin
					dm_halfword = data_memory[dm_addr[`RV_DMEM_WIDTH-1:2]][31:16];
					dm_rddata = {{16{dm_halfword[15]}}, dm_halfword};
				end
				else begin
					dm_halfword = data_memory[dm_addr[`RV_DMEM_WIDTH-1:2]][15:0];
					dm_rddata = {{16{dm_halfword[15]}}, dm_halfword};

				end
			end

			//lw
			3'b010: dm_rddata = data_memory[dm_addr[`RV_DMEM_WIDTH-1:2]];

			//lbu
			3'b100: begin
				case (dm_addr[1:0])
					2'b00: 	begin
						dm_one_byte = data_memory[dm_addr[`RV_DMEM_WIDTH-1:2]][7:0];
						dm_rddata = {{24{1'b0}}, dm_one_byte};
					end
					2'b01: 	begin
						dm_one_byte = data_memory[dm_addr[`RV_DMEM_WIDTH-1:2]][15:8];
						dm_rddata = {{24{1'b0}}, dm_one_byte};
					end
					2'b10: 	begin
						dm_one_byte = data_memory[dm_addr[`RV_DMEM_WIDTH-1:2]][23:16];
						dm_rddata = {{24{1'b0}}, dm_one_byte};
					end
					2'b11: 	begin
						dm_one_byte = data_memory[dm_addr[`RV_DMEM_WIDTH-1:2]][31:24];
						dm_rddata = {{24{1'b0}}, dm_one_byte};
					end
					default : dm_rddata = data_memory[dm_addr];
				endcase
			end

			//lhu
			3'b101: begin
				if (dm_addr[1]) begin
					dm_halfword = data_memory[dm_addr[`RV_DMEM_WIDTH-1:2]][31:16];
					dm_rddata = {{16{1'b0}}, dm_halfword};
				end
				else begin
					dm_halfword = data_memory[dm_addr[`RV_DMEM_WIDTH-1:2]][15:0];
					dm_rddata = {{16{1'b0}}, dm_halfword};
				end
			end
		
			default : dm_rddata = data_memory[dm_addr[`RV_DMEM_WIDTH-1:2]];
		endcase
	end

endmodule
