% demo_stat_wilks.m
% 用途: 检验"这批观测的均值是否等于 mu0"——用似然比统计量 D=2(Lmax-L0)，并用蒙特卡洛验证阈值 3.841
% 依赖: 无附加包；gammainc 为 Octave/MATLAB 内建；sim_fig / sim_export 走包内 scripts
% 产出: 终端打印 D / p 值 / 蒙特卡洛分位与拒绝率 + [CHECK] 自检 + [KV] 机器可读段 + stat_wilks.png
%
% 适用: 手上有一批观测和一个"应该等于多少"的先验值，要判断偏差是真实差异还是抽样波动。
%       为什么阈值取 3.841 而不是 1.92：D 服从 χ²₁ 只在"对数似然差加倍"的尺度上成立，
%       1.92 是没加倍的那个数，用它当门槛会把名义 5% 的检验做成 17%。

addpath(fullfile(fileparts(mfilename('fullpath')), '..', 'scripts'));

%% ---- 1. YOUR DATA (edit only here) ----
x    = [12.1099 11.9778 10.2420 8.4830 9.4506 12.9628 8.6813 11.7529 10.4739 11.4763 ...
        11.3529 7.7407 10.6237 9.5465 9.6133 10.5249 11.4989 10.4479 10.1201 10.9219 ...
        10.4613 9.0494 10.5307 11.3902 10.1808 9.8444 8.8069 9.9466 10.0268 10.9732];
mu0  = 10.0;                 % 零假设：真实均值等于这个数
nrep = 4000;                 % 蒙特卡洛次数（验证阈值用，越大越稳）
%% ---- 2. DO NOT EDIT BELOW ----

% ---- 输入校验：说清哪里错、怎么改 ----
x = x(:);
n = numel(x);
if n < 5
  error('只有 %d 个观测，至少 5 个才谈得上检验（渐近近似也要样本量）', n);
end
if any(~isfinite(x))
  error(['观测含 NaN/Inf。若 CSV 第 1 行是表头，dlmread 第 3 个参数要写 1；无表头写 0']);
end
if std(x) == 0
  error('全部观测相同（标准差为 0），t 统计量的分母为 0，检验无定义');
end
if nrep < 500
  error('nrep = %d 太小，蒙特卡洛分位不稳定，至少 500（推荐 2000 以上）', nrep);
end

% ---- 1. 观测数据上的似然比 ----
xb = mean(x);
s  = std(x);
tstat = (xb - mu0) / (s / sqrt(n));

% H0: mu=mu0, sigma 未知（被剖面掉）；D = 2(Lmax - L0) 有闭式
D_obs = n * log(1 + tstat^2 / (n - 1));

% p 值：chi2_1 的生存函数 = 1 - P(1/2, x/2)，P 为正则化下不完全 gamma
p_obs = 1 - gammainc(D_obs / 2, 0.5);

thr95 = 3.8415;              % chi2_1 的 95% 分位（2*del-l 尺度）
thr68 = 1.9207;              % chi2_1 的 68% 分位 —— 也就是"未加倍"的 1.92

% ---- 2. 蒙特卡洛：在零假设下生成同样样本量，看 D 的分布 ----
rand('state', 2026);  randn('state', 2026);
Xm = mu0 + s * randn(nrep, n);
mb = mean(Xm, 2);
sb = std(Xm, 0, 2);
tt = (mb - mu0) ./ (sb / sqrt(n));
Dm = n * log(1 + tt.^2 / (n - 1));

Dm_sorted = sort(Dm);
q95_mc = Dm_sorted(max(1, round(0.95 * nrep)));
q50_mc = Dm_sorted(max(1, round(0.50 * nrep)));
rej95 = mean(Dm > thr95);
rej192 = mean(Dm > thr68);

fprintf('观测 %d 个：均值 %.6g，标准差 %.6g，检验 mu0 = %.6g\n', n, xb, s, mu0);
fprintf('t 统计量 %.4f，D = 2(Lmax - L0) = %.6g，p = %.4f\n', tstat, D_obs, p_obs);
if D_obs > thr95
  s95 = '拒绝 H0';
else
  s95 = '不拒绝 H0';
end
if D_obs > thr68
  s68 = '拒绝 H0';
else
  s68 = '不拒绝 H0';
end
fprintf('按 3.841 判：%s；按未加倍的 1.92 判：%s\n', s95, s68);
fprintf('\n蒙特卡洛 %d 次（零假设下）：\n', nrep);
fprintf('  D 的中位数 %.4f（χ²₁ 理论值 0.455）\n', q50_mc);
fprintf('  D 的 95%% 分位 %.4f（χ²₁ 理论值 3.841）\n', q95_mc);
fprintf('  阈值 3.841 的拒绝率 %.4f（名义 0.05）\n', rej95);
fprintf('  阈值 1.92  的拒绝率 %.4f（名义 0.05，实际超发 %.1f 倍）\n', rej192, rej192 / 0.05);

