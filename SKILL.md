---
name: octave-algosim-hub
display_name: "MATLAB/Octave 仿真与算法助手（完整版）"
display_name_en: "MATLAB/Octave Simulation & Algorithm Assistant (Full Version)"
description: "MATLAB/Octave 算法与仿真方法库, 关键词路由到正确方法并给出可运行代码。覆盖 26 个方法族: 蒙特卡洛仿真/离散事件仿真/多智能体仿真/代理模型仿真/数字孪生仿真/似然面仿真/多模型叠加混合仿真、数据拟合/参数估计/插值、图论算法(最短路/网络流/二分图匹配)、线性规划/整数规划/多元规划/二次规划、动态规划/回溯搜索/分治算法/分支定界、智能优化(遗传算法/粒子群/模拟退火/蚁群/NSGA-II/网格搜索/穷举法)、神经网络算法、在线自适应学习(LMS/RLS/卡尔曼/粒子滤波)、数值分析算法、图像处理算法。This skill should be used when the user mentions any of these keywords or needs MATLAB/Octave code for optimization, simulation, likelihood surface, hybrid co-simulation, graph algorithms, fitting, estimation, interpolation, or numerical analysis."
description_zh: "MATLAB/Octave 算法与仿真完整版：26 个方法族关键词路由 + 28 个实测算法与工具脚本 + 14 份方法参考 + 28 个贴数据即用的示例 + 24 个论文复现脚本，含蒙特卡洛/离散事件/多智能体/代理模型/数字孪生/似然面/多模型叠加混合仿真、数据拟合与参数估计、数学规划、动态规划、神经网络、卡尔曼滤波、信号处理（FFT/滤波/包络谱）、图像处理，25 篇公开论文案例实测验证。"
description_en: "Full edition: keyword routing across 26 method families with 23 tested algorithm implementations, 14 method references, 15 runnable examples and 24 paper-based reproductions - covering Monte Carlo, discrete-event, multi-agent, surrogate, digital-twin, likelihood-surface and hybrid multi-model co-simulation, curve fitting, parameter estimation, mathematical programming, dynamic programming, neural networks, Kalman filtering and image processing, validated against 25 published paper cases."
version: "0.5.0"
author: "why"
agent_created: "true"
examples_zh:
  - 用蒙特卡洛仿真评估这个三单元串联系统的可靠度
  - 8 个维修任务分配给 4 个班组，用匈牙利算法求总工时最优
  - 这段轴承振动数据做包络谱故障诊断
examples_en:
  - Assess the reliability of this series system with Monte Carlo simulation
  - Assign 8 maintenance tasks to 4 crews optimally with the Hungarian algorithm
  - Run envelope-spectrum fault diagnosis on this bearing vibration data

---

# MATLAB/Octave 算法与仿真方法库（AggoSim Hub）

## 目的

用户提到任意算法/仿真关键词时，**路由到正确的方法族**，给出：方法选择建议 + 可运行 `.m` 实现 + 验证方式。公开包能做的用公开包，没有的用本库自写实现（`scripts/`，均已实测）。

## 入口判断：用户带的是「关键词」还是「数据」

| 用户情况 | 走哪条路 |
|---|---|
| **手里已经有数据**（一串观测点、一张成本矩阵、一组采样序列） | 直接查 `references/demo-index.md`，按"你的数据长什么样"对号入座；不要先追问他想用什么算法 |
| **只有关键词**（"帮我做个蒙特卡洛"） | 走下面的第 0 步路由表 |
| **两者都有** | 先看模板库有没有现成的，有就改参数；没有才从路由表起手 |

### 用模板库（贴数据即用）

模板是单文件，只有一处需要动：`%% ---- 1. YOUR DATA ----` 与 `%% ---- 2. DO NOT EDIT BELOW ----` 之间。数据少直接改数字，数据多改用注释里的 `dlmread` 读 CSV。

