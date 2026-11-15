% demo_graph_tsp.m
% 用途: 给 n 个城市坐标，求最短巡回路线（最近邻构造 + 2-opt 改进），并与穷举最优对照
% 依赖: 包内 scripts/tsp_2opt.m；出图走 sim_fig（Octave/MATLAB 通用）
% 产出: 终端打印巡回序列与总长 + [CHECK] 自检 + [KV] 机器可读段 + graph_tsp.png

addpath(fullfile(fileparts(mfilename('fullpath')), '..', 'scripts'));

%% ---- 1. YOUR DATA (edit only here) ----
% 每行一个城市：[x 坐标 y 坐标]；城市数 = 行数，编号按行序从 1 开始
city = [ 0  0;
         1  5;
         3  1;
         4  4;
         6  2;
         7  6;
         9  1;
        10  4];
%% ---- 2. DO NOT EDIT BELOW ----

% ---- 输入校验：说清哪里错、怎么改 ----
if size(city, 2) ~= 2
  error('坐标必须是 2 列 [x y]，现在 %d 列', size(city, 2));
end
if isempty(city)
  error('城市表为空');
end
if any(isnan(city(:)))
  error(['坐标含 NaN。若 CSV 第 1 行是表头，dlmread 第 3 个参数要写 1（跳过 1 行）；' ...
         '无表头则写 0']);
end
if any(~isfinite(city(:)))
  error('坐标含 Inf：请检查是否把"没有数据"填成了 Inf');
end
n = size(city, 1);
if n < 3
  error('只有 %d 个城市：少于 3 个时巡回路线唯一，无需优化', n);
end
for i = 1:n
  for j = i + 1:n
    if norm(city(i, :) - city(j, :)) < 1e-12
      error('第 %d 个与第 %d 个城市坐标完全重合：先合并这两个点', i, j);
    end
  end
end

% ---- 距离矩阵（欧氏距离；换成路网距离就把 D 覆盖掉即可）----
D = zeros(n);
for i = 1:n
  for j = 1:n
    D(i, j) = sqrt(sum((city(i, :) - city(j, :)) .^ 2));
  end
end

% ---- 最近邻 + 2-opt ----
[tour, len] = tsp_2opt(D);

% ---- 自洽：逐段累加（含回到起点那一程）----
len_check = 0;
for k = 1:n
  len_check = len_check + D(tour(k), tour(mod(k, n) + 1));
end

% ---- 最优性：n<=8 时穷举全部巡回（固定城市 1 为起点，其余 (n-1)! 种）----
best = Inf;
nperm = 0;
if n <= 8
  P = perms(2:n);
  nperm = size(P, 1);
  for r = 1:nperm
    t = [1 P(r, :)];
    L = 0;
    for k = 1:n - 1
      L = L + D(t(k), t(k + 1));
    end
    L = L + D(t(n), t(1));
    if L < best
      best = L;
    end
  end
else
  warning('n = %d > 8，跳过穷举校验（(n-1)! 太大）；只能比较 2-opt 与最近邻的改进量', n);
end

if isfinite(best)
  gap_pct = 100 * (len - best) / best;
  if abs(gap_pct) < 1e-9
    gap_pct = 0;          % 浮点噪声，别显示成 -0.0000%
  end
else
  gap_pct = NaN;
end

fprintf('旅行商问题：%d 个城市\n', n);
fprintf('巡回序列 = %s（回到 1 收尾）\n', mat2str(tour));
fprintf('巡回总长 = %.6g\n', len);
if isfinite(best)
  fprintf('穷举对照：%d 种巡回，最优 = %.6g，超出 = %.4f%%\n', nperm, best, gap_pct);
end

% ---- 出图：城市 + 巡回闭合折线 ----
h = sim_fig(); hold on;
tclose = [tour tour(1)];
plot(city(tclose, 1), city(tclose, 2), '-', 'linewidth', 1.6, 'color', [0.15 0.45 0.85]);
plot(city(:, 1), city(:, 2), 'o', 'markersize', 8, 'markerfacecolor', 'r');
for i = 1:n
  text(city(i, 1) + 0.25, city(i, 2) + 0.25, sprintf('C%d', i), 'fontsize', 10);
end
axis equal; grid on;
xlabel('x'); ylabel('y');
title(sprintf('TSP tour   n = %d   length = %.4g', n, len));
sim_export(h, 'graph_tsp.png');

% ---- 自检 ----
npass = 0; ntot = 0;

ntot = ntot + 1;
if numel(unique(tour)) == n && all(tour >= 1) && all(tour <= n)
  npass = npass + 1;
  fprintf('[CHECK] 巡回是 1..%d 的排列（每城市恰好访问一次）PASS\n', n);
else
  fprintf('[CHECK] 巡回不是合法排列（%s）FAIL（有城市重复或遗漏）\n', mat2str(tour));
end

ntot = ntot + 1;
if abs(len_check - len) < 1e-9
  npass = npass + 1;
  fprintf('[CHECK] 逐段距离累加 = %.6g 与总长一致 PASS\n', len_check);
else
  fprintf('[CHECK] 逐段累加 %.6g != 总长 %.6g FAIL（长度更新有误）\n', len_check, len);
end

ntot = ntot + 1;
if isfinite(best)
  if gap_pct <= 1
    npass = npass + 1;
    fprintf('[CHECK] 相对穷举最优超出 %.4f%% <= 1%% PASS\n', gap_pct);
  else
    fprintf(['[CHECK] 相对穷举最优超出 %.4f%% > 1%% FAIL  ' ...
             '(2-opt 停在局部最优：增大 max_iter，或多起点重启)\n'], gap_pct);
  end
else
  fprintf('[CHECK] n = %d > 8，穷举校验跳过（未验证项）\n', n);
end

fprintf('[CHECK] %d/%d PASS\n', npass, ntot);

% ---- 机器可读段（键名规范 kv-v1）----
fprintf('[KV] tsp_len=%.6g\n', len);
if isfinite(best)
  fprintf('[KV] tsp_gap_pct=%.6g\n', gap_pct);
end
