`timescale 1ns / 1ps
// ============================================================
// flop.v — 基础时序元件（成员 A）
// 参考附录 2 的 flop/flopen/flopenr，32 位参数化。
// ============================================================

// 无使能触发器
module flop # (
    parameter WIDTH = 32
) (
    input  wire             clk,
    input  wire [WIDTH-1:0] d,
    output reg  [WIDTH-1:0] q
);

    always @(posedge clk)
        q <= d;

endmodule

// 带使能触发器
module flopen # (
    parameter WIDTH = 32
) (
    input  wire             clk,
    input  wire             en,
    input  wire [WIDTH-1:0] d,
    output reg  [WIDTH-1:0] q
);

    always @(posedge clk)
        if (en) q <= d;

endmodule

// 带同步复位、使能触发器
module flopenr # (
    parameter WIDTH = 32
) (
    input  wire             clk,
    input  wire             reset,
    input  wire             en,
    input  wire [WIDTH-1:0] d,
    output reg  [WIDTH-1:0] q
);

    always @(posedge clk) begin
        if (reset)      q <= {WIDTH{1'b0}};
        else if (en)    q <= d;
    end

endmodule
