`timescale 1ns / 1ps
// ============================================================
// soc_top.v — SoC 顶层：CPU + 存储子系统 + 外设（成员 A）
// 地址译码：
//   0x0000-0x0FFF  ROM（含在 memory 内）
//   0x1000-0x1FFF  RAM（含在 memory 内）
//   0xFFF4/0xFFFC/0xFF00/0xFF08  外设（gpio_stub 或 B 的 gpio）
// memory 与 gpio 的读数据在译码层二选一。
// ============================================================
module soc_top # (
    parameter ROM_INIT = "rom.mem"
) (
    input  wire        clk,
    input  wire        reset,
    // 板级输入（B 的输入处理模块输出；仿真中由测试平台驱动）
    input  wire [6:0]  sw_stable,
    input  wire        center_pressed,
    // 板级输出（接 B 的 LED/数码管驱动）
    output wire [13:0] led_codes,
    output wire        win_flag
);

    // ---- CPU ----
    wire        mem_valid, mem_write, mem_ready;
    wire [31:0] mem_addr, mem_wdata, mem_rdata;

    cpu u_cpu (
        .clk(clk),
        .reset(reset),
        .mem_valid(mem_valid),
        .mem_write(mem_write),
        .mem_addr(mem_addr),
        .mem_wdata(mem_wdata),
        .mem_rdata(mem_rdata),
        .mem_ready(mem_ready)
    );

    // ---- 地址译码 ----
    // 外设区：0xFF00（LED）、0xFF08（胜利）、0xFFF4（中键）、0xFFFC（拨码）
    // 边界取最低外设地址 0xFF00；其余未分配地址留给存储子系统（读 0）
    wire mem_to_gpio = (mem_addr >= 32'h0000_FF00);

    // ---- 存储子系统 ----
    wire [31:0] mem_rdata_sys;

    memory # (
        .ROM_INIT(ROM_INIT)
    ) u_mem (
        .clk(clk),
        .reset(reset),
        .mem_valid(mem_valid & ~mem_to_gpio),
        .mem_write(mem_write),
        .mem_addr(mem_addr),
        .mem_wdata(mem_wdata),
        .mem_rdata(mem_rdata_sys),
        .mem_ready(mem_ready)
    );

    // ---- 外设（简化版，B 的 gpio 完成后替换） ----
    wire [31:0] gpio_rdata;
    wire        gpio_read_en  = mem_valid & ~mem_write & mem_to_gpio;
    wire        gpio_write_en = mem_valid &  mem_write & mem_to_gpio;

    gpio_stub u_gpio (
        .clk(clk),
        .reset(reset),
        .read_en(gpio_read_en),
        .write_en(gpio_write_en),
        .addr(mem_addr),
        .wdata(mem_wdata),
        .rdata(gpio_rdata),
        .sw_stable(sw_stable),
        .center_pressed(center_pressed),
        .led_codes(led_codes),
        .win_flag(win_flag)
    );

    // ---- 读数据二选一 ----
    assign mem_rdata = mem_to_gpio ? gpio_rdata : mem_rdata_sys;

endmodule
