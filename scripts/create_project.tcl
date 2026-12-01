# ============================================================
# create_project.tcl — Vivado 工程创建脚本（成员 A）
#
# 用法（仓库根目录，或任意目录均可）：
#   vivado -mode batch -source scripts/create_project.tcl
#   vivado -mode gui   -source scripts/create_project.tcl   （建好直接开 GUI）
#
# 生成 build/frog_cpu/frog_cpu.xpr，源文件引用仓库内的相对路径。
# 成员 B 的模块完成后，见文件末尾“外设二选一”说明。
# ============================================================

set SCRIPT_DIR  [file normalize [file dirname [info script]]]
set REPO_ROOT   [file normalize [file join $SCRIPT_DIR ..]]
set RTL         [file join $REPO_ROOT rtl]
set SIM         [file join $REPO_ROOT sim]
set SW          [file join $REPO_ROOT software]
set CONSTR      [file join $REPO_ROOT constraints]
set PROJ_DIR    [file join $REPO_ROOT build]

# 目标器件：Basys 3（XC7A35T-1CPG236C）。换板时同步修改 constraints 与 PART。
set PART        xc7a35tcpg236-1
set PROJ_NAME   frog_cpu

# 时钟频率参数（开发须知 v1 第四节第 6 条：统一参数传递）
# 100 MHz = Basys 3 板载时钟；B 据此计算消抖与 PWM 计数
set CLK_FREQ_MHZ 100

create_project $PROJ_NAME [file join $PROJ_DIR $PROJ_NAME] -part $PART -force

# ---- 设计源文件（成员 A）----
add_files -fileset sources_1 [list \
    $RTL/regfile.v \
    $RTL/alu.v \
    $RTL/alucontrol.v \
    $RTL/flop.v \
    $RTL/datapath.v \
    $RTL/controller.v \
    $RTL/cpu.v \
    $RTL/memory.v \
    $RTL/soc_top.v \
]

# ---- 外设二选一（同一工程中模块定义必须唯一）----
# 阶段一（成员 A 单独验证）：使用简化外设 gpio_stub
add_files -fileset sources_1 $RTL/gpio_stub.v
# 阶段二（联调，成员 B 交付后）：
#   注释掉上面一行，启用下面这段
# add_files -fileset sources_1 [list \
#     $RTL/input_filter.v \
#     $RTL/gpio.v \
#     $RTL/led_driver.v \
#     $RTL/seg_driver.v \
# ]

# ---- 综合顶层 ----
set_property top soc_top [get_filesets sources_1]

# ---- 仿真源文件 ----
add_files -fileset sim_1 [list \
    $SIM/tb_cpu.v \
    $SIM/tb_memory.v \
    $SIM/tb_soc.v \
]

# 默认仿真顶层用 tb_cpu（约 10 us 结束，最快给出结论）。
# 其余两个在 GUI 的 Simulation Settings 里改顶层即可。
set_property top tb_cpu [get_filesets sim_1]

# ---- 初始化文件依赖（开发须知 v1 第十节）----
# 把镜像加入工程，便于在 GUI 中看到并追踪路径。
add_files -fileset sim_1 [list \
    $SIM/test_cpu.mem \
    $SIM/soc_io.mem \
]
set_property file_type {Memory Initialization Files} \
    [get_files -quiet [list $SIM/test_cpu.mem $SIM/soc_io.mem]]

# ---- 约束 ----
if {[file exists [file join $CONSTR basys3.xdc]]} {
    add_files -fileset constrs_1 [file join $CONSTR basys3.xdc]
} else {
    puts "NOTE: constraints/basys3.xdc 不存在（领板后由成员 B 补充）。"
    puts "      在此之前可只跑行为仿真，不做综合下载。"
}

update_compile_order -fileset sources_1
update_compile_order -fileset sim_1

puts "============================================================"
puts "工程创建完成：build/$PROJ_NAME/$PROJ_NAME.xpr"
puts "综合顶层   : soc_top"
puts "仿真顶层   : tb_cpu（可改为 tb_memory / tb_soc）"
puts "目标器件   : $PART"
puts "时钟参数   : ${CLK_FREQ_MHZ} MHz（外设计数基准）"
puts "============================================================"
