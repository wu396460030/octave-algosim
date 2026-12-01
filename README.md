# MATLAB/Octave 仿真与算法助手

# MATLAB/Octave Simulation & Algorithm Assistant

**简体中文** | [English](README.en.md)

> 26 个方法族的关键词路由 + 28 个「贴数据即用」示例 + 28 个自写算法实现 + 24 个论文复现脚本。
> 面向论文级参数、可直接运行、结果可与理论值逐项对照的工程仿真。
> Keyword-routed method library with 28 drop-in examples, 28 self-written solvers and 24 paper reproductions — every number checkable against theory.

![似然面不是只有一个峰](figures/lik_2_multimodal.png)

*等权双高斯混合的似然面有两个**等高**全局峰（标签互换）。同一个极大似然流程，换个数据就换一种面形——形态决定了你能报告什么、该信哪个求解器。*
*An equal-weight 2-component Gaussian mixture has two equal-height global modes. The surface shape decides what you may report and which solver to trust.*

## 这是什么

这是一个**完整的 AI 技能包**，也是一套**可独立使用的算法代码库**。它对两种用法都成立：

| 用法 | 怎么做 |
|---|---|
| **当技能用** | clone 后把整个目录拷进 `~/.workbuddy/skills/`，对 AI 说「这段轴承振动数据做包络谱故障诊断」，它会自动路由到正确方法并调用这里的代码 |
| **当代码库用** | 直接进 `examples/`，找一个和你数据类型对得上的脚本，只改数据区，跑 |
| **当模板抄** | `examples/` 是契约化模板：数据区固定在文件前 25 行内，改完立刻有自检输出告诉你结果可不可信 |

三者的区别只在于你看不看 `SKILL.md`。代码是同一份。

- ✅ **Octave 11.x 与 MATLAB R2016b+ 双兼容**，全部示例在免费 Octave 上实测通过
- ✅ **零附加包依赖**，每个脚本单文件自包含，复制即跑
- ✅ **结果自带判据**，`[CHECK] n/m PASS` 告诉你这次跑的结果对不对，不是「能跑就算成功」

## 不想装 Octave？两个免费技能已上架 WorkBuddy 技能市场

| 技能 | 适合谁 | 门槛 |
|---|---|---|
| **MATLAB/Octave 仿真与算法助手（体验版）** | 要 `.m` 代码、要出图、要自己改参数——本仓库核心方法的免费体验 | 需已装 Octave 或 MATLAB |
| **Python 数据拟合（NumPy·Matplotlib）** | 只有一列数据、要立刻出数和图、不想装任何运行时——11 个候选模型自动竞争选优，结果带判据 | 系统自带 Python 即可，零安装 |

在 WorkBuddy 客户端的「技能市场」搜索名字即可安装，两个都免费，全部计算在本机完成。

## 快速开始

```bash
# Octave（免费，推荐）
octave-cli examples/demo_sig_envelope.m --no-gui -q

# MATLAB 中直接运行脚本即可
```

输出长这样（`demo_ctrl_bode.m`）：

```
增益裕度 GM = 9.485 dB @ 1.41 rad/s
相位裕度 PM = 32.8 deg @ 0.7463 rad/s
[CHECK] 找到 0 dB 穿越点 wc = 0.7463 rad/s PASS
[CHECK] PM = 32.8 deg > 0 PASS  (闭环在此增益下稳定)
[CHECK] GM = 9.485 dB > 0 PASS  (增益可再放大 2.98 倍才失稳)
[CHECK] 3/3 PASS
[KV] pm_deg=32.8005
[KV] gm_db=9.48485
[KV] wc_rad_s=0.74634
```

`[KV]` 段是给你程序读的（键名稳定、数值定宽），`[CHECK]` 段是给人读的，最后一行的 `n/m PASS` 是总判。

![开环 Bode](figures/ctrl_bode.png)

## 28 个示例 · 按你的数据长什么样来找

不按算法名找，按**你手里有什么**找。每个模板只需要改文件顶部 `%% ---- 1. YOUR DATA ----` 与 `%% ---- 2. DO NOT EDIT BELOW ----` 之间的部分。

### 拟合与辨识 Fitting & identification

