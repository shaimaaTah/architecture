// ============================================================
// 16) PIPELINE TOP (full) - FIXED
//   - Remove RF2 (no multiple drivers)
//   - RF.RB uses RB_addr_ID directly
//   - Forwarding mux inputs corrected
// ============================================================
module pipline_top (
    input  wire clk,
    input  wire reset
);
assign kill_IFID = kill_ID;
wire bubble_IDEX = stall || kill_ID || ID_EX_kill;

	

   // ---------------- IF stage ----------------
wire stall;
wire [31:0] PC;
wire [31:0] InstrF;

pc_counter PCU (
    .clk(clk),
    .reset(reset),
    .stall(stall),
    .PCsrc(PCsrc_ID),        // jump resolved in ID
    .Offset_Ext(ImmExt_ID),
    .RSAddress(BusA_ID),
    .PC_ID(IF_ID_PC),
    .PC(PC)
);




    InstructionMemory IMEM (
        .A(PC),
        .RD(InstrF)
    );

    // ---------------- IF/ID ----------------
  

    wire [31:0] IF_ID_PC, IF_ID_PCplus1, IF_ID_Instr;

    IF_ID IFID (
        .clk(clk),
        .reset(reset),
        .stall(stall),
        .kill(kill_ID),
        .PC_in(PC),
        .PCplus1_in(PCplus1F),
        .Instr_in(InstrF),
        .PC_out(IF_ID_PC),
        .PCplus1_out(IF_ID_PCplus1),
        .Instr_out(IF_ID_Instr)
    );

    // ---------------- ID stage ----------------
    wire [4:0] opcode = IF_ID_Instr[31:27];

    wire [4:0] Rs = IF_ID_Instr[16:12];
    wire [4:0] Rt = IF_ID_Instr[11:7];
    wire [4:0] Rd = IF_ID_Instr[21:17];
    wire [4:0] Rb = IF_ID_Instr[26:22];

    wire [11:0] imm12    = IF_ID_Instr[11:0];
    wire [21:0] offset22 = IF_ID_Instr[21:0];

    // Register file read
    wire [31:0] BusA_ID, BusB_ID, Busb_ID;

    // Writeback signals from WB
    wire [31:0] BusW;
    wire        MEM_WB_RegWrite;
    wire        MEM_WB_DataWrite;
    wire [4:0]  MEM_WB_Rd;

    // Control signals from CU (ID)
    wire [1:0]  PCsrc_ID;
    wire        RegDest_ID, RegReadB_ID, RegWrite_ID, DataWrite_ID;
    wire        ALUSrc2_ID, MemRd_ID, MemWR_ID, WBdata_ID, EXTIN_ID, ExtOp_ID, kill_ID;
    wire [2:0]  ALUop_ID;

    control_unit CU (
        .OPCODE(opcode),
        .Rb(Busb_ID),
        .PCsrc(PCsrc_ID),
        .RegDest(RegDest_ID),
        .RegReadB(RegReadB_ID),
        .RegWrite(RegWrite_ID),
        .DataWrite(DataWrite_ID),
        .ALUSrc2(ALUSrc2_ID),
        .ALUop(ALUop_ID),
        .MemRd(MemRd_ID),
        .MemWR(MemWR_ID),
        .WBdata(WBdata_ID),
        .EXTIN(EXTIN_ID),
        .ExtOp(ExtOp_ID),
        .kill(kill_ID)
    );

    // Extender in ID
    wire [31:0] ImmExt_ID;
    Extender EXT (
        .imm12(imm12),
        .offset22(offset22),
        .ExtOp(ExtOp_ID),
        .EXTIN(EXTIN_ID),
        .ImmExt(ImmExt_ID)
    );

    // RB selection for SW-style
    wire [4:0] RB_addr_ID;
    mux2x1 #(.WIDTH(5)) RBsel (
        .in0(Rt),
        .in1(Rd),
        .sel(RegReadB_ID),
        .out(RB_addr_ID)
    );

    // Destination register select (RW)
    wire [4:0] R31 = 5'd31;
    wire [4:0] RdSel_ID;
    mux2x1 #(.WIDTH(5)) RWsel (
        .in0(Rd),
        .in1(R31),
        .sel(RegDest_ID),
        .out(RdSel_ID)
    );

    // ? RF ???? ??? (RB = RB_addr_ID)
    RegisterFile RF (
        .clk(clk),
        .reset(reset),
        .RegWrite(MEM_WB_RegWrite),
        .RA(Rs),
        .RB(RB_addr_ID),
        .Rb(Rb),
        .RW(MEM_WB_Rd),
        .BusW(BusW),
        .BusA(BusA_ID),
        .BusB(BusB_ID),
        .Busb(Busb_ID)
    );		 

    // ---------------- Hazard (stall) ----------------
    wire ID_EX_MemRead;
    wire [4:0] ID_EX_Rd;

    hazard_unit HU (
        .ID_EX_MemRead(ID_EX_MemRead),
        .ForwardA(ForwardA),
        .ForwardB(ForwardB),
        .stall(stall)
    );

    // ---------------- ID/EX ----------------



    wire [31:0] ID_EX_PC, ID_EX_PCplus1, ID_EX_BusA, ID_EX_BusB, ID_EX_ImmExt, ID_EX_Offset;
    wire [4:0]  ID_EX_Rs, ID_EX_Rt;
    wire        ID_EX_DataWrite, ID_EX_RegWrite, ID_EX_MemWrite, ID_EX_WBdata, ID_EX_ALUSrc, ID_EX_kill;
    wire [2:0]  ID_EX_ALUOp;
    wire [1:0]  ID_EX_PCsrc;

    ID_EX IDEX (
        .clk(clk),
        .reset(reset),
        .bubble(bubble_IDEX),

        .PC_in(IF_ID_PC),
        .PCplus1_in(IF_ID_PCplus1),
        .BusA_in(BusA_ID),
        .BusB_in(BusB_ID),
        .ImmExt_in(ImmExt_ID),
        .Offset_in(ImmExt_ID),
        .Rs_in(Rs),
        .Rt_in(RB_addr_ID),
        .Rd_in(RdSel_ID),

        .DataWrite_in(DataWrite_ID),
        .RegWrite_in(RegWrite_ID),
        .MemRead_in(MemRd_ID),
        .MemWrite_in(MemWR_ID),
        .WBdata_in(WBdata_ID),
        .ALUSrc_in(ALUSrc2_ID),
        .ALUOp_in(ALUop_ID),
        .PCsrc_in(PCsrc_ID),
        .kill_in(kill_ID),

        .PC_out(ID_EX_PC),
        .PCplus1_out(ID_EX_PCplus1),
        .BusA_out(ID_EX_BusA),
        .BusB_out(ID_EX_BusB),
        .ImmExt_out(ID_EX_ImmExt),
        .Offset_out(ID_EX_Offset),
        .Rs_out(ID_EX_Rs),
        .Rt_out(ID_EX_Rt),
        .Rd_out(ID_EX_Rd),

        .DataWrite_out(ID_EX_DataWrite),
        .RegWrite_out(ID_EX_RegWrite),
        .MemRead_out(ID_EX_MemRead),
        .MemWrite_out(ID_EX_MemWrite),
        .WBdata_out(ID_EX_WBdata),
        .ALUSrc_out(ID_EX_ALUSrc),
        .ALUOp_out(ID_EX_ALUOp),
        .PCsrc_out(ID_EX_PCsrc),
        .kill_out(ID_EX_kill)
    );

    // ---------------- EX stage ----------------
    assign PCsrc_EX  = ID_EX_PCsrc;
    assign Offset_EX = ID_EX_Offset;
    assign RSAddr_EX = ID_EX_BusA;
    assign kill_IFID = ID_EX_kill;

    // Forwarding
    wire [1:0] ForwardA, ForwardB;
    wire [4:0] EX_MEM_Rd;
    wire       EX_MEM_RegWrite;

    forwarding_unit FU (
        .ID_EX_Rs(ID_EX_Rs),
        .ID_EX_Rt(ID_EX_Rt),
        .EX_MEM_Rd(EX_MEM_Rd),	
		.ID_EX_Rd(ID_EX_Rd),
		.ID_EX_regw(ID_EX_RegWrite) ,
        .EX_MEM_RegWrite(EX_MEM_RegWrite),
        .MEM_WB_Rd(MEM_WB_Rd),
        .MEM_WB_RegWrite(MEM_WB_RegWrite),
        .ForwardA(ForwardA),
        .ForwardB(ForwardB)
    );

    // ALU operand select BEFORE forwarding (important for I-type)
    wire [31:0] ALU_B_raw;
    mux2x1 #(.WIDTH(32)) ALUSrcMux (
        .in0(ID_EX_ImmExt),
        .in1(ALU_B_in),
        .sel(ID_EX_ALUSrc),
        .out(ALU_B_raw)
    );

    wire [31:0] EX_MEM_ALU;
    wire [31:0] ALU_A_in, ALU_B_in;

    // ? pcmux mapping:
    // 00 -> in0 (original)
    // 01 -> in1 (EX/MEM)
    // 10 -> in2 (MEM/WB)
    // 11 -> in3 (0)
    pcmux FMUXA (
        .in0(ID_EX_BusA),
        .in1(ALU_result),
        .in2(MEM_result),
        .in3(MEM_WB_Data),
        .sel(ForwardA),
        .out(ALU_A_in)
    );

    pcmux FMUXB (
        .in0(ID_EX_BusB),
        .in1(ALU_result),
        .in2(MEM_result),
        .in3(MEM_WB_Data),
        .sel(ForwardB),
        .out(ALU_B_in)
    );

    wire [31:0] ALU_result;
    ALU ALUu (
        .A(ALU_A_in),
        .B(ALU_B_raw),
        .ALUOp(ID_EX_ALUOp),
        .ALU_result(ALU_result)
    );

    // ---------------- EX/MEM ----------------
    wire [31:0] EX_MEM_B;
    wire [31:0] EX_MEM_PCplus1;
    wire        EX_MEM_DataWrite, EX_MEM_MemRead, EX_MEM_MemWrite, EX_MEM_WBdata;

    EX_MEM EXMEM (
        .clk(clk),
        .reset(reset),
        .ALUresult_in(ALU_result),
        .BusB_in(ALU_B_in),          // store data
        .PCplus1_in(ID_EX_PCplus1),
        .Rd_in(ID_EX_Rd),

        .DataWrite_in(ID_EX_DataWrite),
        .RegWrite_in(ID_EX_RegWrite),
        .MemRead_in(ID_EX_MemRead),
        .MemWrite_in(ID_EX_MemWrite),
        .WBdata_in(ID_EX_WBdata),

        .ALUresult_out(EX_MEM_ALU),
        .BusB_out(EX_MEM_B),
        .PCplus1_out(EX_MEM_PCplus1),
        .Rd_out(EX_MEM_Rd),

        .DataWrite_out(EX_MEM_DataWrite),
        .RegWrite_out(EX_MEM_RegWrite),
        .MemRead_out(EX_MEM_MemRead),
        .MemWrite_out(EX_MEM_MemWrite),
        .WBdata_out(EX_MEM_WBdata)
    );

    // ---------------- MEM stage ----------------
    wire [31:0] MemDataOut;

    DataMemory DMEM (
        .CLK(clk),
        .Address(EX_MEM_ALU),
        .Data_in(EX_MEM_B),
        .MW(EX_MEM_MemWrite),
        .MR(EX_MEM_MemRead),
        .Data_out(MemDataOut)
    );

    wire [31:0] MEM_result;
    mux2x1 #(.WIDTH(32)) WBMux (
        .in0(EX_MEM_ALU),
        .in1(MemDataOut),
        .sel(EX_MEM_WBdata),
        .out(MEM_result)
    );

    // ---------------- MEM/WB ----------------
    wire [31:0] MEM_WB_Data;
    wire [31:0] MEM_WB_PCplus1;

    MEM_WB MEMWB (
        .clk(clk),
        .reset(reset),
        .Data_in(MEM_result),
        .PCplus1_in(EX_MEM_PCplus1),
        .Rd_in(EX_MEM_Rd),
        .RegWrite_in(EX_MEM_RegWrite),
        .DataWrite_in(EX_MEM_DataWrite),

        .Data_out(MEM_WB_Data),
        .PCplus1_out(MEM_WB_PCplus1),
        .Rd_out(MEM_WB_Rd),
        .RegWrite_out(MEM_WB_RegWrite),
        .DataWrite_out(MEM_WB_DataWrite)
    );

    // ---------------- WB stage ----------------
    mux2x1 #(.WIDTH(32)) BusWMux (
        .in0(MEM_WB_Data),
        .in1(MEM_WB_PCplus1),
        .sel(MEM_WB_DataWrite),
        .out(BusW)
    );

endmodule