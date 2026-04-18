`timescale 1ns/1ps

module pipline_top_tb;

    reg clk;
    reg reset;

    // DUT
    pipline_top dut (
        .clk(clk),
        .reset(reset)
    );

    // --------------------------------------------------
    // Clock generation (10 ns period)
    // --------------------------------------------------
    initial begin
        clk = 0;
        forever #5 clk = ~clk;
    end

    // --------------------------------------------------
    // Reset sequence
    // --------------------------------------------------
    initial begin
        reset = 1;
        #20;
        reset = 0;
    end

    // --------------------------------------------------
    // Waveform dumping (ModelSim / Questa)
    // --------------------------------------------------
    initial begin
        $timeformat(-9, 1, " ns", 10);

        // Dump everything inside DUT
        $dumpfile("pipeline.vcd");
        $dumpvars(0, pipline_top_tb);

        // Optional: explicitly add key hierarchy (cleaner view)
        $dumpvars(1, dut.PC);
        $dumpvars(1, dut.InstrF);
        $dumpvars(1, dut.stall);
        $dumpvars(1, dut.PCsrc_ID);

        // IF/ID
        $dumpvars(1, dut.IF_ID_PC);
        $dumpvars(1, dut.IF_ID_PCplus1);
        $dumpvars(1, dut.IF_ID_Instr);

        // ID
        $dumpvars(1, dut.opcode);
        $dumpvars(1, dut.BusA_ID);
        $dumpvars(1, dut.BusB_ID);
        $dumpvars(1, dut.Busb_ID);

        // Hazard / forwarding
        $dumpvars(1, dut.ForwardA);
        $dumpvars(1, dut.ForwardB);
        $dumpvars(1, dut.ID_EX_MemRead);

        // ID/EX
        $dumpvars(1, dut.ID_EX_PC);
        $dumpvars(1, dut.ID_EX_PCplus1);
        $dumpvars(1, dut.ID_EX_BusA);
        $dumpvars(1, dut.ID_EX_BusB);
        $dumpvars(1, dut.ID_EX_Rs);
        $dumpvars(1, dut.ID_EX_Rt);
        $dumpvars(1, dut.ID_EX_Rd);
        $dumpvars(1, dut.ID_EX_RegWrite);
        $dumpvars(1, dut.ID_EX_MemRead);
        $dumpvars(1, dut.ID_EX_MemWrite);

        // EX/MEM
        $dumpvars(1, dut.EX_MEM_ALU);
        $dumpvars(1, dut.EX_MEM_B);
        $dumpvars(1, dut.EX_MEM_Rd);
        $dumpvars(1, dut.EX_MEM_RegWrite);

        // MEM/WB
        $dumpvars(1, dut.MEM_WB_Data);
        $dumpvars(1, dut.MEM_WB_PCplus1);
        $dumpvars(1, dut.MEM_WB_Rd);
        $dumpvars(1, dut.MEM_WB_RegWrite);

        // WB
        $dumpvars(1, dut.BusW);
    end

    // --------------------------------------------------
    // Simulation runtime
    // --------------------------------------------------
    initial begin
        #500;   // enough cycles to see full pipeline behavior
        $display("Simulation finished.");
        $finish;
    end

endmodule