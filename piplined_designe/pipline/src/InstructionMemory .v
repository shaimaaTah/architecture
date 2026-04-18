module InstructionMemory(
    input  wire [31:0] A,
    output reg  [31:0] RD
	);

    reg [31:0] memory [0:63];

  initial begin
    integer i;
    for (i = 0; i < 64; i = i + 1)
        memory[i] = 32'b0;

    // opcode | Rp | Rd | Rs | Rt | imm/unused

    // 0) ADD R10, R1, R2
    // R10 = 7 + 1 = 8
    memory[2] = {5'd0, 5'd1, 5'd10, 5'd1, 5'd2, 7'd0};

    // 1) CALL +2   (Rp = R1 != 0)
    // R31 = PC+1 = 2
    // PC jumps to 1 + 2 = 3
    memory[1] = {5'd12, 5'd1, 22'd2};

    // 2) NOP (should be flushed)
    memory[0] = 32'b0;

    // 3) ORI R15, R0, 77
    // R15 = 77
    memory[3] = {5'd6, 5'd1, 5'd15, 5'd0, 12'd77};

    // 4) JR R31   (return)
    // PC = R31 = 2
    memory[4] = {5'd13, 5'd1, 5'd0, 5'd18, 5'd0, 7'd0};

    // 5) ADD R16, R15, R1
    // R16 = 77 + 7 = 84
    memory[5] = {5'd0, 5'd1, 5'd16, 5'd15, 5'd1, 7'd0};

    // 6) J +2
    // PC = 6 + 2 = 8
    memory[6] = {5'd11, 5'd1, 22'd2};

    // 7) NOP (flushed)
    memory[7] = 32'b0;

    // 8) ORI R17, R0, 33
    // R17 = 33
    memory[8] = {5'd6, 5'd1, 5'd17, 5'd0, 12'd33};
end

	
	    always @(*) begin
	        RD = memory[A];
	    end
	
	endmodule