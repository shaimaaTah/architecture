// ============================================================
// 9) REGISTER FILE (combinational read, sync write)
// Also provides predicate value Busb from Rb index
// ============================================================
module RegisterFile(
    input  wire        clk,
    input  wire        reset,
    input  wire        RegWrite,
    input  wire [4:0]  RA,
    input  wire [4:0]  RB,
    input  wire [4:0]  Rb,
    input  wire [4:0]  RW,
    input  wire [31:0] BusW,
    output reg  [31:0] BusA,
    output reg  [31:0] BusB,
    output reg  [31:0] Busb
);
    reg [31:0] Registers[0:31];

    integer i;
    always @(posedge clk or posedge reset) begin
        if (reset) begin
            for (i=0; i<32; i=i+1) Registers[i] <= 32'd0;

            Registers[1]  <= 32'd7;
            Registers[2]  <= 32'd1;
            Registers[3]  <= 32'd9;
            Registers[4]  <= 32'd10;
            Registers[5]  <= 32'd5;
            Registers[6]  <= 32'd10;
            Registers[7]  <= 32'd8;
            Registers[8]  <= 32'd20;
            Registers[9]  <= 32'd3;
            Registers[10] <= 32'd3;
            Registers[11] <= 32'd21;
            Registers[12] <= 32'd90;
            Registers[15] <= 32'd9;	
			 Registers[18] <= 32'd6;
        end else begin
            Registers[0] <= 32'd0;
            if (RegWrite && (RW != 5'd0) && (RW != 5'd30))
                Registers[RW] <= BusW;
        end
    end

    always @(negedge clk) begin
        BusA = (RA == 0) ? 32'd0 : Registers[RA];
        BusB = (RB == 0) ? 32'd0 : Registers[RB];
        Busb = (Rb == 0) ? 32'd0 : Registers[Rb];
    end
endmodule