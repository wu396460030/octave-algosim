# 示例契约 · Writing your own demo

`examples/` 里的 28 个脚本不是随手写的代码片段，它们共同遵守一份 9 条契约。
这份文档是给「想自己加一个 demo」的人看的：照这 9 条写，你的脚本就能和现有 28 个放在一起，
并且能被 `python/pf_check.py` 自动比对、被 `references/demo-index.md` 收录。

契约的目的只有一个：**让读者不看你的代码，也能判断这次跑出来的结果可不可信。**

## 一、9 条契约

| # | 规则 | 具体 |
|---|---|---|
| 1 | **单文件自洽** | 一个 `.m` 文件跑完，不 require 用户装任何工具箱。允许 `addpath ../scripts`（库内自带），不允许 `pkg load` |
| 2 | **数据区前置** | 第 2 段以 `%% ---- 1. YOUR DATA (edit only here) ----` 开头，到 `%% ---- 2. DO NOT EDIT BELOW ----` 结束，**≤ 25 行** |
| 3 | **数据区后立刻校验** | 5 行内做维度、取值范围、可行性检查；报错要说人话：`第 3 行成本为负 (-5)，应为非负` |
| 4 | **不刷屏** | 不 `disp` 原始大矩阵；关键量用 `fprintf` 带单位（`距离 = 12.5 km`） |
| 5 | **末尾自检** | 打印 `[CHECK] n/m PASS`，每条判据一行，例如 `[CHECK] 逐段成本累加 12.5 == 最短距离 12.5 PASS`。判据至少 2 条 |
| 6 | **出图守规** | 一律走 `sim_fig` / `sim_export`；**图内文字全 ASCII**（中文在 Octave 的 gnuplot 后端会变方块）；一个 figure 一张图 |
| 7 | **文件头三行** | 第 1 行文件名，第 2 行 `% 用途: ...`，第 3 行 `% 依赖: ...` |
| 8 | **有基准** | `expected/<demo名>.out.txt` 存一份真实输出，供对照 |
| 9 | **有机器可读段** | 末尾固定输出 `[KV] key=value` 行，供校验器解析 |

### 为什么第 5 条要比「能跑」更严

「脚本没报错」和「结果是对的」是两件事。第 5 条要求你把**判据**写进脚本：
不是打印一个数字就完事，而是同时打印这个数字应该等于什么、差多少算合格。

```matlab
% 差的做法：只报数
fprintf('最短距离 = %.2f km\n', dist);

% 契约要求的做法：报数 + 判据 + 总判
fprintf('最短距离 = %.2f km\n', dist);
ok = abs(dist - sum(seg)) < 1e-9;
fprintf('[CHECK] 逐段累加 %.4f == 最短距离 %.4f  %s\n', sum(seg), dist, tern(ok,'PASS','FAIL'));
fprintf('[CHECK] %d/%d PASS\n', n_pass, n_total);
```

## 二、数据区怎么写

这是整个模板的门面。读者打开文件，眼睛应该直接落在数据上，而不是一堆参数定义里。

```matlab
%% ---- 1. YOUR DATA (edit only here) ----
% 把你的成本矩阵粘到 W 上即可；Inf 表示两点之间没有直接通路
W = [0 4 Inf Inf Inf Inf;
     4 0 2 Inf Inf Inf;
     Inf 2 0 3 6 Inf;
     Inf Inf 3 0 1 Inf;
     Inf Inf 6 1 0 5;
     Inf Inf Inf Inf 5 0];
startNode = 1;
endNode   = 6;
%% ---- 2. DO NOT EDIT BELOW ----
```

常见写法：数据少就直接改数字；数据多就改用注释里给的 `dlmread` 读 CSV。
数据区之后必须先校验再计算——用户的矩阵大概率有坑（负数成本、行列不匹配、孤立节点、全零列）。

## 三、命名规范：分类靠文件名，不靠子目录

`examples/` **平铺**，不建子目录。分类完全由文件名前缀承担：

```
demo_<类别>_<具体>.m
```

8 个类别码：

| 类别 | 前缀 | 适用 |
|---|---|---|
| 拟合与辨识 | `demo_fit_` | 有 (x,y) 观测、想找关系或建模型 |
| 图论与组合 | `demo_graph_` | 有节点表 / 边表 / 代价矩阵 |
| 控制 | `demo_ctrl_` | 有传递函数或阶跃响应数据 |
| 优化 | `demo_opt_` | 有目标函数（可能带约束） |
| 仿真 | `demo_sim_` | 有微分方程或系统方程 |
| 信号处理 | `demo_sig_` | 有一段采样序列 + 采样率 |
| 统计推断 | `demo_stat_` | 有一批观测 + 一个模型假设 |
| 其他 | `demo_misc_` | 排队、信道等参数化问题 |

好处：`ls examples/` 就是分类目录，按文件名排序天然聚拢；加新类别只需扩一个前缀。

## 四、`[KV]` 键名规范（kv-v1）

第 9 条的 `[KV]` 段是给程序读的。键名不统一，校验器就得猜，所以这份规范把命名写死。

### 语法

```
key   ::= token ( '_' token )*
token ::= [a-z][a-z0-9]*          小写字母开头，只含小写字母与数字
总长  ::= ≤ 24 字符
禁止  ::= 中文 / 大写 / 空格 / 连字符 / 单位符号
```

**单位进键名，不进值**：

- `pm_deg=62.3` ✅
- `pm=62.3deg` ❌
- `相位裕度=62.3` ❌

数值一律 `%.6g`，一 key 一值；向量用空格分隔（`path_1_6=1 2 3 4 5 6`）。

### 八类键名表

