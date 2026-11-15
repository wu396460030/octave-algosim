% demo_sig_fft.m
% 用途: 给一段采样序列和采样率，做主频/谐波检测，并对比矩形窗与 Hann 窗的频谱泄漏
% 依赖: 无附加包；find_peaks_simple / sim_fig / sim_export 走包内 scripts
% 产出: 终端打印主频/分辨率/谐波/泄漏对比 + [CHECK] 自检 + [KV] 机器可读段 + sig_fft.png

addpath(fullfile(fileparts(mfilename('fullpath')), '..', 'scripts'));

%% ---- 1. YOUR DATA (edit only here) ----
fs = 200;                  % 采样率 Hz
f_expect = 10;             % 已知主频 Hz（不知道就填 0，只报检测结果）
x = [-0.149 0.413 0.797 0.934 1.206 1.233 1.220 1.078 0.941 0.654 ...
      0.409 0.140 -0.231 -0.374 -0.547 -0.661 -0.633 -0.504 -0.316 -0.122 ...
      0.253 0.408 0.683 0.901 0.863 0.930 0.891 0.618 0.356 0.065 ...
     -0.317 -0.638 -0.985 -1.270 -1.325 -1.379 -1.385 -1.170 -1.010 -0.637 ...
     -0.297 0.121 0.277 0.599 0.856 0.837 0.852 0.858 0.724 0.485 ...
      0.107 -0.108 -0.281 -0.469 -0.590 -0.595 -0.540 -0.481 -0.093 0.148 ...
      0.377 0.663 0.840 1.145 1.201 1.309 1.155 0.945 0.653 0.337 ...
      0.029 -0.431 -0.736 -0.961 -1.223 -1.280 -1.317 -1.175 -0.911 -0.682 ...
     -0.392 -0.196 0.147 0.455 0.535 0.619 0.610 0.582 0.370 0.064 ...
     -0.110 -0.406 -0.672 -0.856 -0.856 -0.866 -0.775 -0.695 -0.236 0.011 ...
      0.307 0.641 0.959 1.195 1.214 1.359 1.410 1.269 0.770 0.554 ...
      0.270 -0.070 -0.371 -0.657 -0.846 -0.883 -0.872 -0.874 -0.635 -0.368 ...
     -0.153 0.086 0.332 0.475 0.558 0.615 0.552 0.429 0.241 -0.084 ...
     -0.387 -0.744 -0.949 -1.172 -1.163 -1.255 -1.152 -0.974 -0.661 -0.361 ...
     -0.048 0.339 0.726 0.938 1.179 1.310 1.194 1.111 0.921 0.688 ...
      0.370 0.087 -0.252 -0.431 -0.568 -0.605 -0.599 -0.489 -0.366 -0.109 ...
      0.141 0.349 0.711 0.753 0.842 0.844 0.725 0.555 0.345 0.131 ...
     -0.353 -0.643 -0.906 -1.174 -1.421 -1.421 -1.369 -1.303 -0.910 -0.622 ...
     -0.336 -0.054 0.362 0.701 0.882 0.960 0.981 0.922 0.688 0.501 ...
      0.180 -0.154 -0.321 -0.568 -0.594 -0.601 -0.609 -0.433 -0.140 0.098];
%% ---- 2. DO NOT EDIT BELOW ----

% ---- 输入校验：说清哪里错、怎么改 ----
x = x(:);
N = numel(x);
if N < 16
  error('序列只有 %d 点，至少需要 16 点才能分辨出主频', N);
end
if any(~isfinite(x))
  error(['序列含 NaN/Inf。若 CSV 第 1 行是表头，dlmread 第 3 个参数要写 1（跳过 1 行）；' ...
         '无表头写 0']);
end
if fs <= 0
  error('采样率 fs 必须为正，现在是 %g', fs);
end
if std(x) == 0
  error('序列是常数（std = 0），没有可分析的频率成分');
end
if std(x) < 1e-12 * max(abs(x))
  error('序列幅度衰减到几乎为 0，先确认单位是否写错（V vs mV）');
end

