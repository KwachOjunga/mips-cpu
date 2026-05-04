module sccomp(clk,clrn,inst,pc,aluout,memout); //singlecyclecomputer
    input           clk,clrn; //clockandreset
    output[31:0]    pc; //programcounter
    output[31:0]    inst; //instruction
    output[31:0]    aluout; //aluoutput
    output[31:0]    memout; //datamemoryoutput
    wire [31:0]     data; //datatodatamemory
    wire wmem; //writedatamemory
    sccpu cpu(clk,clrn,inst,memout,pc,wmem,aluout,data); //cpu
    scinstmem imem(pc,inst); //instmemory
    scdatamem dmem(clk,memout,data,aluout,wmem); //datamemory
endmodule


module sccpu(clk,clrn,inst,mem,pc,wmem,alu,data);
    input [31:0]inst; //instfrominstmemory
    input [31:0]mem; //datafromdatamemory
    input clk,clrn; //clockandreset
    output[31:0]pc; //programcounter
    output[31:0]alu; //aluoutput
    output[31:0]data; //datatodatamemory
    output wmem; //writedatamemory

    //instructionfields
    wire [5:0] op = inst[31:26]; //op
    wire [4:0] rs = inst[25:21]; //rs
    wire [4:0] rt = inst[20:16]; //rt
    wire [4:0] rd = inst[15:11]; //rd
    wire [5:0] func = inst[05:00]; //func
    wire [15:0] imm = inst[15:00]; //immediate
    wire [25:0] addr= inst[25:00]; //address

    //control signals
    wire [3:0] aluc; //alu operation control
    wire [1:0] pcsrc; //select pcsource
    wire wreg; //write regfile
    wire regrt; //dest regnumberisrt
    wire m2reg; //instructionisanlw
    wire shift; //instruction is a shift
    wire aluimm; //alu inputb is an i32
    wire jal; //instruction is a jal
    wire sext; //is sign extension

    //datapathwires
    wire [31:0] p4; //pc+4
    wire [31:0] bpc; //branch target address
    wire [31:0] npc; //nextpc
    wire [31:0] qa; //regfile outputporta
    wire [31:0] qb; //regfile outputportb
    wire [31:0] alua; //alu inputa
    wire [31:0] alub; //alu inputb
    wire [31:0] wd; //regfile write portdata
    wire [31:0] r; //alu out or mem
    wire [31:0] sa ={ 27'b0, inst[10:6] }; //shift amount
    wire [15:0] s16 ={16{sext&inst[15]}}; //16-bit signs
    wire [31:0] i32 = {s16,imm}; //32-bit immediate
    wire [31:0] dis = {s16[13:0],imm,2'b00}; //word distance
    wire [31:0] jpc = {p4[31:28],addr,2'b00}; //jump target address
    wire [4:0] reg_dest; //rs or rt
    wire [4:0] wn = reg_dest|{5{jal}}; //regfile writereg#
    wire z; //alu, zerotag

    //control unit
    sccu_dataflow cu(op, func, z, wmem, wreg, regrt, m2reg, aluc, shift, aluimm, pcsrc, jal, sext);

    //datapath
    dff32 i_point(npc, clk, clrn, pc); //pc register
    cla32 br_addr(p4, dis, 1'b0, bpc); //branch target address
    cla32 pcplus4(pc, 32'h4, 1'b0, p4); //pc+4
    mux2x32 alu_a(qa, sa, shift, alua); //alu inputa
    mux2x32 alu_b(qb, i32, aluimm, alub); //alu inputb
    mux2x32 alu_m(alu,mem, m2reg, r); //aluout or mem
    mux2x32 link (r, p4, jal, wd); //r or p4
    mux2x5 reg_wn(rd, rt, regrt, reg_dest); //rs or rt
    mux4x32 nextpc(p4, bpc, qa, jpc, pcsrc, npc); //nextpc
    regfile rf(rs, rt,wd, wn, wreg, clk, clrn, qa, qb);//register file
    alu alunit(alua, alub, aluc, alu, z); //alu
    assign data = qb; //regfile output portb
endmodule

module mux2x32 (
    input       sel,
    input [31:0] a,
    input [31:0] b,
    output [31:0] y
);
    assign y = sel ? b : a;
endmodule

module cla32 (
    input  [31:0] a,      // Operand A
    input  [31:0] b,      // Operand B
    input         cin,    // Carry in
    output [31:0] sum     // Sum
);
    assign  sum = a + b + cin;   // Simple but synthesizable implementation
endmodule

module mux2x5 (
    input  [4:0] a,      // First input  (e.g., rd)
    input  [4:0] b,      // Second input (e.g., rt)
    input        sel,    // Select signal
    output [4:0] y       // Output
);

    assign y = sel ? b : a;

endmodule

// built specifically for pc selection
module mux4x32 (
    input [31:0] a,      // p4
    input [31:0] b,      // bpc
    input [31:0] c,      // qa
    input [31:0] d,      // jpc
    input  [1:0] sel,    // pcsrc
    output [31:0] y      // npc
);

    assign y = (sel == 2'b00) ? a :   // p4  (normal next PC)
               (sel == 2'b01) ? b :   // bpc (branch)
               (sel == 2'b10) ? c :   // qa  (jr/jalr)
                                d;    // jpc (jump)

endmodule
