% demo_opt_nsga2.m
% 用途: 给两个互相冲突的目标函数，用 NSGA-II 求 Pareto 前沿，并检查前沿质量
% 依赖: 本技能 scripts/ 目录（nsga2.m, sim_fig.m, sim_export.m）
% 产出: 终端打印前沿质量指标 + [CHECK] 自检 + [KV] 机器可读段 + opt_nsga2.png

addpath(fullfile(fileparts(mfilename('fullpath')), '..', 'scripts'));

%% ---- 1. YOUR DATA (edit only here) ----
% 双目标：x 为 nv×1 列向量，返回 2×1（或 1×2）目标值。示例是 ZDT1 基准：
% f1 = x1，g = 1 + 9/8*sum(x(2:nv))，f2 = g*(1 - sqrt(f1/g))，理论前沿 g=1 时 f2 = 1-sqrt(f1)
g_scale = @(x) 1 + 9 / 8 * sum(x(2:end));
objfun = @(x) [x(1); g_scale(x) * (1 - sqrt(x(1) / g_scale(x)))];
nv = 9;                             % 变量维数
lb = zeros(nv, 1);                  % 下界
ub = ones(nv, 1);                   % 上界
pop = 50;                           % 种群规模
gens = 150;                         % 进化代数
%% ---- 2. DO NOT EDIT BELOW ----

% ---- 输入校验 ----
if numel(lb) ~= nv || numel(ub) ~= nv
  error('边界长度与 nv 不一致（lb %d / ub %d / nv %d）', numel(lb), numel(ub), nv);
end
if any(lb >= ub)
  error('存在 lb >= ub 的维度：下界必须严格小于上界');
end
if pop < 4 || mod(pop, 2) ~= 0
  error('pop 必须是不小于 4 的偶数（NSGA-II 按成对交叉），当前 %d', pop);
end
f0 = objfun((lb + ub) / 2);
if numel(f0) ~= 2 || any(~isfinite(f0))
  error('目标函数必须返回 2 个有限值（当前返回 %d 个）：本例只处理双目标', numel(f0));
end

fprintf('NSGA-II：%d 变量，种群 %d，%d 代\n', nv, pop, gens);
rand('state', 5);  randn('state', 5);
[px, pf] = nsga2(objfun, nv, lb, ub, struct('pop', pop, 'gens', gens));

f1 = pf(:, 1);
f2 = pf(:, 2);
nfront = size(px, 1);
f1_span = max(f1) - min(f1);

% ---- 前沿质量：与理论曲线比对（仅 ZDT1 示例成立；换目标函数时这条只作参考）----
f2_theo = 1 - sqrt(max(f1, 0));
err_med = median(abs(f2 - f2_theo));
g_vals = arrayfun(@(i) g_scale(px(i, :)'), 1:nfront);

fprintf('\n---- 前沿质量 ----\n');
fprintf('前沿点数     = %d\n', nfront);
fprintf('f1 覆盖范围  = [%.4f, %.4f]，跨度 %.4f（理论 [0,1]）\n', min(f1), max(f1), f1_span);
fprintf('贴合理论曲线 = 中位偏差 %.3e\n', err_med);
fprintf('g 收敛       = 最大 %.4f（理论最优 1）\n', max(g_vals));

% ---- 出图：前沿 vs 理论 ----
h = sim_fig();
f1s = linspace(0, 1, 400);
plot(f1s, 1 - sqrt(f1s), 'r-', 'linewidth', 1.5); hold on;
plot(f1, f2, 'bo', 'markersize', 5);
grid on;
xlabel('f1'); ylabel('f2');
title(sprintf('NSGA-II on ZDT1: %d points, median err %.4f', nfront, err_med));
sim_export(h, 'opt_nsga2.png');

% ---- 自检 ----
npass = 0; ntot = 0;

ntot = ntot + 1;
if nfront >= 0.5 * pop
  npass = npass + 1;
  fprintf('[CHECK] 前沿点数 %d >= %d PASS  (多样性没塌)\n', nfront, round(0.5 * pop));
else
  fprintf(['[CHECK] 前沿点数 %d < %d FAIL  (前沿塌缩: ' ...
           '加大 pop/gens, 或检查目标函数是否退化成单目标)\n'], nfront, round(0.5 * pop));
end

ntot = ntot + 1;
if f1_span >= 0.8 * (max(ub) - min(lb)) || f1_span >= 0.8
  npass = npass + 1;
  fprintf('[CHECK] f1 跨度 %.4f >= 0.8 PASS  (前沿铺开了)\n', f1_span);
else
  fprintf('[CHECK] f1 跨度 %.4f < 0.8 FAIL  (前沿只覆盖局部: 增大 gens 或检查边界)\n', f1_span);
end

ntot = ntot + 1;
if err_med <= 0.02
  npass = npass + 1;
  fprintf('[CHECK] 中位偏差 %.3e <= 0.02 PASS  (贴合理论前沿)\n', err_med);
else
  fprintf(['[CHECK] 中位偏差 %.3e > 0.02 FAIL  (偏离理论前沿: ' ...
           '代数不足, 或该目标函数本来就没有已知理论解, 此条只作参考)\n'], err_med);
end

fprintf('[CHECK] %d/%d PASS\n', npass, ntot);

% ---- 机器可读段（键名规范 kv-v1）----
fprintf('[KV] nfront=%d\n', nfront);
fprintf('[KV] f1_span=%.6g\n', f1_span);
fprintf('[KV] err_med=%.6g\n', err_med);
fprintf('[KV] f_best_nsga2=%.6g\n', min(f2));
