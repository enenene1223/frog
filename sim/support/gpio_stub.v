`timescale 1ns / 1ps
// ============================================================
// gpio_stub.v — 简化外设（成员 A 用于单独验证）
// 接口与开发须知 v1 第八节 B 的 gpio.v 一致：
//   拨码 0xFFFC（lbu 读，低 7 位）、中键 0xFFF4（lbu 读，位 0）、
//   LED 0xFF00（sw 写 14 位编码）、胜利 0xFF08（sw 写位 0）。
// 读取为组合输出，写入为同步更新（开发须知 v1 第六节第 7 条）。
// B 的真实模块完成后替换本文件（工程脚本二选一）。
// ============================================================
module gpio_stub (
    input  wire        clk,
    input  wire        reset,
    input  wire        read_en,
    input  wire        write_en,
    input  wire [31:0] addr,
    input  wire [31:0] wdata,
    output wire [31:0] rdata,
    // 板级输入（仿真中由测试平台驱动）
    input  wire [6:0]  sw_stable,
    input  wire        center_pressed,
    // 板级输出（仿真中由测试平台观察）
    output wire [13:0] led_codes,
    output wire        win_flag
);

    // ---- 地址 ----
    localparam [31:0] ADDR_SW    = 32'h0000_FFFC;
    localparam [31:0] ADDR_KEY   = 32'h0000_FFF4;
    localparam [31:0] ADDR_LED   = 32'h0000_FF00;
    localparam [31:0] ADDR_WIN   = 32'h0000_FF08;

    // ---- 读（组合） ----
    reg [31:0] rdata_reg;
    always @(*) begin
        case (addr)
            ADDR_SW:  rdata_reg = {25'b0, sw_stable};
            ADDR_KEY: rdata_reg = {31'b0, center_pressed};
            default:  rdata_reg = 32'b0;
        endcase
    end
    assign rdata = rdata_reg;

    // ---- 写（同步） ----
    reg [13:0] led_reg;
    reg        win_reg;

    always @(posedge clk) begin
        if (reset) begin
            led_reg <= 14'b0;
            win_reg <= 1'b0;
        end else if (write_en) begin
            case (addr)
                ADDR_LED: led_reg <= wdata[13:0];
                ADDR_WIN: win_reg <= wdata[0];
                default: begin end
            endcase
        end
    end

    assign led_codes = led_reg;
    assign win_flag  = win_reg;

endmodule
