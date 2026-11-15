1;  % 脚本标记
% pt_T10_ip_knapsack.m
% 论文测试 T10【运筹优化/整数规划】
% 来源: 0-1 背包问题是整数规划的标准测试问题(Kellerer, Pferschy, Pisinger
%   "Knapsack Problems" Springer 经典著作/大量论文基准)
% 测试: glpk MIP 求解 + 与 DP 穷举最优对照

addpath(fullfile(fileparts(mfilename('fullpath')), '..', 'scripts'));

%% ---- 问题: 10 件物品 0-1 背包 ----
w = [95; 4; 60; 32; 23; 72; 80; 62; 65; 46];      % 重量
v = [55; 10; 47; 5; 4; 50; 8; 61; 85; 87];        % 价值
C = 269;                                          % 容量
n = numel(w);
fprintf('0-1 背包: %d 件物品, 容量 %d\n', n, C);

%% ---- 1. glpk MIP ----
% max v'x s.t. w'x <= C, x ∈ {0,1}
[x_ip, fmin, status] = glpk(-v, w', C, zeros(n,1), ones(n,1), 'U', repmat('I', 1, n), 1);  % vartype 逐变量一字符
fprintf('glpk MIP : 总价值 %g, 状态 %d\n', -fmin, status);
fprintf('  选择物品: %s\n', num2str(find(x_ip)'));

%% ---- 2. DP 对照(脚本库 dp_knapsack, 穷举级正确) ----
[x_dp, best] = dp_knapsack(w, v, C);
fprintf('DP 对照 : 总价值 %g\n', best);
fprintf('  选择物品: %s\n', num2str(find(x_dp)'));

%% ---- 3. 贪心(价值密度)对照: 不保证最优 ----
dens = v ./ w;
[~, order] = sort(dens, 'descend');
x_g = zeros(n,1);  wacc = 0;
for k = order'
  if wacc + w(k) <= C
    x_g(k) = 1;  wacc = wacc + w(k);
  end
end
fprintf('贪心对照: 总价值 %g (演示贪心不保证最优)\n', v' * x_g);

if -fmin == best
  fprintf('\n结论: glpk MIP 与 DP 最优一致(%g), 验证通过。\n', best);
else
  fprintf('\n警告: MIP(%g) 与 DP(%g) 不一致, 需检查!\n', -fmin, best);
end
fprintf('教学点: 贪心解可能次优, 整数规划保证全局最优。\n');

%% ---- 可视化 ----
function h = sim_fig()
  if exist('OCTAVE_VERSION', 'builtin') ~= 0
    h = figure('visible', 'off');
    graphics_toolkit(h, 'gnuplot');
  else
    h = figure('Visible', 'off');
  end
end

h = sim_fig();
bar(1:10, v ./ w, 0.6); hold on;
for k = 1:10
  if x_ip(k) > 0
    plot(k, v(k)/w(k) + 0.15, 'r^', 'markersize', 9, 'markerfacecolor', 'r');
  end
end
grid on;
xlabel('Item index'); ylabel('Value density (v/w)');
title('0-1 Knapsack: Value Density (triangles = selected)');
print(h, 'pt_T10.png', '-dpng', '-r150');
