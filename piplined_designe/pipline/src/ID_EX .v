// ============================================================
// 11) ID/EX pipeline register (bubble on stall)
// Includes Rs/Rt register numbers + PCsrc/kill for EX redirect
// ============================================================
module ID_EX (
    input  wire        clk,
    input  wire        reset,
    input  wire        bubble,   // when 1 => clear control signals (insert NOP)

    input  wire [31:0] PC_in,
    input  wire [31:0] PCplus1_in,
    input  wire [31:0] BusA_in,
    input  wire [31:0] BusB_in,
    input  wire [31:0] ImmExt_in,
    input  wire [31:0] Offset_in,    // same as ImmExt_in for J in your ISA
    input  wire [4:0]  Rs_in,
    input  wire [4:0]  Rt_in,
    input  wire [4:0]  Rd_in,

    // controls from ID
    input  wire        DataWrite_in,
    input  wire        RegWrite_in,
    input  wire        MemRead_in,
    input  wire        MemWrite_in,
    input  wire        WBdata_in,
    input  wire        ALUSrc_in,
    input  wire [2:0]  ALUOp_in,
    input  wire [1:0]  PCsrc_in,
    input  wire        kill_in,

    output reg  [31:0] PC_out,
    output reg  [31:0] PCplus1_out,
    output reg  [31:0] BusA_out,
    output reg  [31:0] BusB_out,
    output reg  [31:0] ImmExt_out,
    output reg  [31:0] Offset_out,
    output reg  [4:0]  Rs_out,
    output reg  [4:0]  Rt_out,
    output reg  [4:0]  Rd_out,

    output reg         DataWrite_out,
    output reg         RegWrite_out,
    output reg         MemRead_out,
    output reg         MemWrite_out,
    output reg         WBdata_out,
    output reg         ALUSrc_out,
    output reg  [2:0]  ALUOp_out,
    output reg  [1:0]  PCsrc_out,
    output reg         kill_out
);
    always @(posedge clk) begin
        if (reset|| bubble ) begin
            PC_out <= 0; PCplus1_out <= 0; BusA_out <= 0; BusB_out <= 0;
            ImmExt_out <= 0; Offset_out <= 0;
            Rs_out <= 0; Rt_out <= 0; Rd_out <= 0;

            DataWrite_out <= 0; RegWrite_out <= 0; MemRead_out <= 0; MemWrite_out <= 0;
            WBdata_out <= 0; ALUSrc_out <= 0; ALUOp_out <= 0;
            PCsrc_out <= 2'd2; kill_out <= 0;
        end 
	   else begin
            PC_out <= PC_in;
            PCplus1_out <= PCplus1_in;
            BusA_out <= BusA_in;
            BusB_out <= BusB_in;
            ImmExt_out <= ImmExt_in;
            Offset_out <= Offset_in;
            Rs_out <= Rs_in;
            Rt_out <= Rt_in;
            Rd_out <= Rd_in;

            DataWrite_out <= DataWrite_in;
            RegWrite_out  <= RegWrite_in;
            MemRead_out   <= MemRead_in;
            MemWrite_out  <= MemWrite_in;
            WBdata_out    <= WBdata_in;
            ALUSrc_out    <= ALUSrc_in;
            ALUOp_out     <= ALUOp_in;

            PCsrc_out     <= PCsrc_in;
            kill_out      <= kill_in;
        end
    end
endmodule