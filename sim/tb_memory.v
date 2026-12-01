// ============================================================
// tb_memory.v — 存储子系统单元测试平台（成员 A）
// 直接驱动 memory 的存储接口，验证：
//   1. ROM 读：地址 0 返回镜像首字
//   2. RAM 写/读回
//   3. 保留地址读 0
//   4. 复位期间写被忽略
// 开发须知 v1 第十二节 A 单独验证要求。
// ============================================================
`timescale 1ns / 1ps

module tb_memory;

    reg clk, reset;
    reg mem_valid, mem_write;
    reg [31:0] mem_addr, mem_wdata;
    wire [31:0] mem_rdata;
    wire mem_ready;

    memory # (
        .ROM_INIT("test_cpu.mem")
    ) dut (
        .clk(clk),
        .reset(reset),
        .mem_valid(mem_valid),
        .mem_write(mem_write),
        .mem_addr(mem_addr),
        .mem_wdata(mem_wdata),
        .mem_rdata(mem_rdata),
        .mem_ready(mem_ready)
    );

    initial begin
        clk = 0;
        forever #5 clk = ~clk;
    end

    integer errors = 0;

    task check32(input [255:0] name, input [31:0] got, input [31:0] exp);
        if (got !== exp) begin
            $display("FAIL %0s: got=%h exp=%h", name, got, exp);
            errors = errors + 1;
        end else begin
            $display("PASS %0s", name);
        end
    endtask

    // 单笔读交易（零等待：一拍完成）
    task do_read(input [31:0] addr);
        begin
            @(negedge clk);
            mem_valid = 1; mem_write = 0; mem_addr = addr;
            @(posedge clk);
            #1;
            mem_valid = 0;
        end
    endtask

    // 单笔写交易
    task do_write(input [31:0] addr, input [31:0] data);
        begin
            @(negedge clk);
            mem_valid = 1; mem_write = 1; mem_addr = addr; mem_wdata = data;
            @(posedge clk);
            #1;
            mem_valid = 0; mem_write = 0;
        end
    endtask

    initial begin
        mem_valid = 0; mem_write = 0;
        mem_addr = 0; mem_wdata = 0;
        reset = 1;

        // 0. 复位期间写 RAM 应被忽略（开发须知第六节第 8 条）
        do_write(32'h0000_1010, 32'hDEAD_BEEF);   // 此时 reset 仍为 1
        #23;
        reset = 0;

        // 1. ROM 读
        do_read(32'h0000_0000);
        check32("rom_word0", mem_rdata, 32'h2001_1000);  // addi $1,$0,0x1000

        // 2. 复位期间的写未生效（未初始化 RAM 读出为 x，非写入值即为通过）
        do_read(32'h0000_1010);
        if (mem_rdata === 32'hDEAD_BEEF) begin
            $display("FAIL ram_after_reset_write: got=%h exp=non-deadbeef", mem_rdata);
            errors = errors + 1;
        end else begin
            $display("PASS ram_after_reset_write (got=%h)", mem_rdata);
        end

        // 3. RAM 写读回
        do_write(32'h0000_1010, 32'hCAFE_1234);
        do_read(32'h0000_1010);
        check32("ram_write_read", mem_rdata, 32'hCAFE_1234);

        // 4. RAM 相邻字不串扰（先写标记值，确认邻居未被波及）
        do_write(32'h0000_1014, 32'h1111_2222);
        do_read(32'h0000_1014);
        check32("ram_neighbor_write", mem_rdata, 32'h1111_2222);
        do_read(32'h0000_1010);
        check32("ram_no_bleed", mem_rdata, 32'hCAFE_1234);

        // 5. 保留地址读 0
        do_read(32'h0000_2000);
        check32("reserved_low", mem_rdata, 32'h0000_0000);
        do_read(32'h0000_8000);
        check32("reserved_mid", mem_rdata, 32'h0000_0000);
        do_read(32'h0000_FFF0);
        check32("reserved_gpio_gap", mem_rdata, 32'h0000_0000);

        // 6. RAM 写使能只在请求拍生效：撤销后地址变化不写
        do_write(32'h0000_1100, 32'h0000_005A);
        do_read(32'h0000_1100);
        check32("ram_single_write", mem_rdata, 32'h0000_005A);
        do_write(32'h0000_1104, 32'h0000_00A5);
        do_read(32'h0000_1104);
        check32("ram_next_word", mem_rdata, 32'h0000_00A5);

        if (errors == 0)
            $display("=== ALL MEMORY TESTS PASSED ===");
        else
            $display("=== %0d MEMORY TEST(S) FAILED ===", errors);
        $finish;
    end

    // 超时保护
    initial begin
        #100000;
        $display("TIMEOUT");
        $finish;
    end

endmodule
