% demo_opt_pso.m
% 用途: 给自己的目标函数与变量边界，用粒子群搜索全局最优，并报告多次独立运行的统计量
% 依赖: 本技能 scripts/ 目录（pso.m, sim_fig.m, sim_export.m）
% 产出: 终端打印最优解与稳定性统计 + [CHECK] 自检 + [KV] 机器可读段 + opt_pso.png

addpath(fullfile(fileparts(mfilename('fullpath')), '..', 'scripts'));

%% ---- 1. YOUR DATA (edit only here) ----
% 目标函数：x 为 nv×1 列向量，返回标量。示例是 Rastrigin，全局最优 f=0 @ x=0
fitfun = @(x) 10 * numel(x) + sum(x .^ 2 - 10 * cos(2 * pi * x));
nv = 2;                             % 变量维数
lb = [-5.12; -5.12];                % 下界（nv×1）
ub = [ 5.12;  5.12];                % 上界（nv×1）
swarm = 40;                         % 粒子数
maxiter = 200;                      % 迭代代数
nruns = 10;                         % 独立运行次数（单次结果不可信，必须看统计）
f_good = 0.5;                       % "算满意"的目标值门限，用于统计达标率
%% ---- 2. DO NOT EDIT BELOW ----

% ---- 输入校验 ----
if numel(lb) ~= nv || numel(ub) ~= nv
  error('边界长度与 nv 不一致（lb %d / ub %d / nv %d）：lb、ub 都必须是 nv×1', ...
        numel(lb), numel(ub), nv);
end
if any(lb >= ub)
  error('存在 lb >= ub 的维度：下界必须严格小于上界');
end
if swarm < 4 || maxiter < 1 || nruns < 1
  error('swarm 至少 4，maxiter 与 nruns 至少 1');
end
f0 = fitfun((lb + ub) / 2);
if ~isscalar(f0) || ~isfinite(f0)
  error('目标函数返回的不是有限标量（得到 %s）：请检查 sum/下标是否漏写', mat2str(size(f0)));
end

% ---- 单次运行（留收敛曲线）----
[xb, fb, hist] = pso(fitfun, nv, lb, ub, struct('swarm', swarm, 'maxiter', maxiter, 'seed', 7));
fprintf('目标函数: %d 维，%d 粒子 × %d 代\n', nv, swarm, maxiter);
fprintf('最优解 x = %s\n', mat2str(xb(:)', 6));
fprintf('最优值 f = %.6g\n', fb);

% ---- 稳健性：nruns 次独立运行 ----
runs = zeros(nruns, 1);
for k = 1:nruns
  [~, runs(k)] = pso(fitfun, nv, lb, ub, ...
                     struct('swarm', swarm, 'maxiter', maxiter, 'seed', 100 + k));
end
f_best = min(runs);
f_worst = max(runs);
f_mean = mean(runs);
f_std = std(runs);
n_good = sum(runs <= f_good);

% ---- 随机采样基准：最优值必须明显好于"瞎猜" ----
n_rand = 2000;
rand('state', 3);
Xr = lb' + rand(n_rand, nv) .* (ub' - lb');
fr = zeros(n_rand, 1);
for i = 1:n_rand
  fr(i) = fitfun(Xr(i, :)');
end
f_rand_best = min(fr);

fprintf('\n---- %d 次独立运行 ----\n', nruns);
fprintf('最优 %.6g   均值 %.6g   标准差 %.6g   最差 %.6g\n', f_best, f_mean, f_std, f_worst);
fprintf('达标次数（f <= %g）= %d / %d\n', f_good, n_good, nruns);
fprintf('随机采样 %d 个点的最好值 %.6g（作为对照基准）\n', n_rand, f_rand_best);

% ---- 出图：收敛曲线 + 各次运行结果 ----
h = sim_fig();
subplot(2, 1, 1);
semilogy(1:numel(hist), max(abs(hist), 1e-16), 'b-', 'linewidth', 1.5);
grid on; xlabel('Generation'); ylabel('Best |f|');
title(sprintf('PSO Convergence  (%d vars, %d particles)', nv, swarm));
subplot(2, 1, 2);
bar(1:nruns, max(abs(runs), 1e-16));
grid on; xlabel('Run'); ylabel('Best |f|');
title('Independent Runs: Best Objective');
sim_export(h, 'opt_pso.png');

% ---- 自检 ----
npass = 0; ntot = 0;

ntot = ntot + 1;
if f_best <= f_rand_best
  npass = npass + 1;
  fprintf('[CHECK] f_best = %.6g <= 随机基准 %.6g PASS  (搜索确实有效)\n', f_best, f_rand_best);
else
  fprintf(['[CHECK] f_best = %.6g > 随机基准 %.6g FAIL  (没搜到比瞎猜更好的解: ' ...
           '加大 swarm/maxiter, 或缩小边界)\n'], f_best, f_rand_best);
end

ntot = ntot + 1;
if n_good >= ceil(0.6 * nruns)
  npass = npass + 1;
  fprintf('[CHECK] %d/%d 次达到 f <= %g PASS  (不是靠一次运气)\n', n_good, nruns, f_good);
else
  fprintf(['[CHECK] 只有 %d/%d 次达到 f <= %g FAIL  (命中率偏低: ' ...
           '加大 swarm 或 maxiter; 维数越高越容易停在局部最优)\n'], n_good, nruns, f_good);
end

ntot = ntot + 1;
if all(xb(:) >= lb(:) - 1e-9) && all(xb(:) <= ub(:) + 1e-9)
  npass = npass + 1;
  fprintf('[CHECK] 最优解落在边界内 PASS\n');
else
  fprintf('[CHECK] 最优解越出边界 FAIL  (检查 lb/ub 是否传成了行向量)\n');
end

fprintf('[CHECK] %d/%d PASS\n', npass, ntot);
fprintf('解读: 最优值看 f_best, 可靠性看达标率与最差值; 只报单次最优的结论不可采信。\n');
fprintf('      维数升到 6 以上时命中率会明显下降, 那时应加大 swarm 或改用多起点策略。\n');

% ---- 机器可读段（键名规范 kv-v1）----
fprintf('[KV] f_best_pso=%.6g\n', f_best);
fprintf('[KV] f_mean_pso=%.6g\n', f_mean);
fprintf('[KV] f_std_pso=%.6g\n', f_std);
fprintf('[KV] f_worst_pso=%.6g\n', f_worst);
fprintf('[KV] nfev_pso=%d\n', swarm * (maxiter + 1) * nruns);
