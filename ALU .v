// ============================================================
// 1) ALU
// ============================================================
module ALU (
    input  wire [31:0] A,
    input  wire [31:0] B,
    input  wire [2:0]  ALUOp,
    output reg  [31:0] ALU_result
);
    always @(*) begin
        case (ALUOp)
            3'd0: ALU_result = A + B;     // ADD
            3'd1: ALU_result = A - B;     // SUB
            3'd2: ALU_result = A | B;     // OR
            3'd3: ALU_result = ~(A | B);  // NOR
            3'd4: ALU_result = A & B;     // AND
            default: ALU_result = 32'b0;
        endcase
    end
endmodule