```bash
octave-cli --no-gui -q examples/<demo>.m > my_out.txt
python python/pf_check.py my_out.txt --ref expected/<demo>.out.txt
python python/pf_check.py --data 你的数据.csv --demo <demo>
```

`python/pf_check.py` 是**结果裁判**：解析输出里的 `[KV]` 段，与 `expected/` 基准逐项比对，输出偏差表。它只比对、不另算，所以不会出现第二套真值。`--data` 模式在跑之前体检数据（列数不齐、空值、负权、常数列等）。

每个模板的终端输出都有 `[CHECK] n/m PASS` 段——这是给你的自检结论，FAIL 通常指数据或参数有问题，提示里写了怎么改。可用模板清单见 `references/demo-index.md`。

## 第 0 步：关键词路由表

**查表规则**：按用户关键词找到行 → 读「方法/工具」列确定路线 → 跳对应参考文档写代码。多关键词组合时（如「蒙特卡洛 + 参数估计」）分别路由后组合。

### 仿真类

| 关键词 | 方法/工具 | 参考 | 自写脚本 |
|---|---|---|---|
| 蒙特卡洛仿真 | 随机采样 + 大数定律, 核心 `rand`/`randn` + statistics 包 | `sim-mc-discrete.md` | — |
| 离散事件仿真 | 事件推进法(到达/离开时刻递推), 自写 | `sim-mc-discrete.md` | —（模式见 examples 排队样例） |
| 多智能体仿真 | Boids/一致性/博弈, 自写 | `sim-mc-discrete.md` | `mas_boids.m` |
| 代理模型仿真 | Kriging(`stk_model`)/RBF 插值近似昂贵模型 | `sim-advanced.md` | `rbf_surrogate.m` |
| 数字孪生仿真 | 物理模型 + 状态估计在线同化(Kalman/粒子滤波) | `sim-advanced.md` | `kalman_demo.m` |
| 常微分方程数值解 | 定步长 RK4 + 收敛阶实测, 自写（不依赖 `ode45`） | `numerics.md` | `rk4_integrate.m` |
| 结构动力学/振动响应 | Newmark-beta 逐步积分(无条件稳定), 自写 | `sim-advanced.md` | `newmark_sdof.m` |
| 似然面仿真 | 网格似然面+峰识别+形态诊断+剖面可辨识性, 自写 | `likelihood-surface.md` | `lik_surface.m`, `lik_profile.m`, `lik_shapes.m` |
| 多模型叠加/混合仿真 | 多范式块+耦合矩阵+代数环不动点, 自写 | `likelihood-surface.md` | `hybrid_stack.m` |

### 优化类

| 关键词 | 方法/工具 | 参考 | 自写脚本 |
|---|---|---|---|
| 线性规划 (LP) | `glpk`(核心函数, 含灵敏度) | `optim-mathematical.md` | — |
| 整数规划 (IP/MIP) | `glpk`(设整型变量) | `optim-mathematical.md` | — |
| 二次规划 (QP) | `qp`(核心函数) | `optim-mathematical.md` | — |
| 多元规划 | 多变量: LP/QP/`fmincon` 均支持多维; 多目标: 见下行 | `optim-mathematical.md` | — |
| 多目标优化 | NSGA-II(快速非支配排序+拥挤度) | `optim-intelligent.md` | `nsga2.m` |
| 遗传算法 (GA) | `ga` 包(已实测) | `optim-intelligent.md` | — |
| 粒子群优化 (PSO) | 自写(标准 PSO + 惯性权重) | `optim-intelligent.md` | `pso.m` |
| 模拟退火 (SA) | 自写(Metropolis 准则) | `optim-intelligent.md` | `simulated_annealing.m` |
| 蚁群算法 (ACO) | 自写(TSP 版) | `optim-intelligent.md` | —（参考文档含完整实现） |
| 网格算法/网格搜索 | `meshgrid`+`ndgrid` 网格枚举寻优 | `optim-intelligent.md` | — |
| 穷举法 | `ndgrid` 全组合枚举 | `optim-intelligent.md` | — |

