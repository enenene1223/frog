`timescale 1ns / 1ps
// ============================================================
// memory.v — 程序 ROM + 数据 RAM + 地址译码（成员 A）
// ROM 4 KiB（0x0000_0000-0x0000_0FFF），RAM 4 KiB（0x1000-0x1FFF）。
// 仿真中 RAM 前段可作测试数据区；ROM 由 $readmemh 加载指令镜像。
// 接口：一拍组合读、一拍同步写，mem_ready 恒 1（零等待），
// 若后续需要等待周期可在此插入（开发须知 v1 第十二节要求验证等待态）。
// 小端字节序（开发须知 v1 第十节）。
// ============================================================
module memory # (
    parameter ROM_INIT = "rom.mem"    // 指令镜像路径，由工程脚本指定
) (
    input  wire        clk,
    input  wire        reset,
    // CPU 存储接口
    input  wire        mem_valid,
    input  wire        mem_write,
    input  wire [31:0] mem_addr,
    input  wire [31:0] mem_wdata,
    output reg  [31:0] mem_rdata,
    output wire        mem_ready
);

    // ---- 地址空间 ----
    localparam [31:0] ROM_BASE = 32'h0000_0000;
    localparam [31:0] ROM_TOP  = 32'h0000_0FFF;
    localparam [31:0] RAM_BASE = 32'h0000_1000;
    localparam [31:0] RAM_TOP  = 32'h0000_1FFF;

    wire in_rom = (mem_addr >= ROM_BASE) && (mem_addr <= ROM_TOP);
    wire in_ram = (mem_addr >= RAM_BASE) && (mem_addr <= RAM_TOP);

    // ---- ROM：1024 x 32 位 ----
    reg [31:0] rom [0:1023];
    initial begin
        $readmemh(ROM_INIT, rom);
    end

    // ---- RAM：1024 x 32 位 ----
    reg [31:0] ram [0:1023];

    wire [9:0] rom_index = mem_addr[11:2];
    wire [9:0] ram_index = mem_addr[11:2];

    // 复位期间关闭写使能（开发须知 v1 第六节第 8 条）
    wire ram_we = mem_valid & mem_write & in_ram & ~reset;

    always @(posedge clk) begin
        if (ram_we)
            ram[ram_index] <= mem_wdata;
    end

    // ---- 读多路选择（组合） ----
    always @(*) begin
        if (in_rom)
            mem_rdata = rom[rom_index];
        else if (in_ram)
            mem_rdata = ram[ram_index];
        else
            mem_rdata = 32'h0000_0000;   // 保留地址读 0，行为见仓库记录
    end

    // 零等待：请求当拍即完成
    assign mem_ready = 1'b1;

endmodule
