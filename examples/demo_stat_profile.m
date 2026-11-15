% demo_stat_profile.m
% 用途: 给一组 (t, y) 上升数据 + y = a*(1-exp(-b*t)) 这个模型，用剖面似然判定 a、b 各自可不可辨识
% 依赖: 无附加包；lik_profile / sim_fig / sim_export 走包内 scripts
% 产出: 终端打印两类判决 / 95% 区间 / 残差噪声核对 + [CHECK] 自检 + [KV] 机器可读段 + stat_profile.png
%
% 适用: 拟合出参数之后最常见的追问——"这个数可信吗"。剖面似然把某个参数钉住、让其余参数
%       自由重拟合，看似然掉多少：掉过 3.841（χ²₁ 的 95% 点）才算区间边界。
%       区间闭合 = 可辨识；区间触到搜索边界 = 数据不够，换再好的算法也定不住。

addpath(fullfile(fileparts(mfilename('fullpath')), '..', 'scripts'));

%% ---- 1. YOUR DATA (edit only here) ----
t = [0.0000 0.2500 0.5000 0.7500 1.0000 1.2500 1.5000 1.7500 2.0000 2.2500 2.5000 2.7500 3.0000];
y = [0.0877 0.2263 0.4085 0.6031 0.7540 0.9093 0.9771 1.0524 1.2435 1.3734 1.4572 1.5465 1.5776];
sigma = 0.05;                % 已知的测量噪声标准差（不知道就填残差标准差，见输出里的核对）
truth = [2.50; 0.35];        % 已知真值就填 [a; b]，不知道填 [] （用于自检，不影响计算）
%% ---- 2. DO NOT EDIT BELOW ----

% ---- 输入校验：说清哪里错、怎么改 ----
t = t(:);  y = y(:);
n = numel(t);
if numel(y) ~= n
  error('t 与 y 长度不一致（%d vs %d），请检查是否漏填或多填', n, numel(y));
end
if n < 5
  error('只有 %d 个点，至少 5 个才谈得上"参数可不可辨识"', n);
end
if any(~isfinite(t)) || any(~isfinite(y))
  error(['数据含 NaN/Inf。若 CSV 第 1 行是表头，dlmread 第 3 个参数要写 1；无表头写 0']);
end
if any(diff(t) <= 0)
  error('t 必须严格递增（现在第 %d 个点开始不递增），先按时间排序', find(diff(t) <= 0, 1));
end
if sigma <= 0
  error('sigma 必须为正，现在是 %g', sigma);
end
if ~isempty(truth) && numel(truth) ~= 2
  error('truth 要写成 [a; b] 两个数，或者留空 []');
end

% ---- 1. 对数似然：y = a*(1-exp(-b*t)) + 正态噪声(sigma 已知) ----
loglik = @(th) -0.5 * n * log(2 * pi * sigma^2) ...
               - 0.5 * sum((y - th(1) * (1 - exp(-th(2) * t))).^2) / sigma^2;

lo = [0.05; 0.010];          % 搜索域：a 的幅值、b 的速率都不能为负
hi = [10.0; 3.000];
th0 = [max(y); 1 / max(t)];  % 初值：末值当幅值，时间尺度倒数当速率

% lik_profile 内部多起点搜索用到 rand，固定种子保证两次运行结果一致
rand('state', 2026);  randn('state', 2026);
opts = struct('nstart', 3, 'conf', 0.95);
Pa = lik_profile(loglik, th0, 1, lo, hi, 41, opts);
Pb = lik_profile(loglik, th0, 2, lo, hi, 41, opts);

a_hat = Pa.t_hat;
b_hat = Pb.t_hat;
resid = y - a_hat * (1 - exp(-b_hat * t));
sig_hat = sqrt(sum(resid.^2) / max(1, n - 2));

cn = {'结构不可辨识', '实践不可辨识', '可辨识'};
code = struct('structural', 1, 'practical', 2, 'identifiable', 3);

fprintf('数据 %d 点，t ∈ [%.4g, %.4g]，给定测量噪声 sigma = %.4g\n', n, t(1), t(end), sigma);
fprintf('点估计: a = %.6g, b = %.6g\n', a_hat, b_hat);
fprintf('残差标准差 sqrt(SSE/(n-2)) = %.4g（假设值 %.4g，比 %.3f）\n', ...
        sig_hat, sigma, sig_hat / sigma);
fprintf('上升段覆盖: b*t_end = %.4g（< 3 说明只走到上升段的一部分，渐近值还看不清）\n', ...
        b_hat * t(end));
fprintf('\n%-6s %-14s %-32s %s\n', '参数', '判决', '95% 区间', '区间形状');
for q = 1:2
  if q == 1, P = Pa; nm = 'a'; else, P = Pb; nm = 'b'; end
  if P.flat
    s_int = '[无界]';
    s_sh = '全剖面都在阈值内';
  else
    s_int = sprintf('[%.6g, %.6g]', P.int95(1), P.int95(2));
    if P.open(1) && P.open(2)
      s_sh = '两侧都触界';
    elseif P.open(1)
      s_sh = '下界触界';
    elseif P.open(2)
      s_sh = '上界触界';
    else
      s_sh = '闭合';
    end
  end
  fprintf('%-6s %-14s %-32s %s\n', nm, cn{code.(P.class)}, s_int, s_sh);
end
fprintf('\n剖面阈值: D = 2*(Lmax - L) > %.4g 才出界（χ²₁ 的 95%% 点；未加倍的 1.92 只管 68%%）\n', Pa.thr);