### 算法类

| 关键词 | 方法/工具 | 参考 | 自写脚本 |
|---|---|---|---|
| 最短路 | Dijkstra(非负权)/Floyd(多源)/Bellman-Ford(负权) | `graph-algorithms.md` | `dijkstra.m` |
| 网络流 | 最大流(BFS 增广路径) | `graph-algorithms.md` | `maxflow.m` |
| 二分图匹配 | 匈牙利算法(指派问题) | `graph-algorithms.md` | `hungarian.m` |
| 动态规划 (DP) | 阶段-状态-决策递推(0-1 背包/最短路/资源分配) | `algo-combinatorial.md` | `dp_knapsack.m` |
| 回溯搜索 | 约束树搜索(N 皇后/子集和/排列) | `algo-combinatorial.md` | `backtracking_nqueens.m` |
| 分治算法 | 递归拆解-合并(归并/快速/最近点对) | `algo-combinatorial.md` | — |
| 分支定界 | 界剪枝的完整搜索(整数规划可结合 glpk) | `algo-combinatorial.md` | — |

### 学习与估计类

| 关键词 | 方法/工具 | 参考 | 自写脚本 |
|---|---|---|---|
| 神经网络算法 | BP 网络(自写, 含动量项) | `learning-adaptive.md` | `bp_nn.m` |
| 自我学习/在线学习/自适应 | LMS/RLS 在线更新(自写), 卡尔曼/粒子滤波状态估计 | `learning-adaptive.md` | `lms_filter.m`, `rls_filter.m` |
| 数据拟合 | `polyfit`(线性)/`leasqr`+`lsqnonlin`(非线性, optim 包) | `fitting-estimation.md` | — |
| 参数估计 | 最小二乘/极大似然(`mle`)/`regress`/`ridge` | `fitting-estimation.md` | — |
| 插值 | `interp1/2/3`/`spline`/`csape`(样条) | `fitting-estimation.md` | — |

### 计算类

| 关键词 | 方法/工具 | 参考 |
|---|---|---|
| 数值分析算法 | 求根 `fzero/roots/fsolve`、积分 `quad/quadgk`、ODE `ode45/ode15s`、线性代数 `eig/svd/qr/lu/chol` | `numerics.md` |
| 图像处理算法 | image 包: `imread/edge/imfilter/imresize/imhist/bwlabel/graythresh` | `image-processing.md` |
| 信号处理/控制系统/通信/电气 | 走专用映射文档 | `signal-toolbox-map.md`, `control-toolbox-map.md` |
| 滤波/频谱/包络（**没装工具箱**） | Butterworth 设计(双线性变换)、零相位滤波、Hilbert 包络、峰值检测，全部自写：`butter_design.m` `filtfilt0.m` `hilbert_env.m` `find_peaks_simple.m`，不依赖 signal 包 | `signal-toolbox-map.md` |

### 统计与工程计算类

| 关键词 | 方法/工具 | 参考 | 贴数据即用 |
|---|---|---|---|
| 似然面/点估计/置信区间 | 网格似然面 + 峰处 Hessian 反演协方差 + 曲率比形态诊断 | `likelihood-surface.md` | `demo_stat_lik_surface.m` |
| 参数可不可辨识/剖面似然 | 逐点钉住参数重拟合，D=2Δℓ 与 χ²₁ 阈值（3.841）比 | `likelihood-surface.md` | `demo_stat_profile.m` |
| 假设检验/显著性/p 值 | 似然比统计量 + Wilks 定理；阈值必须用加倍尺度 3.841 | `likelihood-surface.md` | `demo_stat_wilks.m` |
| 排队/服务台/利用率/等待时间 | M/M/1 解析式 + 离散事件仿真，多次重复报标准误 | `sim-mc-discrete.md` | `demo_misc_queue.m` |
| 误码率/链路预算/调制对比 | BPSK/QPSK 蒙特卡洛 + 手写 Q 函数，按 3σ 统计带判合格 | `signal-toolbox-map.md` | `demo_misc_ber.m` |

