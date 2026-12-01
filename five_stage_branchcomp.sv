`include "five_stage_defines.svh"

module proj_branchComp (

	output logic 					bcBrEq,
	output logic 					bcBrLt,
	input  logic 					bcBrUnsigned,
	input  logic signed [`BRANCH_PARAM_WIDTH-1:0] 	bcInput1,
	input  logic signed [`BRANCH_PARAM_WIDTH-1:0] 	bcInput2
	
);

	always_comb begin

		//check the branch unsigned signal
		case (bcBrUnsigned)
			1'b0: begin
				//beq
				if(bcInput1 == bcInput2) begin        					
					bcBrEq = 1;
					bcBrLt = 0;
				end
				//blt
				else if (bcInput1 < bcInput2) begin
					bcBrEq = 0;
					bcBrLt = 1;
				end
				else begin
					bcBrEq = 0;
					bcBrLt = 0;
				end            		
			end
			1'b1: begin
				//beq unsigned
				if($unsigned(bcInput1) == $unsigned(bcInput2)) begin        					
					bcBrEq = 1;
					bcBrLt = 0;
				end
				//blt unsigned
				else if ($unsigned(bcInput1) < $unsigned(bcInput2)) begin        					
					bcBrEq = 0;
					bcBrLt = 1;
				end
				else begin        					
					bcBrEq = 0;
					bcBrLt = 0;
				end                
			end
			default: begin
				bcBrEq = 1'b0;
				bcBrLt = 1'b0;
			end
		endcase
	end

endmodule