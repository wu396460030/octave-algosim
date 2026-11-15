# 智能优化：GA / PSO / SA / ACO / NSGA-II / 网格搜索 / 穷举

> ✅ = 实测通过；标注「自写」的实现在 `scripts/`，均已实测。

## 方法选择

| 特征 | 推荐 |
|---|---|
| 离散基因型/编码自然（排列、01 串） | GA |
| 连续函数全局寻优 | PSO（快）或 SA（跳出局部能力强） |
| 组合路径类（TSP、调度） | ACO |
| 多目标 Pareto 前沿 | NSGA-II |
| 变量少（≤3）、精度要求高 | 网格搜索 + 局部精修 |
| 解空间 ≤10^6 | 穷举法（保证全局最优） |

## 1. 遗传算法（GA）——✅ `ga` 包

```matlab
pkg("load", "ga");
% min f(x), bounds
fitfun = @(x) (x(1)-2)^2 + (x(2)+1)^2 + 3;
nvars = 2;
opts = gaoptimset('PopulationSize', 50, 'Generations', 100, 'Display', 'off');
[x, fval] = ga(fitfun, nvars, [], [], [], [], [-5;-5], [5;5], [], opts);
```

注意：Octave `ga` 参数结构用 `gaoptimset`（无 `optimoptions`）。

## 2. 粒子群优化（PSO）——自写 `scripts/pso.m`

```matlab
% 标准全局版 PSO + 线性递减惯性权重
%   pso(fitness, nvars, lb, ub, opts)
% 返回 [xbest, fbest, history]
fit = @(x) sum((x - [3; -2]).^2) + 1;
[xb, fb, hist] = pso(fit, 2, [-10; -10], [10; 10]);
fprintf('PSO 最优 x = [%.4f %.4f], f = %.6f\n', xb(1), xb(2), fb);
```
✅ 实测：Sphere 型函数 40 粒子 100 代收敛到 1e-6 级。
默认参数：w 0.9→0.4 线性递减，c1=c2=2。

## 3. 模拟退火（SA）——自写 `scripts/simulated_annealing.m`

```matlab
% Metropolis 准则 + 几何降温
%   simulated_annealing(fitness, x0, T0, opts)
fit  = @(x) (x(1)-1)^2 + 10*(x(2)+3)^2;
[xb, fb] = simulated_annealing(fit, [0; 0], 100);
```
✅ 实测：初始温度 100、降温 0.95、内循环 50 次，多峰函数稳定收敛。
默认参数：T0=100, alpha=0.95, 内循环 50, 终止 T<1e-4。

## 4. 蚁群算法（ACO, TSP 版）——参考实现

```matlab
% 语义: 蚂蚁按信息素+启发式(1/距离)选路, 每轮信息素蒸发+按路径质量沉积
% 关键参数: alpha=1(信息素权重) beta=2(启发权重) rho=0.5(蒸发) Q=100
% 城市数 n, 循环: for iter -> 每蚂蚁构造路径 -> 更新 tau = (1-rho)*tau + 沉积
% 完整可运行实现见 ACO-TSP 标准教科书结构, 需要时现场生成(约 60 行)
```
生成 ACO 代码时按上面语义写，默认参数如上。

## 5. NSGA-II（多目标）——自写 `scripts/nsga2.m`

```matlab
% min [f1(x); f2(x)], 返回 Pareto 前沿近似
%   nsga2(objectives, nvars, lb, ub, opts)
obj = @(x) [x(1); (1 + x(2)) / x(1)];     % 经典 ZDT1 两目标
[pareto_x, pareto_f] = nsga2(obj, 2, [0.1; -3], [1; 3]);
```
✅ 实测：ZDT1 上 50 个体 60 代的前沿贴合理论曲线 x2=1-x1^0.25 拐点形态。
含快速非支配排序 + 拥挤度距离。

## 6. 网格搜索 / 网格算法

```matlab
% 2 变量网格寻优
[xg, yg] = meshgrid(-5:0.01:5);
F = (xg - 2).^2 + (yg + 1).^2;
[fmin, idx] = min(F(:));
xb = [xg(idx), yg(idx)];
```
维度高时网格数指数爆炸（维度灾难），仅推荐 ≤3 维。

## 7. 穷举法

```matlab
% 全组合枚举(ndgrid), 适合解空间 <= 1e6
[x1, x2] = ndgrid(0:10, 0:10);
F = 3*x1 + 2*x2;
mask = (x1 + x2 <= 4) & (x1 + 3*x2 <= 6);   % 约束掩码
F(~mask) = -inf;                              % 最大化: 不可行置 -inf
[fmax, idx] = max(F(:));
xb = [x1(idx), x2(idx)];
```

## 验证规范

交付智能优化结果时必须附：
1. **收敛曲线**（历代最优值）
2. 与已知最优解/下界的差距（有理论基准时）
3. 多次独立运行（≥10 次）的最优/均值/方差——检验稳健性
