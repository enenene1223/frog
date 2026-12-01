`timescale 1ns / 1ps
// ============================================================
// alucontrol.v — ALU 控制译码（成员 A）
// 输入控制器 aluop 与指令 funct，输出 ALU 控制码。
// aluop: 00=add（访存地址、addi） 01=sub（beq/bne 比较）
//        10=按 funct 译码 11=按 funct 译码（含移位/异或）
// funct 编码以 Weihai MIPS 手册（标准 MIPS32）为准。
// ============================================================
module alucontrol (
    input  wire [1:0] aluop,
    input  wire [5:0] funct,
    output reg  [2:0] alucont
);

    // alucont: {sub取反, 选码[1:0]} 与 alu.v 对应
    localparam ALU_ADD = 3'b010;
    localparam ALU_SUB = 3'b110;
    localparam ALU_AND = 3'b000;
    localparam ALU_OR  = 3'b001;
    localparam ALU_XOR = 3'b100;   // 未用低两位 11 组合：xor 走专用项
    localparam ALU_SLT = 3'b111;
    localparam ALU_SLL = 3'b101;   // 占位，实际移位量由 datapath 处理
    localparam ALU_SRL = 3'b011;   // 占位

    always @(*) begin
        case (aluop)
            2'b00: alucont = ALU_ADD;               // 地址计算 / addi
            2'b01: alucont = ALU_SUB;               // 分支比较
            default: begin
                case (funct)
                    6'b100000: alucont = ALU_ADD;   // add
                    6'b100010: alucont = ALU_SUB;   // sub（备查，非当前子集）
                    6'b100100: alucont = ALU_AND;   // and
                    6'b100101: alucont = ALU_OR;    // or
                    6'b100110: alucont = ALU_XOR;   // xor
                    6'b101010: alucont = ALU_SLT;   // slt
                    6'b000000: alucont = ALU_SLL;   // sll
                    6'b000010: alucont = ALU_SRL;   // srl
                    default:   alucont = ALU_ADD;   // 默认安全值
                endcase
            end
        endcase
    end

endmodule
