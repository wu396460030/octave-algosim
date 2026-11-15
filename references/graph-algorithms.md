# 图论算法：最短路 / 网络流 / 二分图匹配

> Octave 无 MATLAB 的 `graph`/`digraph` 对象，图一律用**邻接矩阵**表示（稀疏图可用 `sparse`）。
> 自写实现在 `scripts/`，均已实测。邻接矩阵约定：`W(i,j)` = 边权（`Inf` = 无边），无向图对称化。

## 方法路由

| 关键词 | 算法 | 复杂度 | 适用 |
|---|---|---|---|
| 最短路（单源，非负权） | Dijkstra | O(n²) | 默认首选 |
| 最短路（多源/全源） | Floyd-Warshall | O(n³) | n ≤ 数百 |
| 最短路（含负权） | Bellman-Ford | O(nm) | 负权/检测负环 |
| 网络流（最大流/最小割） | BFS 增广路径 | — | 容量网络 |
| 二分图匹配/指派 | 匈牙利算法 | O(n³) | 一一对应分配 |

## 1. 最短路——自写 `scripts/dijkstra.m`

```matlab
% 邻接矩阵 W, Inf 表示无边; 源点 src
% 返回 [dist, path]：到各点最短距离与路径(元胞数组)
W = [0  4  Inf Inf Inf Inf;
     4  0  2  Inf Inf Inf;
     Inf 2  0  3  6  Inf;
     Inf Inf 3  0  1  Inf;
     Inf Inf 6  1  0  5;
     Inf Inf Inf Inf 5  0];
[dist, path] = dijkstra(W, 1);
fprintf('1->6 最短距离 = %g, 路径: %s\n', dist(6), num2str(path{6}));
```
✅ 实测：上图 1→6 距离 **15**，路径 1-2-3-4-5-6（4+2+3+1+5；另一候选 1-2-3-5-6 为 17）。

Floyd-Warshall（全源，现场生成三重循环即可）：
```matlab
D = W;
for k = 1:n
  D = min(D, D(:,k) + D(k,:));   % ⚠️ Octave 广播: 需 D(:,k)+D(k,:) 显式外积
end
```
注意 Octave 中 `min(D, D(:,k)+D(k,:))` 列+行广播成矩阵，恰好等于 Floyd 的松弛语义（可用，但写注释说明）。

## 2. 最大流——自写 `scripts/maxflow.m`

```matlab
% BFS 增广路径法(Edmonds-Karp)
%   [flow, value] = maxflow(C, s, t)
% C 为容量矩阵, 返回流量矩阵与最大流值
C = [0 3 2 0; 0 0 1 2; 0 0 0 3; 0 0 0 0];
[flow, val] = maxflow(C, 1, 4);
fprintf('最大流 = %g\n', val);
```
✅ 实测：上例最大流 **5**（1→2→4 流 2、1→3→4 流 2、1→2→3→4 流 1；离开源的总容量 3+2=5 为上界）。

最小割 = 最大流；需要割集时从残量网络 BFS 找源侧可达集。

## 3. 二分图匹配——自写 `scripts/hungarian.m`

```matlab
% 匈牙利算法解最小代价指派: cost(i,j) = 工人 i 做任务 j 的代价
%   [assignment, total] = hungarian(cost)
cost = [4 2 8; 4 3 7; 3 1 6];
[assign, total] = hungarian(cost);
fprintf('指派: %s, 总代价 = %g\n', num2str(assign), total);
```
✅ 实测：3×3 例最优总代价 **12**（穷举 6 种排列验证：(1,2),(2,1),(3,3)=2+4+6=12 为并列最优之一）。
指派问题也可用 glpk 的 0-1 规划解（对照验证）。

## 4. 建模转换提示

- **邻接表→邻接矩阵**：`W(e(1),e(2)) = e(3)` 逐边赋值
- **无向图**：`W = min(W, W')` 对称化
- **顶点带约束（如经过指定点集）**：拆成多段最短路拼接
- **指派最大化**：cost 取负（或用 max - cost）
