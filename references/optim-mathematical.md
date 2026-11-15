# 数学规划：线性 / 整数 / 二次 / 多元规划

> ✅ = 本机 Octave 11.3.0 实测通过（2026-10-26）。`glpk`/`qp` 均为**核心函数**，无需加载包。

## 1. 线性规划（LP）

```matlab
% glpk 求解: min c'x s.t. Ax {<=,=,>=} b, lb <= x <= ub
% ⚠️ glpk 只求最小化; 最大化时目标取负, 结果再取负
c = [-3; -2];              % max 3x+2y -> min -3x-2y
A = [1 1; 1 3];
b = [4; 6];
lb = [0; 0];  ub = [10; 10];
ctype = 'UU';              % 每行约束类型: U=<=, L=>=, E=等式, 逐行一字符
vartype = 'CC';            % 逐变量: C=连续, I=整数
sense = 1;                 % 1=min(默认可省), -1=max
[x, fmin, status, extra] = glpk(c, A, b, lb, ub, ctype, vartype, sense);
fprintf('最优 x = [%g %g], 目标 = %g\n', x(1), x(2), -fmin);
```

✅ 实测：max 3x+2y s.t. x+y≤4, x+3y≤6 → x=[4,0]，f=12（理论顶点最优）。
`status=0` 表示最优。`extra` 含对偶变量（影子价格）、松弛量。

## 2. 整数规划（IP / MIP）

同一接口，`vartype` 指定整型：

```matlab
vartype = 'II';            % 全整数; 混合整数如 'CI'(x1 连续, x2 整数)
[x, fmin, status] = glpk(c, A, b, lb, ub, 'UU', 'II', 1);
```

✅ 实测：max 4x+3y 同约束 → 整数最优 x=[4,0], f=16。

## 3. 二次规划（QP）

⚠️ **Octave 与 MATLAB 签名不同**：

| 环境 | 调用 |
|---|---|
| Octave | `[x, obj] = qp(x0, H, q, A, b)` —— **必须给初值 x0** |
| MATLAB | `x = quadprog(H, f, A, b)` |

```matlab
% min 0.5 x'Hx + q'x  s.t. Ax <= b
H = [2 0; 0 2];  q = [-2; -4];
x0 = [0; 0];
[x, obj] = qp(x0, H, q);                    % 无约束
[x, obj] = qp(x0, H, q, [1 1], 1.5);        % 带 x1+x2<=1.5
```

✅ 实测：无约束 → x=[1,2], obj=-5（解析解吻合）；约束版 → x=[0.25,1.25]，与 KKT 手算一致。

## 4. 多元规划（多变量 / 多目标）

**多变量**（用户说「多元规划」多数指此）：变量维数 > 1 的规划，工具按结构选：

| 结构 | 工具 |
|---|---|
| 目标线性 + 约束线性 | `glpk` |
| 目标二次 | `qp`（Octave）/ `quadprog`（MATLAB） |
| 目标非线性 | `fmincon`（需 optim 包） |
| 无约束非线性 | `fminunc` / `fminsearch` |

**多目标**（Pareto 前沿）：见 `optim-intelligent.md` 的 NSGA-II（`scripts/nsga2.m`）。
多目标加权法快速版：`min Σ w_i·f_i(x)`，扫权重得近似前沿。

## 5. 默认问询清单

生成求解代码前确认：
1. 目标函数（线性/二次/非线性？最大化要取负）
2. 约束类型逐行是 ≤ / = / ≥
3. 变量：连续 / 整数 / 混合；上下界
4. 是否需要灵敏度/影子价格（用 `extra` 输出）
