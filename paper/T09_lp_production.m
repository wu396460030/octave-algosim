1;  % 脚本标记
% pt_T09_lp_production.m
% 论文测试 T09【运筹优化/线性规划】
% 来源: 生产计划问题是 LP 教材与论文的标准案例(Hillier & Lieberman
%   "Introduction to Operations Research" 经典两产品问题)
% 问题: 两产品共享生产线工时与原料, 最大化利润
% 测试: glpk 求解 + 影子价格(灵敏度)

%% ---- 问题定义 ----
% max 300x1 + 500x2  (利润)
% s.t. x1 + 2x2 <= 200   (工时)
%      3x1 + 2x2 <= 360   (原料)
%      x1, x2 >= 0
% 理论最优: 顶点法 x1=80, x2=60, 利润=54000
c = [-300; -500];
A = [1 2; 3 2];
b = [200; 360];
lb = [0; 0];  ub = [1e6; 1e6];

[x, fmin, status, extra] = glpk(c, A, b, lb, ub, 'UU', 'CC', 1);
fprintf('问题: max 300x1+500x2 s.t. x1+2x2<=200, 3x1+2x2<=360\n');
fprintf('LP 最优解: x1=%.0f, x2=%.0f, 利润=%.0f (理论 54000)\n', x(1), x(2), -fmin);
fprintf('求解状态: %d (0=最优)\n', status);

% 影子价格(对偶): 每增加 1 单位工时/原料的利润增量
fprintf('\n影子价格(对偶变量):\n');
fprintf('  工时约束: %.1f 元/工时\n', extra.lambda(1) * (-1));
fprintf('  原料约束: %.1f 元/单位原料\n', extra.lambda(2) * (-1));

% 灵敏度验证: 原料 +20 -> 利润增量应 = 20*影子价格
[x2r, f2] = glpk(c, A, b + [0; 20], lb, ub, 'UU', 'CC', 1);
fprintf('\n验证: 原料 +20 -> 利润 %.0f (增量 %.0f, 预期 %.0f)\n', ...
        -f2, -f2-(-fmin), 20 * abs(extra.lambda(2)));

fprintf('\n结论: LP 给出最优生产组合; 影子价格指出瓶颈资源(扩产依据)。\n');
fprintf('决策含义: 影子价格高的资源是瓶颈, 增加其供给收益最大。\n');

%% ---- 可视化 ----
function h = sim_fig()
  if exist('OCTAVE_VERSION', 'builtin') ~= 0
    h = figure('visible', 'off');
    graphics_toolkit(h, 'gnuplot');
  else
    h = figure('Visible', 'off');
  end
end

x = [0 0 120 200 0]; y = [0 100 80 0 0];       % 可行域顶点
h = sim_fig();
fill(x, y, [0.85 0.9 1.0]); hold on;
plot(x, y, 'b-', 'linewidth', 1.3);
for k = 1:8
  plot(linspace(0,200,100), max(0, (54000-300*linspace(0,200,100))/500), 'g-', 'linewidth', 0.5);
  break;
end
plot(80, 60, 'r^', 'markersize', 12, 'markerfacecolor', 'r');
text(85, 63, '(80, 60)  profit=54000', 'fontsize', 11);
axis([0 220 0 120]); grid on;
xlabel('x1 (product A)'); ylabel('x2 (product B)');
title('LP Feasible Region and Optimal Vertex');
print(h, 'pt_T09.png', '-dpng', '-r150');
