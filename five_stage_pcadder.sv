module proj_pcAdder (

	output logic [31:0] 	pcPlus4,
	input  logic [31:0] 	adderIn,
	input  logic 		pcIsCompressed

);

	assign	pcPlus4 = (pcIsCompressed === 1'b1 ) ? (adderIn + 2) : (adderIn + 4);

endmodule
