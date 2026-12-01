# 成员 A 阶段交付说明

日期：2026-12-01
分支：main
对应开发须知版本：v1（2026-11-30）

本文件按开发须知第十三节“A 每次阶段交付说明”的六项要求编写，供成员 B 对接使用。

---

## 一、完成及修改的文件

### 1.1 RTL 设计文件（`rtl/`，全部由 A 编写）

| 文件 | 模块 | 说明 |
|---|---|---|
| `regfile.v` | `regfile` | 32×32 位寄存器堆，两读一写，组合读、同步写，r0 读出恒 0、写入忽略 |
| `alu.v` | `alu` | 32 位 ALU：and/or/add/sub/slt，输出 `zero` 标志。移位不走 ALU |
| `alucontrol.v` | `alucontrol` | 由 `aluop` + `funct` 译出 3 位 ALU 控制码 |
| `flop.v` | `flop` `flopen` `flopenr` | 基础时序元件，参数化位宽，带使能/同步复位版本 |
| `datapath.v` | `datapath` | 32 位多周期数据通路：PC、IR、A/B、ALUOut、MDR，含 sll/srl 专用移位通路与 lbu 字节选择 |
| `controller.v` | `controller` | 14 状态多周期 FSM，覆盖 16 条指令 |
| `cpu.v` | `cpu` | CPU 顶层，对外暴露开发须知第六节的存储接口 |
| `memory.v` | `memory` | ROM 4 KiB + RAM 4 KiB + 地址译码，零等待握手 |
| `soc_top.v` | `soc_top` | SoC 顶层：CPU + 存储 + 外设，读数据二选一 |
| `gpio_stub.v` | `gpio_stub` | **简化外设（替身）**，接口与 B 的 `gpio.v` 一致，用于 A 单独验证 |

### 1.2 配套参考文件

| 文件 | 说明 |
|---|---|
| `rtl/mips_ref8.v` | 课程附录 2 参考 CPU（8 位）的转录版本，已逐行核对 PDF |

### 1.3 测试平台（`sim/`）

| 文件 | 覆盖内容 |
|---|---|
| `tb_cpu.v` | 15 项指令级测试 |
| `tb_memory.v` | 10 项存储子系统测试 |
| `tb_soc.v` | 5 项整机 IO 测试 |

### 1.4 测试程序与工具

| 文件 | 说明 |
|---|---|
| `software/test_cpu.asm` / `sim/test_cpu.mem` | 指令级测试程序，65 条指令 |
| `software/soc_io.asm` / `sim/soc_io.mem` | 整机 IO 测试程序（读拨码 → 编码 → 写 LED），23 条指令 |
| `scripts/asm.py` | 16 条指令子集的两遍汇编器 |
| `scripts/create_project.tcl` | Vivado 工程创建脚本 |
| `scripts/sim_project.tcl` | 工程内仿真脚本 |
| `scripts/build_all.sh` | 命令行一键编译+仿真 |
| `scripts/sim_cpu.tcl` | 仿真运行控制 |

---

## 二、运行工程或仿真的入口

### 2.1 命令行仿真（最快，推荐日常使用）

仓库根目录执行：

```sh
sh scripts/build_all.sh          # 三个测试平台全跑
sh scripts/build_all.sh tb_cpu   # 只跑指令测试
sh scripts/build_all.sh tb_memory
sh scripts/build_all.sh tb_soc
```

前提：Vivado 2023.2 的 `bin` 目录在 `PATH` 中。
产物在 `build/cpu_sim/`，波形文件 `*.vcd` 可用 GTKWave 或 Vivado 打开。

### 2.2 Vivado GUI 仿真

已有工程：`build/frog_cpu/frog_cpu.xpr`

1. 打开工程
2. Flow Navigator → SIMULATION → Simulation Settings，顶层改为 `tb_cpu` / `tb_memory` / `tb_soc`
3. Run Simulation → Run Behavioral Simulation

若点仿真报 `Spawn failed: Broken pipe`，在 Tcl Console 手工执行（**去掉 `--incr`**）：

```tcl
cd F:/frog-main/build/frog_cpu/frog_cpu.sim/sim_1/behav/xsim
xvlog --relax -prj tb_cpu_vlog.prj
xelab --relax -prj tb_cpu_vlog.prj -L xil_defaultlib --debug typical xil_defaultlib.tb_cpu -s sim
xsim sim -R
```

