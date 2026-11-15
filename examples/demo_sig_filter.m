% demo_sig_filter.m
% 用途: 给一段含干扰的采样序列，设计 Butterworth 低通并零相位滤波，报告通带保真与阻带衰减
% 依赖: 无附加包；butter_design / filtfilt0 / sim_fig / sim_export 走包内 scripts
% 产出: 终端打印通带损失/阻带衰减/噪声压低 + [CHECK] 自检 + [KV] 机器可读段 + sig_filter.png

addpath(fullfile(fileparts(mfilename('fullpath')), '..', 'scripts'));

%% ---- 1. YOUR DATA (edit only here) ----
fs     = 200;              % 采样率 Hz
fc     = 20;               % 低通截止频率 Hz
f_pass = 8;                % 要保住的信号频率 Hz
f_stop = 40;               % 要压掉的干扰频率 Hz
order  = 4;                % 滤波器阶数（2-8 稳妥；再高数值会病态）
x = [-0.049 0.993 0.951 0.416 0.037 1.118 1.683 1.299 0.440 0.001 ...
      0.539 1.237 0.631 -0.395 -1.048 -0.644 -0.167 -0.319 -1.479 -1.776 ...
     -1.090 -0.063 -0.336 -0.841 -1.054 0.041 1.124 1.051 0.190 0.074 ...
      0.807 1.856 1.419 0.635 0.027 0.651 1.127 0.424 -0.693 -1.112 ...
     -0.516 0.017 -0.255 -1.425 -1.745 -0.825 -0.086 -0.241 -1.003 -0.891 ...
     -0.079 0.863 1.001 0.182 0.047 0.826 1.790 1.403 0.589 0.009 ...
      0.553 1.302 0.791 -0.610 -1.206 -0.624 -0.121 -0.311 -1.511 -1.855 ...
     -1.110 -0.075 -0.174 -0.907 -0.999 0.232 0.830 1.036 0.389 0.075 ...
      0.773 1.655 1.218 0.481 0.050 0.659 1.010 0.626 -0.523 -1.078 ...
     -0.512 0.120 -0.291 -1.313 -1.838 -0.847 -0.019 -0.264 -1.024 -0.984 ...
     -0.084 0.918 0.886 0.201 0.103 1.095 1.779 1.497 0.551 0.146 ...
      0.623 1.134 0.783 -0.624 -0.900 -0.590 0.064 -0.319 -1.374 -1.794 ...
     -0.831 -0.131 -0.181 -0.998 -1.071 -0.191 0.994 1.008 0.154 0.160 ...
      1.016 1.719 1.413 0.551 0.171 0.660 1.051 0.670 -0.674 -0.978 ...
     -0.423 0.034 -0.651 -1.394 -1.786 -0.922 -0.219 -0.235 -0.946 -1.133 ...
     -0.027 0.952 0.894 0.107 0.064 1.098 1.710 1.253 0.446 -0.110 ...
      0.561 1.034 0.570 -0.452 -1.191 -0.743 0.008 -0.339 -1.290 -1.757 ...
     -0.930 -0.007 -0.126 -0.839 -1.163 0.002 0.933 0.906 0.113 0.209 ...
      0.832 1.813 1.531 0.508 -0.182 0.480 1.194 0.469 -0.465 -1.027 ...
     -0.713 0.140 -0.559 -1.407 -1.914 -0.984 -0.191 -0.216 -0.961 -1.035];
%% ---- 2. DO NOT EDIT BELOW ----

% ---- 输入校验：说清哪里错、怎么改 ----
x = x(:);
N = numel(x);
if N < 20
  error('序列只有 %d 点，至少需要 20 点（滤波器有暂态，短序列滤完只剩边角料）', N);
end
if any(~isfinite(x))
  error(['序列含 NaN/Inf。若 CSV 第 1 行是表头，dlmread 第 3 个参数要写 1；无表头写 0']);
end
if fs <= 0
  error('采样率 fs 必须为正，现在是 %g', fs);
end
if fc <= 0 || fc >= fs / 2
  error('截止频率 %.4g Hz 必须落在 (0, %.4g) 内（Nyquist = fs/2）', fc, fs/2);
end
if f_pass >= fc
  error(['有用信号 %.4g Hz 已经高于截止 %.4g Hz，滤波会把它一起滤掉：' ...
         '把 fc 提到 %.4g Hz 以上'], f_pass, fc, 1.2 * f_pass);
end

% ---- 设计（Butterworth + 零相位）----
[b, a] = butter_design(order, fc, fs, 'low');
y = filtfilt0(b, a, x);

% ---- 频谱指标：取离目标频率最近的 bin ----
df = fs / N;
f = (0:N-1)' * df;
half = 1:floor(N/2);
X = abs(fft(x)) / N * 2;   Y = abs(fft(y)) / N * 2;
X = X(half);  Y = Y(half);  f = f(half);
i_p = find(abs(f - f_pass) < df / 2, 1);
i_s = find(abs(f - f_stop) < df / 2, 1);
if isempty(i_p) || isempty(i_s)
  error('频率分辨率 %.4g Hz 太粗，找不到 %.4g/%.4g Hz 对应的频点：把序列加长', df, f_pass, f_stop);
