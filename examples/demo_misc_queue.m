% demo_misc_queue.m
% 用途: 给到达率与服务率，用多次独立重复的离散事件仿真复算 M/M/1 排队指标，并与排队论解析式对照
% 依赖: 无附加包；只用到 rand 与排程，理论值全部由公式手算；sim_fig / sim_export 走包内 scripts
% 产出: 终端打印各项指标的理论/仿真(均值±标准误) + [CHECK] 自检 + [KV] 机器可读段 + misc_queue.png
%
% 适用: 服务台、收费站、单台机器加工、客服单队列。手上有"平均多久来一个"和"平均服务多久"，
%       想知道要排多久队。rho 越接近 1，等待时间方差越大——单次仿真的均值会飘几个百分点，
%       必须看重复实验之间的离散度，而不是拿一次结果去对公式。

addpath(fullfile(fileparts(mfilename('fullpath')), '..', 'scripts'));

%% ---- 1. YOUR DATA (edit only here) ----
lambda  = 0.80;            % 到达率（个/s）：平均每秒来几个
mu      = 1.00;            % 服务率（个/s）：单台服务器平均每秒能服务几个
n_rep   = 8;               % 独立重复次数（单次结果不可信，必须看重复间的离散度）
n_cust  = 20000;           % 每次仿真的客户数
warmup  = 2000;            % 前多少个客户算预热期，统计时丢掉
seed    = 2026;            % 随机种子（固定后结果可复现）
%% ---- 2. DO NOT EDIT BELOW ----

% ---- 输入校验：说清哪里错、怎么改 ----
if lambda <= 0 || mu <= 0
  error('到达率与服务率都必须为正，现在是 lambda=%g、mu=%g', lambda, mu);
end
rho = lambda / mu;
if rho >= 1
  error(['利用率 rho = lambda/mu = %.4g >= 1，队列会无限增长，排队论公式与仿真都不收敛。' ...
         '要么把 mu 提到 %.4g 以上，要么把 lambda 降到 %.4g 以下'], ...
        rho, lambda * 1.1, mu * 0.9);
end
if n_cust < 1000
  error('每次仿真的客户数 %d 太少，至少 1000（推荐 20000）', n_cust);
end
if warmup >= n_cust / 2
  error('预热期 %d 不能超过每次客户数 %d 的一半，否则没有足够样本做统计', warmup, n_cust);
end
if n_rep < 3
  error('重复次数 %d 太少，算不出标准误，至少 3（推荐 8）', n_rep);
end

% ---- 1. 解析解（排队论公式）----
Ls_a = rho / (1 - rho);              % 平均系统内人数
Wq_a = rho / (mu - lambda);          % 平均等待时间
Ws_a = 1 / (mu - lambda);            % 平均逗留时间
p_theo = rho * exp(-(mu - lambda));  % P(Wq > 1 s)

% ---- 2. 多次独立重复 ----
Wq_r = zeros(n_rep, 1);  Ws_r = zeros(n_rep, 1);
rho_r = zeros(n_rep, 1); Ls_r = zeros(n_rep, 1);
p_r = zeros(n_rep, 1);
Wq_pool = zeros(n_rep * (n_cust - warmup), 1);
for r = 1:n_rep
  rand('state', seed + r - 1);  randn('state', seed + r - 1);
  ia  = -log(rand(n_cust, 1)) / lambda;   % 到达间隔 ~ Exp(lambda)
  st  = -log(rand(n_cust, 1)) / mu;       % 服务时间 ~ Exp(mu)
  arr = cumsum(ia);
  dep = zeros(n_cust, 1);
  dep(1) = arr(1) + st(1);
  for k = 2:n_cust
    dep(k) = max(arr(k), dep(k - 1)) + st(k);   % FIFO：服务器空闲就立刻开始
  end
  Wq = dep - st - arr;
  Ws = dep - arr;
  idx = (warmup + 1):n_cust;
  Wq_r(r) = mean(Wq(idx));
  Ws_r(r) = mean(Ws(idx));
  rho_r(r) = sum(st(idx(1:end - 1))) / (arr(end) - arr(idx(1)));

  % 时间平均队长：对 N(t) 在时间上积分，这条路不经过 Little 定律
  T0 = arr(idx(1));
  T1 = dep(end);
  N0 = sum(arr <= T0 & dep > T0);
  tm = [arr; dep];
  sg = [ones(n_cust, 1); -ones(n_cust, 1)];
  [tm, ord] = sort(tm);
  sg = sg(ord);
  keep = tm > T0;
  tm = [T0; tm(keep)];
  sg = [0; sg(keep)];
  cnt = N0 + cumsum(sg);
  Ls_r(r) = sum(diff(tm) .* cnt(1:end - 1)) / (T1 - T0);

  p_r(r) = mean(Wq(idx) > 1.0);
  Wq_pool((r - 1) * (n_cust - warmup) + (1:(n_cust - warmup))) = Wq(idx);