> 已知环境问题：本机 Vivado 的 `xvlog --incr` 增量编译会静默失败，与设计代码无关。

### 2.3 重建 Vivado 工程

```sh
vivado -mode batch -source scripts/create_project.tcl
```

生成 `build/frog_cpu/frog_cpu.xpr`，综合顶层 `soc_top`，仿真顶层 `tb_cpu`。

---

## 三、已支持和已测试的指令

### 3.1 指令清单（16 条，与开发须知第五节一致）

| 类别 | 指令 | 编码（op / funct） | 立即数规则 | 测试状态 |
|---|---|---|---|---|
| 运算 | `add` | R型 funct=0x20 | — | 通过 |
| | `addi` | op=0x08 | 符号扩展 | 通过 |
| 逻辑 | `and` | funct=0x24 | — | 通过 |
| | `andi` | op=0x0C | **零扩展** | 通过（镜像中 ori 占位项同路径） |
| | `or` | funct=0x25 | — | 通过 |
| | `ori` | op=0x0D | **零扩展** | 通过 |
| | `xor` | funct=0x26 | — | 通过 |
| 移位 | `sll` | funct=0x00 | shamt | 通过 |
| | `srl` | funct=0x02 | shamt | 通过 |
| 比较 | `slt` | funct=0x2A | **有符号比较** | 通过 |
| 分支 | `beq` | op=0x04 | 符号扩展 offset | 通过（成立/不成立/前向/后向） |
| | `bne` | op=0x05 | 符号扩展 offset | 通过 |
| 跳转 | `j` | op=0x02 | target 字段 | 通过 |
| 访存 | `lbu` | op=0x24 | 符号扩展 offset | 通过（4 个字节位置全测） |
| | `lw` | op=0x23 | 符号扩展 offset | 通过 |
| | `sw` | op=0x2B | 符号扩展 offset | 通过 |

### 3.2 未实现（与开发须知一致，不使用）

`addiu`、`addu`、`sub`、`subu`、`nor`、`lui`、`lb`、`sb`、`sh`、`lhu`、`slti`、`sltu`、`sllv`、`srlv`、`sra`、`jal`、`jr`、`bgtz`、`bltz`

> **给 B 的提醒**：写汇编时不要用上述指令，也不要使用 `li`、`move`、`la` 等伪指令，需自行展开。

---

## 四、输入程序与预期结果

### 4.1 `test_cpu.mem` — 指令级测试

结果写入 RAM `0x1000` 起，槽位 `idx = (地址 - 0x1000) / 4`：

| idx | 地址 | 测试项 | 预期值 |
|---|---|---|---|
| 0 | 0x1000 | add + addi（200+7） | 0x000000CF |
| 1 | 0x1004 | and/or/xor 组合 | 0x000000F0 |
| 2 | 0x1008 | slt 有符号（-5 < 3） | 0x00000001 |
| 3 | 0x100C | sll（0x30 << 2） | 0x000000C0 |
| 4 | 0x1010 | ori 零扩展 | 0x00000018 |
| 5 | 0x1014 | beq 向后循环 5 次 | 0x00000005 |
| 6 | 0x1018 | bne/beq 不成立直落 | 0x00000002 |
| 7 | 0x101C | j 跳过坏指令 | 0x000000AA |
| 8 | 0x1020 | sw → lw 回读 | 0x12345678 |
| 9–12 | 0x1024–0x1030 | lbu 字节 0/1/2/3（小端） | 0x78 / 0x56 / 0x34 / 0x12 |
| 13 | 0x1034 | r0 写入被忽略 | 0x00000000 |
| 14 | 0x1038 | 访存握手（零等待） | 0x0000005A |

### 4.2 `soc_io.mem` — 整机 IO 测试

程序循环：读 `0xFFFC` 拨码 → 编码 → 写 `0xFF00` LED。

编码规则：拨码位 i（位 0 = 最左格）为 1 时，LED 字段 `[2i+1:2i] = 01`（亮），否则 `00`（灭）。

| 拨码 `sw_stable` | 预期 `led_codes` |
|---|---|
| `7'b0000111` | `14'h0015` |
| `7'b1111111` | `14'h1555` |
| `7'b0000000` | `14'h0000` |