| 脚本 | 你手里有什么 | 它给你什么 |
|---|---|---|
| `demo_fit_poly2.m` | 一串 (x, y) 观测点 | 多项式拟合系数、R²、RMSE，并自检结果是否可信 |
| `demo_fit_expdecay.m` | 一条衰减曲线 | `y = a·exp(-b·x) + c` 的参数、时间常数、R² |
| `demo_fit_arx.m` | 一段输入 u 与输出 y 序列 | ARX 模型参数、极点稳定性、一步预测精度 |
| `demo_fit_rbf.m` | 少量 (x, y) 采样点 | RBF 径向基代理模型 + 留一交叉验证 |

### 图论与组合 Graph & combinatorial

| 脚本 | 你手里有什么 | 它给你什么 |
|---|---|---|
| `demo_graph_shortest_flow.m` | 运输网络边表（起点/终点/成本/容量） | 最短路、最大流、最小割 |
| `demo_graph_assign.m` | n×n 代价矩阵（人 × 任务） | 最小总代价指派方案，附穷举最优对照 |
| `demo_graph_tsp.m` | n 个城市坐标 | 最短巡回路线（最近邻 + 多起点 2-opt），附穷举最优对照 |

### 控制 Control

| 脚本 | 你手里有什么 | 它给你什么 |
|---|---|---|
| `demo_ctrl_step.m` | 一段实测阶跃响应 | 超调、上升时间、调节时间、稳态值，反推等效二阶参数 |
| `demo_ctrl_bode.m` | 开环传递函数系数 | 幅频/相频、相位裕度、增益裕度、穿越频率 |
| `demo_ctrl_pid_tune.m` | 被控对象 G(s) + P/PI/PID 增益 | 闭环阶跃响应，三控制器超调/调节时间/稳态误差对比 |
| `demo_ctrl_rootlocus.m` | 开环传递函数 | 扫增益 K 看闭环极点走向，找出临界稳定增益 |

### 优化 Optimization

| 脚本 | 你手里有什么 | 它给你什么 |
|---|---|---|
| `demo_opt_pso.m` | 目标函数 + 变量边界 | 粒子群全局最优 + 多次独立运行的统计量 |
| `demo_opt_sa.m` | 目标函数 + 初值 | 模拟退火全局最优 + 多次独立运行的统计量 |
| `demo_opt_knapsack.m` | 物品重量/价值 + 背包容量 | 0-1 背包最优装载，附穷举交叉校验 |
| `demo_opt_nsga2.m` | 两个互相冲突的目标函数 | Pareto 前沿 + 前沿质量检查 |
| `demo_opt_constrained.m` | 目标函数 + 不等式约束 | 外点罚函数 + PSO 求约束最优，并核对可行性 |

### 仿真 Simulation

| 脚本 | 你手里有什么 | 它给你什么 |
|---|---|---|
| `demo_sim_rk4.m` | 一阶 ODE 方程组（只改 f 一行） | RK4 定步长积分，并**实测收敛阶**验证实现对不对 |
| `demo_sim_newmark.m` | 质量-弹簧-阻尼参数 + 载荷 | 单自由度动力响应（Newmark-β 逐步积分） |
| `demo_sim_hybrid.m` | 连续 ODE 块 + 静态环节 | 混合仿真（含代数环），并验证叠加原理 |
| `demo_sim_kalman.m` | 一串带噪位置观测 | 匀速模型卡尔曼滤波，降噪后的位置/速度估计 |

### 信号处理 Signal

| 脚本 | 你手里有什么 | 它给你什么 |
|---|---|---|
| `demo_sig_fft.m` | 采样序列 + 采样率 | 主频/谐波检测，矩形窗 vs Hann 窗泄漏对比 |
| `demo_sig_filter.m` | 含干扰的采样序列 | Butterworth 低通 + 零相位滤波，通带保真与阻带衰减 |
| `demo_sig_envelope.m` | 含周期性冲击的振动/声音 | 带通 + Hilbert 包络 + 包络谱，检出冲击重复频率 |

![包络谱检出 100 Hz 冲击重复频率](figures/sig_envelope_spec.png)

*轴承外圈故障的典型特征：时域看不出规律，包络谱上故障特征频率清晰可辨。峰值 19.5 倍于旁瓣。*

### 统计推断 Statistics

