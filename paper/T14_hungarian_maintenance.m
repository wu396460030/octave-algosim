1;  % 脚本标记
% pt_T14_hungarian_maintenance.m
% 论文测试 T14【图论算法/二分图匹配/指派问题】
% 来源: 维修队任务分配是指派问题标准应用(Kuhn(1955) 匈牙利算法原始论文
%   语境; 运筹学教材标准案例)
% 测试: 4 工人 x 4 任务的耗时矩阵, 求最小总工时指派

addpath(fullfile(fileparts(mfilename('fullpath')), '..', 'scripts'));

%% ---- 1. 耗时矩阵 ----
cost = [9  2  7  8;
        6  4  3  7;
        5  8  1  8;
        7  6  9  4];
workers = {'张师傅', '李师傅', '王师傅', '赵师傅'};
tasks = {'泵检修', '阀门更换', '仪表校准', '管道疏通'};
fprintf('维修任务分配: 4 工人 x 4 任务(数字=耗时小时)\n');
fprintf('穷举可验证 24 种排列的全局最优\n');

%% ---- 2. 匈牙利算法 ----
[assign, total] = hungarian(cost);
fprintf('\n最优指派(总工时 %g 小时):\n', total);
for i = 1:4
  fprintf('  %s -> %s (%g h)\n', workers{i}, tasks{assign(i)}, cost(i, assign(i)));
end

%% ---- 3. 穷举对照(4~=24 种) ----
perms = [1 2 3 4; 1 2 4 3; 1 3 2 4; 1 3 4 2; 1 4 2 3; 1 4 3 2;
         2 1 3 4; 2 1 4 3; 2 3 1 4; 2 3 4 1; 2 4 1 3; 2 4 3 1;
         3 1 2 4; 3 1 4 2; 3 2 1 4; 3 2 4 1; 3 4 1 2; 3 4 2 1;
         4 1 2 3; 4 1 3 2; 4 2 1 3; 4 2 3 1; 4 3 1 2; 4 3 2 1];
vals = zeros(24, 1);
for p = 1:24
  vals(p) = cost(1, perms(p,1)) + cost(2, perms(p,2)) + cost(3, perms(p,3)) + cost(4, perms(p,4));
end
fprintf('穷举对照: 24 种排列最小值 = %g\n', min(vals));
if total == min(vals)
  fprintf('验证通过: 匈牙利算法达到全局最优\n');
end

fprintf('\n结论: O(n^3) 的匈牙利算法与 O(n!) 穷举结果一致。\n');
fprintf('决策含义: 一一对应型资源分配(人-任务/机器-订单)的最优工具。\n');

%% ---- 可视化 ----
function h = sim_fig()
  if exist('OCTAVE_VERSION', 'builtin') ~= 0
    h = figure('visible', 'off');
    graphics_toolkit(h, 'gnuplot');
  else
    h = figure('Visible', 'off');
  end
end

h = sim_fig(); hold on;
% 网格点: 横=任务 纵=工人, 点大小映射耗时
for i = 1:4
  for j = 1:4
    if assign(i) == j
      plot(j, i, 'r^', 'markersize', 16, 'markerfacecolor', 'r');
    else
      plot(j, i, 'o', 'markersize', 6 + cost(i,j), 'markerfacecolor', [0.75 0.75 0.9]);
    end
    text(j, i - 0.32, sprintf('%dh', cost(i,j)), 'fontsize', 9, ...
         'horizontalalignment', 'center');
  end
end
for i = 1:4
  text(0.35, i, workers{i}, 'fontsize', 10, 'horizontalalignment', 'right');
end
for j = 1:4
  text(j, 4.55, tasks{j}, 'fontsize', 10, 'horizontalalignment', 'center');
end
axis([0 5 0.4 5]); grid on;
xlabel('Tasks'); ylabel('Workers');
title('Maintenance Assignment: Red Triangles = Optimal (point size = hours)');
print(h, 'pt_T14.png', '-dpng', '-r150');
