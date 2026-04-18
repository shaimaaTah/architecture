// ============================================================
// 2) CONTROL UNIT (Predicated) - generates PCsrc/kill for J/JR/CALL
//    PCsrc encoding:
//      2'b00 : PC + Offset_Ext   (jump target)
//      2'b01 : RSAddress         (JR)
//      2'b10 : PC + 1            (default)
// ============================================================
module control_unit(
    input  wire [4:0]  OPCODE,
    input  wire [31:0] Rb,        // predicate register value

    output reg  [1:0] PCsrc,
    output reg        RegDest,    // 1 => RW=R31 (CALL), 0 => RW=Rd
    output reg        RegReadB,   // 1 => read RB from Rd (for SW style), 0 => from Rt
    output reg        RegWrite,
    output reg        DataWrite,  // 1 => write return address (CALL)
    output reg        ALUSrc2,    // 1 => use BusB, 0 => use ImmExt
    output reg  [2:0] ALUop,
    output reg        MemRd,
    output reg        MemWR,
    output reg        WBdata,     // 1 => writeback from memory
    output reg        EXTIN,
    output reg        ExtOp,
    output reg        kill        // flush when J/JR/CALL taken
);

    // Opcodes
    wire isADD  = (OPCODE == 5'd0);
    wire isSUB  = (OPCODE == 5'd1);
    wire isOR   = (OPCODE == 5'd2);
    wire isNOR  = (OPCODE == 5'd3);
    wire isAND  = (OPCODE == 5'd4);

    wire isADDI = (OPCODE == 5'd5);
    wire isORI  = (OPCODE == 5'd6);
    wire isNORI = (OPCODE == 5'd7);
    wire isANDI = (OPCODE == 5'd8);

    wire isLW   = (OPCODE == 5'd9);
    wire isSW   = (OPCODE == 5'd10);

    wire isJ    = (OPCODE == 5'd11);
    wire isCALL = (OPCODE == 5'd12);
    wire isJR   = (OPCODE == 5'd13);

    wire PredTrue = (Rb != 32'b0);

    always @(*) begin
        // defaults
        PCsrc     = 2'd2; // PC+1
        RegDest   = 1'b0;
        RegReadB  = 1'b0;
        RegWrite  = 1'b0;
        DataWrite = 1'b0;
        ALUSrc2   = 1'b0;
        ALUop     = 3'd0;
        MemRd     = 1'b0;
        MemWR     = 1'b0;
        WBdata    = 1'b0;
        EXTIN     = 1'b0;
        ExtOp     = 1'b0;
        kill      = 1'b0;

        // R-type
        if (isADD | isSUB | isOR | isNOR | isAND) begin
            RegWrite = PredTrue;
            ALUSrc2  = 1'b1;     // use BusB
        end

       // I-type
if (isADDI | isORI | isNORI | isANDI) begin
    RegWrite = PredTrue;
    ALUSrc2  = 1'b0;     // Imm
    ExtOp    = isADDI;   // only ADDI is signed
end


       // LW
if (isLW) begin
    RegWrite = PredTrue;
    MemRd    = PredTrue;
    WBdata   = 1'b1;
    ExtOp    = 1'b1;
end

			// SW
			if (isSW) begin
				RegReadB = 1'b1;
			    MemWR = PredTrue;
			    ExtOp = 1'b1;
			end
			
			

        // J
        if (isJ) begin
            EXTIN = 1'b1;  // use offset22
            ExtOp = 1'b1;
            if (PredTrue) begin
                PCsrc = 2'd0;
                kill  = 1'b1;
            end
        end

        // CALL
        if (isCALL) begin
            EXTIN = 1'b1;
            ExtOp = 1'b1;
			
            if (PredTrue) begin
                PCsrc     = 2'd0;
                kill      = 1'b1;
                RegWrite  = 1'b1; // write return address
                RegDest   = 1'b1; // RW = R31
                DataWrite = 1'b1; // select return address in WB
            end
        end

        // JR
        if (isJR) begin
            if (PredTrue) begin
                PCsrc = 2'd1;
                kill  = 1'b1;
            end
        end

        // ALUop
        if (isSUB)               ALUop = 3'd1;
        else if (isOR | isORI)   ALUop = 3'd2;
        else if (isNOR | isNORI) ALUop = 3'd3;
        else if (isAND | isANDI) ALUop = 3'd4;
        else                     ALUop = 3'd0;
    end
endmodule