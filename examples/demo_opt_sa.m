% demo_opt_sa.m
% 用途: 给自己的目标函数与初值，用模拟退火搜索全局最优，并报告多次独立运行的统计量
% 依赖: 本技能 scripts/ 目录（simulated_annealing.m, sim_fig.m, sim_export.m）
% 产出: 终端打印最优解与稳定性统计 + [CHECK] 自检 + [KV] 机器可读段 + opt_sa.png

addpath(fullfile(fileparts(mfilename('fullpath')), '..', 'scripts'));

%% ---- 1. YOUR DATA (edit only here) ----
% 目标函数：x 为 n×1 列向量，返回标量。示例是 Rastrigin，全局最优 f=0 @ x=0
fitfun = @(x) 10 * numel(x) + sum(x .^ 2 - 10 * cos(2 * pi * x));
x0 = [4; 4];                        % 初值（SA 是单点游走，起点会影响耗时）
lb = [-5.12; -5.12];                % 下界，[] 表示不限
ub = [ 5.12;  5.12];                % 上界，[] 表示不限
T0 = 100;                           % 初始温度（量级取目标函数值的典型跨度）
alpha = 0.98;                       % 降温系数：越接近 1 越慢越稳
inner = 100;                        % 每个温度步的内循环次数
nruns = 5;                          % 独立运行次数（单次结果不可信，至少 5 次）
f_good = 0.5;                       % "算满意"的目标值门限，用于统计达标次数
%% ---- 2. DO NOT EDIT BELOW ----

% ---- 输入校验 ----
if isempty(lb) ~= isempty(ub)
  error('lb 与 ub 必须同时给出或同时留空（当前 lb %d 个、ub %d 个）', numel(lb), numel(ub));
end
if ~isempty(lb) && (numel(lb) ~= numel(x0) || numel(ub) ~= numel(x0))
  error('边界长度与初值长度不一致（x0 %d / lb %d / ub %d）', numel(x0), numel(lb), numel(ub));
end
if T0 <= 0 || alpha <= 0 || alpha >= 1
  error('温度参数不合法：要求 T0 > 0 且 0 < alpha < 1（alpha=1 永远不降温）');
end
if inner < 1 || nruns < 2
  error('inner 至少为 1，nruns 至少为 2（否则看不出随机性）');
end
f0 = fitfun(x0(:));
if ~isscalar(f0) || ~isfinite(f0)
  error('目标函数返回的不是有限标量（得到 %s）', mat2str(size(f0)));
end

opts = struct('alpha', alpha, 'inner', inner, 'Tmin', 1e-4);
if ~isempty(lb)
  opts.lb = lb(:);
  opts.ub = ub(:);
end

