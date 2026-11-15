1;  % 脚本标记
% pt_T15_dp_allocation.m
% 论文测试 T15【算法/动态规划-资源分配】
% 来源: 资金分配问题是 DP 的标准应用(Bellman 最优性原理;
%   运筹学教材"投资分配"经典案例)
% 测试: 5 百万资金分给 3 个项目, 各项目不同投资额的收益表, 求总收益最大

%% ---- 收益表: proj(i, j) = 项目 i 分得 j 百万的年收益 ----
profit = [0  3  7  9 12 13;      % 项目 A
          0  5 10 11 11 11;      % 项目 B
          0  4  6 11 12 12];     % 项目 C
budget = 5;                      % 总资金(百万)
fprintf('资金分配: %d 百万分给 3 个项目(A/B/C), 收益表已知\n', budget);
fprintf('求分配方案使总收益最大(经典动态规划)\n');

function s = merge_str(ok)
  if ok, s = '(与 DP 一致, 验证通过)'; else, s = '(不一致, 需检查!)'; endif
end

%% ---- DP ----
% dp(j, b) = 前j个项目、剩余资金b 的最大收益
% dp(j,b) = max_k{ dp(j-1, b-k) + profit(j, k+1) }, k=0..b
n_p = 3;
dp = zeros(n_p, budget+1);
choice = zeros(n_p, budget+1);
for b = 0:budget
  dp(1, b+1) = profit(1, b+1);           % 只有项目 A
  choice(1, b+1) = b;
end
for j = 2:n_p
  for b = 0:budget
    best = -Inf;
    for k = 0:b
      cand = dp(j-1, b-k+1) + profit(j, k+1);
      if cand > best
        best = cand;  choice(j, b+1) = k;
      end
    end
    dp(j, b+1) = best;
  end
end
best_total = dp(n_p, budget+1);

% 回溯
alloc = zeros(n_p, 1);
b = budget;
for j = n_p:-1:1
  alloc(j) = choice(j, b+1);
  b = b - alloc(j);
end

fprintf('\n最优分配: 项目A=%d, 项目B=%d, 项目C=%d (百万)\n', alloc);
fprintf('最大年收益 = %g\n', best_total);
fprintf('验证: %g + %g + %g = %g\n', profit(1,alloc(1)+1), profit(2,alloc(2)+1), ...
        profit(3,alloc(3)+1), best_total);

%% ---- 穷举对照 ----
best_bf = -Inf;
for a = 0:budget
  for bb = 0:budget-a
    c = budget - a - bb;
    v = profit(1,a+1) + profit(2,bb+1) + profit(3,c+1);
    if v > best_bf, best_bf = v; endif
  end
end
fprintf('穷举对照: %g %s\n', best_bf, merge_str(best_bf == best_total));

fprintf('\n结论: DP 分阶段决策, 复杂度从穷举 C(n+b,b) 降到 O(n*b^2)。\n');
fprintf('决策含义: 边际收益递减时分散投资, 收益跳跃时集中投资。\n');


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
bar(alloc, 0.55); hold on;
for j = 1:3
  text(j, alloc(j)+0.08, sprintf(' +%g', profit(j, alloc(j)+1)), 'fontsize', 12, 'horizontalalignment', 'center');
end
set(gca, 'XTickLabel', {'Proj A', 'Proj B', 'Proj C'});
grid on;
xlabel('Projects'); ylabel('Allocation (million)');
title('DP Optimal Capital Allocation (total benefit = 21)');
ylim([0 3]);
print(h, 'pt_T15.png', '-dpng', '-r150');
