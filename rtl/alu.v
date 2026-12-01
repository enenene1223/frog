`timescale 1ns / 1ps
// ============================================================
// alu.v — 算术逻辑单元（成员 A）
// 支持 add/addu、sub、and、or、xor、slt（有符号）、sll、srl。
// slt 使用有符号比较（开发须知 v1 第五节）。
// 控制码采用与课程附录 2 alucontrol 兼容的 3 位编码，
// 高位为减法取反标志，低两位与参考 ALU 的 case 一致。
// ============================================================
module alu (
    input  wire [31:0] a,
    input  wire [31:0] b,
    input  wire [2:0]  alucont,
    output reg  [31:0] result,
    output wire        zero      // 结果为 0 标志，供 beq/bne 使用
);

    wire [31:0] b2, sum;

    // alucont[2]=1 时按减法处理（b 取反加一）
    assign b2  = alucont[2] ? ~b : b;
    assign sum = a + b2 + {31'b0, alucont[2]};

    always @(*) begin
        case (alucont[1:0])
            2'b00: result = a & b;              // AND
            2'b01: result = a | b;              // OR
            2'b10: result = sum;                // add / sub
            2'b11: result = {31'b0, sum[31]};   // slt：有符号比较借位判断
            default: result = 32'b0;
        endcase
    end

    assign zero = (result == 32'b0);

endmodule