| 类别 | 可用键名 | 示例 |
|---|---|---|
| **fit** | `r2_<model>` `rmse_<model>` `npts_<model>` `coef_<model>_<i>` | `r2_poly2=0.9843` |
| **opt** | `f_best_<algo>` `f_mean_<algo>` `f_std_<algo>` `f_worst_<algo>` `viol_<algo>` `nfev_<algo>` `w_used` `nfront` `f1_span` `err_med` | `f_std_sa=1.7e-01` |
| **graph** | `dist_<s>_<t>` `npath_<s>_<t>` `flow_<s>_<t>` `cost_total` `assign_<i>` `tsp_len` `tsp_gap_pct` | `dist_1_5=11` |
| **ctrl** | `kp_<law>` `ki_<law>` `kd_<law>` `overshoot_<law>` `ts_<law>` `ess_<law>` `pm_deg` `gm_db` `wc_rad_s` `overshoot` `ts_s` `tr_s` `yss` `zeta` `wn_rad_s` `k_crit` `poles_rhp` `wn_dom` `zeta_dom` | `pm_deg=62.3` |
| **sim** | `x_final_<i>` `err_rel` `t_end` `p_est` `x_max` `a_max` `x_static` `err_super` `resid_max` `err_dt` `rmse_kf` `rmse_meas` `gain_pct` `v_end` `n_recov` | `p_est=4.00` |
| **sig** | `f0` `f0_err` `df_hz` `n_harm` `leak_ratio` `snr_db` `atten_db` `pass_db` `snr_gain_db` `f_c` `f_peak` `f_target` `peak_ratio` | `atten_db=39.2` |
| **stat** | `ell_max` `curv_ratio` `mu_hat` `sigma_hat` `ci_lo_<p>` `ci_hi_<p>` `class_<p>` `cover_ratio` `n_obs` `wilks_d` `p_wilks` `q95_mc` `rej95` `rej_192` `nrep` | `wilks_d=2.999` |
| **misc** | `util` `wait_avg` `wq_theo` `ls_sim` `ls_theo` `p_wait1` `ber_<snr>db` `ber_theo_<snr>db` `ber_qpsk_<snr>db` `n_bit` | `ber_8db=1.85e-04` |

占位符取值：`<law>` ∈ `p|pi|pid`；`<algo>` ∈ `pso|sa|ga|nsga2`；`<model>` ∈ `poly2|expdecay|arx|rbf`；
`<s>`/`<t>`/`<i>` 为数字；`<snr>` 形如 `10db`。

### 每个 demo 最少报几个指标

| 类别 | 至少 | 理由 |
|---|---|---|
| fit / sig | 2（拟合质量 + 1 个参数） | 只报 R² 无法证明曲线对 |
| opt | 3（best + mean + std） | 单次结果不可信 |
| graph / ctrl / sim / stat / misc | 2（结果 + 1 条自洽量） | 如 `dist_1_6` + `cost_total`，逐段累加应相等 |

## 五、基准文件怎么生成

`expected/<demo名>.out.txt` 就是脚本的完整 stdout。生成方式：

```bash
octave-cli examples/demo_your_new.m --no-gui -q > expected/demo_your_new.out.txt
```

两条纪律：

1. **不要手改基准文件**。基准是"当前实现的真实行为"，手改成"应该的正确值"会让基准失去意义——它就不再是回归测试，而是你的一厢情愿。
2. **删掉不可复现的行**。任何带时间的输出（`用时 0.23s`）、随机种子未固定的量、文件体积（`图已导出 xxx.png (26910 bytes)`）都不能决定成败。图片体积那行在不同 gnuplot 版本下会变，留着它会让别人的结果永远 FAIL。裁判只看 `[KV]` 数值段，其他行仅供参考。

## 六、加一个新 demo 的完整检查清单

写完之后逐条打勾：

- [ ] 文件名符合 `demo_<类别>_<具体>.m`，八个类别码之一
- [ ] 第 2 行 `% 用途:`、第 3 行 `% 依赖:` 齐全
- [ ] 数据区在两个 `%% ----` 标记之间，≤ 25 行，且在最前面
- [ ] 数据区后 5 行内有输入校验，报错信息说人话
- [ ] 全程无 `pkg load`，无 `disp` 大矩阵
- [ ] 自检判据 ≥ 2 条，每条一行 `[CHECK] ... PASS/FAIL`，末行 `[CHECK] n/m PASS`
- [ ] 出图走 `sim_fig` / `sim_export`，图内文字全 ASCII
- [ ] `[KV]` 段键名合 kv-v1 语法，指标数满足类别下限
- [ ] `expected/demo_<名>.out.txt` 已生成，两次运行逐字节一致
- [ ] `references/demo-index.md` 加了对应行（"你的数据长什么样 → 用这个"）
- [ ] 在 Octave 上实跑通过，`[CHECK] n/n PASS`

## 七、一个反例，说明为什么要这么严

早期版本里 `demo_stat_lik_surface.m` 只用正态模型的似然面判断"这批数据服从正态分布"，4 项判据全 PASS。
但喂进双峰数据时，**似然面依然是单峰**——(μ, σ) 参数空间里的正态似然面永远单峰，
它只能告诉你"最像的正态在哪"，说不出"正态不合适"。

修正方式不是调阈值，而是补一个独立的拟合检验（KS），双峰数据立刻被判 FAIL（统计量 0.308 > 临界 0.248）。

**教训**：契约第 5 条要求判据，但如果判据本身选错了统计量，写得再工整也是假通过。
每条 `[CHECK]` 都要能回答一句："什么情况下这条会 FAIL？" 如果答不出来，这条判据就是装饰。
