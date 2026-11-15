% demo_fit_arx.m
% 用途: 给一段输入 u 与输出 y 的实测序列，辨识 ARX 模型，报告参数、稳定性、一步预测精度
% 依赖: 无附加包 —— 仅用矩阵左除求最小二乘；出图走包内 sim_fig（Octave/MATLAB 通用）
% 产出: 终端打印 ARX 参数与拟合度 + [CHECK] 自检 + [KV] 机器可读段 + fit_arx.png
% 说明: ARX 假设噪声进入方程本身（方程误差）。若噪声是加在输出上的测量噪声，
%       严格做法是 ARMAX；硬套 ARX 会让参数有偏、残差呈现明显自相关——
%       下面第 3 条 [CHECK] 正是在查这件事。

addpath(fullfile(fileparts(mfilename('fullpath')), '..', 'scripts'));

%% ---- 1. YOUR DATA (edit only here) ----
% u = 输入序列，y = 输出序列；两者个数必须相同，建议 >= 30 点
u = [1 -1 1 -1 -1 1 -1 -1 1 1 ...
     -1 -1 1 -1 -1 -1 -1 -1 -1 1 ...
     1 1 -1 1 1 1 1 -1 -1 -1 ...
     -1 -1 1 -1 1 1 -1 -1 1 -1];
y = [0.000 0.000 -0.301 0.072 -0.252 -0.924 -0.381 -0.462 -0.979 -0.407 ...
     0.548 0.191 -0.654 -0.218 -0.379 -0.946 -1.389 -1.667 -1.844 -1.938 ...
     -1.004 0.187 1.016 0.511 0.568 1.067 1.487 1.723 0.857 -0.291 ...
     -1.080 -1.535 -1.787 -0.905 -0.745 -0.167 0.720 0.323 -0.536 -0.186];
na = 2;   % 输出延迟阶数（分母多项式次数）
nb = 2;   % 输入延迟阶数（分子多项式次数）
%% ---- 2. DO NOT EDIT BELOW ----

% ---- 输入校验：说清哪里错、怎么改 ----
u = u(:);  y = y(:);
if numel(u) ~= numel(y)
  error('u 与 y 长度不一致（%d vs %d）：输入输出必须一一对应，请检查是否漏填一行', numel(u), numel(y));
end
if any(isnan(u)) || any(isnan(y))
  error(['序列含 NaN。若 CSV 第 1 行是表头，dlmread 第 3 个参数要写 1（跳过 1 行）；' ...
         '无表头则写 0']);
end
if any(~isfinite(u)) || any(~isfinite(y))
  error('序列含 Inf：请检查是否把"没有数据"填成了 Inf');
end
if na < 1 || nb < 1
  error('阶数必须 >= 1（现在是 na=%d, nb=%d）', na, nb);
end
npar = na + nb;
N = numel(u);
if N < 5 * npar
  error('只有 %d 个点，辨识 %d 个参数建议至少 %d 点，否则参数不唯一', N, npar, 5 * npar);
end

% ---- 构造回归矩阵：y(k) = -a1*y(k-1) - a2*y(k-2) + b1*u(k-1) + b2*u(k-2) ----
k0 = max(na, nb) + 1;
M = N - k0 + 1;
Phi = zeros(M, npar);
yv = zeros(M, 1);
for k = k0:N
  r = k - k0 + 1;
  for i = 1:na
    Phi(r, i) = y(k - i);
  end
  for j = 1:nb
    Phi(r, na + j) = u(k - j);
  end
  yv(r) = y(k);
end

theta = Phi \ yv;                 % 最小二乘（QR 分解，核心函数即可）
a = theta(1:na);
b = theta(na + 1:end);

yhat = Phi * theta;
res = yv - yhat;
ss_res = sum(res .^ 2);
ss_tot = sum((yv - mean(yv)) .^ 2);
r2 = 1 - ss_res / ss_tot;
rmse = sqrt(ss_res / M);
fit_pct = 100 * (1 - norm(res) / norm(yv - mean(yv)));

% ---- 稳定性：特征多项式 z^na - t1*z^(na-1) - ... - tna 的根全部在单位圆内 ----
poles = roots([1; -a(:)]);
max_pole = max(abs(poles));

% ---- 残差白性：lag-1 自相关，接近 0 说明阶数够 ----
rho1 = 0;
if M > 1
  rr = res - mean(res);
  rho1 = sum(rr(1:end - 1) .* rr(2:end)) / sum(rr .^ 2);
end

fprintf('ARX(%d,%d) 辨识：%d 个样本，%d 个待估参数\n', na, nb, N, npar);
fprintf('分母 a = %s\n', mat2str(a', 6));
fprintf('分子 b = %s\n', mat2str(b', 6));
fprintf('极点 = %s    最大模 = %.6f\n', mat2str(poles.', 6), max_pole);
fprintf('一步预测：fit = %.4f%%    R^2 = %.6f    RMSE = %.6g\n', fit_pct, r2, rmse);
fprintf('残差 lag-1 自相关 = %.4f\n', rho1);

% ---- 出图：实测输出 + 模型一步预测 ----
h = sim_fig();
t = (k0:N)';
plot(1:N, y, 'k-', 'linewidth', 1.2); hold on;
plot(t, yhat, 'r--', 'linewidth', 1.4);
plot([k0 k0], [min(y) max(y)], ':', 'color', [0.6 0.6 0.6]);
grid on;
xlabel('sample k'); ylabel('output y');
title(sprintf('ARX(%d,%d) 1-step predict   fit = %.2f%%   R^2 = %.4f', na, nb, fit_pct, r2));
sim_export(h, 'fit_arx.png');

% ---- 自检 ----
npass = 0; ntot = 0;

ntot = ntot + 1;
if fit_pct >= 90
  npass = npass + 1;
  fprintf('[CHECK] 一步预测 fit = %.2f%% >= 90%% PASS\n', fit_pct);
else
  fprintf(['[CHECK] 一步预测 fit = %.2f%% < 90%% FAIL  ' ...
           '(模型没抓住动态：先加阶数，再检查 u 是否真激励了系统)\n'], fit_pct);
end

ntot = ntot + 1;
if max_pole < 1
  npass = npass + 1;
  fprintf('[CHECK] 最大极点模 = %.4f < 1（模型稳定）PASS\n', max_pole);
else
  fprintf(['[CHECK] 最大极点模 = %.4f >= 1 FAIL  ' ...
           '(辨识出不稳定模型：通常是数据太短或噪声太大，加长采样或降阶)\n'], max_pole);
end

ntot = ntot + 1;
if abs(rho1) < 0.3
  npass = npass + 1;
  fprintf('[CHECK] 残差 lag-1 自相关 = %.4f，|rho| < 0.3（残差近白）PASS\n', rho1);
else
  fprintf(['[CHECK] 残差 lag-1 自相关 = %.4f，|rho| >= 0.3 FAIL  ' ...
           '(残差还有结构：阶数不够，或存在未建模的非线性)\n'], rho1);
end

fprintf('[CHECK] %d/%d PASS\n', npass, ntot);

% ---- 机器可读段（键名规范 kv-v1）----
fprintf('[KV] r2_arx=%.6g\n', r2);
fprintf('[KV] rmse_arx=%.6g\n', rmse);
fprintf('[KV] npts_arx=%d\n', N);
for i = 1:npar
  fprintf('[KV] coef_arx_%d=%.6g\n', i, theta(i));
end
