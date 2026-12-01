# ============================================================
# sim_cpu.tcl — 指令级仿真入口（成员 A）
# 用法（命令行，无 GUI）：
#   cd build/cpu_sim
#   xvlog ../../rtl/*.v ../../sim/tb_cpu.v    （或按 create_project.tcl 文件清单）
#   xelab work.tb_cpu -s tbcpu
#   xsim tbcpu -R
# GUI 方式：用 create_project.tcl 建工程后在 sim_1 中选择 tb_cpu 运行。
# ============================================================

# 仿真运行时长上限（防挂死）
run 10 us
$finish
