% demo_fit_poly2.m
% 用途: 给一串 (x,y) 观测点，拟合多项式，报告系数 / R^2 / RMSE，并自检结果是否可信
% 依赖: 无附加包 —— 只用内建 polyfit/polyval；出图走包内 sim_fig（Octave/MATLAB 通用）
% 产出: 终端打印拟合质量 + [CHECK] 自检 + [KV] 机器可读段 + fit_poly2.png

addpath(fullfile(fileparts(mfilename('fullpath')), '..', 'scripts'));

%% ---- 1. YOUR DATA (edit only here) ----
% 少量点：直接改下面两行数字（x 与 y 个数必须相同）
x = [-20 -10 0 10 20 30 40 50 60 70 80];
y = [0.82 1.15 1.48 1.79 2.08 2.34 2.57 2.77 2.94 3.08 3.19];
% 大量点：注释掉上面两行，改用下面这行读 CSV。dlmread 第 3 个参数 = 跳过几行表头
% d = dlmread('my_data.csv', ',', 1, 0); x = d(:,1); y = d(:,2);
order = 2;      % 拟合阶数：1 直线 / 2 抛物线 / 3 三次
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
if numel(x) < order + 1
  error('只有 %d 个点，%d 阶拟合至少需要 %d 个点', numel(x), order, order + 1);
end
if numel(unique(x)) < numel(x)
  error('x 有重复值：拟合要求每个 x 唯一，请合并或剔除重复采样点');
end
if numel(x) > 3 && any(x == 0 & y == 0)
  warning('数据中出现 (0,0)。若 CSV 有表头却没跳过，会产生这样一行幽灵数据，请核对 dlmread 参数');
end

p = polyfit(x, y, order);
yh = polyval(p, x);
res = y - yh;
ss_res = sum(res .^ 2);
ss_tot = sum((y - mean(y)) .^ 2);
r2 = 1 - ss_res / ss_tot;
rmse = sqrt(ss_res / numel(y));
maxres = max(abs(res));

fprintf('多项式拟合：%d 个点，%d 阶\n', numel(x), order);
fprintf('系数(高次->低次) = %s\n', mat2str(p, 6));
fprintf('R^2 = %.6f    RMSE = %.6g    max|残差| = %.6g\n', r2, rmse, maxres);

% ---- 出图：拟合曲线 + 原始点 ----
h = sim_fig();
plot(x, y, 'o', 'markersize', 7); hold on;
xf = linspace(min(x), max(x), 200);
plot(xf, polyval(p, xf), '-', 'linewidth', 1.6);
grid on;
xlabel('x'); ylabel('y');
title(sprintf('Poly fit order %d   R^2 = %.4f', order, r2));
sim_export(h, 'fit_poly2.png');

% ---- 自检：每条判据一行，用户据此判断"我的数据算对了吗"----
npass = 0; ntot = 0;

ntot = ntot + 1;
if r2 > 0.95
  npass = npass + 1;
  fprintf('[CHECK] R^2 = %.4f >= 0.95 PASS\n', r2);
else
  fprintf('[CHECK] R^2 = %.4f < 0.95 FAIL  (数据二次趋势弱：降阶、换模型，或检查离群点)\n', r2);
end

ntot = ntot + 1;
if maxres <= 3 * rmse
  npass = npass + 1;
  fprintf('[CHECK] max|残差| = %.4f <= 3*RMSE = %.4f PASS\n', maxres, 3 * rmse);
else
  fprintf('[CHECK] max|残差| = %.4f > 3*RMSE = %.4f FAIL  (存在离群点，可先剔除再拟合)\n', ...
          maxres, 3 * rmse);
end

ntot = ntot + 1;
if numel(p) == order + 1
  npass = npass + 1;
  fprintf('[CHECK] 系数个数 = %d PASS\n', numel(p));
else
  fprintf('[CHECK] 系数个数 = %d FAIL (期望 %d)\n', numel(p), order + 1);
end

fprintf('[CHECK] %d/%d PASS\n', npass, ntot);

% ---- 机器可读段（键名规范 kv-v1）----
fprintf('[KV] r2_poly%d=%.6g\n', order, r2);
fprintf('[KV] rmse_poly%d=%.6g\n', order, rmse);
fprintf('[KV] npts_poly%d=%d\n', order, numel(x));
for i = 1:numel(p)
  fprintf('[KV] coef_poly%d_%d=%.6g\n', order, i, p(i));
end
