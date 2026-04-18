// ============================================================
// 12) EX/MEM pipeline register
// ============================================================
module EX_MEM (
    input  wire        clk,
    input  wire        reset,

    input  wire [31:0] ALUresult_in,
    input  wire [31:0] BusB_in,
    input  wire [31:0] PCplus1_in,
    input  wire [4:0]  Rd_in,

    input  wire        DataWrite_in,
    input  wire        RegWrite_in,
    input  wire        MemRead_in,
    input  wire        MemWrite_in,
    input  wire        WBdata_in,

    output reg  [31:0] ALUresult_out,
    output reg  [31:0] BusB_out,
    output reg  [31:0] PCplus1_out,
    output reg  [4:0]  Rd_out,

    output reg         DataWrite_out,
    output reg         RegWrite_out,
    output reg         MemRead_out,
    output reg         MemWrite_out,
    output reg         WBdata_out
);
    always @(posedge clk) begin
        if (reset) begin
            ALUresult_out <= 0; BusB_out <= 0; PCplus1_out <= 0; Rd_out <= 0;
            DataWrite_out <= 0; RegWrite_out <= 0; MemRead_out <= 0; MemWrite_out <= 0; WBdata_out <= 0;
        end else begin
            ALUresult_out <= ALUresult_in;
            BusB_out      <= BusB_in;
            PCplus1_out   <= PCplus1_in;
            Rd_out        <= Rd_in;

            DataWrite_out <= DataWrite_in;
            RegWrite_out  <= RegWrite_in;
            MemRead_out   <= MemRead_in;
            MemWrite_out  <= MemWrite_in;
            WBdata_out    <= WBdata_in;
        end
    end
endmodule