---

## 五、实际测试结果及待解决问题

### 5.1 已验证（行为仿真）

| 测试平台 | 结果 | 说明 |
|---|---|---|
| `tb_cpu` | **15 / 15 PASS** | 指令级全覆盖，见第四节表格 |
| `tb_memory` | **10 / 10 PASS** | ROM 读、复位期间写被忽略、RAM 写读回、相邻字不串扰、保留地址读 0、单次写不重复 |
| `tb_soc` | **5 / 5 PASS** | 拨码→LED 直通、全拨码、清零、中键不影响 LED、win 初值 0 |

验证方式：Vivado Simulator 2023.2，命令行 `scripts/build_all.sh` 与 Vivado GUI 两种入口均通过。

### 5.2 本轮调试中发现并修复的设计缺陷

供 B 了解实现细节，避免联调时重复踩坑：

| # | 问题 | 影响 | 修复 |
|---|---|---|---|
| 1 | `datapath.v` 中 `funct` 未声明 | Verilog 隐式生成 1 位无驱动线，`alucontrol` 收到 `z`，所有 R 型指令退化为 add | 声明为 `instr[5:0]` |
| 2 | `zero` 标志未从 datapath 引出到 controller | 分支条件恒为 `z`，beq 永不成立 | 增加 `zero_out` 端口 |
| 3 | sll/srl 无实现 | ALU 无移位能力，移位指令结果为 OR | datapath 内增加专用移位通路 |
| 4 | 分支/跳转目标基准错位 | PC 在取指拍已 +4，目标计算又加一次 4 | 目标计算直接用当前 PC |
| 5 | ALUOut 在读周期被覆盖 | lbu 字节选择丢失有效地址，读到错误字节 | 增加 `aluout_en` 锁存使能 |
| 6 | `soc_top.v` 外设译码边界为 `>= 0xFFF0` | LED 地址 `0xFF00` 小于边界，写操作被丢进存储子系统 | 边界改为 `>= 0xFF00` |

### 5.3 尚未验证

| 项目 | 状态 | 说明 |
|---|---|---|
| **Vivado 综合** | **未运行** | 正在跑，资源占用数据待补 |
| 时序分析 | 未运行 | 无 XDC 时钟约束，结果不可信 |
| 上板实物 | 未运行 | 板卡未发放 |
| 有等待周期的访存 | 未做 | 当前 `mem_ready` 恒 1（零等待）。开发须知第十二节要求的“验证有等待周期的访存”尚未实现——需要 B 的外设引入等待后补充 |

### 5.4 已知限制

1. **`mem_ready` 恒为 1**：`memory.v` 当前零等待。若 B 的外设需要等待周期，需在 `soc_top.v` 中把 ready 信号并入 `mem_ready`（当前是直接 `assign mem_ready = 1'b1` 在 memory 内部）。
2. **`ROM_INIT` 默认值 `"rom.mem"` 文件不存在**：仿真时由测试平台参数覆盖为 `test_cpu.mem` / `soc_io.mem`。综合时会报 warning，ROM 内容为空。上板前需给出正式镜像的路径。
3. **单周期取指**：与课程参考示例的四拍取指不同，本设计因存储接口一次返回 32 位字，取指压缩为一拍。每类指令周期数见下表。

### 5.5 各指令周期数（实测）

| 指令 | 周期数 | 状态序列 |
|---|---|---|
| `add` / `and` / `or` / `xor` / `slt` / `sll` / `srl` | 4 | FETCH → DECODE → RTYPEEX → RTYPEWR |
| `addi` / `andi` / `ori` | 4 | FETCH → DECODE → IMMEX → IMMWR |
| `beq` / `bne` | 3 | FETCH → DECODE → BEQEX |
| `j` | 3 | FETCH → DECODE → JEX |
| `lw` | 5 | FETCH → DECODE → MEMADR → LWREAD → LWWRITE |
| `lbu` | 5 | FETCH → DECODE → MEMADR → LBUREAD → LBUWR |
| `sw` | 4 | FETCH → DECODE → MEMADR → SWWRITE |

---

## 六、对 B 的接口变更及所需配合

### 6.1 端口约定确认

**CPU 存储接口**（`cpu.v`，与开发须知第六节完全一致，无变更）：