end
se = @(v) std(v) / sqrt(numel(v));
Wq_m = mean(Wq_r);   Wq_se = se(Wq_r);
Ws_m = mean(Ws_r);   Ws_se = se(Ws_r);
rho_m = mean(rho_r); rho_se = se(rho_r);
Ls_m = mean(Ls_r);   Ls_se = se(Ls_r);
Ls_little = lambda * Ws_m;
p_sim = mean(p_r);   p_se = se(p_r);

fprintf('M/M/1：lambda = %.4g/s，mu = %.4g/s，利用率 rho = %.4g\n', lambda, mu, rho);
fprintf('%d 次独立重复，每次 %d 个客户，丢掉前 %d 个预热\n\n', n_rep, n_cust, warmup);
fprintf('%-14s %-12s %-24s %-10s\n', '指标', '理论', '仿真(均值±标准误)', '偏差/标准误');
fprintf('%-14s %-12.4f %-24s %-10.2f\n', '利用率', rho, ...
        sprintf('%.4f ± %.4f', rho_m, rho_se), abs(rho_m - rho) / rho_se);
fprintf('%-14s %-12.4f %-24s %-10.2f\n', '平均等待 Wq', Wq_a, ...
        sprintf('%.4f ± %.4f', Wq_m, Wq_se), abs(Wq_m - Wq_a) / Wq_se);
fprintf('%-14s %-12.4f %-24s %-10.2f\n', '平均逗留 Ws', Ws_a, ...
        sprintf('%.4f ± %.4f', Ws_m, Ws_se), abs(Ws_m - Ws_a) / Ws_se);
fprintf('%-14s %-12.4f %-24s %-10.2f\n', '平均队长 Ls', Ls_a, ...
        sprintf('%.4f ± %.4f', Ls_m, Ls_se), abs(Ls_m - Ls_a) / Ls_se);
fprintf('%-14s %-12.4f %-24s\n', 'P(Wq > 1s)', p_theo, sprintf('%.4f ± %.4f', p_sim, p_se));
fprintf('\nLittle 定律核对：lambda*Ws = %.4f，时间平均队长 = %.4f（两条独立算法，差 %.2f%%）\n', ...
        Ls_little, Ls_m, 100 * abs(Ls_m - Ls_little) / Ls_little);
fprintf('Wq 在 %d 次重复间的标准差 %.4f（单次仿真的不确定度约 %.1f%%）\n', ...
        n_rep, std(Wq_r), 100 * std(Wq_r) / Wq_a);

% ---- 出图：等待时间经验分布 vs 理论分布 ----
ws = sort(Wq_pool);
m = numel(ws);
step = max(1, round(m / 400));
ecdf_x = ws(1:step:m);
ecdf_y = (1:step:m)' / m;
ww = linspace(0, max(ws(ecdf_x < 0.99)), 300);
cdf_theo = 1 - rho * exp(-(mu - lambda) * ww);

h1 = sim_fig();
plot(ecdf_x, ecdf_y, 'b-', 'linewidth', 1.6); hold on;
plot(ww, cdf_theo, 'r--', 'linewidth', 1.6);
grid on; xlabel('Waiting time in queue (s)'); ylabel('CDF');
title('M/M/1 waiting time: simulation vs theory');
legend('simulation', '1 - rho*exp(-(mu-lambda)*w)');
sim_export(h1, 'misc_queue.png');

