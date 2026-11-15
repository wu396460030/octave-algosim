% demo_sig_envelope.m
% 用途: 给一段含周期性冲击的振动/声音序列，做带通 + Hilbert 包络 + 包络谱，检出冲击重复频率
% 依赖: 无附加包；butter_design / filtfilt0 / hilbert_env / find_peaks_simple 走包内 scripts
% 产出: 终端打印包络谱主峰/突出度 + [CHECK] 自检 + [KV] 机器可读段 + sig_envelope.png
%
% 适用: 轴承/齿轮故障诊断、敲击检测、调制解调分析。冲击本身是宽带的，直接看频谱
%       只能看到共振载波；把载波剥掉（包络）才能看到"多久敲一次"。

addpath(fullfile(fileparts(mfilename('fullpath')), '..', 'scripts'));

%% ---- 1. YOUR DATA (edit only here) ----
fs       = 2000;             % 采样率 Hz
f_band   = [200 900];        % 共振带（带通上下限 Hz），冲击能量集中在这里
f_target = 100;              % 要验证的特征频率 Hz（冲击重复频率；不知道填 0 只报主峰）
x = [ 0.0479 0.8590 0.5043 -0.4559 -0.5019 0.0874 0.3694 0.2029 -0.2537 -0.1786 ...
     -0.0529 0.1248 0.0512 -0.0778 -0.1499 0.0523 0.1065 0.0085 -0.0957 -0.1578 ...
      0.1116 0.9522 0.5332 -0.4253 -0.5481 -0.0929 0.4599 0.2149 -0.2717 -0.2716 ...
     -0.0153 0.1903 0.2013 -0.1197 -0.1879 0.0490 0.0812 0.0698 -0.0477 -0.0487 ...
      0.0091 0.7945 0.4480 -0.3864 -0.5896 -0.0479 0.4635 0.2753 -0.1992 -0.3278 ...
     -0.0612 0.2293 0.0240 -0.1565 -0.0517 0.1188 0.0536 0.1735 -0.0353 -0.0184 ...
      0.0410 0.8313 0.3760 -0.3819 -0.4989 0.0655 0.3430 0.2131 -0.2001 -0.2561 ...
     -0.0022 0.1205 0.1047 -0.1515 -0.1855 0.0025 0.2198 0.1406 -0.0104 0.0210 ...
     -0.0156 0.8488 0.4265 -0.4825 -0.5410 -0.0081 0.3926 0.2716 -0.2502 -0.2569 ...
      0.0207 0.2353 0.1392 -0.0893 -0.1293 -0.0132 0.0586 0.0265 -0.0772 -0.0862 ...
      0.0662 0.9069 0.5698 -0.4232 -0.5185 0.0694 0.5070 0.1936 -0.1765 -0.1943 ...
      0.0521 0.1137 0.1198 -0.1220 -0.1079 -0.0458 0.0827 0.0492 -0.0419 -0.0339 ...
     -0.0130 0.8782 0.5148 -0.3171 -0.5279 -0.0239 0.4135 0.2428 -0.1219 -0.3000 ...
     -0.0305 0.2616 0.0410 -0.0949 -0.2617 0.0005 0.0268 0.0170 0.0477 -0.0729 ...
      0.0006 0.8512 0.5463 -0.4364 -0.5535 -0.0126 0.4469 0.1636 -0.2097 -0.2994 ...
      0.0104 0.1987 0.1542 -0.1380 -0.0911 0.0002 0.0445 -0.0089 -0.0290 0.0068 ...
      0.0094 0.9541 0.4392 -0.4703 -0.5382 0.0239 0.3261 0.2175 -0.2103 -0.2132 ...
     -0.1000 0.1517 0.1551 -0.1199 -0.1550 0.0010 0.0768 0.1722 -0.0259 -0.1171 ...
      0.0066 0.7551 0.4326 -0.4317 -0.5367 0.0988 0.2855 0.1502 -0.2339 -0.2745 ...
     -0.0845 0.1880 0.1526 -0.0329 -0.1545 0.0642 0.1431 0.0849 -0.1279 -0.0032];
