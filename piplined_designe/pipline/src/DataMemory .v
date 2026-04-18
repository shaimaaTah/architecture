module DataMemory(
    input  wire        CLK,
    input  wire [31:0] Address,
    input  wire [31:0] Data_in,
    input  wire        MR,
    input  wire        MW,
    output reg  [31:0] Data_out
);

    reg [31:0] memory [0:255];

    integer i;
    initial begin
        for (i=0; i<256; i=i+1)
            memory[i] = 32'd0;

        // initial test data
        memory[0] = 1;
        memory[1] = 10;
        memory[2] = 20;
		memory[3] = 30;
        memory[4] = 40;
        memory[5] = 50;
		memory[6] = 60;
        memory[7] = 70;
        memory[8] = 80;
		memory[9] = 90;
        memory[10] = 100;
        memory[11] = 110;
    end

    // READ (combinational)
    always @(*) begin
        if (MR)
            Data_out = memory[Address];
        else
            Data_out = 32'b0;
    end

    // WRITE (clocked)  <<<<< VERY IMPORTANT
    always @(posedge CLK) begin
        if (MW)
            memory[Address] <= Data_in;
    end

endmodule