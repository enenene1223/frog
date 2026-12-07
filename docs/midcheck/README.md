# 中检材料入口（Vivado 原生截图版）

打开 [中检材料.pdf](中检材料.pdf) 或 [浏览器版](中检材料.html)。总 PDF 包含九张设计图和 16 条指令的原生 Vivado 波形截图，不再粘贴完整程序。原来的 Word 文件未改动，交付以本次 PDF 为准。

只查看图纸可打开 [数据通路与状态图.pdf](数据通路与状态图.pdf)，共 9 页。各张 SVG 可单独插入报告并放大查看；figures/figure-1.png 至 figure-9.png 为同顺序的高清 PNG。

## 文件

- 01-total-datapath.svg：总数据通路。长距离反馈采用同名端口表示，名称相同即为同一网络。
- 02a 至 02g：寄存器运算、移位、立即数、读存储器、写存储器、分支和跳转的分类通路。
- 03-controller-states.svg：14 状态、访存等待与故障保持规则。
- wave-*.png：从 Vivado 原生窗口截取的波形区域，未重绘信号。
- native/full/：16 张未经裁剪的完整 Vivado 窗口截图。
- native/01-ori.wcfg 等：原生波形配置，加载后可依窗口大小调整缩放。
- native/manifest.json：源文件及截图摘要，用于防止代码变化后误用旧截图。
- 04-instruction-evidence.md：地址、机器码、验证结果与截图对照。
- 05-现场演示与讲解.md、06-游戏程序说明.md：讲解和定位依据。

## 独立程序文件

游戏：../../software/frog.asm、frog.mem、frog.lst。
CPU 指令验证：../../software/cpu_test.asm、cpu_test.mem、cpu_test.lst。
硬件：../../rtl/；仿真：../../sim/；工程入口：../../scripts/create_project.tcl。

## 现场查看

关闭其他工程后，在 Tcl Console 执行（替换为本机仓库路径）：

    source D:/Develop_software/XilinxProjects/frog/scripts/create_project.tcl
    set_property top tb_cpu [get_filesets sim_1]
    launch_simulation
    source D:/Develop_software/XilinxProjects/frog/scripts/waves_cpu.tcl

如果当前仿真波形有修改，先保存波形配置，再 close_sim。截图中的 state/wa 是十六进制，a/b/c/d 对应十进制 10/11/12/13。关注 regwrite=1 的写回区间，而不是只看游标处的瞬时 wd。

需要定位某条指令时：

    source D:/Develop_software/XilinxProjects/frog/scripts/view_cpu_instruction.tcl
    view_cpu_instruction add

替换 add 为其他指令名即可。波形布局和缩放可能随窗口大小变化，可以 Zoom Fit 后局部放大。

游戏演示切换 tb_soc，启动后 source scripts/waves_soc.tcl。具体讲解见 05 文档。

## 更新材料

scripts/build_midcheck.ps1 复验测试、导出 VCD 并生成 HTML。原生截图必须在 Vivado GUI 中重新截取，脚本不会伪造截图。源码变化导致摘要不一致时，生成器会拒绝复用旧截图。更新 HTML 后，需再打印生成 PDF。

本次截图的仿真为 tb_cpu，CPU 测试通过（287 cycles）。实物上板、实现后时序尚未完成。班级、组号和个人贡献需按实际填写。
