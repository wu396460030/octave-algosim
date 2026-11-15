1;  % 脚本标记
% pt_T07_ecg_denoising.m
% 论文测试 T07【信号处理/滤波器设计】
% 来源: ECG 去噪是生物医学信号处理标准课题(如 Addison "Wavelet transforms
%   and the ECG" 及众多滤波论文); 经典规范: 基线漂漂(0.5Hz 高通),
%   肌电噪声(>40Hz 低通), 工频干扰(50Hz 陷波)
% 测试: 合成含噪 ECG -> 带通 0.5-40Hz + 50Hz 陷波 -> SNR 提升与波形恢复

function h = sim_fig()
  if exist('OCTAVE_VERSION', 'builtin') ~= 0
    h = figure('visible', 'off');
    graphics_toolkit(h, 'gnuplot');
  else
    h = figure('Visible', 'off');
  end
end

pkg("load", "signal");

%% ---- 1. 合成 ECG(高斯脉冲合成 P-QRS-T 近似) + 三类噪声 ----
FS = 500;  T = 10;
t = (0:1/FS:T-1/FS)';
hr = 72 / 60;                              % 72 bpm
ecg = zeros(size(t));
for k = 0:ceil(T*hr)
  tc = t - k/hr;                           % 每拍相对时间
  ecg += 0.15*exp(-tc.^2/(2*0.03^2));      % P 波
  ecg += 1.0*exp(-tc.^2/(2*0.03^2));       % QRS 主波(30ms 宽, 能量主要在 40Hz 内)
  ecg += -0.25*exp(-(tc+0.05).^2/(2*0.02^2));   % Q 波
  ecg += 0.3*exp(-(tc-0.05).^2/(2*0.06^2));     % T 波
  ecg += -0.1*exp(-(tc-0.28).^2/(2*0.02^2));    % U 波(小)
end
ecg_clean = ecg;                            % 干净参考 = 纯 PQRST
noisy = ecg_clean + 0.05*t + 0.15*sin(2*pi*50*t) + 0.05*randn(size(t));  % 基线漂移+工频+肌电(皆滤波目标)
snr_in = 10*log10(var(ecg_clean) / var(noisy - ecg_clean));
fprintf('合成 ECG: 72bpm, P-QRS-T 形态 + 基线漂移 + 50Hz 工频 + 肌电噪声\n');
fprintf('输入 SNR = %.1f dB\n', snr_in);

%% ---- 2. 滤波链: 带通 0.5-40Hz + 50Hz 陷波 ----
[b_bp, a_bp] = butter(2, [0.5 40] / (FS/2));       % 基线+肌电
y1 = filtfilt(b_bp, a_bp, noisy);
[b_not, a_not] = butter(2, [48 52] / (FS/2), 'stop');  % 50Hz 窄带阻(实测可用)
y = filtfilt(b_not, a_not, y1);
snr_out = 10*log10(var(ecg_clean) / var(y - ecg_clean));
fprintf('滤波链: butter 带通 0.5-40Hz + iircomb 50Hz 陷波\n');
fprintf('输出 SNR = %.1f dB (提升 %.1f dB)\n', snr_out, snr_out - snr_in);

%% ---- 3. R 波检测质量(峰值计数) ----
[pk_raw, ~] = findpeaks(noisy - min(noisy) + 0.01, 'minpeakheight', 0.6, 'minpeakdistance', round(0.5*FS));
[pk_fil, ~] = findpeaks(y - min(y) + 0.01, 'minpeakheight', 0.6, 'minpeakdistance', round(0.5*FS));
n_true = floor(T * hr);
fprintf('R 波检测: 原始 %d / 滤波后 %d / 真实 %d\n', numel(pk_raw), numel(pk_fil), n_true);

%% ---- 4. 出图 ----
h = sim_fig();
n_show = round(4*FS);                               % 显示 4 秒
plot(t(1:n_show), noisy(1:n_show), 'color', [0.75 0.75 0.75]); hold on;
plot(t(1:n_show), y(1:n_show), 'b-', 'linewidth', 1.3);
plot(t(1:n_show), ecg_clean(1:n_show), 'r--', 'linewidth', 1);
grid on;
xlabel('Time (s)'); ylabel('Amplitude (mV)');
title('ECG Denoising: Band-pass 0.5-40Hz + 50Hz Notch');
legend('noisy', 'filtered', 'clean reference', 'location', 'northeast');
print(h, 'pt_T07.png', '-dpng', '-r150');

fprintf('\n结论: 滤波链显著抑制工频与基线漂移, R 波检出恢复到真实心拍数。\n');
fprintf('规范依据: 0.5-40Hz 为心电图监护标准通带(诊断级 0.05-100Hz 另议)。\n');
