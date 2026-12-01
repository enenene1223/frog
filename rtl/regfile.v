`timescale 1ns / 1ps
// ============================================================
// regfile.v — 32 x 32 位通用寄存器堆（成员 A）
// 两读一写端口，组合读、同步写；r0 读出恒 0，写入被忽略。
// 开发须知 v1 第四节第 1 条。
// ============================================================
module regfile (
    input  wire        clk,
    input  wire        reset,
    input  wire        regwrite,   // 写使能
    input  wire [4:0]  ra1,        // 读端口 1 地址
    input  wire [4:0]  ra2,        // 读端口 2 地址
    input  wire [4:0]  wa,         // 写地址
    input  wire [31:0] wd,         // 写数据
    output wire [31:0] rd1,        // 读端口 1 数据
    output wire [31:0] rd2         // 读端口 2 数据
);

    reg [31:0] regs [31:0];

    integer index;

    // 写端口：上升沿写入；0 号寄存器写入被忽略
    always @(posedge clk) begin
        if (reset) begin
            for (index=0; index<32; index=index+1) regs[index] <= 0;
        end else if (regwrite && wa != 5'd0)
            regs[wa] <= wd;
    end

    // 读端口：组合读；0 号寄存器读出恒 0
    assign rd1 = (ra1 == 5'd0) ? 32'b0 : regs[ra1];
    assign rd2 = (ra2 == 5'd0) ? 32'b0 : regs[ra2];

endmodule
