# 16 条指令验证对照

实际 CPU 仿真：2026-12-06，PASS，287 cycles，2905 ns。波形图为 Vivado 2023.2 原生 GUI 截图，仅裁去窗口外围。完整窗口截图保留在 native/full/。所有表内写回/存储/跳转结果已由生成脚本断言核对。

| 指令 | 指令地址 | 机器码 | 测试语句 | 已核对结果 | 波形 |
| --- | --- | --- | --- | --- | --- |
| ori | 00000000 | 34101000 | ori $s0, $zero, 0x1000 | R16 ← 0x00001000 | [原生截图](wave-01-ori.png) |
| addi | 00000004 | 2008FFFF | addi $t0, $zero, -1 | R8 ← 0xFFFFFFFF | [原生截图](wave-02-addi.png) |
| add | 0000000C | 01095020 | add $t2, $t0, $t1 | R10 ← 0x00000006 | [原生截图](wave-03-add.png) |
| and | 00000018 | 01095024 | and $t2, $t0, $t1 | R10 ← 0x00000007 | [原生截图](wave-04-and.png) |
| or | 00000024 | 01695025 | or $t2, $t3, $t1 | R10 ← 0x0000FF07 | [原生截图](wave-05-or.png) |
| xor | 00000030 | 014C5026 | xor $t2, $t2, $t4 | R10 ← 0x00000000 | [原生截图](wave-06-xor.png) |
| andi | 00000038 | 310A8000 | andi $t2, $t0, 0x8000 | R10 ← 0x00008000 | [原生截图](wave-07-andi.png) |
| sll | 00000044 | 00095100 | sll $t2, $t1, 4 | R10 ← 0x00000070 | [原生截图](wave-08-sll.png) |
| srl | 00000050 | 000857C2 | srl $t2, $t0, 31 | R10 ← 0x00000001 | [原生截图](wave-09-srl.png) |
| slt | 00000064 | 01AE502A | slt $t2, $t5, $t6 | R10 ← 0x00000001 | [原生截图](wave-10-slt.png) |
| bne | 00000084 | 1540FFFE | bne $t2, $zero, backward | 下一 PC = 0x00000080 | [原生截图](wave-11-bne.png) |
| beq | 00000088 | 11400001 | beq $t2, $zero, forward | 下一 PC = 0x00000090 | [原生截图](wave-12-beq.png) |
| j | 00000094 | 08000027 | j memory_test | 下一 PC = 0x0000009C | [原生截图](wave-13-j.png) |
| sw | 000000A8 | AE080004 | sw $t0, 4($s0) | MEM[0x1004] ← 0x89ABCDEF | [原生截图](wave-14-sw.png) |
| lw | 000000AC | 8E090004 | lw $t1, 4($s0) | R9 ← 0x89ABCDEF | [原生截图](wave-15-lw.png) |
| lbu | 000000B4 | 92090004 | lbu $t1, 4($s0) | R9 ← 0x000000EF | [原生截图](wave-16-lbu.png) |

完整测试还覆盖分支不成立、负偏移、SLT 正负边界、lbu 四个字节、零寄存器和等待握手，见 software/cpu_test.asm。

PC 在取指完成时已加 4；图标题的指令地址由译码阶段 PC-4 得到。波形中 PC、IR 不应机械地认为始终属于同一地址。state 0/1 是取指/译码，9/11/4/6 分别为 R 型/立即数/lw/lbu 写回。
