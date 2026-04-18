module pc_counter (
    input  wire        clk,
    input  wire        reset,
    input  wire        stall,
    input  wire [1:0]  PCsrc,
    input  wire [31:0] Offset_Ext,
    input  wire [31:0] RSAddress,
    input  wire [31:0] PC_ID,     // <-- ADD THIS
    output reg  [31:0] PC
);

    wire [31:0] PC_plus_1 = PC + 32'd1;
    wire [31:0] JumpAddr = PC -1 + Offset_Ext;


    wire [31:0] PCNext =
        (PCsrc == 2'b00) ? JumpAddr  :   // J / CALL
        (PCsrc == 2'b01) ? RSAddress :   // JR
        (PCsrc == 2'b10) ? PC_plus_1 :
                           PC_plus_1;

    always @(posedge clk or posedge reset) begin
        if (reset)
            PC <= 32'd0;
        else if (!stall)
            PC <= PCNext;
    end
endmodule
