% demo_misc_ber.m
% 用途: 给一组 Eb/N0 与比特数，仿真 BPSK 在 AWGN 下的误码率，并与 Q(sqrt(2*Eb/N0)) 逐点对照；顺带用 QPSK 验证"同 Eb/N0 下误码率相同"
% 依赖: 无附加包；Q 函数用 0.5*erfc(x/sqrt(2)) 手写，比特/符号映射与判决全部自己实现；sim_fig / sim_export 走包内 scripts
% 产出: 终端打印各点误码率与理论值 + [CHECK] 自检 + [KV] 机器可读段 + misc_ber.png
%
% 适用: 链路预算、调制方式选型、误码率指标验证。核心是"仿真点必须落在统计误差带内"，
%       而不是"曲线看起来接近"——误码率是对数尺度，肉眼看不出 3 倍的差别。

addpath(fullfile(fileparts(mfilename('fullpath')), '..', 'scripts'));

%% ---- 1. YOUR DATA (edit only here) ----
EbN0dB = 0:1:8;            % 每比特信噪比（dB），从低到高
n_bit  = 400000;           % 每个信噪比点的比特数（越大越稳，代价是时间）
seed   = 42;               % 随机种子（固定后结果可复现）
%% ---- 2. DO NOT EDIT BELOW ----

% ---- 输入校验：说清哪里错、怎么改 ----
if any(~isfinite(EbN0dB))
  error('EbN0dB 含 NaN/Inf，检查是否写成了字符或留了空位');
end
if any(EbN0dB < 0) || any(EbN0dB > 20)
  error('EbN0dB 应在 [0, 20] 内，现在是 %.4g ~ %.4g（负值不现实，超过 20 dB 需要天文数字的比特数）', ...
        min(EbN0dB), max(EbN0dB));
end
if any(diff(EbN0dB) <= 0)
  error('EbN0dB 必须严格递增（第 %d 个点开始不递增），否则曲线无法比对', find(diff(EbN0dB) <= 0, 1));
end
if n_bit < 10000
  error('每点比特数 %d 太少，误码率的标准误会很大，至少 10000（推荐 200000 以上）', n_bit);
end

qfun = @(x) 0.5 * erfc(x / sqrt(2));     % 高斯 Q 函数，不依赖任何工具箱
EbN0dB = EbN0dB(:);                      % 统一成列向量，否则与列向量相减会被广播成矩阵

% ---- 1. BPSK 仿真：比特 0 -> -1，1 -> +1（Eb = 1），噪声方差 N0/2 ----
rand('state', seed);  randn('state', seed);
bits = rand(n_bit, 1) > 0.5;
s = 2 * double(bits) - 1;

npt = numel(EbN0dB);
ber_sim = zeros(npt, 1);
n_err = zeros(npt, 1);
for k = 1:npt
  N0 = 10^(-EbN0dB(k) / 10);             % Eb = 1 时 N0 = 10^(-EbN0/10)
  r = s + sqrt(N0 / 2) * randn(n_bit, 1);
  bhat = r > 0;
  n_err(k) = sum(bhat ~= bits);
  ber_sim(k) = n_err(k) / n_bit;
end
ber_theo = qfun(sqrt(2 * 10.^(EbN0dB / 10)));

% ---- 2. QPSK：两个比特一个符号，同 Eb/N0 下误码率应与 BPSK 相同 ----
EbN0_q = 6;
n_sym = 200000;
b1 = rand(n_sym, 1) > 0.5;
b2 = rand(n_sym, 1) > 0.5;
q = (2 * double(b1) - 1) + 1i * (2 * double(b2) - 1);    % Es = 2，Eb = 1
N0q = 10^(-EbN0_q / 10);
rq = q + sqrt(N0q / 2) * (randn(n_sym, 1) + 1i * randn(n_sym, 1));
n_err_q = sum((real(rq) > 0) ~= b1) + sum((imag(rq) > 0) ~= b2);
ber_q = n_err_q / (2 * n_sym);
ber_q_theo = qfun(sqrt(2 * 10^(EbN0_q / 10)));

fprintf('BPSK over AWGN：%d 比特/点，%d 个信噪比点\n', n_bit, npt);
fprintf('%-8s %-12s %-12s %-10s %-12s\n', 'Eb/N0', '仿真 BER', '理论 BER', '错误数', '偏差/3sigma');
sigma_p = sqrt(ber_theo .* (1 - ber_theo) / n_bit);
for k = 1:npt
  fprintf('%-8d %-12.3e %-12.3e %-10d %-12.2f\n', EbN0dB(k), ber_sim(k), ber_theo(k), ...
          n_err(k), abs(ber_sim(k) - ber_theo(k)) / (3 * sigma_p(k)));
end
fprintf('\nQPSK @ %d dB：仿真 %.4e（%d 个比特错误 / %d 比特），理论 %.4e\n', ...
        EbN0_q, ber_q, n_err_q, 2 * n_sym, ber_q_theo);
fprintf('同为 %d dB 时 BPSK 理论 %.4e —— 两者相同，因为 Eb 相同、QPSK 只是把 2 比特搬到一个符号上\n', ...
        EbN0_q, qfun(sqrt(2 * 10^(EbN0_q / 10))));

