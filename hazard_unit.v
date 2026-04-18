module hazard_unit(
    input  wire       ID_EX_MemRead,
    input  wire [1:0] ForwardA,
    input  wire [1:0] ForwardB,
    output reg        stall
);
    always @(*) begin
        stall = 1'b0;

        if (ID_EX_MemRead &&
           (ForwardA == 2'b01 || ForwardB == 2'b01))
            stall = 1'b1;
    end
endmodule
