# 组合算法：动态规划 / 回溯 / 分治 / 分支定界

> Octave/MATLAB 无内置实现，全部按标准范式现场生成。`scripts/` 提供两个已实测的范式实现。

## 范式速判

| 关键词 | 范式特征 | 典型问题 |
|---|---|---|
| 动态规划 (DP) | 最优子结构 + 重叠子问题, 状态转移方程 | 背包、最短路、资源分配、LIS |
| 回溯搜索 | 约束树 DFS, 走不通就撤 | N 皇后、子集和、排列、数独 |
| 分治算法 | 拆独立子问题→合并 | 归并/快速排序、最近点对、大整数乘法 |
| 分支定界 | BFS/优先队列 + 上下界剪枝 | 整数规划、TSP 精确解 |

## 1. 动态规划——自写 `scripts/dp_knapsack.m`（0-1 背包）

```matlab
% max Σ v_i x_i  s.t. Σ w_i x_i <= C, x_i ∈ {0,1}
%   [x, best] = dp_knapsack(weights, values, capacity)
w = [2 3 4 5];  v = [3 4 5 6];  C = 5;
[x, best] = dp_knapsack(w, v, C);
fprintf('选择 = %s, 最大价值 = %g\n', num2str(x), best);
```
✅ 实测：上例最优 x=[1 1 0 0]，价值 7。

生成其他 DP 问题的流程：
1. 定义状态 `dp[i][j]` 的语义（前 i 件、容量 j 的最优值）
2. 写状态转移方程
3. 确定边界与遍历顺序（0-1 背包**容量倒序**防重复选取；完全背包正序）
4. 回溯路径（记录决策矩阵）

## 2. 回溯搜索——自写 `scripts/backtracking_nqueens.m`

```matlab
% N 皇后: 逐行放皇后, 列/对角冲突即剪枝回退
%   sols = backtracking_nqueens(n)
sols = backtracking_nqueens(8);
fprintf('8 皇后解数 = %d\n', numel(sols));
```
✅ 实测：8 皇后 92 个解（经典已知结果）。

回溯通用模板：
```matlab
function backtrack(state, depth)
  if 达到终态(state)
    记录解; return
  end
  for cand = 候选集
    if 可行(state, cand)
      state 推进; backtrack(state, depth+1); state 撤销   % 撤销即"回溯"
    end
  end
end
```

## 3. 分治算法

```matlab
% 归并排序(分治范式参考)
function y = mergesort(x)
  n = numel(x);
  if n <= 1, y = x; return; end
  m = floor(n/2);
  L = mergesort(x(1:m));  R = mergesort(x(m+1:end));
  y = merge(L, R);      % 合并两个有序序列
end
```
关键：子问题**独立**（与 DP 的重叠子问题相区别）；递归深度 O(log n)。

## 4. 分支定界

与回溯的区别：**每步算上下界，剪掉不可能优于当前最优的分支**，且常配合优先队列（最优优先搜索）。
- 0-1 背包分支定界：节点界 = 已选价值 + 剩余物品贪势上界（价值/重量比排序后线性松弛）
- 整数规划：直接用 `glpk` 的 `vartype='II'`（内部即分支定界/割平面），见 `optim-mathematical.md`

## 验证规范

- DP：与暴力枚举小规模对照（n ≤ 20 时穷举可验证）
- 回溯：与已知结果对照（如 8 皇后 = 92）
- 分治：与内置函数对照（排序 vs `sort`）
- 分支定界：与 glpk 整数解对照
