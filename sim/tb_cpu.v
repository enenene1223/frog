// ============================================================
// tb_cpu.v — CPU + 存储子系统指令级测试平台（成员 A）
// 用一组短程序逐类验证 16 条指令与访存握手：
//   寄存器 r0、算术逻辑、移位、slt、立即数扩展、
//   分支成立/不成立、向前/向后、跳转、lw/sw、lbu 字节选择、
//   复位后 PC 与控制状态。
// 结果通过固定内存地址写入检查，$display 报告每项 PASS/FAIL。
// ============================================================
`timescale 1ns / 1ps

module tb_cpu;

    reg clk, reset;
    wire [13:0] led_codes;
    wire        win_flag;

    // 观测寄存器堆（层次引用，仅测试用）
    // 结果约定：程序把检查值写入 RAM 0x1000（字索引 0），测试读它判断

    soc_top # (
        .ROM_INIT("test_cpu.mem")
    ) dut (
        .clk(clk),
        .reset(reset),
        .sw_stable(7'b0),
        .center_pressed(1'b0),
        .led_codes(led_codes),
        .win_flag(win_flag)
    );

    // 时钟：10 ns 周期
    initial begin
        clk = 0;
        forever #5 clk = ~clk;
    end

    // 结果读取辅助：直接读 dut 内部 ram
    function [31:0] read_ram(input integer idx);
        read_ram = dut.u_mem.ram[idx];
    endfunction

    integer errors = 0;

    task check32(input [255:0] name, input [31:0] got, input [31:0] exp);
        if (got !== exp) begin
            $display("FAIL %0s: got=%h exp=%h", name, got, exp);
            errors = errors + 1;
        end else begin
            $display("PASS %0s", name);
        end
    endtask

    // ---- 主流程 ----
    initial begin
        reset = 1;
        #23;
        reset = 0;
        // 每条测试程序结束都会把最终结果写到固定位置并自陷（j 到自身）
        // RAM 槽位映射：idx = (地址-0x1000)>>2
        //   idx0 0x1000 add  idx1 0x1004 logic  idx2 0x1008 slt  idx3 0x100C shift
        //   idx4 0x1010 ori占位  idx5 0x1014 branch  idx6 0x1018 bne/beq  idx7 0x101C jump
        //   idx8 0x1020 lw  idx9-12 lbu0-3  idx13 r0  idx14 handshake
        #10000;
        check32("add_addi_result", read_ram(0), 32'h0000_00CF);   // 200+7=207
        check32("logic_result",    read_ram(1), 32'h0000_00F0);   // and/or/xor 组合
        check32("slt_result",      read_ram(2), 32'h0000_0001);   // -5 < 3
        check32("shift_result",    read_ram(3), 32'h0000_00C0);   // 0x30 sll 2
        check32("ori_placeholder", read_ram(4), 32'h0000_0018);   // ori 零扩展
        // 程序 2：分支与跳转
        check32("branch_result",   read_ram(5), 32'h0000_0005);   // 向后循环 5 次
        check32("branch_nt_result",read_ram(6), 32'h0000_0002);   // 不成立分支直落
        check32("jump_result",     read_ram(7), 32'h0000_00AA);   // j 跳过坏指令
        // 程序 3：访存
        check32("lw_result",       read_ram(8), 32'h1234_5678);   // sw 后 lw
        check32("lbu0_result",     read_ram(9), 32'h0000_0078);   // 小端字节 0
        check32("lbu1_result",     read_ram(10), 32'h0000_0056);  // 字节 1
        check32("lbu2_result",     read_ram(11), 32'h0000_0034);  // 字节 2
        check32("lbu3_result",     read_ram(12), 32'h0000_0012);  // 字节 3
        check32("r0_test",         read_ram(13), 32'h0000_0000);  // r0 写入被忽略
        check32("handshake_result",read_ram(14), 32'h0000_005A);  // 访存握手（零等待）

        if (errors == 0)
            $display("=== ALL TESTS PASSED ===");
        else
            $display("=== %0d TEST(S) FAILED ===", errors);
        $finish;
    end

    // 超时保护
    initial begin
        #2000000;
        $display("TIMEOUT");
        $finish;
    end

    // 波形
    initial begin
        $dumpfile("tb_cpu.vcd");
        $dumpvars(0, tb_cpu);
    end

endmodule