| 脚本 | 你手里有什么 | 它给你什么 |
|---|---|---|
| `demo_stat_lik_surface.m` | 一批观测值 | (μ, σ) 似然面、点估计、曲率诊断、95% 置信区间 |
| `demo_stat_profile.m` | 一组 (t, y) 上升数据 | 剖面似然判定各参数**可不可辨识** |
| `demo_stat_wilks.m` | 一批观测 + 待检均值 μ₀ | 似然比统计量 D=2(Lmax−L0)，蒙特卡洛验证阈值 3.841 |

![剖面似然](figures/stat_profile.png)

### 其他 Misc

| 脚本 | 你手里有什么 | 它给你什么 |
|---|---|---|
| `demo_misc_queue.m` | 到达率与服务率 | 多次独立重复的离散事件仿真复算 M/M/1 指标，与解析式对照 |
| `demo_misc_ber.m` | Eb/N0 与比特数 | BPSK 在 AWGN 下误码率仿真，与 Q(√(2Eb/N0)) 逐点对照 |

![M/M/1 等待时间分布](figures/misc_queue.png)

## 质量证据

光说「能跑」没意义。这个库的每条结论都附判据：

- **28 个示例全部两次运行输出逐字节一致**（基准文件在 `expected/`），不是"差不多对"
- **28 个示例全部通过 9 条契约静态检查**（单文件自洽 / 数据区前置 / 紧接校验 / 自检判据 ≥2 条 / 走统一出图 / 文件头三行 / 有基准 / 有 KV 段 / 不输出无关内容）
- **自写算法库 25 项回归测试全 PASS**（`scripts/test_all_algos.m`），每项配已知解判定：TSP 命中穷举最优、Butterworth 截止点 −3.010 dB、RK4 实测收敛阶 4.00、Newmark 位移误差 6.6e-5、Hilbert 包络恒为 1
- **24 篇公开论文/标准案例反向复现**（`paper/`），参数取自论文原文，结果与论文或理论值对照：呼叫中心等待时间误差 0.8%、LP 影子价格精确命中、Rosenbrock 曲率比 2507 vs 解析 2508

### 反向用例也测了

判据不只在"顺利跑通"时成立，故意喂坏数据也必须正确报警：

| 喂什么 | 期望反应 | 实际 |
|---|---|---|
| 双峰数据套正态模型 | 似然面永远单峰，必须靠拟合检验拦下 | KS 统计量 0.308 > 临界 0.248 → FAIL |
| 只有前 5 个点的上升曲线 | 参数不可辨识 | a、b 置信区间触界 → 报"实践不可辨识" |
| 等间隔到达当作泊松 | 排队指标不成立 | Wq 偏离 71σ → FAIL |
| 8–14 dB 想看到误码 | 误码数为 0，没有统计意义 | 报告"错误数为 0，不下结论" |
| 纯噪声想找冲击 | 不应检出 | 突出度 1.32 < 阈值 → FAIL |

一个只会说 PASS 的检查器没有价值。这些 FAIL 是它可信的原因。

## 目录结构

```
.
├── SKILL.md            技能定义：关键词 → 方法族的完整路由表
├── examples/           28 个贴数据即用示例（改数据区就能跑）
├── expected/           28 个基准输出（逐字节可比对）
├── scripts/            28 个自写算法实现 + 出图/环境工具 + 25 项回归测试
├── references/         15 份方法参考（选型、公式、坑、包对照表）
├── paper/              24 个论文复现脚本 + 索引表
├── python/             pf_check.py 结果裁判（零依赖，只比对不重算）
├── docs/               示例契约：想自己加 demo 就照这个写（9 条规则 + KV 命名规范）
└── figures/            效果图（全部为实跑输出）
```

### 装成技能用

```bash
git clone https://github.com/wu396460030/octave-algosim.git
cp -r octave-algosim ~/.workbuddy/skills/octave-algosim-hub
```

之后对 AI 说「8 个维修任务分配给 4 个班组，用匈牙利算法求总工时最优」，它会读 `SKILL.md` 的路由表，找到 `demo_graph_assign.m` 并让你只填代价矩阵。

### 不用装，先核对结果

