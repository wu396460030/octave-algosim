# Demo 索引：按「你的数据长什么样」找

不必先想清楚该用什么算法。**看手上数据长什么样，对号入座即可。**

## 三步用法

1. **找**：在下面的索引表里找"你的数据"最接近的一行，记下 demo 文件名
2. **改**：打开该文件，只改 `%% ---- 1. YOUR DATA ----` 与 `%% ---- 2. DO NOT EDIT BELOW ----` 之间的几行。数据少就直接改数字；数据多就改用注释里的 `dlmread` 读 CSV
3. **跑**（在解包后的根目录执行，`<demo>` 换成第 1 步找到的名字）

```bash
octave-cli --no-gui -q examples/<demo>.m > my_out.txt
python python/pf_check.py my_out.txt --ref expected/<demo>.out.txt
```

用 MATLAB 的话，第一条换成 `run('examples/<demo>.m')`。

**没有 Octave / MATLAB 怎么办**：打开 `expected/<demo>.out.txt` 看同一条数据下的真实输出与判据，按 `references/` 里的方法说明手工核算。这条路拿不到你自己数据的数值，但能确认方法选得对不对、结果该在什么量级。

## 输出怎么看

每个 demo 的终端输出分三段：

| 段 | 含义 | 你要关注什么 |
|---|---|---|
| 计算过程 | 系数、误差、收敛情况等 | 数值本身 |
| `[CHECK] ... PASS/FAIL` | **自检**，判断这次结果是否可信 | 有 FAIL 就说明你的数据或参数有问题，提示里写了怎么改 |
| `[KV] key=value` | **机器可读段**，供校验器解析 | 不用手看，交给 `pf_check.py` |

`[CHECK] n/m PASS` 里 n=m 才算通过。FAIL 不是程序错了，是**它在提醒你数据有问题**——这正是它存在的意义。

## 索引表

| 你的数据 | 用这个 | 输出什么 |
|---|---|---|
| 一串 x、y 观测点，想看趋势、求系数 | `demo_fit_poly2` | 多项式系数、R²、RMSE、拟合曲线 PNG |
| 一组 (x,y) 点，形状是先快后慢趋平（放电、冷却、放射性衰减） | `demo_fit_expdecay` | 幅值 a、衰减速率 b、时间常数 τ、基线 c、R² |
| 一段输入 u 与输出 y 的时序，想建动态模型 | `demo_fit_arx` | ARX 系数、极点位置、一步预测 fit%、残差白性 |
| 少量 (x,y) 采样点，想在任意位置连续取值（昂贵仿真替代） | `demo_fit_rbf` | 核宽 σ、留一交叉验证 R²、预测曲线 |
| 节点表 + 边表，每段带成本与容量 | `demo_graph_shortest_flow` | 最短路径与成本、最大流、最小割 |
| 一张 n×n 代价矩阵（人 × 任务、车 × 线路） | `demo_graph_assign` | 指派表、最小总代价（n≤8 附穷举校验） |
| 一批城市坐标，要走遍每个点再回来 | `demo_graph_tsp` | 巡回序列、总长（n≤8 附穷举校验） |
| 一段实测阶跃响应（时间列 + 响应列） | `demo_ctrl_step` | 超调、上升/调节时间、稳态值、反推阻尼比与自然频率 |
| 被控对象传递函数 + 一组 PID 增益 | `demo_ctrl_pid_tune` | P/PI/PID 三档对比表（超调/调节时间/稳态误差）、响应曲线 |
| 开环传递函数，想知道能放大多少倍才失稳 | `demo_ctrl_rootlocus` | 临界增益、极点迁移图、主导极点阻尼比 |
| 开环传递函数，想看频域裕度 | `demo_ctrl_bode` | 相位裕度、增益裕度、穿越频率、伯德图 |
| 一个目标函数 + 变量上下界 | `demo_opt_pso` | 最优解、多次运行的均值/标准差/最差、收敛曲线 |
| 同上，但想要单点游走、能接受劣解跳出深谷 | `demo_opt_sa` | 最优解、达标率、降温收敛曲线 |
| 每件物品的重量与价值 + 背包容量 | `demo_opt_knapsack` | 最优装载方案与总价值（n≤15 附穷举校验） |
| 两个互相冲突的目标函数 | `demo_opt_nsga2` | Pareto 前沿、前沿点数与覆盖跨度、与理论曲线偏差 |
| 目标函数 + 一组不等式约束 | `demo_opt_constrained` | 约束最优解、违约量、目标等值线与约束边界图 |
| 一个微分方程组（`dx/dt = f(t,x)` 写一行）+ 初值 | `demo_sim_rk4` | 末态、相对误差、**实测收敛阶**、轨迹与相图 |
| 质量-弹簧-阻尼参数 + 载荷（阶跃/正弦） | `demo_sim_newmark` | 固有频率、峰值位移/加速度、动力放大系数、与静力解对比 |
| 多个子系统互相耦合，还想验证"组合仿真 = 分开仿真之和" | `demo_sim_hybrid` | 闭环极点、代数环残差、叠加误差、步长收敛比 |
| 一串带噪位置观测（只有位置，想要速度） | `demo_sim_kalman` | 降噪后的位置/速度、平滑度提升、机动后重新收敛步数 |
| 一段采样序列 + 采样率，想知道主频/谐波 | `demo_sig_fft` | 主频与分辨率、谐波个数、加窗前后旁瓣泄漏比 |
| 一段含干扰的序列，想滤掉某频段 | `demo_sig_filter` | 通带损失、阻带衰减、噪声压低量、滤波前后频谱 |
| 一段振动/声音序列，怀疑有周期性冲击（轴承、齿轮、敲击） | `demo_sig_envelope` | 包络谱主峰、特征频率突出度、谐波个数 |
| 一批观测值，假设它们服从正态分布，想求均值和波动 | `demo_stat_lik_surface` | 均值、标准差、曲率比、95% 置信区间、似然面等高线 |
| 参数拟出来了，但想知道"这个数可信吗" | `demo_stat_profile` | 每个参数的辨识性判决、95% 区间、区间触界方向 |
| 一批观测值 + 一个"应该等于多少"的先验值 | `demo_stat_wilks` | 似然比统计量、p 值、阈值 3.841 的蒙特卡洛验证 |
| 平均多久来一个 + 平均服务多久（服务台、单队列） | `demo_misc_queue` | 利用率、平均等待/逗留/队长、尾概率（都带标准误） |
| 一组建模链路参数（Eb/N0、比特数），要误码率 | `demo_misc_ber` | 误码率曲线对理论值、QPSK 星座与"同 Eb/N0 等价"验证 |

