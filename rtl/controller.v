`timescale 1ns / 1ps
// ============================================================
// controller.v — 多周期控制器（成员 A）
// 状态机覆盖 16 条指令：add addi and andi or ori xor sll srl
// slt beq bne j lbu lw sw。
// Integration: fetch and data-access states wait for mem_ready.
// PC, IR and MDR update only on an accepted transaction.
// ============================================================
module controller (
    input  wire        clk,
    input  wire        reset,
    input  wire        mem_ready,
    input  wire        halt,
    input  wire [5:0]  op,        // 指令 [31:26]（IR 环回）
    input  wire [5:0]  funct,     // 指令 [5:0]
    input  wire        zero,      // ALU 结果为 0（分支用）
    // 数据通路控制
    output reg         pcen,          // PC 写使能（含分支条件已合成）
    output reg  [1:0]  pcsource,      // 00=aluresult 01=分支目标 10=j 目标
    output reg         iord,          // 0=PC 作访存地址 1=aluout 作访存地址
    output reg         irwrite,       // IR 写入
    output reg         memread,       // 存储读请求
    output reg         memwrite,      // 存储写请求
    output reg  [1:0]  alusrca,       // 00=PC 01=A(rs)
    output reg  [1:0]  alusrcb,       // 00=rt 01=4 10=符号扩展 11=零扩展
    output reg  [1:0]  aluop,         // 00=add 01=sub 10=按funct 11=保留
    output reg         regwrite,      // 寄存器堆写使能
    output reg  [1:0]  regdst,        // 00=rt 01=rd
    output reg  [1:0]  memtoreg,      // 00=aluout 01=memdata
    output reg         fetch,         // 取指周期标志
    output reg         branch_sign,   // 0=beq 1=bne
    output reg         aluout_en,
    output reg         operands_en,
    output reg         mdrwrite,
    output wire [3:0]  debug_state
);

    // ---- 状态编码 ----
    localparam [3:0]
        S_FETCH   = 4'd0,   // 取指（一拍）：读指令 + PC<=PC+4
        S_DECODE  = 4'd1,   // 译码 + 读寄存器堆（A/B 锁存）
        S_MEMADR  = 4'd2,   // 访存地址计算：ALUOut <= rs+offset
        S_LWREAD  = 4'd3,   // lw：读请求 + MDR 锁存
        S_LWWRITE = 4'd4,   // lw 写回 rt
        S_LBUREAD = 4'd5,   // lbu：读请求 + MDR 锁存
        S_LBUWR   = 4'd6,   // lbu 字节选择 + 写回 rt
        S_SWWRITE = 4'd7,   // sw：写交易
        S_RTYPEEX = 4'd8,   // R 型执行：ALUOut <= 结果
        S_RTYPEWR = 4'd9,   // R 型写回 rd
        S_IMMEX   = 4'd10,  // addi/andi/ori 执行：ALUOut <= 结果
        S_IMMWR   = 4'd11,  // 立即数类写回 rt
        S_BEQEX   = 4'd12,  // beq/bne：比较 + 条件更新 PC
        S_JEX     = 4'd13;  // j：更新 PC

    // ---- 操作码 ----
    localparam [5:0]
        OP_RTYPE = 6'b000000,
        OP_ADDI  = 6'b001000,
        OP_ANDI  = 6'b001100,
        OP_ORI   = 6'b001101,
        OP_BEQ   = 6'b000100,
        OP_BNE   = 6'b000101,
        OP_LW    = 6'b100011,
        OP_LBU   = 6'b100100,
        OP_SW    = 6'b101011,
        OP_J     = 6'b000010;

    reg [3:0] state, nextstate;
    reg pcwrite, pcwritecond;

    // ---- 状态寄存器 ----
    always @(posedge clk) begin
        if (reset)
            state <= S_FETCH;
        else if (!halt)
            state <= nextstate;
    end

    // ---- 次态逻辑 ----
    always @(*) begin
        case (state)
            S_FETCH:   nextstate = mem_ready ? S_DECODE : S_FETCH;
            S_DECODE: begin
                case (op)
                    OP_RTYPE:  nextstate = S_RTYPEEX;
                    OP_ADDI,
                    OP_ANDI,
                    OP_ORI:    nextstate = S_IMMEX;
                    OP_BEQ,
                    OP_BNE:    nextstate = S_BEQEX;
                    OP_J:      nextstate = S_JEX;
                    OP_LW:     nextstate = S_MEMADR;
                    OP_LBU:    nextstate = S_MEMADR;
                    OP_SW:     nextstate = S_MEMADR;
                    default:   nextstate = S_FETCH;    // 未知指令由 cpu 包装层置 fault 停机
                endcase
            end
            S_MEMADR: begin
                case (op)
                    OP_LW:     nextstate = S_LWREAD;
                    OP_LBU:    nextstate = S_LBUREAD;
                    OP_SW:     nextstate = S_SWWRITE;
                    default:   nextstate = S_FETCH;
                endcase
            end
            S_LWREAD:  nextstate = mem_ready ? S_LWWRITE : S_LWREAD;
            S_LWWRITE: nextstate = S_FETCH;
            S_LBUREAD: nextstate = mem_ready ? S_LBUWR : S_LBUREAD;
            S_LBUWR:   nextstate = S_FETCH;
            S_SWWRITE: nextstate = mem_ready ? S_FETCH : S_SWWRITE;
            S_RTYPEEX: nextstate = S_RTYPEWR;
            S_RTYPEWR: nextstate = S_FETCH;
            S_IMMEX:   nextstate = S_IMMWR;
            S_IMMWR:   nextstate = S_FETCH;
            S_BEQEX:   nextstate = S_FETCH;
            S_JEX:     nextstate = S_FETCH;
            default:   nextstate = S_FETCH;
        endcase
    end

    // ---- 输出逻辑 ----
    always @(*) begin
        // 默认全 0
        pcwrite     = 1'b0;
        pcwritecond = 1'b0;
        pcsource    = 2'b00;
        iord        = 1'b0;
        irwrite     = 1'b0;
        memread     = 1'b0;
        memwrite    = 1'b0;
        alusrca     = 2'b00;
        alusrcb     = 2'b00;
        aluop       = 2'b00;
        regwrite    = 1'b0;
        regdst      = 2'b00;
        memtoreg    = 2'b00;
        fetch       = 1'b0;
        branch_sign = 1'b0;
        aluout_en   = 1'b0;
        operands_en = 1'b0;
        mdrwrite = 1'b0;

        case (state)
            // 取指：地址=PC 读一个字；同时 PC<=PC+4（ALU 加法）
            S_FETCH: begin
                fetch    = 1'b1;
                memread  = 1'b1;
                irwrite  = mem_ready;
                pcwrite  = mem_ready;
                pcsource = 2'b00;
                alusrca  = 2'b00;   // src1=PC
                alusrcb  = 2'b01;   // src2=4
                aluop    = 2'b00;   // add
            end
            // 译码：A<=rs，B<=rt，仅在译码拍锁存
            S_DECODE: begin
                operands_en = 1'b1;
            end
            // 访存地址：ALUOut <= A + 符号扩展偏移
            S_MEMADR: begin
                alusrca   = 2'b01;
                alusrcb   = 2'b10;
                aluop     = 2'b00;
                aluout_en = 1'b1;
            end
            // lw 读：地址=ALUOut，MDR 锁存
            S_LWREAD: begin
                iord     = 1'b1;
                memread  = 1'b1;
                mdrwrite = mem_ready;
            end
            // lw 写回：rt <= MDR
            S_LWWRITE: begin
                regdst   = 2'b00;
                regwrite = 1'b1;
                memtoreg = 2'b01;
            end
            // lbu 读
            S_LBUREAD: begin
                iord     = 1'b1;
                memread  = 1'b1;
                mdrwrite = mem_ready;
            end
            // lbu 写回：字节选择在 datapath 内按 ALUOut[1:0] 完成
            S_LBUWR: begin
                regdst   = 2'b00;
                regwrite = 1'b1;
                memtoreg = 2'b01;
            end
            // sw 写交易
            S_SWWRITE: begin
                iord     = 1'b1;
                memwrite = 1'b1;
            end
            // R 型执行
            S_RTYPEEX: begin
                alusrca   = 2'b01;
                alusrcb   = 2'b00;
                aluop     = 2'b10;
                aluout_en = 1'b1;
            end
            // R 型写回
            S_RTYPEWR: begin
                regdst   = 2'b01;
                regwrite = 1'b1;
                memtoreg = 2'b00;
            end
            // 立即数执行：addi(+, 符号) / andi(&, 零) / ori(|, 零)
            S_IMMEX: begin
                alusrca   = 2'b01;
                aluout_en = 1'b1;
                case (op)
                    OP_ADDI: begin
                        alusrcb = 2'b10;    // 符号扩展
                        aluop   = 2'b00;    // add
                    end
                    OP_ANDI: begin
                        alusrcb = 2'b11;    // 零扩展
                        aluop   = 2'b11;    // 提示 datapath 用 funct 选择 AND
                    end
                    OP_ORI: begin
                        alusrcb = 2'b11;
                        aluop   = 2'b11;
                    end
                    default: begin
                        alusrcb = 2'b10;
                        aluop   = 2'b00;
                    end
                endcase
            end
            // 立即数写回
            S_IMMWR: begin
                regdst   = 2'b00;
                regwrite = 1'b1;
                memtoreg = 2'b00;
            end
            // beq/bne：A-B 判 zero，条件成立时 PC<=分支目标
            S_BEQEX: begin
                alusrca     = 2'b01;
                alusrcb     = 2'b00;
                aluop       = 2'b01;    // sub
                pcwritecond = 1'b1;
                pcsource    = 2'b01;
                branch_sign = (op == OP_BNE);
            end
            // j：PC <= {PC+4[31:28], target, 00}
            S_JEX: begin
                pcwrite  = 1'b1;
                pcsource = 2'b10;
            end
            default: begin
                // 安全默认
            end
        endcase
    end

    // pcen 合成：普通写拍直接使能；分支拍按 beq/bne 语义判 zero
    // （aluop=11 约定为逻辑立即数，datapath 据此强制 AND/OR 码）
    always @(*) begin
        pcen = pcwrite | (pcwritecond & (branch_sign ? ~zero : zero));
    end

    assign debug_state = state;
endmodule
