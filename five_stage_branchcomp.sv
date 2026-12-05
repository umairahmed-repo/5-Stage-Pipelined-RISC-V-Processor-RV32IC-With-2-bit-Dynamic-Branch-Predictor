`include "five_stage_defines.svh"

module proj_branchComp (

	output logic 					bc_branch_eq,		// Sources are equal
	output logic 					bc_branch_lt,		// Source 1 is LT source 2
	input  logic 					bc_branch_unsigned,	// Operand comparison is unsigned
	input  logic signed [`BRANCH_PARAM_WIDTH-1:0] 	bc_srca,		// Operand 1
	input  logic signed [`BRANCH_PARAM_WIDTH-1:0] 	bc_srcb			// Operand 2
	
);

	always_comb begin

		//check the branch unsigned signal
		case (bc_branch_unsigned)
			1'b0: begin
				//beq
				if(bc_srca == bc_srcb) begin        					
					bc_branch_eq = 1;
					bc_branch_lt = 0;
				end
				//blt
				else if (bc_srca < bc_srcb) begin
					bc_branch_eq = 0;
					bc_branch_lt = 1;
				end
				else begin
					bc_branch_eq = 0;
					bc_branch_lt = 0;
				end            		
			end
			1'b1: begin
				//beq unsigned
				if($unsigned(bc_srca) == $unsigned(bc_srcb)) begin        					
					bc_branch_eq = 1;
					bc_branch_lt = 0;
				end
				//blt unsigned
				else if ($unsigned(bc_srca) < $unsigned(bc_srcb)) begin        					
					bc_branch_eq = 0;
					bc_branch_lt = 1;
				end
				else begin        					
					bc_branch_eq = 0;
					bc_branch_lt = 0;
				end                
			end
			default: begin
				bc_branch_eq = 1'b0;
				bc_branch_lt = 1'b0;
			end
		endcase
	end

endmodule