## 命名规范

文件名由三段拼成：`demo_` + 类别 + `_` + 具体名 + `.m`。类别固定八种：

| 类别 | 你的数据形态 |
|---|---|
| `fit` | 一串 (x, y) 点，要拟合曲线或求参数 |
| `opt` | 一个目标函数（可带约束），要求最优 |
| `graph` | 节点表 / 边表 / 成本矩阵 |
| `ctrl` | 传递函数或阶跃响应数据 |
| `sim` | 微分方程、状态方程、系统模型 |
| `sig` | 采样序列 + 采样率 |
| `stat` | 观测数据 + 一个待检验的模型 |
| `misc` | 排队、信道等有解析公式的场景 |

## `[KV]` 键名规范（自己改 demo 时要遵守）

- 只允许小写字母、数字、下划线，≤24 字符，例：`r2_poly2`、`ess_pid`、`dist_1_6`
- **单位进键名，不进值**：写 `pm_deg=62.3`，不要写 `pm=62.3deg`
- 数值用 `%.6g`；一个键一个值；向量用空格分隔
- 校验器只认合法键名，不合法的键会被忽略并报警

各类型的常用键名前缀：

| 类别 | 前缀 |
|---|---|
| fit | `r2_` `rmse_` `npts_` `coef_<model>_<i>` |
| opt | `f_best_` `f_mean_` `f_std_` `f_worst_` `nfev_` `viol_` `w_used` `nfront` `f1_span` `err_med` |
| graph | `dist_<起>_<止>` `flow_<起>_<止>` `cost_total` `assign_<i>` `tsp_len` `tsp_gap_pct` |
| ctrl | `kp_` `ki_` `kd_` `overshoot_` `ts_` `ess_`（以上带 `p`/`pi`/`pid` 后缀）`pm_deg` `gm_db` `wc_rad_s` `overshoot` `ts_s` `tr_s` `yss` `zeta` `wn_rad_s` `k_crit` `poles_rhp` `wn_dom` `zeta_dom` |
| sim | `x_final_<i>` `err_rel` `t_end` `p_est` `x_max` `a_max` `x_static` `err_super` `resid_max` `err_dt` `rmse_kf` `rmse_meas` `gain_pct` `v_end` `n_recov` `wn_rad_s` `zeta` |
| sig | `f0` `f0_err` `df_hz` `n_harm` `leak_ratio` `snr_db` `atten_db` `pass_db` `snr_gain_db` `f_c` `f_peak` `f_target` `peak_ratio` |
| stat | `ell_max` `curv_ratio` `mu_hat` `sigma_hat` `ci_lo_<参数>` `ci_hi_<参数>` `class_<参数>` `cover_ratio` `n_obs` `wilks_d` `p_wilks` `q95_mc` `rej95` `rej_192` `nrep` |
| misc | `util` `wait_avg` `wq_theo` `ls_sim` `ls_theo` `p_wait1` `ber_<snr>db` `ber_theo_<snr>db` `ber_qpsk_<snr>db` `n_bit` |
