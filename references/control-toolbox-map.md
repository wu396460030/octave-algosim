# 控制系统函数映射（Octave `control` 包 ↔ MATLAB Control System Toolbox）

> 包加载：`pkg("load", "control")`（Octave）。✅ = 本机 Octave 11.3.0 实测 `exist()==2`；📄 = 文档记载，M5 实测确认。

## 1. 建模

| 函数 | 状态 | 用法 |
|---|---|---|
| `tf` | ✅ | `sys = tf(num, den)` 连续；`tf(num, den, Ts)` 离散 |
| `ss` | ✅ | `sys = ss(A, B, C, D)` |
| `zpk` | 📄 | `sys = zpk(z, p, k)` |
| `c2d` | ✅(类方法) | `sysd = c2d(sys, Ts)`，注意不能用 `exist('c2d')` 判断 |
| `d2c` | 📄 | `sysc = d2c(sysd)` |
| `frd` | 📄 | 频率响应数据模型 |

## 2. 时域分析

| 函数 | 状态 | 用法 |
|---|---|---|
| `step` | ✅ | `[y, t] = step(sys)` 或直接 `step(sys)` 出图 |
| `impulse` | ✅ | `[y, t] = impulse(sys)` |
| `lsim` | ✅ | `[y, t] = lsim(sys, u, t)` 任意输入仿真 |
| `initial` | 📄 | 初值响应 |
| `gensig` | 📄 | 生成周期测试信号 |

## 3. 频域分析

| 函数 | 状态 | 用法 |
|---|---|---|
| `bode` | ✅ | `[mag, phase, w] = bode(sys)` |
| `nyquist` | ✅ | `[re, im, w] = nyquist(sys)` |
| `margin` | ✅ | `[gm, pm, wgm, wpm] = margin(sys)` 增益/相位裕度 |
| `nichols` | 📄 | Nichols 图 |
| `sigma` | 📄 | 奇异值图 |
| `freqresp` | 📄 | 指定频率点响应 |

## 4. 稳定性与根轨迹

| 函数 | 状态 | 用法 |
|---|---|---|
| `rlocus` | ✅ | `rlocus(sys)` |
| `pole` / `zero` | 📄 | 极点/零点 |
| `isstable` | 📄 | 稳定性判定 |
| `pzmap` | 📄 | 零极点图 |

## 5. 控制器设计

| 函数 | 状态 | 用法 |
|---|---|---|
| `place` | ✅ | `K = place(A, B, p)` 极点配置 |
| `acker` | ✅ | `K = acker(A, B, p)` SISO 极点配置 |
| `lqr` | ✅ | `[K, S, e] = lqr(A, B, Q, R)` |
| `kalman` | ✅ | `[L, P, e] = kalman(sys, Qn, Rn)` |
| `lqe` | 📄 | 连续 Kalman 估计器 |
| `hinfsyn` | ✅ | H∞ 综合 |
| `h2syn` | ✅ | H2 综合 |
| `care` / `dare` | 📄 | Riccati 方程 |
| `lyap` / `dlyap` | 📄 | Lyapunov 方程 |

## 6. 时域指标提取（需自写）

`stepinfo` 在 Octave 的可用性待 M5 确认。稳妥做法是自写指标提取：

```matlab
% 从阶跃响应 y(t) 提取超调量、调节时间、上升时间、稳态值
function info = step_metrics(t, y, tol_percent)
  yss   = y(end);                                  % 稳态值
  ymax  = max(y);
  overshoot = (ymax - yss) / abs(yss) * 100;       % 超调量 %
  tol = yss * tol_percent / 100;
  idx_settle = find(abs(y - yss) > tol, 1, 'last');
  if isempty(idx_settle)
    t_settle = t(1);
  else
    t_settle = t(idx_settle);                      % 调节时间
  end
  yfinal_lo = 0.1 * yss;  yfinal_hi = 0.9 * yss;
  idx_rise = find(y >= yfinal_hi, 1, 'first');
  idx_lo   = find(y >= yfinal_lo, 1, 'first');
  t_rise = t(idx_rise) - t(idx_lo);                % 上升时间 10%→90%
  info.overshoot = overshoot;
  info.settling_time = t_settle;
  info.rise_time = t_rise;
  info.steady_state = yss;
end
```

## 7. PID 整定套路（默认参数，用户未指定时使用）

1. 建被控对象 `G = tf(...)`，取单位负反馈结构
2. 整定路径：先 `P`（纯比例）观察 `margin` 稳定裕度 → 加 `I` 消除稳态误差 → 需要抑制超调再加 `D`
3. Ziegler-Nichols 临界比例法：逐步增大 `Kp` 至等幅振荡，读出临界增益 `Ku` 与临界周期 `Tu`，查表得 PID 参数
4. 校验：闭环 `T = feedback(C, G)`，`step(T)` 看超调与调节时间是否达标
5. 输出四张图：开环伯德图、闭环阶跃响应、根轨迹、奈奎斯特图

## 8. 典型代码骨架

```matlab
% 依赖: Octave control 包（pkg load control）或 MATLAB Control System Toolbox
pkg("load", "control");

num = 1;  den = [1 2 1];
G = tf(num, den);                 % 被控对象
Kp = 2;  Ki = 1;  Kd = 0.5;
C = tf([Kd Kp Ki], [0 1 0]);      % PID 控制器
T = feedback(C * G, 1);           % 单位负反馈闭环

% 时域
t = linspace(0, 10, 2000);
[y, t] = step(T, t);

% 出图（headless 兼容）
h = sim_fig();
subplot(2,1,1); step(T, t); grid on; title('闭环阶跃响应');
subplot(2,1,2); bode(G); grid on; title('开环伯德图');
sim_export(h, 'control_result.png');
```
