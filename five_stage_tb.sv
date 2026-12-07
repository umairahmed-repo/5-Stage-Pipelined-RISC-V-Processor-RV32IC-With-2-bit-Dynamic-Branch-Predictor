`include "five_stage_lib.svh"
`include "five_stage_ALU.sv"
`include "five_stage_branchcomp.sv"
`include "five_stage_controlunit_jump.sv"
`include "five_stage_datamem.sv"
`include "five_stage_decompressor.sv"
`include "five_stage_forwardingunit.sv"
`include "five_stage_btb.sv"
`include "five_stage_bht.sv"
`include "five_stage_hazardunit.sv"
`include "five_stage_immgen.sv"
`include "five_stage_instmem.sv"
`include "five_stage_mux4to1.sv"
`include "five_stage_pc.sv"
`include "five_stage_pcadder.sv"
`include "five_stage_regfile.sv"
`include "five_stage_datapath.sv"
`include "five_stage_controlunit.sv"
`include "five_stage_toplevel.sv"

module proj_testbench;

    logic clk, rst;
    logic done;
    integer i;
    integer cycle_count;
    integer count_pc;
    integer timeout_cycles;
    integer fd;
    reg [8*256-1:0] result_file;

    // Run configuration
    localparam integer RUN_CYCLES = 700;

    proj_TL_riscvProcessor dut(.clk(clk), .rst(rst));

    // Clock generation
    initial begin
        clk = 1'b0;
        forever #10 clk = ~clk;
    end

    // Simulation
    initial begin
        $display("");
        $display("============================================================");
        $display("       RISC-V RV32IC 5-Stage Pipelined Processor");
        $display("                    Testbench");
        $display("============================================================");
        $display("");

        // Reset
        rst = 1'b0;
        #2;
        rst = 1'b1;

        // Load instruction memory
        $readmemh("inst.bin", dut.dp.imem.inst_mem);

        $display("[%0t] Instruction memory loaded from inst.bin", $time);
        $display("[%0t] Initial PC = 0x%08X", $time, dut.dp.pc.pc);
        $display("");

        // Determine simulation duration
        timeout_cycles = RUN_CYCLES;

        if ($value$plusargs("RUN_CYCLES=%d", timeout_cycles)) begin
            if (timeout_cycles <= 0)
                timeout_cycles = RUN_CYCLES;
            else
                $display("[%0t] Run duration overridden: %0d cycles",
                         $time, timeout_cycles);
        end

        result_file = "results.txt";
        if ($value$plusargs("RESULT_FILE=%s", result_file))
            $display("[%0t] Result file: %0s", $time, result_file);

        // Run processor
        $display("------------------------------------------------------------");
        $display("                    SIMULATION STARTED");
        $display("------------------------------------------------------------");
        $display("[%0t] Running for %0d clock cycles...",
                 $time, timeout_cycles);

        cycle_count = 0;
        count_pc = 0;

        repeat (timeout_cycles) begin
            @(posedge clk);
            #1;
            cycle_count = cycle_count + 1;
            count_pc = count_pc + 1;
        end


        // Allow pipeline to settle
        $display("");
        $display("[%0t] Execution period completed.", $time);
        $display("[%0t] Total cycles executed: %0d", $time, cycle_count);

        // ========================================================
        // REGISTER DUMP
        // ========================================================
        $display("");
        $display("============================================================");
        $display("                  REGISTER FILE DUMP");
        $display("============================================================");

        $display("Non-zero registers:");

        for (i = 0; i < 32; i = i + 1) begin
            if (dut.dp.regFile.register_file[i] != 32'h00000000) begin
                $display("  x%0d = 0x%08X  (%0d)",
                         i,
                         dut.dp.regFile.register_file[i],
                         dut.dp.regFile.register_file[i]);
            end
        end

        $display("------------------------------------------------------------");

        // ========================================================
        // DATA MEMORY DUMP
        // ========================================================
        $display("");
        $display("============================================================");
        $display("                    DATA MEMORY DUMP");
        $display("============================================================");

        $display("Non-zero memory locations:");

        for (i = 0; i < $size(dut.dp.datamem.data_memory); i = i + 1) begin
            if (dut.dp.datamem.data_memory[i] != 32'h00000000) begin
                $display("  Address: 0x%08X | Word Index: %0d | Data: 0x%08X",
                         i * 4,
                         i,
                         dut.dp.datamem.data_memory[i]);
            end
        end

        fd = $fopen(result_file, "w");
        for (i = 0; i < 32; i = i + 1) begin
            if (dut.dp.regFile.register_file[i] != 32'h00000000)
                $fdisplay(fd, "REG x%0d 0x%08X", i, dut.dp.regFile.register_file[i]);
        end
        for (i = 0; i < $size(dut.dp.datamem.data_memory); i = i + 1) begin
            if (dut.dp.datamem.data_memory[i] != 32'h00000000)
                $fdisplay(fd, "MEM 0x%08X 0x%08X", i * 4, dut.dp.datamem.data_memory[i]);
        end
        $fclose(fd);

        // ========================================================
        // SIMULATION SUMMARY
        // ========================================================
        $display("");
        $display("============================================================");
        $display("                  SIMULATION SUMMARY");
        $display("============================================================");
        $display("  Status          : COMPLETED");
        $display("  Clock Cycles    : %0d", cycle_count);
        $display("  Simulation Time : %0t", $time);
        $display("============================================================");
        $display("");

        $finish;
    end

    // Pipeline trace (every cycle)
    initial begin
        #2;
        forever begin
            @(posedge clk);
            $display("[%0t] PC=0x%08X | IF/ID=0x%08X ID/EX=0x%08X EX/MEM=0x%08X MEM/WB=0x%08X",
                $time, dut.dp.pc.pc,
                dut.dp.instruction_d, dut.dp.instruction_e,
                dut.dp.instruction_m, dut.dp.instruction_wb);
        end
    end

    // Waveform generation
    initial begin
        $dumpfile("five_stage_waveform.vcd");
        $dumpvars(0, proj_testbench);
    end

endmodule
