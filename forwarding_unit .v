// ============================================================
// 14) Forwarding unit (EX stage)
// ForwardA/B encoding:
//   00 => use ID_EX value
//   10 => use EX/MEM (ALUresult)
//   11 => use MEM/WB (BusW)
// ============================================================
module forwarding_unit(
    input  wire [4:0] ID_EX_Rs,
    input  wire [4:0] ID_EX_Rt,

    input  wire [4:0] EX_MEM_Rd,ID_EX_Rd, 
    input  wire       EX_MEM_RegWrite,

    input  wire [4:0] MEM_WB_Rd,
    input  wire       MEM_WB_RegWrite,ID_EX_regw,

    output reg  [1:0] ForwardA,
    output reg  [1:0] ForwardB
);
    always @(*) begin

        if (EX_MEM_RegWrite && (ID_EX_Rs!=0) && (EX_MEM_Rd==ID_EX_Rs))
            ForwardA = 2'b10;
		else if (ID_EX_regw	 && (ID_EX_Rs!=0) && (ID_EX_Rd==ID_EX_Rs))
			ForwardA=2'b01;
			
        else if (MEM_WB_RegWrite && (ID_EX_Rs!=0) && (MEM_WB_Rd==ID_EX_Rs))
            ForwardA = 2'b11; 
		else
			ForwardA = 2'b00; 
			

        if (EX_MEM_RegWrite && (ID_EX_Rt!=0) && (EX_MEM_Rd==ID_EX_Rt))
            ForwardB = 2'b10; 
		else if (ID_EX_regw	 && (ID_EX_Rs!=0) && (ID_EX_Rd==ID_EX_Rt))
 			ForwardB=2'b01;	  
			
        else if (MEM_WB_RegWrite && (ID_EX_Rt!=0) && (MEM_WB_Rd==ID_EX_Rt))
            ForwardB = 2'b11;  
		else
		
        ForwardB = 2'b00;
    end
endmodule