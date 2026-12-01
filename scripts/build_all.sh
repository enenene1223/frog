#!/bin/sh
# ============================================================
# build_all.sh — 命令行一键编译+仿真（成员 A）
# 前提：Vivado 2023.2 的 bin 目录在 PATH 中（xvlog/xelab/xsim）。
# 用法：sh scripts/build_all.sh [tb_cpu|tb_memory|tb_soc|all]
# 产物在 build/cpu_sim 下，波形 tb_cpu.vcd 可用 GTKWave 查看。
# ============================================================
set -e
cd "$(dirname "$0")/../build/cpu_sim" 2>/dev/null || { mkdir -p "$(dirname "$0")/../build/cpu_sim"; cd "$(dirname "$0")/../build/cpu_sim"; }

RTL_DIR=../../rtl
SIM_DIR=../../sim

case "$1" in
  tb_cpu|tb_memory|tb_soc|all) TARGET="$1" ;;
  *) TARGET=all ;;
esac

cp $SIM_DIR/*.mem . 2>/dev/null || true

run_one() {
  TB=$1
  echo "=== [$TB] 编译 ==="
  xvlog $RTL_DIR/regfile.v $RTL_DIR/alu.v $RTL_DIR/alucontrol.v $RTL_DIR/flop.v \
        $RTL_DIR/datapath.v $RTL_DIR/controller.v $RTL_DIR/cpu.v \
        $RTL_DIR/memory.v $RTL_DIR/gpio_stub.v $RTL_DIR/soc_top.v \
        $SIM_DIR/$TB.v > /dev/null
  xelab work.$TB -s snap_$TB > /dev/null
  echo "=== [$TB] 运行 ==="
  xsim snap_$TB -R | grep -E "PASS|FAIL|===|TIMEOUT"
}

if [ "$TARGET" = "tb_cpu" ] || [ "$TARGET" = "all" ]; then run_one tb_cpu; fi
if [ "$TARGET" = "tb_memory" ] || [ "$TARGET" = "all" ]; then run_one tb_memory; fi
if [ "$TARGET" = "tb_soc" ] || [ "$TARGET" = "all" ]; then run_one tb_soc; fi
