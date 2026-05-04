module regfile (rna, rnb, d, wn, we, clk, clrn, qa, qb); //32x32regfile
    input [31:0] d; //data of writeport
    input [4:0] rna; //reg# of readportA
    input [4:0] rnb; //reg# of readportB
    input [4:0] wn; //reg# of writeport
    input we; //write enable
    input clk,clrn; //clock and reset
    output[31:0] qa,qb; //read ports A and B
    reg [31:0] register[1:31]; // 31 32-bit registers
    assign qa = (rna==0) ? 0 : register[rna]; //read portA
    assign qb = (rnb==0) ? 0 : register[rnb]; //read portB
    integer i;
    always @(posedge clk or negedge clrn) //write port
        if(!clrn)
            for(i = 1 ; i < 32 ; i = i + 1)
                register[i] <= 0; // reset
        else
            if ((wn != 0) && we) //not reg[0] & enabled
                register[wn] <= d; //write d to reg[wn]
endmodule

module dff32 (d, m_clk, clrn, q);
    input [31:0] d;
    input wire m_clk;
    input wire clrn;
    output [31:0] q;
    always @ (negedge clrn or posedge m_clk)
        if (!clrn) q <= 0;
        else if (e) q <= d;
endmodule
