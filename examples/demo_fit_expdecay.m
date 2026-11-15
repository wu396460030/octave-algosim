% demo_fit_expdecay.m
% 用途: 给一串 (x,y) 观测点，拟合指数衰减 y = a*exp(-b*x) + c，报告参数、时间常数、R^2
% 依赖: 无附加包 —— 仅用内建 fminsearch；出图走包内 sim_fig（Octave/MATLAB 通用）
% 产出: 终端打印拟合参数与时间常数 + [CHECK] 自检 + [KV] 机器可读段 + fit_expdecay.png

addpath(fullfile(fileparts(mfilename('fullpath')), '..', 'scripts'));

%% ---- 1. YOUR DATA (edit only here) ----
% 少量点：直接改下面两行数字（x 与 y 个数必须相同）
x = [0 0.005 0.01 0.015 0.02 0.025 0.03 0.035 0.04 0.045 0.05];
y = [5.098 3.141 1.932 1.221 0.772 0.512 0.349 0.250 0.191 0.156 0.134];
% 大量点：注释掉上面两行，改用下面这行读 CSV。dlmread 第 3 个参数 = 跳过几行表头
% d = dlmread('my_data.csv', ',', 1, 0); x = d(:,1); y = d(:,2);
%% ---- 2. DO NOT EDIT BELOW ----

% ---- 输入校验：说清哪里错、怎么改 ----
if numel(x) ~= numel(y)
  error('x 与 y 长度不一致（%d vs %d）：请检查是否漏填一行，或 CSV 少了一列', numel(x), numel(y));
end
if any(isnan(x)) || any(isnan(y))
  error(['数据含 NaN。若 CSV 第 1 行是表头，dlmread 第 3 个参数要写 1（跳过 1 行）；' ...
         '无表头则写 0']);
end
if any(~isfinite(x)) || any(~isfinite(y))
  error('数据含 Inf：请检查是否把"没有数据"填成了 Inf');
end
if numel(x) < 4
  error('只有 %d 个点，指数衰减（3 个参数）至少需要 4 个点', numel(x));
end
if numel(unique(x)) < numel(x)
  error('x 有重复值：拟合要求每个 x 唯一，请合并或剔除重复采样点');
end

x = x(:);  y = y(:);
[x, isrt] = sort(x);  y = y(isrt);      % 升序排列，拟合与画图都不受输入顺序影响

% ---- 拟合：可分离最小二乘 ----
% 给定衰减速率 b 时，模型对 a 与 c 是线性的（可闭式求解），因此只需在 b 的
% 一维对数网格上搜索再局部细化。这样不依赖初值，也不会像三参数一起搜那样
% 退化到 a、c 巨大互相抵消的病态解（那种解 R^2 看着还行，参数毫无意义）。
span = max(x) - min(x);
bgrid = logspace(log10(0.05 / span), log10(200 / span), 600);
best_sse = Inf;
best_b = bgrid(1);
for k = 1:numel(bgrid)
  bb = bgrid(k);
  Phi = [exp(-bb * x), ones(numel(x), 1)];
  cf = Phi \ y;
  s = sum((y - Phi * cf) .^ 2);
  if s < best_sse
    best_sse = s;
    best_b = bb;
  end
end

% 对 log(b) 做一维细化，保证搜索过程中 b 恒为正
sse_at = @(bb) sum((y - [exp(-bb * x), ones(numel(x), 1)] ...
                        * ([exp(-bb * x), ones(numel(x), 1)] \ y)) .^ 2);
u = fminsearch(@(lg) sse_at(exp(lg)), log(best_b), ...
               optimset('TolX', 1e-10, 'TolFun', 1e-16, 'MaxIter', 400));
bopt = exp(u);
Phi = [exp(-bopt * x), ones(numel(x), 1)];
cf = Phi \ y;
p = [cf(1); bopt; cf(2)];

yh = p(1) * exp(-p(2) * x) + p(3);
res = y - yh;
ss_res = sum(res .^ 2);
ss_tot = sum((y - mean(y)) .^ 2);
r2 = 1 - ss_res / ss_tot;
rmse = sqrt(ss_res / numel(y));
maxres = max(abs(res));
tau = 1 / p(2);
span = max(x) - min(x);

