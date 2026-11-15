1;  % 脚本标记
% pt_T24_sloppy_degenerate.m
% 论文测试 T24【似然面-高维与简并】
% 来源: Gutenkunst, R.N. et al. (2007) "Universally Sloppy Parameter
%   Sensitivities in Systems Biology Models", PLoS Comput Biol 3(10):e189.
%   doi:10.1371/journal.pcbi.0030189
%   公开链接: https://doi.org/10.1371/journal.pcbi.0030189
%   (sloppy model: Fisher 信息矩阵特征值连续跨越多个数量级,
%    参数沿"宽松方向"可以大幅移动而似然几乎不变, 但预测仍然良态)
% 测试: 6 参数线性模型, 设计矩阵奇异值按 10^0..10^-3 对数分布:
%   (1) 引擎 Hessian 谱 = 解析 Fisher 谱 Phi'Phi/sigma^2 (逐特征值 20% 内)
%   (2) 特征值比 ~ 1e6, 引擎形态判定为简并/山脊族
%   (3) 宽松方向 vs 刚性方向: 单位参数移动的似然代价差 ~6 个数量级
%   (4) 预测良态性: 沿最宽松方向动 1.0, 参数动 1.0 而输出只动 s_min

sd = fileparts(mfilename('fullpath'));
addpath(fullfile(sd, '..', 'scripts'));
pkg load statistics;

function s = okstr(ok)
  if ok, s = 'PASS'; else, s = 'FAIL'; end
end

fprintf('T24 高维简并/宽松谱 | Gutenkunst 2007, doi:10.1371/journal.pcbi.0030189\n');

%% ---- 1. 构造 sloppy 设计矩阵(奇异值 10^0..10^-3 对数分布) ----
rand('state', 24);  randn('state', 24);
nobs = 30;  d = 6;
[U0, ~] = svd(randn(nobs, nobs));       % 左正交基
[~, ~, V0] = svd(randn(d, d));          % 右正交基(参数空间)
sv = logspace(0, -3, d)';               % 6 个奇异值跨 3 个数量级
Phi = U0(:, 1:d) * diag(sv) * V0';
sig = 0.01;
theta_true = 0.5 * ones(d, 1);
y = Phi * theta_true + sig * randn(nobs, 1);

J_analytic = (Phi' * Phi) / sig^2;
ev_analytic = sort(eig(J_analytic))';   % eig(矩阵) 直接返回特征值向量
ratio_analytic = ev_analytic(end) / ev_analytic(1);
fprintf('模型: %d 观测, %d 参数, 奇异值 1 -> 1e-3, sigma=%.3f\n', nobs, d, sig);
fprintf('解析 Fisher 特征值: %s (跨度 %.1e)\n', ...
       sprintf('%.2g ', ev_analytic), ratio_analytic);

%% ---- 2. 引擎高维路径: MLE + Hessian 谱 ----
ll = @(th) -0.5 * sum(((y - Phi * th(:)) / sig) .^ 2);
g.lo = -2 * ones(d,1);  g.hi = 3 * ones(d,1);  g.n = 9 * ones(d,1);
opts.nstart = 8;
tic;
S = lik_surface(ll, g, opts);
t_wall = toc;
fprintf('\n引擎(d=%d 高维路径, %.1f s): shape=%s, 特征值比 %.2e\n', ...
       d, t_wall, S.shape, S.diag.ratio);
ev_eng = sort(S.diag.eig(:))';
rel_ev = abs(ev_eng - ev_analytic) ./ ev_analytic;
fprintf('引擎特征值:   %s\n', sprintf('%.2g ', ev_eng));
fprintf('逐特征值相对偏差: 最大 %.1f%%\n', 100 * max(rel_ev));
ok1 = max(rel_ev) < 0.20;
fprintf('(1) Hessian 谱复现 -> %s\n', okstr(ok1));

ok2 = S.diag.ratio >= 1e4 && any(strcmp(S.shape, {'degenerate','ridge'}));
fprintf('(2) 特征值比 %.1e (阈值 1e4, Gutenkunst 实测生物模型 1e6~1e9) -> %s\n', ...
       S.diag.ratio, okstr(ok2));

%% ---- 3. 宽松方向 vs 刚性方向: 单位移动的似然代价 ----
Vf = S.diag.V;                          % 列 = 特征向量(已与特征值同步排序)
[~, ivmin] = min(S.diag.eig);
[~, ivmax] = max(S.diag.eig);
vmin = Vf(:, ivmin);  vmax = Vf(:, ivmax);
% 与解析特征向量对齐符号(sv 降序: 最宽松 = V0 末列, 最刚性 = V0 首列)
if vmin' * V0(:, d) < 0, vmin = -vmin; end
if vmax' * V0(:, 1) < 0, vmax = -vmax; end
cost_min = 2 * (S.Lmax - ll(S.th_hat + vmin));    % 沿最宽松方向动 1.0
cost_max = 2 * (S.Lmax - ll(S.th_hat + vmax));    % 沿最刚性方向动 1.0
fprintf('\n(3) 单位参数移动的 D 代价: 宽松方向 %.2e vs 刚性方向 %.2e (比 %.1e)\n', ...
       cost_min, cost_max, cost_max / max(cost_min, 1e-300));
ok3 = cost_min < 1.0 && cost_max > 1e3;
fprintf('    参数沿宽松方向可大幅漂移而似然不变 -> %s\n', okstr(ok3));

%% ---- 4. 预测良态性(sloppy 的核心论断) ----
pred_move = norm(Phi * vmin);           % 参数动 1.0, 输出只动 norm(Phi*vmin)
pred_stiff = norm(Phi * vmax);
fprintf('(4) 参数动 1.0: 宽松方向输出只动 %.2e (vs 刚性方向 %.2f)\n', ...
       pred_move, pred_stiff);
ok4 = pred_move < 0.01 && pred_stiff > 0.1;
fprintf('    参数不可辨识但预测良态 -> %s\n', okstr(ok4));

%% ---- 5. 出图: 特征值谱 ----
h = figure('visible', 'off');
graphics_toolkit(h, 'gnuplot');
semilogy(1:d, ev_analytic, 'bo-', 'linewidth', 1.2); hold on;
semilogy(1:d, ev_eng, 'rs--', 'linewidth', 1.2);
grid on;
xlabel('eigenvalue index (sorted)'); ylabel('Fisher information eigenvalue');
title('Sloppy Spectrum: Eigenvalues Span Many Orders (Gutenkunst 2007)');
legend('analytic', 'engine Hessian', 'location', 'southwest');
print(h, 'pt_T24.png', '-dpng', '-r150');

%% ---- 汇总 ----
n_pass = ok1 + ok2 + ok3 + ok4;
fprintf('\n==== T24 汇总: %d/4 PASS ====\n', n_pass);
fprintf('判据: 谱复现 %.0f | 跨度判定 %.0f | 宽松/刚性代价 %.0f | 预测良态 %.0f\n', ...
       ok1, ok2, ok3, ok4);
if n_pass == 4
  fprintf('结论: 高维似然面的"简并"不是个别坏参数, 而是谱的连续跨越;\n');
  fprintf('      正确姿势: 报参数组合与预测区间, 不报单参数点值。\n');
end