% ---- 单次运行（留收敛曲线）----
[xb, fb, hist] = simulated_annealing(fitfun, x0(:), T0, setfield(opts, 'seed', 7));
fprintf('目标函数: %d 维，初始温度 %g，降温 %.3f，内循环 %d\n', numel(x0), T0, alpha, inner);
fprintf('共 %d 个温度步，约 %d 次函数评估\n', numel(hist), inner * numel(hist));
fprintf('最优解 x = %s\n', mat2str(xb(:)', 6));
fprintf('最优值 f = %.6g\n', fb);

% ---- 稳健性：nruns 次独立运行 ----
runs = zeros(nruns, 1);
for k = 1:nruns
  [~, runs(k)] = simulated_annealing(fitfun, x0(:), T0, setfield(opts, 'seed', 200 + k));
end
f_best = min(runs);
f_worst = max(runs);
f_mean = mean(runs);
f_std = std(runs);
n_good = sum(runs <= f_good);

% ---- 随机采样基准：最优值必须明显好于"瞎猜" ----
n_rand = 2000;
rand('state', 3);
if isempty(lb)
  Xr = x0(:)' + 5 * (2 * rand(n_rand, numel(x0)) - 1);
else
  Xr = lb(:)' + rand(n_rand, numel(x0)) .* (ub(:)' - lb(:)');
end
fr = zeros(n_rand, 1);
for i = 1:n_rand
  fr(i) = fitfun(Xr(i, :)');
end
f_rand_best = min(fr);

fprintf('\n---- %d 次独立运行 ----\n', nruns);
fprintf('最优 %.6g   均值 %.6g   标准差 %.6g   最差 %.6g\n', f_best, f_mean, f_std, f_worst);
fprintf('达标次数（f <= %g）= %d / %d\n', f_good, n_good, nruns);
fprintf('随机采样 %d 个点的最好值 %.6g（作为对照基准）\n', n_rand, f_rand_best);

% ---- 出图：降温收敛曲线 + 各次运行结果 ----
h = sim_fig();
subplot(2, 1, 1);
semilogy(1:numel(hist), max(abs(hist), 1e-16), 'r-', 'linewidth', 1.5);
grid on; xlabel('Temperature step'); ylabel('Best |f|');
title(sprintf('SA Convergence  (T0 = %g, alpha = %.3f)', T0, alpha));
subplot(2, 1, 2);
bar(1:nruns, max(abs(runs), 1e-16));
grid on; xlabel('Run'); ylabel('Best |f|');
title('Independent Runs: Best Objective');
sim_export(h, 'opt_sa.png');

% ---- 自检 ----
npass = 0; ntot = 0;

ntot = ntot + 1;
if hist(end) <= hist(1)
  npass = npass + 1;
  fprintf('[CHECK] 末步最优 %.6g <= 首步 %.6g PASS  (确实在下降)\n', hist(end), hist(1));
else
  fprintf(['[CHECK] 末步最优 %.6g > 首步 %.6g FAIL  ' ...
           '(记的是历史最优, 不可能上升: 检查 hist 是否被覆盖)\n'], hist(end), hist(1));
end

ntot = ntot + 1;
if numel(hist) >= 20
  npass = npass + 1;
  fprintf('[CHECK] 温度步数 %d >= 20 PASS  (降温足够细)\n', numel(hist));
else
  fprintf(['[CHECK] 温度步数 %d < 20 FAIL  (降温太快, 退火退成了爬山: ' ...
           '把 alpha 调大或 Tmin 调小)\n'], numel(hist));
end

ntot = ntot + 1;
if f_best <= 0.1 * f_rand_best
  npass = npass + 1;
  fprintf('[CHECK] f_best = %.6g <= 随机基准的 10%% (%.6g) PASS  (搜索确实有效)\n', ...
          f_best, 0.1 * f_rand_best);
else
  fprintf(['[CHECK] f_best = %.6g > 随机基准的 10%% (%.6g) FAIL  ' ...
           '(没搜出明显更好的解: 加大 inner, 或把 alpha 调到 0.99 让降温更慢)\n'], ...
          f_best, 0.1 * f_rand_best);
end

ntot = ntot + 1;
if n_good >= ceil(0.6 * nruns)
  npass = npass + 1;
  fprintf('[CHECK] %d/%d 次达到 f <= %g PASS  (不是靠一次运气)\n', n_good, nruns, f_good);
else
  fprintf(['[CHECK] 只有 %d/%d 次达到 f <= %g FAIL  (命中率偏低: ' ...
           '加大 inner 或 nruns, 或换用 PSO 处理低维多峰)\n'], n_good, nruns, f_good);
end

fprintf('[CHECK] %d/%d PASS\n', npass, ntot);
fprintf('解读: SA 是单点游走, 运行间离散度天然比 PSO 大; 报告均值/最差/达标率比单次最优可靠。\n');
fprintf('      低维多峰问题上优先用 demo_opt_pso; SA 的强项是高维、离散、需要跳出深谷的情形。\n');

% ---- 机器可读段（键名规范 kv-v1）----
fprintf('[KV] f_best_sa=%.6g\n', f_best);
fprintf('[KV] f_mean_sa=%.6g\n', f_mean);
fprintf('[KV] f_std_sa=%.6g\n', f_std);
fprintf('[KV] f_worst_sa=%.6g\n', f_worst);
fprintf('[KV] nfev_sa=%d\n', inner * numel(hist) * nruns);
