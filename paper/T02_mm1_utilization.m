% pt_T02_mm1_utilization.m
% 论文测试 T02【排队论/利用率分析】
% 来源: Naveen Kumar & Sarla (2024) "Analysis of Idle Time in M/M/1 Queueing
%   System with Arrival and Service Rate Variations" (IJARSCT)
% 论文结论: 到达率上升->空闲时间下降; 服务率上升->空闲时间上升;
%   rho 接近 1 时等待时间急剧增加(非线性)
% 测试: 扫描利用率 rho, 验证等待时间的非线性爆炸与空闲率 1-rho

1;  % 脚本标记(防止整文件被识别为函数文件)
function h = sim_fig()
  if exist('OCTAVE_VERSION', 'builtin') ~= 0
    h = figure('visible', 'off');
    graphics_toolkit(h, 'gnuplot');
  else
    h = figure('Visible', 'off');
  end
end

mu = 1.0;                          % 固定服务率(归一化)
rhos = 0.5:0.05:0.95;
W_theo = 1 ./ (mu - rhos * mu);    % W = 1/(mu-lambda), 论文理论
idle_theo = 1 - rhos;

W_sim = zeros(size(rhos));  idle_sim = zeros(size(rhos));
rand('state', 7);  randn('state', 7);
for i = 1:numel(rhos)
  lam = rhos(i) * mu;
  NC = 20000;  warm = 2000;
  ia = -log(rand(NC,1)) / lam;
  st = -log(rand(NC,1)) / mu;
  arr = cumsum(ia);
  dep = zeros(NC,1); dep(1) = arr(1)+st(1);
  for k = 2:NC
    dep(k) = max(arr(k), dep(k-1)) + st(k);
  end
  W_sim(i) = mean((dep-arr)(warm:end));
  idle_sim(i) = 1 - sum(st(warm:end-1)) / (arr(end)-arr(warm));
end

fprintf('---- 利用率扫描(mu=1, 论文核心命题验证) ----\n');
fprintf('%-8s %-12s %-12s %-10s %-10s\n', 'rho', 'W理论', 'W仿真', '空闲理论', '空闲仿真');
for i = 1:5:numel(rhos)
  fprintf('%-8.2f %-12.2f %-12.2f %-10.2f %-10.2f\n', ...
          rhos(i), W_theo(i), W_sim(i), idle_theo(i), idle_sim(i));
end
fprintf('\n关键观察: rho 从 0.90->0.95, 等待时间从 %.1f -> %.1f (翻倍)\n', W_theo(rhos==0.90), W_theo(rhos==0.95));
fprintf('论文结论复现: 空闲率 = 1-rho 线性下降, 等待时间非线性爆炸。\n');

h1 = sim_fig();
semilogy(rhos, W_theo, 'b-', 'linewidth', 1.5); hold on;
semilogy(rhos, W_sim, 'ro', 'markersize', 5);
grid on;
xlabel('Utilization \rho'); ylabel('Mean Waiting Time (log)');
title('M/M/1: Waiting Time Explosion vs Utilization (Theory=Line, Sim=Dots)');
print(h1, 'pt_T02.png', '-dpng', '-r150');

fprintf('\n工程启示: 高利用率换来的代价是等待时间非线性增长, 容量规划应留余量。\n');
