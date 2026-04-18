`timescale 1ns/1ps

module tb_test;

    reg clk;
    reg reset;

    pipline_top uut (
        .clk(clk),
        .reset(reset)
    );

    // ---------------- Clock ----------------
    always #5 clk = ~clk;

    // ---------------- Cycle-by-cycle monitor ----------------
    always @(posedge clk) begin
        if (!reset) begin
            $display(
                "T=%0t | PC=%0d (0x%08h) | INSTR=0x%08h",
                $time,
                uut.IF_ID_PC,
                uut.IF_ID_PC,
                uut.IF_ID_Instr
            );
        end
    end

    integer i;

    // ---------------- Simulation control ----------------
    initial begin
        clk = 0;
        reset = 1;
        #20 reset = 0;

        #300;

   

        // ---------------- Register dump ----------------
        $display("\n========================================");
        $display("        REGISTER FILE DUMP");
        $display("========================================");

        for (i = 0; i <= 20; i = i + 1) begin
            $display("R%-2d = %0d (0x%08h)",
                     i,
                     $signed(uut.RF.Registers[i]),
                     uut.RF.Registers[i]);
        end

        $display("R31 = %0d (0x%08h)",
                 $signed(uut.RF.Registers[31]),
                 uut.RF.Registers[31]);

        // ---------------- Data memory dump ----------------
        $display("\n========================================");
        $display("        DATA MEMORY DUMP (0..5)");
        $display("========================================");

        for (i = 0; i <= 10; i = i + 1) begin
            $display("MEM[%0d] = %0d (0x%08h)",
                     i,
                     $signed(uut.DMEM.memory[i]),
                     uut.DMEM.memory[i]);
        end

        $display("========================================\n");

        $finish;
    end

endmodule