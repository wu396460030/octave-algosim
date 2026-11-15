% demo_opt_constrained.m
% 用途: 给目标函数与不等式约束，用外点罚函数 + 粒子群求约束最优，并核对可行性
% 依赖: 本技能 scripts/ 目录（pso.m, sim_fig.m, sim_export.m）
% 产出: 终端打印约束最优解与违约量 + [CHECK] 自检 + [KV] 机器可读段 + opt_constrained.png

addpath(fullfile(fileparts(mfilename('fullpath')), '..', 'scripts'));

%% ---- 1. YOUR DATA (edit only here) ----
% 目标：f(x) 越小越好。示例 minimize x1^2 + x2^2
objfun = @(x) x(1)^2 + x(2)^2;
% 约束：g(x) <= 0 全部成立才算可行。示例要求 x1 + x2 >= 1
confun = @(x) 1 - x(1) - x(2);
lb = [-3; -3];                      % 下界
ub = [ 3;  3];                      % 上界
mu = 1e4;                           % 罚因子：越大越贴约束，过大会让搜索面变尖
f_ref = 0.5;                        % 解析最优值，不知道就填 NaN（跳过该条判据）
%% ---- 2. DO NOT EDIT BELOW ----

% ---- 输入校验 ----
if numel(lb) ~= numel(ub)
  error('lb 与 ub 长度不一致（%d vs %d）', numel(lb), numel(ub));
end
if any(lb >= ub)
  error('存在 lb >= ub 的维度：下界必须严格小于上界');
end
if mu <= 0
  error('罚因子必须为正');
end
f0 = objfun((lb + ub) / 2);
g0 = confun((lb + ub) / 2);
if ~isscalar(f0) || ~isfinite(f0)
  error('目标函数返回的不是有限标量（得到 %s）', mat2str(size(f0)));
end
if isempty(g0)
  error('约束函数返回空：至少要有一条约束，无约束问题请用 demo_opt_pso');
end

nv = numel(lb);
penalized = @(x) objfun(x) + mu * sum(max(0, confun(x)) .^ 2);

[xb, ~, hist] = pso(penalized, nv, lb, ub, struct('swarm', 60, 'maxiter', 300, 'seed', 11));

% 结果按真实目标与真实约束重算，不受罚项污染
f_best = objfun(xb);
g_val = confun(xb);
viol_cons = max([0; g_val(:)]);
n_viol = sum(g_val(:) > 1e-4);      % 与下面判据用同一容差，避免"报违反又判可行"

fprintf('约束优化：%d 变量，罚因子 %g\n', nv, mu);
fprintf('最优解 x = %s\n', mat2str(xb(:)', 6));
fprintf('目标值 f = %.6g\n', f_best);
fprintf('约束值 g = %s，最大违约量 %.4g（违反 %d 条）\n', mat2str(g_val(:)', 6), viol_cons, n_viol);

% ---- 出图：目标等值线 + 约束边界（g=0）+ 收敛 ----
if nv ~= 2
  error('本示例的图按 2 变量画（nv = %d）。多维问题请注释掉下面整段出图，只保留终端输出', nv);
end
h = sim_fig();
subplot(1, 2, 1);
x1 = linspace(lb(1), ub(1), 120);
x2 = linspace(lb(2), ub(2), 120);
[X1, X2] = meshgrid(x1, x2);
Z = zeros(size(X1));
G = zeros(size(X1));
for i = 1:numel(x1)
  for j = 1:numel(x2)
    p = [x1(i); x2(j)];
    Z(j, i) = objfun(p);
    G(j, i) = max(0, confun(p));
  end
end
contour(X1, X2, Z, 12); hold on;
contour(X1, X2, G, [0 0], 'r-', 'linewidth', 1.6);
plot(xb(1), xb(2), 'kp', 'markersize', 12, 'linewidth', 2);
grid on; xlabel('x1'); ylabel('x2');
title('Objective Contours + Constraint Boundary (red)');
subplot(1, 2, 2);
semilogy(1:numel(hist), max(abs(hist), 1e-16), 'b-', 'linewidth', 1.5);
grid on; xlabel('Generation'); ylabel('Penalized best');
title('PSO Convergence on Penalty');
sim_export(h, 'opt_constrained.png');

% ---- 自检 ----
npass = 0; ntot = 0;

ntot = ntot + 1;
if viol_cons <= 1e-4
  npass = npass + 1;
  fprintf('[CHECK] 最大违约量 %.4g <= 1e-4 PASS  (解可行)\n', viol_cons);
else
  fprintf(['[CHECK] 最大违约量 %.4g > 1e-4 FAIL  (解不可行: ' ...
           '加大 mu 到 1e6 级, 或把搜索预算加大)\n'], viol_cons);
end

ntot = ntot + 1;
if isnan(f_ref)
  npass = npass + 1;
  fprintf('[CHECK] 未提供解析最优值，跳过目标值校验 PASS\n');
elseif abs(f_best - f_ref) / max(1e-12, abs(f_ref)) <= 0.05
  npass = npass + 1;
  fprintf('[CHECK] f = %.6g 与解析最优 %.6g 相对差 %.2f%% <= 5%% PASS\n', ...
          f_best, f_ref, abs(f_best - f_ref) / abs(f_ref) * 100);
else
  fprintf(['[CHECK] f = %.6g 与解析最优 %.6g 相对差 %.2f%% > 5%% FAIL  ' ...
           '(停在局部最优或罚因子不足: 加粒子数/代数, 或换初值)\n'], ...
          f_best, f_ref, abs(f_best - f_ref) / abs(f_ref) * 100);
end

ntot = ntot + 1;
if all(xb(:) >= lb(:) - 1e-9) && all(xb(:) <= ub(:) + 1e-9)
  npass = npass + 1;
  fprintf('[CHECK] 最优解落在边界内 PASS\n');
else
  fprintf('[CHECK] 最优解越出边界 FAIL  (检查 lb/ub 是否传成了行向量)\n');
end

fprintf('[CHECK] %d/%d PASS\n', npass, ntot);

% ---- 机器可读段（键名规范 kv-v1）----
fprintf('[KV] f_best_cons=%.6g\n', f_best);
fprintf('[KV] viol_cons=%.6g\n', viol_cons);
fprintf('[KV] nfev_cons=%d\n', 60 * 301);