end

pass_db  = 20 * log10(max(1e-30, Y(i_p)) / max(1e-30, X(i_p)));
atten_db = 20 * log10(max(1e-30, X(i_s)) / max(1e-30, Y(i_s)));

% ---- 噪声压低：取 0.7*fs/2 以上的高频段（那里只有噪声）----
band_n = f > 0.7 * fs / 2;
noise_in  = sqrt(mean(X(band_n).^2));
noise_out = sqrt(mean(Y(band_n).^2));
snr_gain_db = 20 * log10(max(1e-30, noise_in) / max(1e-30, noise_out));

fprintf('序列: %d 点，采样率 %.4g Hz，分辨率 %.4g Hz\n', N, fs, df);
fprintf('滤波器: Butterworth %d 阶低通，截止 %.4g Hz，零相位（filtfilt 等效，幅频为 |H|^2）\n', ...
        order, fc);
fprintf('通带: %.4g Hz 幅值 %.4g -> %.4g（%+.2f dB）\n', f_pass, X(i_p), Y(i_p), pass_db);
fprintf('阻带: %.4g Hz 幅值 %.4g -> %.4g（衰减 %.2f dB）\n', f_stop, X(i_s), Y(i_s), atten_db);
fprintf('高频噪声: %.4g -> %.4g（压低 %.2f dB）\n', noise_in, noise_out, snr_gain_db);
fprintf('注意: 零相位滤波的幅频是单遍的平方，-3dB 点会前移到约 %.4g Hz\n', ...
        0.8 * fc);

% ---- 出图 ----
h1 = sim_fig();
Xd = 20 * log10(max(1e-12, X));  Yd = 20 * log10(max(1e-12, Y));
plot(f, Xd, 'k-', 'linewidth', 1.2); hold on;
plot(f, Yd, 'b-', 'linewidth', 1.4);
plot([fc fc], [-80 10], 'r--', 'linewidth', 1);
grid on; xlim([0, fs/2]); ylim([-80 10]);
xlabel('Frequency (Hz)'); ylabel('Magnitude (dB)');
title(sprintf('Before / After Low-pass (fc = %.4g Hz)', fc));
legend('Before', 'After', 'cutoff');
sim_export(h1, 'sig_filter_spec.png');

h2 = sim_fig();
tt = (0:N-1)' / fs;
plot(tt, x, 'k-', 'linewidth', 1.0); hold on;
plot(tt, y, 'b-', 'linewidth', 1.6);
grid on; xlabel('Time (s)'); ylabel('Amplitude');
title('Waveform: Raw vs Filtered');
legend('Raw', 'Filtered');
sim_export(h2, 'sig_filter_wave.png');

% ---- 自检 ----
npass = 0; ntot = 0;

ntot = ntot + 1;
if fc >= 1.5 * f_pass
  npass = npass + 1;
  fprintf('[CHECK] 截止 %.4g Hz >= 1.5 倍信号频率 %.4g Hz PASS（过渡带不切有用信号）\n', fc, f_pass);
else
  fprintf(['[CHECK] 截止 %.4g Hz < 1.5 倍信号频率 %.4g Hz FAIL  ' ...
           '(过渡带压在信号上：把 fc 提到 %.4g Hz 以上，否则有用成分会被削掉)\n'], ...
          fc, f_pass, 1.5 * f_pass);
end

ntot = ntot + 1;
if abs(pass_db) <= 1
  npass = npass + 1;
  fprintf('[CHECK] 通带损失 %.2f dB（绝对值 <= 1）PASS\n', pass_db);
else
  fprintf(['[CHECK] 通带损失 %.2f dB 超过 1 dB FAIL  ' ...
           '(信号频率离截止太近：把 fc 抬到信号的 2 倍以上，或降低阶数换取平缓滚降)\n'], ...
          pass_db);
end

ntot = ntot + 1;
if atten_db >= 20
  npass = npass + 1;
  fprintf('[CHECK] 阻带衰减 %.2f dB >= 20 PASS（干扰被压掉一个数量级以上）\n', atten_db);
else
  fprintf(['[CHECK] 阻带衰减 %.2f dB < 20 FAIL  ' ...
           '(单遍 %d 阶不够：阶数翻倍到 %d，或把 fc 往信号侧挪一点)\n'], ...
          atten_db, order, 2 * order);
end

ntot = ntot + 1;
if noise_out < noise_in
  npass = npass + 1;
  fprintf('[CHECK] 高频噪声 %.4g -> %.4g（确实被压低）PASS\n', noise_in, noise_out);
else
  fprintf(['[CHECK] 高频噪声没降（%.4g -> %.4g）FAIL  ' ...
           '(滤波没起作用：确认 b/a 系数与信号用的是同一个 fs)\n'], noise_in, noise_out);
end

fprintf('[CHECK] %d/%d PASS\n', npass, ntot);

% ---- 机器可读段（键名规范 kv-v1）----
fprintf('[KV] pass_db=%.6g\n', pass_db);
fprintf('[KV] atten_db=%.6g\n', atten_db);
fprintf('[KV] snr_gain_db=%.6g\n', snr_gain_db);
fprintf('[KV] f_c=%.6g\n', fc);
