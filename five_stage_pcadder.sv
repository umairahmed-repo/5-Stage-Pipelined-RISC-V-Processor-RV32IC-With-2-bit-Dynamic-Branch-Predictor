module proj_pcAdder (

	output logic [31:0] 	pc_plus_4,
	input  logic [31:0] 	pc_adder_in,
	input  logic 		pc_is_compressed

);

	assign	pc_plus_4 = (pc_is_compressed === 1'b1 ) ? (pc_adder_in + 2) : (pc_adder_in + 4);

endmodule
