// ============================================================
// tb_soc.v — 整机仿真测试平台（成员 A）
// SoC 顶层 + 拨码/按键模拟，完成开发须知 v1 第十二节整机联调第一步：
//   CPU 从 0xFFFC 读拨码并写入 LED 寄存器 0xFF00。
// 测试程序 soc_io.mem：
//   循环读拨码 → 写 LED（拨码直通显示）→ 胜利地址写 0。
// B 的真实外设完成后，用同一平台联调（工程脚本切换 gpio 模块）。
// ============================================================
`timescale 1ns / 1ps

module tb_soc;

    reg clk, reset;
    reg [6:0] sw_stable;        // 模拟消抖后的拨码
    reg center_pressed;        // 模拟消抖后的中键
    wire [13:0] led_codes;
    wire win_flag;

    soc_top # (
        .ROM_INIT("soc_io.mem")
    ) dut (
        .clk(clk),
        .reset(reset),
        .sw_stable(sw_stable),
        .center_pressed(center_pressed),
        .led_codes(led_codes),
        .win_flag(win_flag)
    );

    initial begin
        clk = 0;
        forever #5 clk = ~clk;
    end

    integer errors = 0;

    // 波形（整机联调用；只看关键信号，避免 VCD 过大）
    initial begin
        $dumpfile("tb_soc.vcd");
        $dumpvars(0, tb_soc);
    end

    task check14(input [255:0] name, input [13:0] got, input [13:0] exp);
        if (got !== exp) begin
            $display("FAIL %0s: got=%b exp=%b", name, got, exp);
            errors = errors + 1;
        end else begin
            $display("PASS %0s", name);
        end
    endtask

    task check1(input [255:0] name, input got, input exp);
        if (got !== exp) begin
            $display("FAIL %0s: got=%b exp=%b", name, got, exp);
            errors = errors + 1;
        end else begin
            $display("PASS %0s", name);
        end
    endtask

    initial begin
        sw_stable = 7'b0;
        center_pressed = 0;
        reset = 1;
        #23;
        reset = 0;

        // 场景 1：拨码 0000111 → LED 低 7 位亮，其余灭（直通）
        // CPU 读 0xFFFC（位序与开发须知一致：位0=最左格）
        // LED 编码：七格各两位，最左格 [1:0]，字段 1=亮、0=灭
        // sw 位0=最左格=1 → LED[1:0]=01
        #2000;
        sw_stable = 7'b0000111;   // 左起三格开
        #20000;
        check14("led_passthrough_1", led_codes, 14'b00000000_010101); // 14'h0015

        // 场景 2：全拨码
        sw_stable = 7'b1111111;
        #20000;
        check14("led_passthrough_all", led_codes, 14'h1555);

        // 场景 3：清拨码
        sw_stable = 7'b0000000;
        #20000;
        check14("led_clear", led_codes, 14'h0000);

        // 场景 4：中键不影响 LED（程序忽略中键，仅轮询拨码）
        center_pressed = 1;
        #20000;
        check14("led_center_no_effect", led_codes, 14'h0000);
        check1("win_low", win_flag, 1'b0);
        center_pressed = 0;

        if (errors == 0)
            $display("=== ALL SOC TESTS PASSED ===");
        else
            $display("=== %0d SOC TEST(S) FAILED ===", errors);
        $finish;
    end

    // 超时保护
    initial begin
        #10000000;
        $display("TIMEOUT");
        $finish;
    end

endmodule