% ---- 出图：误码率曲线 + QPSK 星座 ----
h1 = sim_fig();
subplot(1, 2, 1);
semilogy(EbN0dB, ber_sim, 'ro-', 'linewidth', 1.5, 'markersize', 7); hold on;
semilogy(EbN0dB, ber_theo, 'b-', 'linewidth', 1.5);
semilogy(EbN0_q, ber_q, 'ks', 'markersize', 9, 'linewidth', 1.5);
grid on; xlabel('Eb/N0 (dB)'); ylabel('Bit Error Rate');
title('BPSK vs QPSK over AWGN');
legend('BPSK sim', 'Q(sqrt(2Eb/N0))', 'QPSK sim', 'location', 'southwest');

subplot(1, 2, 2);
nshow = min(1500, n_sym);
plot(real(rq(1:nshow)), imag(rq(1:nshow)), 'b.', 'markersize', 5);
grid on; axis(2.4 * [-1 1 -1 1]);
xlabel('In-phase'); ylabel('Quadrature');
title(sprintf('QPSK constellation at %d dB', EbN0_q));
sim_export(h1, 'misc_ber.png');

% ---- 自检 ----
npass = 0; ntot = 0;

ntot = ntot + 1;
if all(diff(ber_sim) < 0)
  npass = npass + 1;
  fprintf('[CHECK] 误码率随 Eb/N0 单调下降 PASS  (从 %.3e 降到 %.3e)\n', ber_sim(1), ber_sim(end));
else
  bad = find(diff(ber_sim) >= 0, 1);
  fprintf(['[CHECK] 误码率在 %d dB -> %d dB 处没有下降 FAIL  ' ...
           '(这两点只有 %d 和 %d 个错误，都压到 0 了，看不出趋势: ' ...
           '把 n_bit 加大到 %.1g，或删掉最高那几点)\n'], ...
          EbN0dB(bad), EbN0dB(bad + 1), n_err(bad), n_err(bad + 1), ...
          20 * n_bit);
end

ntot = ntot + 1;
dev = abs(ber_sim - ber_theo) ./ (3 * sigma_p);
if all(dev <= 1)
  npass = npass + 1;
  fprintf('[CHECK] %d 个点全部落在 3 sigma 带内（最大偏差 %.2f 倍）PASS\n', npt, max(dev));
else
  k = find(dev > 1, 1);
  fprintf(['[CHECK] %d dB 处偏差 %.2f 倍 3sigma（%d 个错误 vs 期望 %.1f）FAIL  ' ...
           '(比特数不够导致统计噪声，把 n_bit 加倍到 %d 再试)\n'], ...
          EbN0dB(k), dev(k), n_err(k), n_bit * ber_theo(k), 2 * n_bit);
end

ntot = ntot + 1;
n_exp_min = n_bit * min(ber_theo);
if n_exp_min >= 30
  npass = npass + 1;
  fprintf(['[CHECK] 最差点期望错误数 %.1f >= 30 PASS  ' ...
           '(统计量足够；低于 30 时误码率会跳变，需加大 n_bit)\n'], n_exp_min);
else
  fprintf(['[CHECK] 最差点期望错误数 %.1f < 30 FAIL  ' ...
           '(最高的 %d dB 处几乎不出错，估不准：把 n_bit 提到 %.1g，或删掉最高那几点)\n'], ...
          n_exp_min, max(EbN0dB), n_bit * 50 / max(1, n_exp_min));
end

ntot = ntot + 1;
sigma_q = sqrt(ber_q_theo * (1 - ber_q_theo) / (2 * n_sym));
if abs(ber_q - ber_q_theo) <= 3 * sigma_q
  npass = npass + 1;
  fprintf(['[CHECK] QPSK 误码率 %.4e 与 BPSK 同 Eb/N0 理论 %.4e 相差 %.2f 倍 3sigma PASS  ' ...
           '(同 Eb/N0 下两种调制等价)\n'], ber_q, ber_q_theo, ...
          abs(ber_q - ber_q_theo) / (3 * sigma_q));
else
  fprintf(['[CHECK] QPSK 误码率 %.4e 偏离理论 %.4e 超过 3 sigma FAIL  ' ...
           '(符号映射或噪声方差错了：I/Q 各分到 N0/2，别把 Es 当 Eb)\n'], ...
          ber_q, ber_q_theo);
end

fprintf('[CHECK] %d/%d PASS\n', npass, ntot);

% ---- 机器可读段（键名规范 kv-v1）----
fprintf('[KV] ber_0db=%.6g\n', ber_sim(1));
fprintf('[KV] ber_4db=%.6g\n', ber_sim(find(EbN0dB == 4, 1)));
fprintf('[KV] ber_8db=%.6g\n', ber_sim(end));
fprintf('[KV] ber_theo_8db=%.6g\n', ber_theo(end));
fprintf('[KV] ber_qpsk_6db=%.6g\n', ber_q);
fprintf('[KV] n_bit=%d\n', n_bit);