% ---- 频谱（单边幅值谱，矩形窗与 Hann 窗各一份）----
df = fs / N;                             % 频率分辨率
f = (0:N-1)' * df;
half = 1:floor(N/2);
win = 0.5 - 0.5 * cos(2*pi*(0:N-1)'/(N-1));   % Hann 窗（自己算，不依赖 hann）
Xr = abs(fft(x)) / N * 2;
Xh = abs(fft(x .* win)) / N * 2 * 2;     % 加窗后幅值补偿 2 倍（窗均值 0.5）
f = f(half);  Xr = Xr(half);  Xh = Xh(half);

% ---- 主峰与谐波 ----
thr = 0.15 * max(Xr);
[pv, loc] = find_peaks_simple(Xr, thr, 2);
if isempty(loc)
  error('没检出任何峰：把阈值从 %.3g 降低，或确认信号里真的有周期成分', thr);
end
[~, imax] = max(pv);
f0 = f(loc(imax));
a0 = pv(imax);

% 谐波：与 k*f0 相差 1 个分辨率单元以内的峰
n_harm = 1;
for k = 2:5
  d = abs(f(loc) - k * f0);
  if any(d <= df)
    n_harm = n_harm + 1;
  end
end

% 次峰（用于判断主频是否真的占优）
others = pv;  others(imax) = [];
if isempty(others), a1 = 0; else, a1 = max(others); end

% ---- 泄漏：只看"旁瓣区"，即离各峰 8-12 个分辨率单元的那一段 ----
% 口径说明：不能取"远离所有峰"的整段，那里已被宽带噪声底占据，加窗对噪声无用；
%          也不能取 3-6 bin，那是 Hann 的宽主瓣（比矩形窗还宽），会把主瓣算成泄漏。
%          Hann 旁瓣比矩形窗低约 18 dB，落在 8 bin 以外的才是纯旁瓣。
gap_lo = 8;  gap_hi = 12;
mask_side = false(size(f));
for t = 1:numel(loc)
  mask_side = mask_side | (abs(f - f(loc(t))) >= gap_lo * df & ...
                           abs(f - f(loc(t))) <= gap_hi * df);
end
if sum(mask_side) < 3
  % 点太少（比如峰挤在一起），退化到"去掉各峰 ±3 bin 的全谱"
  mask_side = true(size(f));
  for t = 1:numel(loc)
    mask_side = mask_side & (abs(f - f(loc(t))) > 3 * df);
  end
end
leak_r = sum(Xr(mask_side).^2);
leak_h = sum(Xh(mask_side).^2);
leak_ratio = leak_r / max(1e-30, leak_h);

fprintf('序列: %d 点，采样率 %.4g Hz，时长 %.4g s\n', N, fs, N / fs);
fprintf('频率分辨率 df = %.4g Hz（能分辨的最小间隔，也是主频的不确定度）\n', df);
fprintf('主频 f0 = %.4g Hz，幅值 %.4g\n', f0, a0);
if f_expect > 0
  fprintf('与期望值 %.4g Hz 相差 %.4g Hz（= %.2f 个分辨率单元）\n', ...
          f_expect, f0 - f_expect, (f0 - f_expect) / df);
end
fprintf('检出谐波 %d 个（含基频），次峰幅值 %.4g（主峰/次峰 = %.2f）\n', ...
        n_harm, a1, a0 / max(1e-30, a1));
fprintf('旁瓣区能量（%d-%d bin）: 矩形窗 %.4g，Hann 窗 %.4g，压低 %.2f 倍（%.1f dB）\n', ...
        gap_lo, gap_hi, leak_r, leak_h, leak_ratio, 10*log10(max(1e-30, leak_ratio)));

% ---- 出图 ----
h1 = sim_fig();
plot(f, Xr, 'r-', 'linewidth', 1.3); hold on;
plot(f, Xh, 'b-', 'linewidth', 1.3);
grid on; xlim([0, fs/2]);
xlabel('Frequency (Hz)'); ylabel('Amplitude');
title(sprintf('Spectrum (df = %.3g Hz): Rectangular vs Hann', df));
legend('Rectangular', 'Hann');
sim_export(h1, 'sig_fft_spectrum.png');

h2 = sim_fig();
xf = (0:N-1)' / fs;
plot(xf, x, 'k-', 'linewidth', 1.2);
grid on; xlabel('Time (s)'); ylabel('Amplitude');
title('Input Waveform');
sim_export(h2, 'sig_fft_wave.png');

% ---- 自检 ----
npass = 0; ntot = 0;

ntot = ntot + 1;
n_period = (N / fs) * f0;
if n_period >= 2
  npass = npass + 1;
  fprintf('[CHECK] 序列覆盖 %.2f 个主频周期（>= 2）PASS（频率估计可信）\n', n_period);
else
  fprintf(['[CHECK] 序列只覆盖 %.2f 个主频周期（< 2）FAIL  ' ...
           '(太短，连一个完整周期都不到两个：采长一点再来，' ...
           '否则 f0 只是猜的)\n'], n_period);
end

ntot = ntot + 1;
if f_expect <= 0
  npass = npass + 1;
  fprintf('[CHECK] 未给期望主频，跳过对账 PASS（检测值 %.4g Hz，±%.4g Hz）\n', f0, df);
elseif abs(f0 - f_expect) <= df
  npass = npass + 1;
  fprintf('[CHECK] 主频 %.4g Hz 与期望 %.4g Hz 相差 <= 1 个分辨率单元 PASS\n', f0, f_expect);
else
  fprintf(['[CHECK] 主频 %.4g Hz 与期望 %.4g Hz 相差 %.2f 个分辨率单元 FAIL  ' ...
           '(要么期望值填错，要么信号里还有更强的低频成分把主峰抢走了：' ...
           '看谱图最低频那个峰)\n'], f0, f_expect, abs(f0 - f_expect) / df);
end

ntot = ntot + 1;
if a0 >= 1.5 * a1
  npass = npass + 1;
  fprintf('[CHECK] 主峰幅值 %.4g >= 1.5 倍次峰 PASS（主频成分占优）\n', a0);
else
  fprintf(['[CHECK] 主峰仅 %.4g，次峰 %.4g（不足 1.5 倍）FAIL  ' ...
           '(两个成分幅度接近，叫它"主频"没有意义；' ...
           '按大小逐个报，或用谐波结构判断基频)\n'], a0, a1);
end

ntot = ntot + 1;
if leak_ratio >= 3
  npass = npass + 1;
  fprintf('[CHECK] Hann 窗旁瓣泄漏压低 %.2f 倍 >= 3 PASS（非整周期截断，加窗有效）\n', leak_ratio);
else
  fprintf(['[CHECK] Hann 窗远端泄漏只压低 %.2f 倍 < 3 FAIL  ' ...
           '(说明本来就是整周期截断，泄漏不严重：这种情况不加窗反而主瓣更窄，' ...
           '把 n_period 调成接近整数的采样长度即可)\n'], leak_ratio);
end

fprintf('[CHECK] %d/%d PASS\n', npass, ntot);

% ---- 机器可读段（键名规范 kv-v1）----
fprintf('[KV] f0=%.6g\n', f0);
fprintf('[KV] f0_err=%.6g\n', f0 - f_expect);
fprintf('[KV] df_hz=%.6g\n', df);
fprintf('[KV] n_harm=%d\n', n_harm);
fprintf('[KV] leak_ratio=%.6g\n', leak_ratio);
