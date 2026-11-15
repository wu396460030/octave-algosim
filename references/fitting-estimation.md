# 数据拟合 / 参数估计 / 插值

> ✅ = 本机实测可用。线性拟合在核心；非线性在 `optim` 包；样条在核心+`splines` 包。

## 1. 数据拟合

### 线性多项式拟合（核心函数）

```matlab
p = polyfit(x, y, n);        % n 次多项式最小二乘
yh = polyval(p, x);
r2 = 1 - sum((y-yh).^2) / sum((y-mean(y)).^2);   % R^2
```

### 多元线性回归（statistics 包）

```matlab
% regress(y, X): X 含常数列
X = [ones(n,1), x1, x2];
[b, bint, r, rint, stats] = regress(y, X);
% stats = [R^2, F, p, 误差方差]
```
✅ `regress`/`ridge`/`kmeans`/`pca` 均实测可用。`mvregress`/`anova` **不存在**。

### 非线性最小二乘（optim 包）——`leasqr`（推荐）或 `lsqnonlin`

```matlab
pkg("load", "optim");
% leasqr(x, y, 初值, 模型函数)
model = @(x, p) p(1) * exp(p(2) * x);      % 指数衰减模型
[p_fit, fx, cvg] = leasqr(xd, yd, [1; -0.5], model);
% cvg = 1 收敛
```
`lsqnonlin(@(p) model(xd,p) - yd, p0)` 等价（残差形式）。

**选型**：已知函数形式 → leasqr；形式未知 → polyfit 逐次升阶看 R² 与残差结构；严重共线 → ridge。

## 2. 参数估计

| 场景 | 方法/工具 |
|---|---|
| 确定性模型参数 | 非线性最小二乘（上节 leasqr） |
| 统计分布参数（极大似然） | statistics 包 `mle`：`phat = mle(data, 'pdf', f, 'start', p0)` |
| 均值/方差区间估计 | `[h, p, ci] = ttest(x, mu0)`（✅ 实测）；`normfit`/`expfit` 等分布 fit 函数 |
| 动态系统参数（离散模型） | 系统辨识：ARX 直接解正则方程（最小二乘矩阵形式） |
| 状态/时变参数 | 卡尔曼滤波在线估计，见 `learning-adaptive.md` |

## 3. 插值

| 需求 | 函数（✅ 实测全可用） |
|---|---|
| 一维查表 | `interp1(x, y, xq, 'linear'/'spline'/'pchip'/'nearest')` |
| 二维网格 | `interp2(X, Y, Z, Xq, Yq, method)` |
| 三维 | `interp3` |
| 样条精细控制 | `splines` 包 `csape`（指定端点条件） |
| 周期信号插值 | `interpft`（FFT 域插值） |
| 散点 → 网格 | `griddata`（三角剖分插值） |

```matlab
% 注意: interp1 的 x 必须单调; 样条外推会剧烈震荡, 查询点留在数据范围内
xq = linspace(min(x), max(x), 500);
yq = interp1(x, y, xq, 'spline');
```

## 4. 拟合 vs 插值的选择

- **插值**：要求过数据点（查表、重采样、平滑曲线绘制）
- **拟合**：数据含噪声，求趋势规律（参数有物理意义时优先）
- **过拟合判断**：多项式阶数 > 数据点/3 或 R² 增但残差出现结构化模式时降阶

## 5. 交付规范

拟合结果必须附：参数表（含置信区间，`leasqr` 后可用 `dfdp` + 残差方差近似）、R²/残差图、**模型适用范围声明**（外推警告）。