```bash
# 跑一个示例，把输出存下来
octave-cli examples/demo_ctrl_bode.m --no-gui -q > my_out.txt

# 用裁判比对基准
python python/pf_check.py my_out.txt --demo demo_ctrl_bode
```

裁判**只比对不重算**——它不关心你的算法怎么写的，只关心 `[KV]` 段的数值和基准差多少。换机器、换 Octave 版本后 PNG 体积那几行会对不上，属于环境差异；判据只看 `[KV]` 数值段。

## 方法族全景

`SKILL.md` 里是完整路由表，26 个方法族覆盖：

- **仿真 Simulation**：蒙特卡洛 / 离散事件 / 多智能体 Boids / 代理模型 RBF-Kriging / 数字孪生（卡尔曼同化）/ 似然面 / 多模型叠加混合仿真
- **控制 Control**：时域指标 / 频域裕度 / PID 整定 / 根轨迹增益设计
- **优化 Optimization**：遗传算法 / 粒子群 / 模拟退火 / 蚁群 / NSGA-II / 网格搜索 / 穷举 / 约束罚函数
- **图论与组合 Graph**：最短路 Dijkstra / 网络流 / 二分图匹配 Hungarian / 动态规划 / 回溯 / 分支定界
- **数学规划 Math programming**：线性 / 整数 / 二次 / 多目标
- **拟合与估计 Fitting**：最小二乘 / 非线性 / 插值样条 / ARX 系统辨识 / 参数估计
- **信号 Signal**：FFT 与泄漏 / 数字滤波器设计 / 零相位滤波 / Hilbert 包络谱 / 峰值检测
- **统计 Statistics**：似然面 / 剖面似然 / 似然比检验 / 可辨识性诊断
- **学习 Learning**：BP 神经网络 / LMS / RLS / 在线自适应
- **图像与数值 Image & numerics**：图像处理 / ODE 积分器 / 数值分析

选型拿不准时看 `references/` —— 每份参考都写了「什么情况下别用这个方法」，比只写优点有用。

## 环境要求

### 免费方案（推荐）

**GNU Octave** —— 开源免费（GPLv3），与 MATLAB 语法高度兼容，本仓库全部示例在其上验证通过。

- 官方下载：<https://www.octave.org/download.html>
- 国内镜像：清华 TUNA <https://mirrors.tuna.tsinghua.edu.cn/gnu/octave/windows/> ｜ 中科大 USTC <https://mirrors.ustc.edu.cn/gnu/octave/>
- 包管理器：
  ```bash
  winget install GNU.Octave        # Windows
  brew install octave              # macOS
  sudo apt install octave          # Debian / Ubuntu
  ```

**零附加包依赖**：28 个示例全部只用核心函数，不需要 `pkg install`。`scripts/` 里的 Butterworth 设计、零相位滤波、Hilbert 包络都是自写实现，不需要 `signal` 包。
（`references/control-toolbox-map.md` 与 `signal-toolbox-map.md` 给了"有包时用包、没包时用自写"的对照，方便你在有 MATLAB 工具箱的环境里切换。）

### 商业方案

**MATLAB** 为 MathWorks 商业软件，**请通过官方渠道获取正版授权**（无开源版本、无合法第三方镜像）。

- 官方中文站：<https://ww2.mathworks.cn/products/matlab.html> ｜ 定价：<https://www.mathworks.com/pricing-and-licensing.html>
- 省钱路径：**先查学校有没有校园总许可**（很多高校已购全校授权，在校师生可免费使用）→ 学生版 → 个人版（限非商业用途）
- 有正版授权：R2016b+ 可直接运行全部示例，无需改动

> ⚠️ MATLAB 无开源版本、无合法第三方镜像。任何"破解版 / 激活工具 / 网盘安装包"均为盗版，本仓库不提供也不推荐任何非官方获取方式。

### 其他开源替代

**Scilab**（开源，含 Xcos 图形化建模）<https://www.scilab.org/download>；**Python 科学计算栈**（NumPy/SciPy/Matplotlib，生态更强但语法不兼容，需改写）。

## License

MIT，全仓覆盖。见 [LICENSE](LICENSE)。

代码、示例、参考文档、论文复现脚本都可自由使用、修改、再分发，包括商业用途。如果你用它做出了东西，回来说一声我会很高兴。
