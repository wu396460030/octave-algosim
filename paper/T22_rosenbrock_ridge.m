1;  % 脚本标记
% pt_T22_rosenbrock_ridge.m
% 论文测试 T22【似然面-平坦山脊】
% 来源: Rosenbrock, H.H. (1960) "An Automatic Method for Finding the Greatest
%   or Least Value of a Function", Computer Journal 3(3):175-184.
%   doi:10.1093/comjnl/3.3.175   公开链接: https://doi.org/10.1093/comjnl/3.3.175
%   (香蕉谷是"弯曲平坦山脊"的教科书形态, 同形于强相关参数的似然面)
% 测试: 把负 Rosenbrock 函数当作对数似然面(最大 0 在 (1,1)):
%   (1) 引擎判定 shape='ridge', 峰位置误差 < 0.02
%   (2) 引擎峰处曲率特征值比 = 解析 Hessian 特征值比 (1252.7)
%   (3) 山脊几何: 沿谷底走 0.5 代价 0.25, 横穿山谷 0.1 代价 1.0
%   (4) 最速下降在谷底打摆停滞(Rosenbrock 原文的动机), Newton 直达

sd = fileparts(mfilename('fullpath'));
addpath(fullfile(sd, '..', 'scripts'));
pkg load statistics;

%% ---- 局部函数 ----
function s = okstr(ok)
  if ok, s = 'PASS'; else, s = 'FAIL'; end
end

function gr = grad_rosen(x)
  gr = [-400*x(1)*(x(2) - x(1)^2) - 2*(1 - x(1));
        200*(x(2) - x(1)^2)];
end

function H = hess_rosen(x)
  H = [1200*x(1)^2 - 400*x(2) + 2, -400*x(1);
       -400*x(1), 200];
end

function h = sim_fig()
  if exist('OCTAVE_VERSION', 'builtin') ~= 0
    h = figure('visible', 'off');
    graphics_toolkit(h, 'gnuplot');
  else
    h = figure('Visible', 'off');
  end
end

fprintf('T22 平坦山脊似然面 | Rosenbrock 1960, doi:10.1093/comjnl/3.3.175\n');

%% ---- 1. 似然面 = 负 Rosenbrock ----
ll = @(th) -(100*(th(2) - th(1)^2)^2 + (1 - th(1))^2);
g.lo = [-2; -1];  g.hi = [2; 3];  g.n = [161; 161];

tic;
S = lik_surface(ll, g);
t_wall = toc;
fprintf('网格 %dx%d (%.2f s): shape=%s, 峰数(可分辨)=%d\n', ...
       g.n(1), g.n(2), t_wall, S.shape, S.npeaks);
ok1 = strcmp(S.shape, 'ridge') && max(abs(S.th_hat - [1;1])) < 0.02;
fprintf('(1) 峰位置 [%.4f %.4f], 误差 %.2e -> %s\n', ...
       S.th_hat(1), S.th_hat(2), max(abs(S.th_hat - [1;1])), okstr(ok1));

%% ---- 2. 曲率特征值比 vs 解析 ----
% Rosenbrock 在 (1,1) 的 Hessian: [[802,-400],[-400,200]]
Ha = [802 -400; -400 200];
ev_a = sort(eig(Ha));
ratio_a = ev_a(2) / ev_a(1);
fprintf('(2) 曲率比: 引擎 %.1f vs 解析 %.1f (相对偏差 %.2f%%)\n', ...
       S.diag.ratio, ratio_a, 100*abs(S.diag.ratio-ratio_a)/ratio_a);
ok2 = abs(S.diag.ratio - ratio_a) / ratio_a < 0.05;

%% ---- 3. 山脊几何: 谷底方向 vs 横穿方向 ----
L0 = ll([1;1]);
d_along = 0.5;    % 沿谷底 y=x^2 走
L_along = ll([1+d_along; (1+d_along)^2]);
d_cross = 0.1;    % 在 x=1 处横向 y 抬 0.1(近似垂直谷底)
L_cross = ll([1; 1+d_cross]);
c_along = L0 - L_along;    % 0.25
c_cross = L0 - L_cross;    % 1.0
fprintf('(3) 谷底走 %.1f: Dl=%.2f | 横穿 %.1f: Dl=%.2f (单位距离代价比 %.1f 倍)\n', ...
       d_along, c_along, d_cross, c_cross, (c_cross/d_cross)/(c_along/d_along));
ok3 = c_along < 0.5 && c_cross > 0.8;

%% ---- 4. 最速下降 vs Newton: 达到 f<1e-8 的迭代数之差 ----
% Rosenbrock 原文动机: 梯度法在弯曲山谷里沿谷底打摆, 收敛极慢
x = [-1; 1];  lr = 0.001;  n_gd = 0;
for it = 1:200000
  x = x - lr * grad_rosen(x);
  f_gd = 100*(x(2)-x(1)^2)^2 + (1-x(1))^2;
  if f_gd < 1e-8, n_gd = it; break; end
end
if n_gd == 0, n_gd = 200000; end
xn = [-1; 1];
for it = 1:50
  xn = xn - hess_rosen(xn) \ grad_rosen(xn);
  f_n = 100*(xn(2)-xn(1)^2)^2 + (1-xn(1))^2;
  if f_n < 1e-8, break; end
end
n_newton = it;
fprintf('(4) 达到 f<1e-8: 最速下降 %d 步 vs Newton %d 步 (比值 %.0f 倍)\n', ...
       n_gd, n_newton, n_gd / n_newton);
ok4 = n_gd > 1000 * n_newton;

%% ---- 5. 出图: 等高线 + 谷底曲线 y=x^2 ----
h = sim_fig();
contour(S.A, S.B, S.D, [0 0.5 1 2 4 8 16 32 64 128 256 512 1024], 'b-', 'linewidth', 1);
hold on;
xx = linspace(-1.2, 1.6, 200);
plot(xx, xx.^2, 'r-', 'linewidth', 1.5);
plot(1, 1, 'rp', 'markersize', 12, 'linewidth', 1.5);
plot(S.th_hat(1), S.th_hat(2), 'gs', 'markersize', 9);
grid on;
xlabel('theta_1'); ylabel('theta_2');
title('Rosenbrock Ridge: Log-Likelihood Contours');
legend('Delta contour', 'valley floor y=x^2', 'true peak', 'grid MLE', 'location', 'northwest');
print(h, 'pt_T22.png', '-dpng', '-r150');

%% ---- 汇总 ----
n_pass = ok1 + ok2 + ok3 + ok4;
fprintf('\n==== T22 汇总: %d/4 PASS ====\n', n_pass);
fprintf('判据: 形态+峰位 %.0f | 曲率比 %.0f | 山脊几何 %.0f | 优化停滞 %.0f\n', ...
       ok1, ok2, ok3, ok4);
if n_pass == 4
  fprintf('结论: 山脊面三要素(位置/各向异性/谷底路径)全部量化复现;\n');
  fprintf('      梯度法在弯曲山谷必然打摆, 需二阶信息或沿脊重参数化。\n');
end
