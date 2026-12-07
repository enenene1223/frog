# 青蛙过河处理器课程设计

在 FPGA 上实现 32 位 MIPS 子集多周期 CPU，执行汇编程序完成七格青蛙过河。已整合成员 A 的控制器和数据通路，以及成员 B 的游戏和交互外设。

## 开始使用\n\n[中检材料包](docs/midcheck/README.md)：结构图、状态图、16 条实际指令波形及现场讲解。\n

1. [开发进度](docs/开发进度.md)：完成状态、待办与中检准备。
2. [整合说明](docs/整合说明.md)：合并修正、文件归属、分支同步。
3. [中检演示说明](docs/中检演示说明.md)：工程打开、仿真、综合结果。
4. [开发须知](docs/开发须知.md)：两人分工和接口约定。

| 目录 | 用途 |
| --- | --- |
| rtl/ | 唯一正式硬件源码，修改源码在这里 |
| sim/ | 正式测试平台，整机入口 tb_soc.v |
| sim/support/ | 原有 GPIO 占位模型，仅保留参考 |
| software/ | 汇编 .asm、生成的机器码 .mem 和编码清单 .lst |
| constraints/ | 实际板卡的管脚与时钟约束，待确认板型 |
| scripts/ | 统一工程创建、汇编、回归与综合入口 |
| docs/ | 开发约定和操作说明 |
| reference/ | 课程参考 CPU、A 原交付说明，不加入正式工程 |
| build/ | 本机 Vivado 工程和生成结果，Git 忽略 |

## 完整工程入口

整合后首次先关闭 Vivado 当前工程，在 Tcl Console 执行：

    source D:/Develop_software/XilinxProjects/frog/scripts/create_project.tcl

换电脑替换仓库路径。脚本更新 build/midcheck_gui/frog_midcheck.xpr，加入新的 CPU 模块与测试。以后可直接打开此 xpr。设计顶层 soc_top，仿真顶层 tb_soc。

build/frog 等早期实验工程保留在本机。完整游戏统一使用上述入口，无需逐个手工 Add Sources，也不要修改 build 内部副本或上传 build。

## 一键验证

在仓库根目录 PowerShell 执行：

    powershell -ExecutionPolicy Bypass -File scripts/run_checks.ps1 -VivadoBin D:/Develop_software/Xilinx/Vivado/2023.2/bin

修改 Vivado 路径以匹配本机安装。运行八组测试，包含两人的指令测试、输入与显示、真实 CPU 完整通关。修改汇编后可添加 -Python <python.exe路径>，统一重建四个程序镜像。

成员 A 使用 dev_A，成员 B 使用 dev_B。git pull 默认同步当前分支上游；接收对方分支需要单独合并，参见整合说明。

当前为逻辑仿真和综合版本，上板仍需确认器件、物理管脚、时钟和显示极性。
