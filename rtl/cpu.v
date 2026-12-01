`timescale 1ns / 1ps
// ============================================================
// cpu.v — Weihai MIPS 子集多周期 CPU 顶层（成员 A）
// 端口遵循开发须知 v1 第六节：
//   mem_valid/mem_write/mem_addr/mem_wdata/mem_rdata/mem_ready
// mem_valid && mem_ready 的上升沿完成一笔交易。
// 取指与数据访问共用该接口，控制器 fetch/iord 区分。
// ============================================================
module cpu (
    input  wire        clk,
    input  wire        reset,
    // 存储接口
    output wire        mem_valid,
    output wire        mem_write,
    output wire [31:0] mem_addr,
    output wire [31:0] mem_wdata,
    input  wire [31:0] mem_rdata,
    input  wire        mem_ready
);

    // ---- 控制器 ----
    wire        pcen;
    wire [1:0]  pcsource;
    wire        iord;
    wire        irwrite;
    wire        c_memread, c_memwrite;
    wire [1:0]  alusrca, alusrcb, aluop;
    wire        regwrite;
    wire [1:0]  regdst, memtoreg;
    wire        fetch;
    wire        branch_sign;
    wire        aluout_en;
    wire        zero;
    wire [31:0] instr_out;

    controller cont (
        .clk(clk),
        .reset(reset),
        .op(instr_out[31:26]),
        .funct(instr_out[5:0]),
        .zero(zero),
        .pcen(pcen),
        .pcsource(pcsource),
        .iord(iord),
        .irwrite(irwrite),
        .memread(c_memread),
        .memwrite(c_memwrite),
        .alusrca(alusrca),
        .alusrcb(alusrcb),
        .aluop(aluop),
        .regwrite(regwrite),
        .regdst(regdst),
        .memtoreg(memtoreg),
        .fetch(fetch),
        .branch_sign(branch_sign),
        .aluout_en(aluout_en)
    );

    // ---- 数据通路 ----
    wire [31:0] pc, aluout_mem;

    datapath dp (
        .clk(clk),
        .reset(reset),
        .mem_rdata(mem_rdata),
        .pcen(pcen),
        .pcsource(pcsource),
        .iord(iord),
        .irwrite(irwrite),
        .alusrca(alusrca),
        .alusrcb(alusrcb),
        .aluop(aluop),
        .regwrite(regwrite),
        .regdst(regdst),
        .memtoreg(memtoreg),
        .fetch(fetch),
        .branch_sign(branch_sign),
        .aluout_en(aluout_en),
        .pc_out(pc),
        .alu_out_mem(aluout_mem),
        .mem_wdata(mem_wdata),
        .instr_out(instr_out),
        .zero_out(zero)
    );

    // ---- 存储接口 ----
    // 取指（fetch=1，地址=PC）与数据访问（iord=1，地址=aluout）互斥：
    // 多周期状态机同一时刻只处于其中一种状态。
    assign mem_valid = (fetch | iord);
    assign mem_write = c_memwrite;
    assign mem_addr  = iord ? aluout_mem : pc;

    // mem_rdata 直连 datapath 的 MDR 输入；mem_ready 由存储子系统驱动

endmodule
