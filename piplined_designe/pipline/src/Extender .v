// ============================================================
// 3) EXTENDER
// ============================================================
module Extender (
    input  wire [11:0] imm12,
    input  wire [21:0] offset22,
    input  wire        ExtOp,     // 1 sign extend imm12, 0 zero extend imm12
    input  wire        EXTIN,     // 0 => imm12, 1 => offset22
    output reg  [31:0] ImmExt
);
    always @(*) begin
        if (!EXTIN) begin
            ImmExt = ExtOp ? {{20{imm12[11]}}, imm12} : {20'b0, imm12};
        end else begin
            ImmExt = {{10{offset22[21]}}, offset22};
        end
    end
endmodule