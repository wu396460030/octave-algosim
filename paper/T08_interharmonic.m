1;  % 脚本标记
% pt_T08_interharmonic.m
% 论文测试 T08【电气工程/FFT 频谱分析】
% 来源: 间谐波(interharmonic)检测是电能质量分析标准课题
%   (IEEE 519 / GB/T 14549 相关文献; 间谐波 25.3Hz 之类非整数倍频率
%   是变频器/电弧炉负荷的典型特征)
% 测试: 含基波+谐波+间谐波的电流信号, FFT 检测全部成分与 THD

function h = sim_fig()
  if exist('OCTAVE_VERSION', 'builtin') ~= 0
    h = figure('visible', 'off');
    graphics_toolkit(h, 'gnuplot');
  else
    h = figure('Visible', 'off');
  end
end

pkg("load", "signal");   % hann/findpeaks 所在包

%% ---- 1. 信号: 50Hz 基波 + 5/7 次谐波 + 25.3Hz 间谐波 ----
f0 = 50;
fs = 64 * f0;                    % 3200Hz
T  = 0.8;                        % 40 个工频周期(整周期, 基波无泄漏)
t  = (0:1/fs:T-1/fs)';
rand('state', 5);  randn('state', 5);
x = 1.00*sin(2*pi*f0*t) ...
  + 0.18*sin(2*pi*5*f0*t) ...
  + 0.12*sin(2*pi*7*f0*t) ...
  + 0.08*sin(2*pi*25.3*t) ...    % 间谐波(非整数倍)
  + 0.01*randn(size(t));
fprintf('信号成分: 50Hz 基波 + 250/350Hz 谐波 + 25.3Hz 间谐波\n');
fprintf('间谐波 25.3Hz 为变频负荷典型特征(非工频整数倍)\n');

%% ---- 2. FFT 检测 ----
N = length(x);
X = abs(fft(x .* hann(N))) / N * 2;    % 加窗压泄漏
f = (0:N-1) * fs / N;
half = 1:floor(N/2);
X = X(half);  f = f(half);

% findpeaks 定位
[pks, locs] = findpeaks(X, 'minpeakheight', 0.03);
fprintf('\n---- FFT 检测结果(真实成分: 25.3/50/250/350 Hz) ----\n');
fprintf('%-12s %-12s\n', '检测频率Hz', '幅值');
for k = 1:numel(locs)
  fprintf('%-12.1f %-12.3f\n', f(locs(k)), pks(k));
end

% THD(只算谐波, 排除间谐波)
i_f0 = find(abs(f - f0) < 0.5);
A1 = X(i_f0);
thd = sqrt(X(find(abs(f-250)<0.5))^2 + X(find(abs(f-350)<0.5))^2) / A1 * 100;
fprintf('\nTHD(5,7 次) = %.1f%%  (不含间谐波, 依据标准定义)\n', thd);

%% ---- 3. 出图 ----
h = sim_fig();
plot(f, X, 'b-'); grid on; hold on;
line([25.3 25.3], [0 max(X)*0.9], 'color', 'r', 'linestyle', '--');
xlim([0 400]);
xlabel('Frequency (Hz)'); ylabel('Amplitude');
title('Interharmonic Detection: 25.3Hz Component (dashed)');
legend('spectrum', 'interharmonic 25.3Hz', 'location', 'northeast');
print(h, 'pt_T08.png', '-dpng', '-r150');

fprintf('\n结论: 25.3Hz 间谐波被清晰分离, 谐波/间谐波同时检测。\n');
fprintf('工程意义: 间谐波会造成闪变, 治理需定位其来源(变频器/电弧炉)。\n');
