# 论文级复现示例 · Paper-Based Reproductions

这 24 个脚本**不是**教学玩具：每一个都锚定一篇公开论文/标准案例的真实参数，
在本技能发布前已完成反向验证（参数提取 → 复现 → 与论文或理论值对照）。

运行方式（Octave，在 `paper/` 目录下）：

```bash
octave-cli T01_mm1_callcenter.m --no-gui -q
```

所有脚本自包含（工具函数内联或经 `../scripts` 引入），不依赖外部数据文件。
唯一例外：轴承故障包络谱（T06）需下载 CWRU 公开数据集，故未随包提供，
如需使用请告知，技能会给出数据获取与校验步骤。

## 索引总表 Index

| 脚本 | 方法 Method | 论文锚点 Paper anchor | 验证结果 Verified result |
|---|---|---|---|
| `T01_mm1_callcenter.m` | M/M/1 排队 + 蒙特卡洛 | 呼叫中心容量规划案例 | 等待时间 30.2 vs 论文 30.0 min（**误差 0.8%**）|
| `T02_mm1_utilization.m` | 利用率扫描 | Kumar & Sarla 2024 | 利用率→1 时等待时间爆炸，趋势吻合 |
| `T03_pid_fopdt_tank.m` | FOPDT + PID 整定 | IJRMEET 水箱液位控制 | ZN 与 DS 响应对比，论文结论方向复现 |
| `T04_pid_incubator.m` | ZN 反应曲线法 | AIP 保温箱温度控制 | ZN 激进本性如实呈现（论文实测 38 min）|
| `T05_root_locus_design.m` | 根轨迹增益设计 | 经典根轨迹设计题 | ζ≥0.5 时最大增益 K=2.4 |
| `T07_ecg_denoising.m` | 带阻 + 低通 + 峰值检测 | ECG 标准去噪课题 | R 波检测 **12/12**，SNR 正向提升 |
| `T08_interharmonic.m` | 加窗 FFT 频谱分析 | IEEE 519 电能质量语境 | 25.3 Hz 间谐波清晰分离，THD 21.6% |
| `T09_lp_production.m` | 线性规划（glpk） | 生产计划教科书案例 | 利润 54000 = 理论值，**影子价格验证精确命中** |
| `T10_ip_knapsack.m` | 0-1 整数规划（glpk） | 背包专著算例 | MIP = DP = 295（贪心 294 次优）|
| `T11_qp_markowitz.m` | 二次规划（qp） | Markowitz 原始三资产数据 | 有效前沿形态复现（负权重如实反映无卖空约束解）|
| `T12_dijkstra_logistics.m` | Dijkstra 最短路 | 物流网络算例 | 与 Floyd 对照一致 |
| `T13_maxflow_pipeline.m` | 最大流 / 最小割 | Ford-Fulkerson 经典 | 最大流 21 = 最小割 {S,1,2}\\|{3,4,T} |
| `T14_hungarian_maintenance.m` | 匈牙利指派 | Kuhn 1955 指派问题 | 13 h = 穷举 24 种排列的全局最优 |
| `T15_dp_allocation.m` | 动态规划资源分配 | Bellman DP 经典 | 总收益 21 = 穷举最优 |
| `T16_ga_tsp.m` | 遗传算法 + 顺序交叉 | GA-TSP 经典设定 | **达到穷举最优 30.992** |
| `T17_sa_tsp.m` | 模拟退火（Kirkpatrick 1983）| SA 原始文献 | **同样达到穷举最优 30.992** |
| `T18_bp_approx.m` | BP 神经网络函数逼近 | 通用近似定理语境 | 测试 MSE 0.00575 ≈ 噪声地板（0.0025）|
| `T19_kalman_tracking.m` | 卡尔曼滤波状态估计 | 匀速目标跟踪标准模型 | 稳态降噪 12% |
| `T20_mc_reliability.m` | 蒙特卡洛可靠性 | Rubinstein 仿真语境 | 0.6349 vs 解析 0.6376，落 95% 置信区间内 |
| `T21_fisher_smooth.m` | 似然面-光滑单峰 | Fisher 1922 (doi:10.1098/rsta.1922.0009) | MLE=OLS(1e-6)，协方差=CRLB(6.6e-5)，剖面区间=1.96se |
| `T22_rosenbrock_ridge.m` | 似然面-平坦山脊 | Rosenbrock 1960 (doi:10.1093/comjnl/3.3.175) | 曲率比 2507 vs 解析 2508(0.02%)；最速下降 20788 步 vs Newton 2 步 |
| `T23_mixture_multimodal.m` | 似然面-多峰/标签切换 | Richardson & Green 1997 (doi:10.1111/1467-9868.00095) | 双等高全局峰命中 (-2,2)/(2,-2)；20 初值 8/12 标签分裂 |
| `T24_sloppy_degenerate.m` | 似然面-高维简并 | Gutenkunst 2007 (doi:10.1371/journal.pcbi.0030189) | Fisher 谱逐点 0.0% 偏差，跨 1e6；参数动 1.0 输出只动 1e-3 |
| `T25_newmark_hybrid_stack.m` | 多模型叠加混合仿真 | Newmark 1959 (doi:10.1061/JMCEA3.0000098) | 引擎叠加=解析(1.5e-7)；Newmark=解析(0.36%)；叠加原理 0 |

## 为什么这些脚本值钱

1. **参数来自公开文献**，不是编的：每个脚本头部注释写明来源与原文参数
2. **验证口径统一**：优化看与理论/穷举最优的差距，仿真看与解析解/置信区间，控制看指标表
3. **失败也如实呈现**：如 T04 的 ZN 参数会震荡、T11 出现负权重——不修饰结果
4. **可改造成自己的题**：改目标函数/网络/系统矩阵即可，方法框架不动

## 复现建议

- 先跑一遍确认环境（`scripts/env_probe.m`）
- 读脚本头部注释：论文来源、参数含义、验证标准都写在那
- 换自己的数据时，**保留验证判据**（否则无法判断结果对不对）