% ---- 出图：两条剖面曲线 ----
h1 = sim_fig();
subplot(1, 2, 1);
plot(Pa.t, Pa.D, 'b-', 'linewidth', 1.6); hold on;
plot([Pa.t(1) Pa.t(end)], [Pa.thr Pa.thr], 'r--', 'linewidth', 1.2);
grid on; xlabel('a'); ylabel('D = 2(Lmax - L)');
title('Profile: a');
subplot(1, 2, 2);
plot(Pb.t, Pb.D, 'b-', 'linewidth', 1.6); hold on;
plot([Pb.t(1) Pb.t(end)], [Pb.thr Pb.thr], 'r--', 'linewidth', 1.2);
grid on; xlabel('b'); ylabel('D = 2(Lmax - L)');
title('Profile: b');
sim_export(h1, 'stat_profile.png');

% ---- 自检 ----
npass = 0; ntot = 0;

ntot = ntot + 1;
dmin = min([min(Pa.D), min(Pb.D)]);
if dmin >= -1e-6
  npass = npass + 1;
  fprintf('[CHECK] 剖面最小 D = %.3e >= 0 PASS  (全局极大参考算对了，没有负似然降)\n', dmin);
else
  fprintf(['[CHECK] 剖面最小 D = %.3e < 0 FAIL  ' ...
           '(Lmax 参考低于真实极大: 把 th0 挪近真值，或提高 opts.nstart 重试)\n'], dmin);
end

ntot = ntot + 1;
if dmin <= 0.5 * Pa.thr
  npass = npass + 1;
  fprintf(['[CHECK] 剖面最低点 D = %.4f <= 半个阈值 %.4f PASS  ' ...
           '(与极大只差 %d 点网格的量化)\n'], dmin, 0.5 * Pa.thr, 41);
else
  fprintf(['[CHECK] 剖面最低点 D = %.4f > 半个阈值 %.4f FAIL  ' ...
           '(剖面始终没走到极大: 提高点数 npt，或缩小 lo/hi)\n'], dmin, 0.5 * Pa.thr);
end

ntot = ntot + 1;
nbad = 0;
for q = 1:2
  if q == 1, P = Pa; else, P = Pb; end
  k = find(P.D == min(P.D), 1);
  nbad = nbad + sum(diff(P.D(1:k)) > 1e-9) + sum(diff(P.D(k:end)) < -1e-9);
end
if nbad == 0
  npass = npass + 1;
  fprintf('[CHECK] 剖面曲线自最低点向两侧单调上升 PASS  (多起点搜索没有卡在局部解)\n');
else
  fprintf(['[CHECK] 剖面曲线有 %d 处逆向起伏 FAIL  ' ...
           '(某些固定值处重拟合失败: 提高 opts.nstart，或缩小搜索域 lo/hi)\n'], nbad);
end

ntot = ntot + 1;
if abs(sig_hat / sigma - 1) < 0.5
  npass = npass + 1;
  fprintf('[CHECK] 残差噪声 %.4g 与假设的 sigma %.4g 相差 %.0f%% < 50%% PASS  (似然尺度可信)\n', ...
          sig_hat, sigma, 100 * abs(sig_hat / sigma - 1));
else
  fprintf(['[CHECK] 残差噪声 %.4g 与假设的 sigma %.4g 相差 %.0f%% >= 50%% FAIL  ' ...
           '(sigma 填错了: 区间会整体偏窄或偏宽，把 sigma 改成 %.4g 再跑)\n'], ...
          sig_hat, sigma, 100 * abs(sig_hat / sigma - 1), sig_hat);
end

ntot = ntot + 1;
if isempty(truth)
  npass = npass + 1;
  fprintf('[CHECK] 未给真值，跳过真值核对 PASS\n');
elseif ~strcmp(Pa.class, 'identifiable') && ~strcmp(Pb.class, 'identifiable')
  npass = npass + 1;
  fprintf(['[CHECK] a、b 都不是可辨识状态，跳过真值核对 PASS  ' ...
           '(区间本身就不可信，先按上面的提示补数据)\n']);
else
  chk = true;  msg = '';
  if strcmp(Pa.class, 'identifiable')
    if truth(1) < Pa.int95(1) || truth(1) > Pa.int95(2)
      chk = false;  msg = sprintf('a 的真值 %.4g 落在区间外', truth(1));
    end
  end
  if strcmp(Pb.class, 'identifiable')
    if truth(2) < Pb.int95(1) || truth(2) > Pb.int95(2)
      chk = false;
      msg = sprintf('%s b 的真值 %.4g 落在区间外', msg, truth(2));
    end
  end
  if chk
    npass = npass + 1;
    fprintf('[CHECK] 真值 %s 落在可辨识参数的 95%% 区间内 PASS\n', mat2str(truth(:)', 4));
  else
    fprintf(['[CHECK] %s FAIL  ' ...
             '(要么模型形式不对（试试 y = a*(1-exp(-b*t)) + c 带基线），要么这段数据被系统性带偏)\n'], msg);
  end
end

fprintf('[CHECK] %d/%d PASS\n', npass, ntot);

% ---- 机器可读段（键名规范 kv-v1）----
fprintf('[KV] ell_max=%.6g\n', Pa.Lmax);
fprintf('[KV] n_obs=%d\n', n);
fprintf('[KV] class_a=%d\n', code.(Pa.class));
fprintf('[KV] class_b=%d\n', code.(Pb.class));
fprintf('[KV] ci_lo_a=%.6g\n', Pa.int95(1));
fprintf('[KV] ci_hi_a=%.6g\n', Pa.int95(2));
fprintf('[KV] ci_lo_b=%.6g\n', Pb.int95(1));
fprintf('[KV] ci_hi_b=%.6g\n', Pb.int95(2));
fprintf('[KV] cover_ratio=%.6g\n', b_hat * t(end));
