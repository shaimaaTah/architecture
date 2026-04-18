// ============================================================
// 13) MEM/WB pipeline register
// ============================================================
module MEM_WB (
    input  wire        clk,
    input  wire        reset,

    input  wire [31:0] Data_in,
    input  wire [31:0] PCplus1_in,
    input  wire [4:0]  Rd_in,
    input  wire        RegWrite_in,
    input  wire        DataWrite_in,

    output reg  [31:0] Data_out,
    output reg  [31:0] PCplus1_out,
    output reg  [4:0]  Rd_out,
    output reg         RegWrite_out,
    output reg         DataWrite_out
);
    always @(posedge clk) begin
        if (reset) begin
            Data_out <= 0; PCplus1_out <= 0; Rd_out <= 0;
            RegWrite_out <= 0; DataWrite_out <= 0;
        end else begin
            Data_out <= Data_in;
            PCplus1_out <= PCplus1_in;
            Rd_out <= Rd_in;
            RegWrite_out <= RegWrite_in;
            DataWrite_out <= DataWrite_in;
        end
    end
endmodule