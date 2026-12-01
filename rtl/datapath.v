`timescale 1ns / 1ps
// ============================================================
// datapath.v — 32 位多周期数据通路（成员 A）
// 与 controller.v 配套。内部暂存寄存器：A（rs）、B（rt）、
// ALUOut（ALU 结果）、MDR（存储读数据）。
// 取指一拍完成（存储接口一拍返回整个 32 位字）。
// op/funct 环回给控制器：通过 instr_out 端口引出。
// ============================================================
module datapath (
    input  wire        clk,
    input  wire        reset,
    input  wire        operands_en,
    input  wire        mdrwrite,
    // 存储接口（来自 cpu.v 的连线）
    input  wire [31:0] mem_rdata,      // 读回的 32 位字
    // 控制信号（来自 controller.v）
    input  wire        pcen,
    input  wire [1:0]  pcsource,
    input  wire        iord,
    input  wire        irwrite,
    input  wire [1:0]  alusrca,
    input  wire [1:0]  alusrcb,
    input  wire [1:0]  aluop,
    input  wire        regwrite,
    input  wire [1:0]  regdst,
    input  wire [1:0]  memtoreg,
    input  wire        fetch,          // 取指周期标志
    input  wire        branch_sign,    // 0=beq 1=bne
    input  wire        aluout_en,      // ALUOut 锁存使能（地址计算/执行拍）
    // 到存储接口
    output wire [31:0] pc_out,         // 供取指地址与分支基准
    output wire [31:0] alu_out_mem,    // 数据访存地址（iord=1 时用）
    output wire [31:0] mem_wdata,      // 写数据（rt 内容）
    // 指令字段引出（给 controller / alucontrol）
    output wire [31:0] instr_out,
    // ALU 结果为 0 标志（分支用）
    output wire        overflow_out,
    output wire        zero_out
);

    // ---- 操作码（与 controller 一致）----
    localparam [5:0] OP_RTYPE = 6'b000000;

    // ---- 内部信号 ----
    wire [31:0] instr;
    wire [31:0] pc, nextpc;
    wire [31:0] rd1, rd2;
    wire [31:0] a, b;               // 暂存寄存器
    wire [31:0] aluresult, aluout;
    wire [31:0] mdr;                // 存储读数据暂存
    wire [31:0] wd;                 // 寄存器写回数据
    wire [4:0]  wa;                 // 寄存器写地址
    wire        zero;

    // ---- PC ----
    flopenr #(32) pcreg (
        .clk(clk), .reset(reset), .en(pcen),
        .d(nextpc), .q(pc)
    );

    assign pc_out = pc;

    // ---- 指令寄存器 ----
    flopenr #(32) ir (
        .clk(clk), .reset(reset), .en(irwrite),
        .d(mem_rdata), .q(instr)
    );

    assign instr_out = instr;
    assign zero_out = zero;

    // ---- 寄存器堆字段 ----
    wire [4:0] rs = instr[25:21];
    wire [4:0] rt = instr[20:16];
    wire [4:0] rd = instr[15:11];
    wire [5:0] funct = instr[5:0];   // IR 的 funct 字段（alucontrol / 移位判定用）

    regfile rf (
        .clk(clk),
        .reset(reset),
        .regwrite(regwrite),
        .ra1(rs),
        .ra2(rt),
        .wa(wa),
        .wd(wd),
        .rd1(rd1),
        .rd2(rd2)
    );

    // ---- 暂存寄存器：A=rs 内容，B=rt 内容 ----
    flopenr #(32) areg (.clk(clk), .reset(reset), .en(operands_en), .d(rd1), .q(a));
    flopenr #(32) breg (.clk(clk), .reset(reset), .en(operands_en), .d(rd2), .q(b));

    assign mem_wdata = b;

    // ---- 立即数 ----
    wire [15:0] imm16  = instr[15:0];
    wire [31:0] imm_sext = {{16{imm16[15]}}, imm16};   // 符号扩展
    wire [31:0] imm_zext = {16'b0, imm16};             // 零扩展

    // ---- ALU 输入选择 ----
    reg [31:0] src1_mux;
    always @(*) begin
        case (alusrca)
            2'b00:   src1_mux = pc;
            2'b01:   src1_mux = a;
            default: src1_mux = 32'b0;
        endcase
    end

    // 移位指令：sll/srl 的移位量来自 shamt 字段
    wire [4:0] shamt = instr[10:6];

    reg [31:0] src2_mux;
    always @(*) begin
        case (alusrcb)
            2'b00:   src2_mux = b;              // rt
            2'b01:   src2_mux = 32'd4;          // 常量 4
            2'b10:   src2_mux = imm_sext;       // 符号扩展（addi/lw/sw/lbu 偏移）
            2'b11:   src2_mux = imm_zext;       // 零扩展（andi/ori）
            default: src2_mux = 32'b0;
        endcase
    end

    // sll/srl：操作数来自 rt（B 寄存器），移位量用 shamt，走专用移位通路
    wire is_shift = (aluop == 2'b10) && ((funct == 6'b000000) || (funct == 6'b000010));
    wire [31:0] src1_final = is_shift ? b : src1_mux;
    reg  [31:0] src2;
    always @(*) begin
        if (is_shift)
            src2 = {27'b0, shamt};
        else
            src2 = src2_mux;
    end

    // ---- ALU 控制 ----
    // aluop=11 约定为逻辑立即数（andi/ori）：andi 强制 AND 码、ori 强制 OR 码
    wire [2:0] alucont_f;
    alucontrol ac (.aluop(aluop), .funct(funct), .alucont(alucont_f));

    reg [2:0] alucont;
    always @(*) begin
        if (aluop == 2'b11)
            alucont = (instr[31:26] == 6'b001100) ? 3'b000 : 3'b001;  // andi→AND, ori→OR
        else
            alucont = alucont_f;
    end

    alu alunit (.a(src1_final), .b(src2), .alucont(alucont), .result(aluresult), .zero(zero), .overflow(overflow_out));

    // sll/srl 专用移位通路（alu.v 不含移位）
    reg [31:0] shift_out;
    always @(*) begin
        if (funct == 6'b000000)
            shift_out = b << shamt;     // sll
        else
            shift_out = b >> shamt;     // srl（逻辑右移）
    end

    // 执行结果：移位指令取专用通路，其余取 ALU
    wire [31:0] exec_result = is_shift ? shift_out : aluresult;

    // ALUOut：仅在地址计算/执行拍锁存（aluout_en），读数据拍保持不变，
    // 否则 lbu 的字节选择会在写回拍丢失有效地址。
    flopenr #(32) resreg (
        .clk(clk),
        .reset(reset),
        .en(aluout_en),
        .d(exec_result),
        .q(aluout)
    );

    assign alu_out_mem = aluout;

    // ---- MDR：存储读数据暂存 ----
    flopenr #(32) mdreg (.clk(clk), .reset(reset), .en(mdrwrite), .d(mem_rdata), .q(mdr));

    // lbu 字节选择：按 aluout（有效地址）低两位右移，再零扩展
    reg [31:0] lbu_byte;
    always @(*) begin
        case (aluout[1:0])
            2'b00:   lbu_byte = {24'b0, mdr[7:0]};
            2'b01:   lbu_byte = {24'b0, mdr[15:8]};
            2'b10:   lbu_byte = {24'b0, mdr[23:16]};
            2'b11:   lbu_byte = {24'b0, mdr[31:24]};
        endcase
    end

    // ---- PC 下一值选择 ----
    // PC 在取指拍已更新为当前指令地址 +4，故分支/跳转基准直接用 pc。
    // （分支目标 = 分支指令地址 +4 + offset<<2，即 MIPS 语义）
    wire [31:0] branch_target = pc + {imm_sext[29:0], 2'b00};
    wire [31:0] jump_target = {pc[31:28], instr[25:0], 2'b00};

    reg [31:0] nextpc_mux;
    always @(*) begin
        case (pcsource)
            2'b00:   nextpc_mux = aluresult;    // 顺序 PC+4（取指拍 ALU 输出）
            2'b01:   nextpc_mux = branch_target;
            2'b10:   nextpc_mux = jump_target;
            default: nextpc_mux = aluresult;
        endcase
    end

    assign nextpc = nextpc_mux;

    // ---- 写回选择 ----
    reg [4:0] wa_mux;
    always @(*) begin
        case (regdst)
            2'b00:   wa_mux = rt;
            2'b01:   wa_mux = rd;
            default: wa_mux = rt;
        endcase
    end
    assign wa = wa_mux;

    // lbu 的写回判据：当前 IR 操作码为 0x24
    wire is_lbu = (instr[31:26] == 6'b100100);

    reg [31:0] wd_mux;
    always @(*) begin
        case (memtoreg)
            2'b00:   wd_mux = aluout;                       // ALU 结果
            2'b01:   wd_mux = is_lbu ? lbu_byte : mdr;      // 存储数据
            default: wd_mux = 32'b0;
        endcase
    end
    assign wd = wd_mux;

endmodule
