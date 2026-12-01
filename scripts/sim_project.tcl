# ============================================================
# sim_project.tcl — 在 Vivado 工程内跑行为仿真（成员 A）
# 用法：
#   vivado -mode batch -source scripts/sim_project.tcl
# 可选参数：-tclargs tb_memory   （默认 tb_cpu）
# 用于验证工程内的 ROM 镜像路径与文件依赖是否正确。
# ============================================================

set SCRIPT_DIR [file normalize [file dirname [info script]]]
set REPO_ROOT  [file normalize [file join $SCRIPT_DIR ..]]
set XPR        [file join $REPO_ROOT build frog_cpu frog_cpu.xpr]

set TB tb_cpu
if {[llength $argv] > 0} {
    set TB [lindex $argv 0]
}

open_project $XPR
set_property top $TB [get_filesets sim_1]
update_compile_order -fileset sim_1

launch_simulation
run all
close_sim

puts "============================================================"
puts "工程内仿真完成：$TB"
puts "============================================================"
