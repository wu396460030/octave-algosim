% demo_fit_rbf.m
% 用途: 给少量 (x,y) 采样点，建 RBF 径向基代理模型，在密集网格上给出连续预测并做留一交叉验证
% 依赖: 包内 scripts/rbf_surrogate.m；出图走 sim_fig（Octave/MATLAB 通用）
% 产出: 终端打印核宽与交叉验证误差 + [CHECK] 自检 + [KV] 机器可读段 + fit_rbf.png

addpath(fullfile(fileparts(mfilename('fullpath')), '..', 'scripts'));

%% ---- 1. YOUR DATA (edit only here) ----
% 少量点：直接改下面两行数字（x 与 y 个数必须相同，且 x 不重复）
x = [0 0.8 1.6 2.4 3.2 4.0 4.9 5.8 6.7 7.6 8.7 10];
y = [0.0000 0.6707 0.6299 0.1419 -0.2889 -0.3665 ...
     -0.1153 0.1469 0.1841 0.0449 -0.0965 -0.0440];
% 大量点：注释掉上面两行，改用下面这行读 CSV。dlmread 第 3 个参数 = 跳过几行表头
% d = dlmread('my_data.csv', ',', 1, 0); x = d(:,1); y = d(:,2);
sigma = [];   % 核宽：留空 = 按平均最近邻距离自适应；手填则如 sigma = 1.5
%% ---- 2. DO NOT EDIT BELOW ----

% ---- 输入校验：说清哪里错、怎么改 ----
xc = x(:);  yc = y(:);
N = numel(xc);
if numel(xc) ~= numel(yc)
  error('x 与 y 长度不一致（%d vs %d）：请检查是否漏填一行，或 CSV 少了一列', numel(xc), numel(yc));
end
if any(isnan(xc)) || any(isnan(yc))
  error(['数据含 NaN。若 CSV 第 1 行是表头，dlmread 第 3 个参数要写 1（跳过 1 行）；' ...
         '无表头则写 0']);
end
if any(~isfinite(xc)) || any(~isfinite(yc))
  error('数据含 Inf：请检查是否把"没有数据"填成了 Inf');
end
if N < 5
  error('只有 %d 个点，RBF 代理模型至少需要 5 个点（少于 5 个直接插值即可，不必建模）', N);
end
if numel(unique(xc)) < N
  error('x 有重复值：RBF 插值要求每个 x 唯一，请合并重复采样点');
end
if ~isempty(sigma) && sigma <= 0
  error('sigma 必须为正（现在是 %.4g）：核宽越小越贴合采样点但越容易振荡', sigma);
end

[xc, isrt] = sort(xc);  yc = yc(isrt);

% ---- 核宽：默认取平均最近邻距离的 2 倍（平滑优先，全域预测更稳）----
if isempty(sigma)
  nn = zeros(N, 1);
  for i = 1:N
    dd = abs(xc - xc(i));
    dd(i) = Inf;
    nn(i) = min(dd);
  end
  sig = max(2 * mean(nn), 1e-8);
else
  sig = sigma;
end

% ---- 建代理模型，再看它在采样点上的重建精度 ----
surro = rbf_surrogate(xc, yc, struct('sigma', sig));
res_tr = yc - surro(xc);
max_tr = max(abs(res_tr));

% ---- 留一交叉验证：每次去掉一个点建模型，预测被去掉的那个点 ----
% 这是没有真值可对照时唯一可靠的自检方式（不预测过的点不算数）
res_loo = zeros(N, 1);
for i = 1:N
  keep = true(N, 1);
  keep(i) = false;
  si = rbf_surrogate(xc(keep), yc(keep), struct('sigma', sig));
  res_loo(i) = yc(i) - si(xc(i));
end
ss_loo = sum(res_loo .^ 2);
r2_loo = 1 - ss_loo / sum((yc - mean(yc)) .^ 2);
rmse_loo = sqrt(ss_loo / N);
rel_med = median(abs(res_loo) ./ max(abs(yc), eps));

fprintf('RBF 代理模型：%d 个采样点，核宽 sigma = %.6g\n', N, sig);
fprintf('采样点重建 max|残差| = %.3e（全局插值应接近 0）\n', max_tr);
fprintf('留一交叉验证：R^2 = %.6f    RMSE = %.6g    相对误差中位数 = %.4f%%\n', ...
        r2_loo, rmse_loo, 100 * rel_med);
fprintf('误差最大的点：x = %.4g，留一残差 = %.4g（端点外推通常最大）\n', ...
        xc(find(abs(res_loo) == max(abs(res_loo)), 1)), max(abs(res_loo)));

% ---- 出图：采样点 + 代理模型曲线 ----
h = sim_fig();
xq = linspace(min(xc), max(xc), 400)';
plot(xc, yc, 'o', 'markersize', 7, 'markerfacecolor', 'auto'); hold on;
plot(xq, surro(xq), '-', 'linewidth', 1.6);
grid on;
xlabel('x'); ylabel('y');
title(sprintf('RBF surrogate   sigma = %.3g   LOO R^2 = %.4f', sig, r2_loo));
sim_export(h, 'fit_rbf.png');

% ---- 自检 ----
npass = 0; ntot = 0;

ntot = ntot + 1;
if max_tr <= 1e-8 * max(1, max(abs(yc)))
  npass = npass + 1;
  fprintf('[CHECK] 采样点重建 max|残差| = %.3e <= 1e-8 PASS（插值确实过点）\n', max_tr);
else
  fprintf(['[CHECK] 采样点重建 max|残差| = %.3e > 1e-8 FAIL  ' ...
           '(核矩阵接近奇异：检查是否有重复 x，或 sigma 过小)\n'], max_tr);
end

ntot = ntot + 1;
if rel_med < 0.05
  npass = npass + 1;
  fprintf('[CHECK] 留一相对误差中位数 = %.4f%% < 5%% PASS\n', 100 * rel_med);
else
  fprintf(['[CHECK] 留一相对误差中位数 = %.4f%% >= 5%% FAIL  ' ...
           '(采样太稀或 sigma 不当：加密采样点，或调 sigma 后重跑)\n'], 100 * rel_med);
end

ntot = ntot + 1;
if r2_loo >= 0.90
  npass = npass + 1;
  fprintf('[CHECK] 留一 R^2 = %.4f >= 0.90 PASS\n', r2_loo);
else
  fprintf(['[CHECK] 留一 R^2 = %.4f < 0.90 FAIL  ' ...
           '(代理模型泛化不行：函数在该区间变化太快，加采样点比调参更有效)\n'], r2_loo);
end

fprintf('[CHECK] %d/%d PASS\n', npass, ntot);

% ---- 机器可读段（键名规范 kv-v1）----
fprintf('[KV] r2_rbf=%.6g\n', r2_loo);
fprintf('[KV] rmse_rbf=%.6g\n', rmse_loo);
fprintf('[KV] npts_rbf=%d\n', N);
