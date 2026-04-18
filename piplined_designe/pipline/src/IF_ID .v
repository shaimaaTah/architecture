// ============================================================
// 10) IF/ID pipeline register (stall + kill)
// ============================================================
module IF_ID (
    input  wire        clk,
    input  wire        reset,
    input  wire        stall,
    input  wire        kill,
    input  wire [31:0] PC_in,
    input  wire [31:0] PCplus1_in,
    input  wire [31:0] Instr_in,
    output reg  [31:0] PC_out,
    output reg  [31:0] PCplus1_out,
    output reg  [31:0] Instr_out
);
    localparam [31:0] NOP = 32'b0;

    always @(posedge clk) begin
        if (reset || kill) begin
            PC_out      <= 32'd0;
            PCplus1_out <= PCplus1_in;
            Instr_out   <= NOP;
        end else if (!stall) begin
            PC_out      <= PC_in;
            PCplus1_out <= PCplus1_in;
            Instr_out   <= Instr_in;
        end
    end
endmodule