fprintf('指数衰减拟合：%d 个点，模型 y = a*exp(-b*x) + c\n', numel(x));
fprintf('a = %.6g    b = %.6g    c = %.6g\n', p(1), p(2), p(3));
fprintf('时间常数 tau = 1/b = %.6g（数据跨度 %.6g，约 %.2f 个 tau）\n', ...
        tau, span, span / tau);
fprintf('R^2 = %.6f    RMSE = %.6g    max|残差| = %.6g\n', r2, rmse, maxres);

% ---- 出图：散点 + 拟合曲线 + 终值渐近线 ----
h = sim_fig();
plot(x, y, 'o', 'markersize', 7, 'markerfacecolor', 'auto'); hold on;
xf = linspace(min(x), max(x), 300);
plot(xf, p(1) * exp(-p(2) * xf) + p(3), '-', 'linewidth', 1.6);
plot([min(x) max(x)], [p(3) p(3)], '--', 'color', [0.5 0.5 0.5]);
grid on;
xlabel('x'); ylabel('y');
title(sprintf('Exp decay fit   tau = %.4g   R^2 = %.4f', tau, r2));
sim_export(h, 'fit_expdecay.png');

% ---- 自检：每条判据一行，用户据此判断"我的数据算对了吗" ----
npass = 0; ntot = 0;

ntot = ntot + 1;
if r2 >= 0.99
  npass = npass + 1;
  fprintf('[CHECK] R^2 = %.6f >= 0.99 PASS\n', r2);
else
  fprintf(['[CHECK] R^2 = %.6f < 0.99 FAIL  (单指数衰减解释不了这组数据：' ...
           '换双指数，或先剔除离群点)\n'], r2);
end

y_lo = min(y);  y_hi = max(y);
c_ok = p(3) >= y_lo - 0.5 * (y_hi - y_lo) && p(3) <= y_hi;
tau_ok = tau > span / 20 && tau < 3 * span;

ntot = ntot + 1;
if p(2) > 0 && tau_ok && c_ok
  npass = npass + 1;
  fprintf(['[CHECK] b = %.4g > 0、tau 落在跨度内（%.2f 个 tau）、' ...
           '基线 c 在数据范围内 PASS\n'], p(2), span / tau);
elseif p(2) <= 0
  fprintf(['[CHECK] b = %.4g <= 0 FAIL  (拟合出的是增长而不是衰减：' ...
           '确认 x 的取值方向，或 y 是否该倒序)\n'], p(2));
elseif ~c_ok
  fprintf(['[CHECK] 基线 c = %.4g 跑到数据范围 [%.4g, %.4g] 之外 FAIL  ' ...
           '(模型在硬凑：这组数据不是单指数衰减，可试双指数或先剔除离群点)\n'], ...
          p(3), y_lo, y_hi);
elseif ~tau_ok
  fprintf(['[CHECK] tau = %.4g 偏离数据跨度 %.4g FAIL  ' ...
           '(数据几乎没衰减到基线，或衰减早已结束：扩大采样范围再试)\n'], tau, span);
else
  fprintf('[CHECK] b = %.4g FAIL\n', p(2));
end

ntot = ntot + 1;
if maxres <= 3 * rmse
  npass = npass + 1;
  fprintf('[CHECK] max|残差| = %.4g <= 3*RMSE = %.4g PASS\n', maxres, 3 * rmse);
else
  fprintf(['[CHECK] max|残差| = %.4g > 3*RMSE = %.4g FAIL  ' ...
           '(存在离群点或不符单指数的区段，可先剔除再拟合)\n'], maxres, 3 * rmse);
end

fprintf('[CHECK] %d/%d PASS\n', npass, ntot);

% ---- 机器可读段（键名规范 kv-v1）----
fprintf('[KV] r2_expdecay=%.6g\n', r2);
fprintf('[KV] rmse_expdecay=%.6g\n', rmse);
fprintf('[KV] npts_expdecay=%d\n', numel(x));
fprintf('[KV] coef_expdecay_1=%.6g\n', p(1));
fprintf('[KV] coef_expdecay_2=%.6g\n', p(2));
fprintf('[KV] coef_expdecay_3=%.6g\n', p(3));
