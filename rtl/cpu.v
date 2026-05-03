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
    wire [5:0]op =inst[31:26]; //op
    wire [4:0]rs =inst[25:21]; //rs
    wire [4:0]rt =inst[20:16]; //rt
    wire [4:0]rd =inst[15:11]; //rd
    wire [5:0]func=inst[05:00]; //func
    wire [15:0]imm =inst[15:00]; //immediate
    wire [25:0]addr=inst[25:00]; //address

    //control signals
    wire [3:0]aluc; //aluoperationcontrol
    wire [1:0]pcsrc; //selectpcsource
    wire wreg; //writeregfile
    wire regrt; //destregnumberisrt
    wire m2reg; //instructionisanlw
    wire shift; //instructionisashift
    wire aluimm; //aluinputbisani32
    wire jal; //instructionisajal
    wire sext; //issignextension

    //datapathwires
    wire [31:0]p4; //pc+4
    wire [31:0]bpc; //branchtargetaddress
    wire [31:0]npc; //nextpc
    wire [31:0]qa; //regfileoutputporta
    wire [31:0]qb; //regfileoutputportb
    wire [31:0]alua; //aluinputa
    wire [31:0]alub; //aluinputb
    wire [31:0]wd; //regfilewriteportdata
    wire [31:0]r; //aluoutormem
    wire [31:0]sa ={27’b0,inst[10:6]}; //shiftamount
    wire [15:0]s16={16{sext&inst[15]}}; //16-bitsigns
    wire [31:0]i32={s16,imm}; //32-bitimmediate
    wire [31:0]dis={s16[13:0],imm,2’b00}; //worddistance
    wire [31:0]jpc={p4[31:28],addr,2’b00}; //jumptargetaddress
    wire [4:0]reg_dest; //rsorrt
    wire [4:0]wn =reg_dest|{5{jal}}; //regfilewritereg#
    wire z; //alu,zerotag

    //control unit
    sccu_dataflow cu(op,func,z,wmem,wreg, //controlunit
    regrt,m2reg,aluc,shift,
    aluimm,pcsrc,jal,sext);

    //datapath
    dff32 i_point(npc,clk,clrn,pc); //pcregister
    cla32 pcplus4(pc,32’h4,1’b0,p4); //pc+4
    cla32 br_addr(p4,dis,1’b0,bpc); //branchtargetaddress
    mux2x32 alu_a(qa,sa,shift,alua); //aluinputa
    mux2x32 alu_b(qb,i32,aluimm,alub); //aluinputb
    mux2x32 alu_m(alu,mem,m2reg,r); //aluoutormem
    mux2x32 link (r,p4,jal,wd); //rorp4
    mux2x5 reg_wn(rd,rt,regrt,reg_dest); //rsorrt
    mux4x32 nextpc(p4,bpc,qa,jpc,pcsrc,npc); //nextpc
    regfile rf(rs,rt,wd,wn,wreg,clk,clrn,qa,qb);//registerfile
    alu alunit(alua,alub,aluc,alu,z); //alu
    assign data = qb; //regfileoutputportb
endmodule