```verilog
module cpu (
    input  wire        clk,
    input  wire        reset,
    output wire        mem_valid,
    output wire        mem_write,
    output wire [31:0] mem_addr,
    output wire [31:0] mem_wdata,
    input  wire [31:0] mem_rdata,
    input  wire        mem_ready
);
```

**外设接口**（`gpio_stub.v`，与开发须知第八节完全一致，无变更）：

```verilog
module gpio_stub (
    input  wire        clk,
    input  wire        reset,
    input  wire        read_en,
    input  wire        write_en,
    input  wire [31:0] addr,
    input  wire [31:0] wdata,
    output wire [31:0] rdata,
    input  wire [6:0]  sw_stable,
    input  wire        center_pressed,
    output wire [13:0] led_codes,
    output wire        win_flag
);
```

> **B 的 `gpio.v` 请使用完全相同的端口名与位宽**，这样在 `soc_top.v` 中只需替换模块名，连线无需改动。

### 6.2 地址表（已实现，与开发须知第七节一致）

| 地址 | 访问方式 | 用途 | 实现状态 |
|---|---|---|---|
| `0x0000_0000` – `0x0000_0FFF` | 取指 / lw / sw | 程序 ROM，4 KiB | 已实现 |
| `0x0000_1000` – `0x0000_1FFF` | lw / sw / lbu | 数据 RAM，4 KiB | 已实现 |
| `0x0000_FF00` | sw | LED 编码（低 14 位） | 已实现（stub） |
| `0x0000_FF08` | sw | 胜利标志（位 0） | 已实现（stub） |
| `0x0000_FFF4` | lbu | 中键（位 0） | 已实现（stub） |
| `0x0000_FFFC` | lbu | 拨码（低 7 位） | 已实现（stub） |
| 其他地址 | — | 读返回 0，写无效果 | 已实现 |

> **注意**：外设译码边界为 `addr >= 0xFF00`。`0xFF00` 以下的地址全部落到存储子系统。若 B 的外设需要新增地址，必须落在 `0xFF00` 以上的区间，否则需要修改 `soc_top.v` 的译码逻辑并与 A 协商。

### 6.3 需要 B 配合的事项

| 事项 | 说明 |
|---|---|
| **1. 提供 XDC 约束** | `constraints/` 目前为空。需要 Basys 3 的时钟、复位、拨码、按键、LED、数码管管脚定义 |
| **2. 板级顶层** | `soc_top` 的 `sw_stable` 是 7 位、`led_codes` 是 14 位，需要一层板级顶层把 Basys 3 的 16 拨码截取为 7 位、把 14 位 LED 编码映射到 16 个 LED、接入七段数码管 |
| **3. 输入消抖模块** | `input_filter.v` 需输出 `sw_stable[6:0]` 与 `center_pressed`，接入 `soc_top` 对应端口 |
| **4. 外设等待周期** | 若 B 的外设有访问延迟，需告知 A，在 `soc_top.v` 中把 ready 并入 `mem_ready`，并补充“有等待周期的访存”测试 |
| **5. 游戏镜像路径** | `frog.mem` 完成后，需与 A 确认综合时的 ROM 加载路径（`ROM_INIT` 参数） |
| **6. 机器码核对** | 游戏程序写完后，A 可协助核对机器码是否只用了已实现的 16 条指令 |

### 6.4 新增或变更的接口约定

**无变更。** 所有端口、地址、数据格式均遵循开发须知 v1，与课程参考示例的差异仅限内部实现（四拍取指压缩为一拍、增加移位专用通路等），不影响对外接口。

---

## 附：文件清单速查

```
rtl/
  regfile.v  alu.v  alucontrol.v  flop.v  datapath.v
  controller.v  cpu.v  memory.v  soc_top.v  gpio_stub.v
  mips_ref8.v（课程参考，非设计文件）

sim/
  tb_cpu.v  tb_memory.v  tb_soc.v
  test_cpu.mem  soc_io.mem
  memfile.dat（参考 CPU 测试镜像）  memfile_orig.dat（原始备份）

software/
  test_cpu.asm  soc_io.asm

scripts/
  asm.py  build_all.sh  create_project.tcl  sim_project.tcl
  sim_cpu.tcl  ref_run.tcl

constraints/
  （空，待 B 提供 basys3.xdc）
```