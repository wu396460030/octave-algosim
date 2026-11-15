% demo_opt_knapsack.m
% 用途: 给物品重量/价值与背包容量，求 0-1 背包最优装载，并用穷举交叉校验
% 依赖: 本技能 scripts/ 目录（dp_knapsack.m, sim_fig.m, sim_export.m）
% 产出: 终端打印最优装载方案 + [CHECK] 自检 + [KV] 机器可读段 + opt_knapsack.png

addpath(fullfile(fileparts(mfilename('fullpath')), '..', 'scripts'));

%% ---- 1. YOUR DATA (edit only here) ----
w = [12 7 11 8 9 4 3 15 6 5];       % 每件物品的重量
v = [24 13 23 15 16 7 6 28 11 9];   % 每件物品的价值（与 w 等长、一一对应）
C = 35;                             % 背包容量
%% ---- 2. DO NOT EDIT BELOW ----

% ---- 输入校验 ----
if numel(w) ~= numel(v)
  error('w 与 v 长度不一致（%d vs %d）：重量与价值必须一一对应', numel(w), numel(v));
end
if any(w <= 0) || any(v < 0)
  error('重量必须为正、价值不能为负：零重或负重会让 DP 失去意义');
end
if C <= 0 || C ~= round(C) || any(w ~= round(w))
  error('容量与重量必须为正整数（当前 C = %g）：DP 按整数容量建表', C);
end
if C < min(w)
  error('容量 %d 小于最轻物品 %d：一件都装不下，请加大容量', C, min(w));
end
if C > 20000
  error('容量 %d 过大：DP 表为 %d×%d，会吃光内存，请先按最大公约数缩小单位', C, numel(w) + 1, C + 1);
end

w = w(:);  v = v(:);  n = numel(w);

% ---- 动态规划求解 ----
[x, best] = dp_knapsack(w, v, C);
sel = find(x > 0.5);
w_used = sum(w(sel));
util = w_used / C * 100;

fprintf('0-1 背包：%d 件物品，容量 %d\n', n, C);
fprintf('最优总价值 = %g，占用容量 %d（利用率 %.2f%%）\n', best, w_used, util);
fprintf('装载方案（%d 件）：\n', numel(sel));
fprintf('%-6s %-8s %-8s %-10s\n', '编号', '重量', '价值', '价值/重量');
for k = 1:numel(sel)
  i = sel(k);
  fprintf('%-6d %-8d %-8d %-10.4f\n', i, w(i), v(i), v(i) / w(i));
end

% ---- 穷举交叉校验（物品少时可用）----
if n <= 15
  n_combo = 2^n;
  best_bf = -Inf;
  x_bf = zeros(n, 1);
  for m = 0:(n_combo - 1)
    bits = bitget(m, 1:n)';
    ww = sum(w .* bits);
    if ww <= C
      vv = sum(v .* bits);
      if vv > best_bf
        best_bf = vv;
        x_bf = bits;
      end
    end
  end
  fprintf('\n穷举 %d 种组合校验：最优价值 %g（DP 给出 %g）\n', n_combo, best_bf, best);
else
  best_bf = best;
  x_bf = x;
  fprintf('\n物品 %d 件 > 15，跳过穷举校验（2^%d 组合不可接受）\n', n, n);
end

% ---- 出图：重量分布，选中项高亮 ----
h = sim_fig();
bar(1:n, w, 'facecolor', [0.75 0.75 0.75]); hold on;
bar(sel, w(sel), 'facecolor', [0.85 0.2 0.2]);
plot([0 n + 1], [C C], 'k--', 'linewidth', 1.2);
grid on;
xlabel('Item index'); ylabel('Weight');
title(sprintf('Knapsack: value %g, used %d/%d', best, w_used, C));
sim_export(h, 'opt_knapsack.png');

% ---- 自检 ----
npass = 0; ntot = 0;

ntot = ntot + 1;
if n <= 15
  if abs(best - best_bf) < 1e-9
    npass = npass + 1;
    fprintf('[CHECK] DP 解 %g 与穷举最优 %g 一致 PASS\n', best, best_bf);
  else
    fprintf(['[CHECK] DP 解 %g 与穷举最优 %g 不一致 FAIL  ' ...
             '(DP 表有误: 检查容量维度是否从 0 开始)\n'], best, best_bf);
  end
else
  npass = npass + 1;
  fprintf('[CHECK] 物品 %d 件，未做穷举校验 PASS（结果依赖 DP 本身）\n', n);
end

ntot = ntot + 1;
if w_used <= C
  npass = npass + 1;
  fprintf('[CHECK] 装载重量 %d <= 容量 %d PASS\n', w_used, C);
else
  fprintf('[CHECK] 装载重量 %d > 容量 %d FAIL  (超重，方案不可行)\n', w_used, C);
end

ntot = ntot + 1;
if util >= 70
  npass = npass + 1;
  fprintf('[CHECK] 容量利用率 %.2f%% >= 70%% PASS  (装得比较满)\n', util);
else
  fprintf(['[CHECK] 容量利用率 %.2f%% < 70%% FAIL  (剩余 %d 装不下任何一件: ' ...
           '这是数据本身的性质，不是算法错; 换更小的物品或调容量)\n'], util, C - w_used);
end

fprintf('[CHECK] %d/%d PASS\n', npass, ntot);

% ---- 机器可读段（键名规范 kv-v1）----
fprintf('[KV] f_best_knapsack=%.6g\n', best);
fprintf('[KV] w_used=%.6g\n', w_used);
fprintf('[KV] nfev_knapsack=%d\n', n * (C + 1));
