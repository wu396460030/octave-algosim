function [tour, len] = tsp_2opt(D, max_iter, nstart)
  % TSP_2OPT 旅行商问题：多起点最近邻构造 + 2-opt 局部改进
  % 输入:
  %   D        : n×n 距离矩阵（对称，对角线为 0）
  %   max_iter : 单个起点的 2-opt 最大迭代轮数（默认 200）
  %   nstart   : 起点个数（默认 n，即每个城市都试一次）
  % 输出:
  %   tour : 1×n 巡回序列（城市编号 1-based，不含回到起点的重复点）
  %   len  : 巡回总长度（含返回起点那一程）
  % 说明: 单一最近邻起点容易掉进差的局部最优——8 城实测可差 7% 以上；
  %       多起点取最优是这里性价比最高的改进。n 很大时把 nstart 降到 8~16 控制耗时。

  n = size(D, 1);
  if nargin < 2 || isempty(max_iter), max_iter = 200; end
  if nargin < 3 || isempty(nstart), nstart = n; end
  nstart = min(nstart, n);

  tour = [];
  len = Inf;
  for s = 1:nstart
    [t, L] = two_opt(D, nn_tour(D, s), max_iter);
    if L < len
      len = L;
      tour = t;
    end
  end
end

function t = nn_tour(D, s)
  % 从城市 s 出发的最近邻构造
  n = size(D, 1);
  t = zeros(1, n);
  visited = false(1, n);
  t(1) = s;
  visited(s) = true;
  for k = 2:n
    cur = t(k - 1);
    best = Inf;
    nxt = 0;
    for j = 1:n
      if ~visited(j) && D(cur, j) < best
        best = D(cur, j);
        nxt = j;
      end
    end
    t(k) = nxt;
    visited(nxt) = true;
  end
end

function [t, L] = two_opt(D, t, max_iter)
  % 把 t(i+1..j) 逆转，若总长下降则接受
  n = numel(t);
  L = tour_len(D, t);
  improved = true;
  it = 0;
  while improved && it < max_iter
    improved = false;
    it = it + 1;
    for i = 1:n - 2
      for j = i + 2:n
        if i == 1 && j == n
          continue;              % 整条逆转是恒等变换
        end
        a = t(i);
        b = t(i + 1);
        c = t(j);
        d = t(mod(j, n) + 1);
        delta = D(a, c) + D(b, d) - D(a, b) - D(c, d);
        if delta < -1e-12
          t(i + 1:j) = t(j:-1:i + 1);
          L = L + delta;
          improved = true;
        end
      end
    end
  end
end

function L = tour_len(D, t)
  n = numel(t);
  L = 0;
  for k = 1:n
    L = L + D(t(k), t(mod(k, n) + 1));
  end
end