## 第 1 步：环境准备（含无环境时的降级交付）

**先探测，再决定交付方式**。这一层做错，后面全是白工。

⚠️ **顺序不能颠倒：先用纯 shell 探测，不要先用 `.m` 脚本。** 没装 Octave 时 `.m`
根本执行不了——用 Octave 去检测 Octave 是循环依赖，会把"这台机器没有运行时"误判成
"技能本身坏了"。`probe_env.sh` 只依赖 POSIX shell 与文件系统，任何环境都能跑。

```bash
# 最快路径（纯 shell，无需任何运行时，秒级返回）
sh scripts/probe_env.sh --quiet

# 需要更详细的报告与安装指引
bash scripts/setup_octave.sh --check          # macOS / Linux / Git Bash
# Windows PowerShell（必须带 -ExecutionPolicy Bypass，否则 .ps1 被策略禁止）
powershell -ExecutionPolicy Bypass -File scripts/setup_octave.ps1 -Check
```

脚本会先查 PATH、再扫已知安装位置（实测很多用户装了 Octave 但没加 PATH）。
输出 `ABSPATH=...` 时说明**已装但不在 PATH —— 不用让用户配 PATH，直接用这个绝对路径调用**。

| 探测结果 | 怎么做 |
|---|---|
| 找到 Octave/MATLAB | 跑 `setup_env()` 体检（版本/包/gnuplot 出图/数值自检），通过后正常交付并实跑 |
| 没装，用户同意安装 | 加 `-Apply` / `--apply` 执行安装（须先告知：下载 ~526MB、耗时 5–15 分钟） |
| 没装，且无法安装（超时/无网/用户拒绝） | **走下面的降级交付** |

⚠️ **长任务约束**：安装下载量大，若执行环境有超时限制，**不要硬等**——
用 `-Check` 打印命令，交给用户在自己的终端执行。

### 无环境时的降级交付（必须遵守）

用户没有 Octave/MATLAB 时，**不要给一段跑不动的代码就完事**，按下面交付：

1. **方法照给**：方法选型、为什么用它、适用边界（这部分与环境无关，是核心价值）
2. **代码照给**：完整可运行 `.m`，但顶部注明「需 Octave 11.x 或 MATLAB R2016b+」
3. **结果照给**：本技能的 24 个论文脚本都有实测数字（见 `paper/README.md`），
   直接给出**该方法的预期输出与量级**，让用户拿到环境后有对照基准
4. **如实声明**：明确说"本次未实跑，以下为预期结果"，**绝不编造实测数字**
5. **给出路**：附 `setup_octave.ps1` / `.sh` 的安装命令，用户一句话即可备好环境

**三条红线（违反即属虚假交付）**：

- ❌ 不得把 `paper/README.md` 里的基准数字说成"我刚跑的结果"
- ❌ 不得在未运行时声称"已验证 / 已测试 / 输出如下"
- ❌ 不得因没环境就只给伪代码——代码必须完整可运行

## 第 2 步：环境与硬规则

上一步确认环境可用后，按 `octave-matlab-compat.md` 探测方言差异。**八条硬规则**（全部实测踩坑，违反必错）：

