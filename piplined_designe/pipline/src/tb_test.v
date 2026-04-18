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
                uut.PC,
                uut.PC,
                uut.InstrF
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

        $display("\n========================================");
        $display("        FINAL R-TYPE RESULTS");
        $display("========================================");

        $display("R3 (ADD R3,R1,R2) = %0d | expected = 8",  uut.RF.Registers[3]);
        $display("R5 (SUB R5,R4,R2) = %0d | expected = 9",  uut.RF.Registers[5]);
        $display("R6 (OR  R6,R1,R2) = %0d | expected = 7",  uut.RF.Registers[6]);
        $display("R7 (AND R7,R4,R1) = %0d | expected = 2",  uut.RF.Registers[7]);
        $display("R8 (NOR R8,R1,R2) = %0d | expected = -8",
                  $signed(uut.RF.Registers[8]));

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