%% ---- 2. DO NOT EDIT BELOW ----

% ---- 输入校验：说清哪里错、怎么改 ----
x = x(:);
N = numel(x);
if N < 32
  error('序列只有 %d 点，至少 32 点才能做包络谱（包络本身还要占掉边界样本）', N);
end
if any(~isfinite(x))
  error(['序列含 NaN/Inf。若 CSV 第 1 行是表头，dlmread 第 3 个参数要写 1；无表头写 0']);
end
if fs <= 0
  error('采样率 fs 必须为正，现在是 %g', fs);
end
if numel(f_band) ~= 2 || f_band(1) <= 0 || f_band(2) >= fs/2 || f_band(1) >= f_band(2)
  error('f_band 必须是 [低 高] 且落在 (0, %.4g) 内，现在是 %s', fs/2, mat2str(f_band));
end
if std(x) == 0
  error('序列是常数，没有可包络的成分');
end

% ---- 1. 带通：剥掉低频趋势与高频噪声，只留冲击激起的共振 ----
[b, a] = butter_design(4, f_band, fs, 'band');
xb = filtfilt0(b, a, x);

% ---- 2. Hilbert 包络 ----
env = hilbert_env(xb);
env = env - mean(env);           % 去直流，否则 0 Hz 会压住所有谱线

