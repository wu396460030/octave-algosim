1;  % 脚本标记
% pt_T21_fisher_smooth.m
% 论文测试 T21【似然面-光滑单峰】
% 来源: Fisher, R.A. (1922) "On the Mathematical Foundations of Theoretical
%   Statistics", Phil. Trans. R. Soc. A 222:309-368.
%   doi:10.1098/rsta.1922.0009  (似然函数/效率/CRLB 的奠基文献)
%   公开链接: https://doi.org/10.1098/rsta.1922.0009
% 测试: 线性回归的对数似然面是光滑单峰面。验证三件事:
%   (1) 面上 MLE(含二次顶点精化) = OLS 解析解
%   (2) 峰处 Hessian 反演的协方差 = CRLB sigma^2 (X'X)^-1 (Fisher 效率=1)
%   (3) 剖面似然 95% 区间 = 解析 1.96*se (Wilks 定理的二次特例)
% 形态判据: 曲率特征值比 < 30 -> 'smooth'

sd = fileparts(mfilename('fullpath'));
addpath(fullfile(sd, '..', 'scripts'));
pkg load statistics;

function h = sim_fig()
  if exist('OCTAVE_VERSION', 'builtin') ~= 0
    h = figure('visible', 'off');
    graphics_toolkit(h, 'gnuplot');
  else
    h = figure('Visible', 'off');
  end
end

%% ---- 1. 数据: 线性模型 y = a + b*x + N(0, 0.5^2) ----
rand('state', 21);  randn('state', 21);   % rand 与 randn 是独立发生器, 都要锁
n = 40;
x = linspace(-2, 2, n)';
a_true = 1.5;  b_true = 0.8;  sig = 0.5;
y = a_true + b_true * x + sig * randn(n, 1);
X = [ones(n,1), x];
beta_ols = X \ y;                         % OLS = MLE
Crlb = sig^2 * inv(X' * X);               % CRLB (Fisher 信息逆)

fprintf('T21 光滑单峰似然面 | Fisher 1922, doi:10.1098/rsta.1922.0009\n');
fprintf('数据: n=%d, 真值 a=%.2f b=%.2f sigma=%.2f\n', n, a_true, b_true, sig);
fprintf('OLS 解析: a=%.4f b=%.4f\n', beta_ols(1), beta_ols(2));

%% ---- 2. 对数似然面(sigma 剖面掉, 二维面) ----
ll = @(th) -n/2 * log(sum((y - X*[th(1); th(2)]).^2) / n);
g.lo = [0.5; 0.2]; g.hi = [2.5; 1.4]; g.n = [121; 121];
tic;
S = lik_surface(ll, g);
t_wall = toc;

err_mle = max(abs(S.th_hat - beta_ols));
fprintf('\n似然面: %dx%d 网格, %.2f s, shape=%s\n', g.n(1), g.n(2), t_wall, S.shape);
fprintf('面上 MLE(顶点精化): a=%.4f b=%.4f  与 OLS 最大偏差 %.2e\n', ...
       S.th_hat(1), S.th_hat(2), err_mle);
ok1 = err_mle < 1e-3 && strcmp(S.shape, 'smooth');

%% ---- 3. CRLB 验证: Hessian 反演协方差 vs sigma_hat^2 (X'X)^-1 ----
% sigma 被剖面掉, 解析对应 sigma_hat^2 = RSS/n (有限样本已知偏差 (n-2)/n)
rss = sum((y - X*beta_ols).^2);
sig2_hat = rss / n;
Crlb_hat = sig2_hat * inv(X' * X);
Cov_hat = S.cov;
% 非对角元近零(对称设计), 逐元素相对误差无意义 -> 用 Frobenius 相对偏差
relF = norm(Cov_hat - Crlb_hat, 'fro') / norm(Crlb_hat, 'fro');
fprintf('\n协方差(Hessian 反演) vs 解析 sigma_hat^2 (X''X)^-1:\n');
fprintf('  [%8.5f %8.5f]   [%8.5f %8.5f]   Frobenius 相对偏差 %.2e\n', ...
       Cov_hat(1,1), Cov_hat(1,2), Crlb_hat(1,1), Crlb_hat(1,2), relF);
fprintf('  [%8.5f %8.5f]   [%8.5f %8.5f]\n', ...
       Cov_hat(2,1), Cov_hat(2,2), Crlb_hat(2,1), Crlb_hat(2,2));
fprintf('  (sigma_hat^2=%.4f vs sigma^2=%.4f, 有限样本因子 (n-2)/n=%.3f)\n', ...
       sig2_hat, sig^2, (n-2)/n);
% 曲率特征值比 vs 解析 Fisher 信息特征值比(比值与尺度无关)
Ja = inv(Crlb_hat);
ev_a = sort(eig(Ja));
ratio_a = ev_a(2) / ev_a(1);
fprintf('曲率比: 引擎 %.3f vs 解析 Fisher %.3f\n', S.diag.ratio, ratio_a);
ok2 = relF < 0.02 && abs(S.diag.ratio - ratio_a) / ratio_a < 0.05;

%% ---- 4. 剖面 95% 区间 vs Wilks 二次特例(中心=MLE) ----
P = lik_profile(ll, S.th_hat, 2, g.lo, g.hi, 61);
se_b = sqrt(Crlb_hat(2,2));
lo_a = beta_ols(2) - 1.96*se_b;  hi_a = beta_ols(2) + 1.96*se_b;
fprintf('\nb 的剖面 95%% 区间: [%.4f, %.4f]\n', P.int95(1), P.int95(2));
fprintf('解析 1.96se 区间:  [%.4f, %.4f]  (中心 = MLE %.4f)\n', ...
       lo_a, hi_a, beta_ols(2));
ok3 = strcmp(P.class, 'identifiable') ...
   && abs(P.int95(1) - lo_a) < 0.02 && abs(P.int95(2) - hi_a) < 0.02;

%% ---- 5. 出图: 面等高线 + 95% 置信椭圆 ----
h = sim_fig();
contour(S.A, S.B, S.D, [0 1 2 4 6 10 20 40 60 100 160 250], 'b-', 'linewidth', 1);
hold on;
plot(beta_ols(1), beta_ols(2), 'rp', 'markersize', 12, 'linewidth', 1.5);
k95 = sqrt(chi2inv(0.95, 2));
[V, Ev] = eig(S.cov);
th_ = linspace(0, 2*pi, 100);
ell = S.th_hat * ones(1, 100) + k95 * V * diag(sqrt(diag(Ev))) * [cos(th_); sin(th_)];
plot(ell(1,:), ell(2,:), 'r--', 'linewidth', 1.2);
plot(a_true, b_true, 'ks', 'markersize', 8);
grid on;
xlabel('intercept a'); ylabel('slope b');
title('Smooth Unimodal Log-Likelihood Surface (Fisher 1922)');
legend('Delta contour', 'MLE (vertex)', '95% region', 'truth', 'location', 'northwest');
print(h, 'pt_T21.png', '-dpng', '-r150');

%% ---- 汇总 ----
n_pass = ok1 + ok2 + ok3;
fprintf('\n==== T21 汇总: %d/3 PASS ====\n', n_pass);
fprintf('判据: (1)MLE=OLS %.0f  (2)协方差=CRLB+曲率比 %.0f  (3)剖面区间=1.96se %.0f\n', ...
       ok1, ok2, ok3);
if n_pass == 3
  fprintf('结论: 光滑单峰面的点估计/曲率/区间三口径全部与解析解吻合。\n');
end
