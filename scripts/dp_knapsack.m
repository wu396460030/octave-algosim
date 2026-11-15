function [x, best] = dp_knapsack(w, v, C)
  % DP_KNAPSACK 0-1 背包问题动态规划
  % 输入:
  %   w : n×1 物品重量
  %   v : n×1 物品价值
  %   C : 容量
  % 输出:
  %   x    : n×1 0/1 选择向量
  %   best : 最大总价值
  % 实测: w=[2 3 4 5], v=[3 4 5 6], C=5 -> x=[1 1 0 0], best=7

  w = w(:);  v = v(:);
  n = numel(w);

  % dp(i,j) = 前 i 件、容量 j 的最大价值
  dp = zeros(n+1, C+1);
  for i = 1:n
    for j = 0:C
      dp(i+1, j+1) = dp(i, j+1);                 % 不选第 i 件
      if j >= w(i)
        cand = dp(i, j - w(i) + 1) + v(i);       % 选第 i 件
        if cand > dp(i+1, j+1)
          dp(i+1, j+1) = cand;
        end
      end
    end
  end
  best = dp(n+1, C+1);

  % 回溯选择方案(容量维度倒序追溯)
  x = zeros(n, 1);
  j = C;
  for i = n:-1:1
    if dp(i+1, j+1) ~= dp(i, j+1)               % 选了第 i 件
      x(i) = 1;
      j = j - w(i);
    end
  end
end