% ---- 3. 包络谱（加 Hann 窗，抑制泄漏）----
win = 0.5 - 0.5 * cos(2*pi*(0:N-1)'/(N-1));
E = abs(fft(env .* win)) / N * 2 * 2;
df = fs / N;
f = (0:N-1)' * df;
half = 1:floor(N/2);
f = f(half);  E = E(half);

% ---- 4. 主峰与突出度 ----
[pv, loc] = find_peaks_simple(E, 0.1 * max(E), max(1, round(2 * df / df)));
if isempty(loc)
  error('包络谱里没有明显峰：可能这段信号没有周期性冲击，或带通选错了（现在 %s Hz）', ...
        mat2str(f_band));
end
[~, imax] = max(pv);
f_peak = f(loc(imax));

% 目标频率处：取 ±2 个 bin 内的最大值，与 1..N/8 段的背景中位数比
fmax_bg = fs / 8;
bg = median(E(f > 0 & f <= fmax_bg));
if f_target > 0
  idx = find(abs(f - f_target) <= 2 * df);
  pk_target = max(E(idx));
else
  pk_target = pv(imax);
end
peak_ratio = pk_target / max(1e-30, bg);

% 谐波数：与 k*f_peak 相差 2 个 bin 以内的峰
n_harm = 1;
for k = 2:5
  if any(abs(f(loc) - k * f_peak) <= 2 * df)
    n_harm = n_harm + 1;
  end
end

fprintf('序列: %d 点 @ %.4g Hz（%.4g s），分辨率 %.4g Hz\n', N, fs, N/fs, df);
fprintf('带通: %s Hz 四阶 Butterworth + 零相位；包络由 FFT 法解析信号得到\n', mat2str(f_band));
fprintf('包络谱主峰 = %.4g Hz（第 %d 个 bin）\n', f_peak, loc(imax));
if f_target > 0
  fprintf('目标特征频率 %.4g Hz 处幅值 %.4g，背景中位数 %.4g，突出度 %.2f 倍\n', ...
          f_target, pk_target, bg, peak_ratio);
  fprintf('与主峰相差 %.4g Hz（= %.2f 个分辨率单元）\n', f_peak - f_target, (f_peak - f_target)/df);
end
fprintf('检出谐波 %d 个（含基频）\n', n_harm);

% ---- 出图 ----
h1 = sim_fig();
tt = (0:N-1)' / fs;
plot(tt, x, 'k-', 'linewidth', 0.8); hold on;
plot(tt, xb, 'b-', 'linewidth', 1.2);
plot(tt, env + max(xb), 'r-', 'linewidth', 1.2);
grid on; xlabel('Time (s)'); ylabel('Amplitude');
title('Raw / Band-passed / Envelope (offset for view)');
legend('Raw', 'Band-passed', 'Envelope');
sim_export(h1, 'sig_envelope_time.png');

h2 = sim_fig();
plot(f, E, 'b-', 'linewidth', 1.3); hold on;
if f_target > 0
  plot([f_target f_target], [0 max(E)], 'r--', 'linewidth', 1.2);
end
grid on; xlim([0, fmax_bg]);
xlabel('Frequency (Hz)'); ylabel('Envelope Amplitude');
title(sprintf('Envelope Spectrum (peak at %.4g Hz)', f_peak));
sim_export(h2, 'sig_envelope_spec.png');

% ---- 自检 ----
npass = 0; ntot = 0;

ntot = ntot + 1;
n_rep = (N / fs) * f_peak;
if n_rep >= 3
  npass = npass + 1;
  fprintf('[CHECK] 序列覆盖 %.1f 个冲击周期（>= 3）PASS（重复频率可信）\n', n_rep);
else
  fprintf(['[CHECK] 序列只覆盖 %.1f 个冲击周期（< 3）FAIL  ' ...
           '(太短，包络谱的分辨率 %.4g Hz 已接近 f_peak 本身：采长一点)\n'], n_rep, df);
end

ntot = ntot + 1;
if f_target <= 0
  npass = npass + 1;
  fprintf('[CHECK] 未给目标频率，跳过对账 PASS（主峰 %.4g Hz，±%.4g Hz）\n', f_peak, df);
elseif abs(f_peak - f_target) <= 2 * df
  npass = npass + 1;
  fprintf('[CHECK] 主峰 %.4g Hz 与目标 %.4g Hz 相差 <= 2 个分辨率单元 PASS\n', f_peak, f_target);
else
  fprintf(['[CHECK] 主峰 %.4g Hz 与目标 %.4g Hz 相差 %.1f 个分辨率单元 FAIL  ' ...
           '(要么目标频率算错（检查转速与轴承系数），' ...
           '要么带通 %s Hz 没盖住真正的共振带)\n'], ...
          f_peak, f_target, abs(f_peak - f_target)/df, mat2str(f_band));
end

ntot = ntot + 1;
if peak_ratio >= 3
  npass = npass + 1;
  fprintf('[CHECK] 特征频率处突出度 %.2f 倍 >= 3 PASS（周期性冲击成立）\n', peak_ratio);
else
  fprintf(['[CHECK] 特征频率处突出度只有 %.2f 倍 < 3 FAIL  ' ...
           '(背景太吵或没有周期性：换更窄的带通、加长采样，' ...
           '或确认这段数据里真的有故障特征)\n'], peak_ratio);
end

ntot = ntot + 1;
if f_band(2) >= 3 * f_target || f_target <= 0
  npass = npass + 1;
  fprintf('[CHECK] 带通上限 %.4g Hz 覆盖 3 倍特征频率 PASS（冲击能量进得来）\n', f_band(2));
else
  fprintf(['[CHECK] 带通上限 %.4g Hz 低于 3 倍特征频率 %.4g Hz FAIL  ' ...
           '(冲击的边带被切掉了：把上限提到 %.4g Hz 以上)\n'], ...
          f_band(2), 3 * f_target, 3 * f_target);
end

fprintf('[CHECK] %d/%d PASS\n', npass, ntot);

% ---- 机器可读段（键名规范 kv-v1）----
fprintf('[KV] f_peak=%.6g\n', f_peak);
fprintf('[KV] f_target=%.6g\n', f_target);
fprintf('[KV] peak_ratio=%.6g\n', peak_ratio);
fprintf('[KV] n_harm=%d\n', n_harm);
fprintf('[KV] df_hz=%.6g\n', df);