% ---- 出图：D 的零假设分布 vs χ²₁ 密度 ----
edges = 0:0.25:12;
cnt = histc(Dm, edges);
cnt = cnt(1:end-1);
ctr = edges(1:end-1) + 0.125;
dens = cnt / (nrep * 0.25);

h1 = sim_fig();
bar(ctr, dens, 1, 'facecolor', [0.72 0.80 0.93], 'edgecolor', 'none');
hold on;
xx = linspace(0.02, 12, 400);
plot(xx, exp(-xx / 2) ./ sqrt(2 * pi * xx), 'b-', 'linewidth', 1.8);
plot([thr95 thr95], [0 0.45], 'r-', 'linewidth', 1.6);
plot([thr68 thr68], [0 0.45], 'k--', 'linewidth', 1.2);
plot([D_obs D_obs], [0 0.30], 'm-', 'linewidth', 1.6);
grid on; xlabel('D = 2(Lmax - L0)'); ylabel('Density');
title('Null distribution of D vs chi2_1 (red: 3.841, black dashed: 1.92)');
legend('Monte Carlo', 'chi2_1 pdf', '3.841', '1.92', 'observed');
sim_export(h1, 'stat_wilks.png');

% ---- 自检 ----
npass = 0; ntot = 0;

ntot = ntot + 1;
if abs(q95_mc - thr95) < 0.35
  npass = npass + 1;
  fprintf('[CHECK] 蒙特卡洛 95%% 分位 %.4f 与理论 %.4f 相差 %.4f < 0.35 PASS  (Wilks 定理成立)\n', ...
          q95_mc, thr95, abs(q95_mc - thr95));
else
  fprintf(['[CHECK] 蒙特卡洛 95%% 分位 %.4f 与理论 %.4f 相差 %.4f >= 0.35 FAIL  ' ...
           '(渐近近似没到位: 样本量 %d 太小，或 nrep 不够；先把观测数补到 30 以上)\n'], ...
          q95_mc, thr95, abs(q95_mc - thr95), n);
end

ntot = ntot + 1;
ratio_rej = rej95 / 0.05;
if ratio_rej > 0.6 && ratio_rej < 1.6
  npass = npass + 1;
  fprintf(['[CHECK] 阈值 3.841 的拒绝率 %.4f = 名义 5%% 的 %.2f 倍，同量级 PASS  ' ...
           '(样本量 %d 处离近似的余差: 要精确 5%% 请用 t 分位的精确阈值)\n'], ...
          rej95, ratio_rej, n);
else
  fprintf(['[CHECK] 阈值 3.841 的拒绝率 %.4f = 名义 5%% 的 %.2f 倍，偏离过大 FAIL  ' ...
           '(要么 D 的公式与自由度对不上，要么样本量太小导致渐近近似失效)\n'], ...
          rej95, ratio_rej);
end

ntot = ntot + 1;
if rej192 > 0.13
  npass = npass + 1;
  fprintf(['[CHECK] 阈值 1.92 的拒绝率 %.4f 远高于 0.05 PASS  ' ...
           '(这就是必须用加倍尺度的原因: 1.92 会把 %.0f%% 的零假设样本判成显著)\n'], ...
          rej192, 100 * rej192);
else
  fprintf(['[CHECK] 阈值 1.92 的拒绝率只有 %.4f FAIL  ' ...
           '(与 χ²₁ 理论不符: 检查 D 是否真的乘了 2)\n'], rej192);
end

ntot = ntot + 1;
if n >= 15
  npass = npass + 1;
  fprintf('[CHECK] 样本量 %d >= 15 PASS  (χ² 渐近近似可用；少于 15 请改用精确 t 检验)\n', n);
else
  fprintf(['[CHECK] 样本量 %d < 15 FAIL  ' ...
           '(χ² 渐近近似不可靠: 补数据到 15 个以上，或改用 t 分布精确分位)\n'], n);
end

fprintf('[CHECK] %d/%d PASS\n', npass, ntot);

% ---- 机器可读段（键名规范 kv-v1）----
fprintf('[KV] wilks_d=%.6g\n', D_obs);
fprintf('[KV] p_wilks=%.6g\n', p_obs);
fprintf('[KV] q95_mc=%.6g\n', q95_mc);
fprintf('[KV] rej95=%.6g\n', rej95);
fprintf('[KV] rej_192=%.6g\n', rej192);
fprintf('[KV] nrep=%d\n', nrep);
