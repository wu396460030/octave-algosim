1;  % 脚本标记
% pt_T23_mixture_multimodal.m
% 论文测试 T23【似然面-多峰非凸】
% 来源: Richardson, S. & Green, P.J. (1997) "On Bayesian Analysis of
%   Mixtures with an Unknown Number of Components (with discussion)",
%   JRSS-B 59(4):731-792. doi:10.1111/1467-9868.00095
%   公开链接: https://doi.org/10.1111/1467-9868.00095
%   (混合模型似然面的多峰性/label switching 是该文讨论的核心问题;
%    等权混合在 (mu1,mu2) 面上有两个高度相同的全局峰)
% 测试: n=60 来自等权双高混合 N(-2,0.7)/N(2,0.7), sigma 与权重固定,
%   对 (mu1,mu2) 求似然面:
%   (1) 引擎判定 shape='multimodal', 可分辨峰数 = 2
%   (2) 两个全局峰位置 = (-2,2) 与 (2,-2) (label switching 对称对)
%   (3) 面的严格标签对称性: L(mu1,mu2) = L(mu2,mu1) 精确成立
%   (4) 多起点局部优化: 不同初值落到不同标签, 似然相同
%       -> 单起点局部搜索不可用, 必须多起点/全局搜索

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

function s = okstr(ok)
  if ok, s = 'PASS'; else, s = 'FAIL'; end
end

%% ---- 1. 数据 ----
rand('state', 23);  randn('state', 23);
n = 60;
y = zeros(n, 1);
for i = 1:n
  if rand < 0.5
    y(i) = -2 + 0.7 * randn;
  else
    y(i) =  2 + 0.7 * randn;
  end
end
sg = 0.7;
phi = @(m) exp(-0.5*((y - m)/sg).^2) / (sg * sqrt(2*pi));
ll = @(th) sum(log(0.5*phi(th(1)) + 0.5*phi(th(2)) + 1e-300));

fprintf('T23 多峰似然面 | Richardson & Green 1997, doi:10.1111/1467-9868.00095\n');
fprintf('数据: n=%d 等权双高混合, 真均值 -2/+2, sigma=0.7 固定\n', n);

%% ---- 2. 似然面 ----
g.lo = [-4; -4];  g.hi = [4; 4];  g.n = [161; 161];
tic;
S = lik_surface(ll, g);
t_wall = toc;
fprintf('网格 %dx%d (%.1f s): shape=%s, 可分辨峰数=%d (原始局部极大 %d)\n', ...
       g.n(1), g.n(2), t_wall, S.shape, S.npeaks, S.nlocal);
ok1 = strcmp(S.shape, 'multimodal') && S.npeaks == 2;
fprintf('(1) 形态判定 -> %s\n', okstr(ok1));

%% ---- 3. 峰位置: label switching 对称对 ----
% 按似然排序取前两个峰
Lpk = [S.peaks.L];
[~, order] = sort(Lpk, 'descend');
p1 = S.peaks(order(1));  p2 = S.peaks(order(2));
fprintf('(2) 两个全局峰: (%.3f, %.3f) 与 (%.3f, %.3f), 高度差 D=%.2e\n', ...
       p1.th(1), p1.th(2), p2.th(1), p2.th(2), abs(p1.L - p2.L));
hit1 = min(norm(p1.th - [2;-2]), norm(p1.th - [-2;2])) < 0.15;
hit2 = min(norm(p2.th - [2;-2]), norm(p2.th - [-2;2])) < 0.15;
ok2 = hit1 && hit2 && abs(p1.L - p2.L) < 1e-6;
fprintf('    峰位与真对称对匹配 -> %s\n', okstr(ok2));

%% ---- 3b. 严格标签对称性 ----
ts = [0.3, -1.7; -1.7, 0.3; 2.5, 0.8; 0.8, 2.5];
sym_err = 0;
for q = 1:size(ts, 1)
  sym_err = max(sym_err, abs(ll(ts(q,:)) - ll(ts(q,[2 1]))));
end
fprintf('    标签对称 |L(m1,m2)-L(m2,m1)| = %.2e (等权混合应为机器精度)\n', sym_err);
ok2 = ok2 && sym_err < 1e-9;

%% ---- 4. 多起点局部优化: 标签依赖初值 ----
o = optimset('MaxFunEvals', 5000, 'MaxIter', 5000, 'Display', 'off');
rand('state', 99);  randn('state', 99);
n_lab_a = 0;  n_lab_b = 0;  n_start = 20;
L_starts = zeros(n_start, 1);
for s = 1:n_start
  x0 = [-4 + 8*rand; -4 + 8*rand];
  [xg, fv] = fminsearch(@(z) -ll(z), x0, o);
  L_starts(s) = -fv;
  if xg(1) < xg(2), n_lab_a = n_lab_a + 1; else, n_lab_b = n_lab_b + 1; end
end
Lspread = max(L_starts) - min(L_starts);
fprintf('(4) 20 个随机初值: 标签A(mu1<mu2) %d 个, 标签B %d 个, 似然极差 %.2e\n', ...
       n_lab_a, n_lab_b, Lspread);
ok4 = n_lab_a >= 3 && n_lab_b >= 3 && Lspread < 1e-4;
fprintf('    两标签都出现且似然无差 -> 单起点不可用 -> %s\n', okstr(ok4));

%% ---- 5. 出图 ----
h = sim_fig();
contour(S.A, S.B, S.D, [0 1 2 4 8 16 32 64 128 256 512 1024], 'b-', 'linewidth', 1);
hold on;
plot([2 -2], [-2 2], 'rp', 'markersize', 12, 'linewidth', 1.5);
plot(p1.th(1), p1.th(2), 'gs', 'markersize', 10);
plot(p2.th(1), p2.th(2), 'g^', 'markersize', 10);
grid on;
xlabel('mu_1'); ylabel('mu_2');
title('Bimodal Log-Likelihood Surface (Label Switching)');
legend('Delta contour', 'true symmetric pair', 'mode 1', 'mode 2', 'location', 'northwest');
print(h, 'pt_T23.png', '-dpng', '-r150');

%% ---- 汇总 ----
n_pass = ok1 + ok2 + ok4;
fprintf('\n==== T23 汇总: %d/3 PASS ====\n', n_pass);
fprintf('判据: 形态+峰数 %.0f | 对称峰对+严格对称 %.0f | 多起点标签分裂 %.0f\n', ...
       ok1, ok2, ok4);
if n_pass == 3
  fprintf('结论: 等权混合的似然面有两个等高全局峰(标签不可辨识);\n');
  fprintf('      工程含义: 单起点 EM/梯度法只能锁定一个标签, 报告时必须声明。\n');
end