1. 包加载用函数语法 `pkg("load","optim")`，命令语法会把变量当字面量
2. headless 出图按句柄设工具箱 `h=figure("visible","off"); graphics_toolkit(h,"gnuplot")`
3. 图内文字一律 ASCII（headless PNG 丢中文字形）
4. 一个 figure 一张图（subplot 间距不足文字重叠）
5. 加窗前 `x = x(:)`（窗函数返回列向量，行向量广播成 N×N 矩阵且不报错）
6. 含 1/s 的 tf 用 `step` 不用 `lsim`（后者走 descriptor 路径失败）
7. **随机种子必须双播**：`rand('state',N)` 与 `randn('state',N)` 是两套独立发生器，只播 `rand` 时用 `randn` 的部分（NSGA-II 变异、SA 扰动）每次结果都不同，基准数字将不可复现
8. **不要写 MATLAB 不认的语法**：`endfor`/`endif`/`endwhile`/`endfunction` 一律写 `end`；裸 `printf` 写 `fprintf`；`!=` 写 `~=`。Octave 全都接受，MATLAB 直接语法错误

## 第 3 步：交付规范

- 每次交付：可运行 `.m`（自包含，工具函数内联）+ 预期输出说明 + 结果解读
- 自写算法优先复用 `scripts/` 已实测实现，按用户问题域改目标函数
- 验证方式跟方法走：优化看收敛曲线与已知最优解对比；拟合看残差与 R²；仿真看统计量与理论值对比
- 数学规划先问清：目标函数、约束、变量类型（连续/整型）
- 用模板库交付时**必须转述 `[CHECK]` 结果**（几条 PASS 几条 FAIL）；有 FAIL 要说明是数据问题还是参数问题，不能只报数值

## 自写算法库的回归验证

`scripts/test_all_algos.m` 是 25 项回归测试（每个算法配已知解：PSO Sphere、SA 多峰、NSGA-II 标准 ZDT1 前沿、Dijkstra/最大流/匈牙利/背包/8 皇后已知答案、BP/LMS/RLS 收敛精度、RBF 代理误差、Boids 凝聚度、似然面三形态判定、剖面可辨识性三分类、混合引擎叠加原理、二阶阶跃响应超调、TSP 正方形巡回、Butterworth 低通 -3dB 点、零相位滤波波形重合、Hilbert 包络恒为 1、已知三峰检测、RK4 收敛阶 4、Newmark 与解析解、剖面似然在坏初值下仍取到全局极大）。**当前 25/25 PASS**（2026-11-08 修正 `lik_profile` 的全局极大参考后复测）。修改任何 `scripts/` 算法后必须重跑此回归，全 PASS 才能交付。

## 论文级复现示例（24 个）

`paper/` 收录 24 个锚定公开论文参数的可复现脚本，索引与逐项验证数字见 `paper/README.md`。覆盖排队论、FOPDT/PID 整定、根轨迹设计、ECG 去噪、间谐波检测、LP/IP/QP、Markowitz 有效前沿、最短路、最大流、匈牙利指派、DP 资源分配、GA/SA 求解 TSP、BP 逼近、Kalman 跟踪、蒙特卡洛可靠性，以及似然面四形态（Fisher 1922 / Rosenbrock 1960 / Richardson & Green 1997 / Gutenkunst 2007）与模态叠加混合仿真（Newmark 1959）。全部在包内目录结构下实测通过（24/24，2026-10-27）。改造为自己的题时**保留验证判据**，否则无法判断结果对错。

## 方法选择速判

- **有显式目标函数 + 约束线性** → LP/IP（glpk）；目标二次 → QP
- **目标非线性可导** → `fmincon`/`fminunc`；不可导/黑箱/非凸**→ GA/PSO/SA
- **多目标** → NSGA-II
- **问题规模小（<10^6 组合）** → 穷举/网格；背包/最短路结构 → DP；带约束排列/子集 → 回溯
- **数据建模** → 拟合(参数已知形式)/参数估计(统计框架)/插值(过数据点)
- **参数估计要评估可辨识性/给置信区间** → 似然面(形态诊断 + 剖面判决)
- **多种范式子模型要装进同一次仿真** → 混合叠加引擎(耦合矩阵 + 代数环)
- **昂贵仿真要反复调** → 代理模型(RBF/Kriging)先行
- **物理系统要在线跟踪实测** → 数字孪生 = 模型 + Kalman 同化