% ---- 自检 ----
npass = 0; ntot = 0;

ntot = ntot + 1;
if abs(rho_m - rho) / rho_se < 3
  npass = npass + 1;
  fprintf('[CHECK] 利用率 %.4f 落在理论 %.4f 的 3 个标准误内 PASS  (服务器没闲着也没超载)\n', ...
          rho_m, rho);
else
  fprintf(['[CHECK] 利用率 %.4f 偏离理论 %.4f 超过 3 个标准误 FAIL  ' ...
           '(预热期不够或仿真时长不足：把 n_cust 加倍、warmup 提到 5000)\n'], rho_m, rho);
end

ntot = ntot + 1;
dev_wq = abs(Wq_m - Wq_a) / Wq_se;
if dev_wq < 3
  npass = npass + 1;
  fprintf(['[CHECK] 平均等待 %.4f 落在理论 %.4f 的 3 个标准误内 PASS  ' ...
           '(单次仿真只有 ±%.2f 的精度，所以必须重复)\n'], Wq_m, Wq_a, 3 * Wq_se);
elseif dev_wq > 10
  fprintf(['[CHECK] 平均等待 %.4f 偏离理论 %.4f 达 %.1f 个标准误 FAIL  ' ...
           '(偏差远超抽样波动，几乎一定不是 M/M/1：到达不是 Poisson（等间隔、成批到达）' ...
           '或服务时间不是指数分布。看下面那条尾概率判据确认)\n'], Wq_m, Wq_a, dev_wq);
else
  fprintf(['[CHECK] 平均等待 %.4f 偏离理论 %.4f 达 %.1f 个标准误 FAIL  ' ...
           '(抽样波动范围内偏大: rho = %.3f 时等待时间右尾很长，把 n_cust 加到 50000，或 n_rep 提到 16)\n'], ...
          Wq_m, Wq_a, dev_wq, rho);
end

ntot = ntot + 1;
e_little = abs(Ls_m - Ls_little) / Ls_little;
if e_little < 0.02
  npass = npass + 1;
  fprintf(['[CHECK] Little 定律：时间平均队长 %.4f vs lambda*Ws %.4f，差 %.2f%% < 2%% PASS  ' ...
           '(时间积分与客户平均两条独立算法互证)\n'], Ls_m, Ls_little, 100 * e_little);
else
  fprintf(['[CHECK] Little 定律：时间平均队长 %.4f vs lambda*Ws %.4f，差 %.2f%% >= 2%% FAIL  ' ...
           '(事件扫描的统计窗口没对齐：检查 T0 是否等于 arr(warmup+1)、T1 是否取到最后一次离开)\n'], ...
          Ls_m, Ls_little, 100 * e_little);
end

ntot = ntot + 1;
p_tol = max(3 * p_se, 0.02);
if abs(p_sim - p_theo) < p_tol
  npass = npass + 1;
  fprintf(['[CHECK] P(Wq > 1s) 仿真 %.4f 与理论 %.4f 相差 %.4f < %.4f PASS  ' ...
           '(尾部分布也对上了)\n'], p_sim, p_theo, abs(p_sim - p_theo), p_tol);
else
  fprintf(['[CHECK] P(Wq > 1s) 仿真 %.4f 与理论 %.4f 相差 %.4f >= %.4f FAIL  ' ...
           '(分布尾部不符：到达可能不是 Poisson 或服务不是指数分布，M/M/1 公式不适用)\n'], ...
          p_sim, p_theo, abs(p_sim - p_theo), p_tol);
end

fprintf('[CHECK] %d/%d PASS\n', npass, ntot);

% ---- 机器可读段（键名规范 kv-v1）----
fprintf('[KV] util=%.6g\n', rho_m);
fprintf('[KV] wait_avg=%.6g\n', Wq_m);
fprintf('[KV] wq_theo=%.6g\n', Wq_a);
fprintf('[KV] ls_sim=%.6g\n', Ls_m);
fprintf('[KV] ls_theo=%.6g\n', Ls_a);
fprintf('[KV] p_wait1=%.6g\n', p_sim);
