% demo_ctrl_bode.m
% 用途: 给开环传递函数（分子/分母系数），算幅频/相频，报相位裕度、增益裕度与穿越频率
% 依赖: 无附加包 —— 复数多项式直接用 polyval 求值，不需要 control 包
% 产出: 终端打印频域指标 + [CHECK] 自检 + [KV] 机器可读段 + ctrl_bode.png

addpath(fullfile(fileparts(mfilename('fullpath')), '..', 'scripts'));

%% ---- 1. YOUR DATA (edit only here) ----
% 开环 L(s) = num/den，按 s 降幂写系数。示例: L(s) = 2 / (s^3 + 3s^2 + 2s)
num = [2];
den = [1 3 2 0];
w_lo = 1e-2;                        % 频率扫描下界（rad/s）
w_hi = 1e2;                         % 上界
%% ---- 2. DO NOT EDIT BELOW ----

% ---- 输入校验 ----
if isempty(den) || all(den == 0)
  error('den 全为 0，不是合法分母');
end
if numel(den) < 2
  error('den 至少要两个系数（系统阶数 >= 1）');
end
if w_lo <= 0 || w_hi <= w_lo
  error('频率范围不合法（%.4g ~ %.4g）：要求 0 < w_lo < w_hi', w_lo, w_hi);
end
if abs(den(1)) < 1e-12
  error('den 首项为 0：请先去掉分子的公共 s 幂次，或把 den 写成 [1 ...] 形式');
end

num = num(:).';
den = den(:).';

% ---- 频率响应：直接复平面求值，不需要 control 包 ----
w = logspace(log10(w_lo), log10(w_hi), 2000);
H = polyval(num, 1i * w) ./ polyval(den, 1i * w);
mag_db = 20 * log10(abs(H));
ph_deg = unwrap(angle(H)) * 180 / pi;

% 相位随频率单调下降才可解，非单调时穿越点可能不止一个
[dph, iph] = max(diff(ph_deg));
if dph > 0
  fprintf('注意: 相位在 w = %.4g rad/s 附近回升（非最小相位或有右半平面零点），穿越点需人工复核\n', w(iph));
end

% ---- 增益裕度：相位穿越 -180 处，|L| 的分贝值取负 ----
i180 = find(ph_deg(1:end-1) >= -180 & ph_deg(2:end) < -180, 1, 'first');
if isempty(i180)
  gm_db = Inf;  w180 = NaN;
else
  gm_db = -mag_db(i180);
  w180 = w(i180);
end

% ---- 相位裕度：|L| 穿越 0 dB 处，180 + 相位 ----
i0 = find(mag_db(1:end-1) >= 0 & mag_db(2:end) < 0, 1, 'first');
if isempty(i0)
  pm_deg = Inf;  wc = NaN;
else
  pm_deg = 180 + ph_deg(i0);
  wc = w(i0);
end

fprintf('开环 L(s) = %s / %s\n', mat2str(num, 6), mat2str(den, 6));
fprintf('频率扫描 %.4g ~ %.4g rad/s，%d 点\n', w_lo, w_hi, numel(w));
fprintf('增益裕度 GM = %.4g dB @ %.4g rad/s\n', gm_db, w180);
fprintf('相位裕度 PM = %.4g deg @ %.4g rad/s\n', pm_deg, wc);

% ---- 出图：两个子图，幅频与相频 ----
h = sim_fig();
subplot(2, 1, 1);
semilogx(w, mag_db, 'b-', 'linewidth', 1.5); hold on;
semilogx(w, zeros(size(w)), 'k--', 'linewidth', 1);
if isfinite(wc)
  semilogx(wc, 0, 'ro', 'markersize', 7);
end
grid on; ylabel('Magnitude (dB)');
title('Open-loop Bode Diagram');
subplot(2, 1, 2);
semilogx(w, ph_deg, 'r-', 'linewidth', 1.5); hold on;
semilogx(w, -180 * ones(size(w)), 'k--', 'linewidth', 1);
if isfinite(w180)
  semilogx(w180, -180, 'go', 'markersize', 7);
end
grid on; xlabel('Frequency (rad/s)'); ylabel('Phase (deg)');
sim_export(h, 'ctrl_bode.png');

% ---- 自检 ----
npass = 0; ntot = 0;

ntot = ntot + 1;
if isfinite(wc)
  npass = npass + 1;
  fprintf('[CHECK] 找到 0 dB 穿越点 wc = %.4g rad/s PASS\n', wc);
else
  fprintf(['[CHECK] 扫描范围内 |L| 未穿越 0 dB FAIL  (环路增益过大或过小: ' ...
           '调整开环增益, 或把频率范围放宽到 %.1e ~ %.1e)\n'], w_lo, w_hi);
end

ntot = ntot + 1;
if pm_deg > 0 && isfinite(pm_deg)
  npass = npass + 1;
  fprintf('[CHECK] PM = %.4g deg > 0 PASS  (闭环在此增益下稳定)\n', pm_deg);
elseif isinf(pm_deg)
  fprintf('[CHECK] PM = Inf (无 0 dB 穿越, 全频段环路增益 < 1) FAIL  无法判定稳定裕度\n');
else
  fprintf('[CHECK] PM = %.4g deg <= 0 FAIL  (闭环不稳定: 降低开环增益或加相位超前校正)\n', pm_deg);
end

ntot = ntot + 1;
if ~isfinite(w180)
  npass = npass + 1;
  fprintf('[CHECK] 相位未穿越 -180 deg, 增益裕度无穷大 PASS  (一阶/二阶系统无有限 GM)\n');
elseif gm_db > 0
  npass = npass + 1;
  fprintf('[CHECK] GM = %.4g dB > 0 PASS  (增益可再放大 %.2f 倍才失稳)\n', gm_db, 10^(gm_db/20));
else
  fprintf('[CHECK] GM = %.4g dB <= 0 FAIL  (增益已超过临界值 %.4g 倍)\n', gm_db, 10^(-gm_db/20));
end

fprintf('[CHECK] %d/%d PASS\n', npass, ntot);

% ---- 机器可读段（键名规范 kv-v1）----
fprintf('[KV] pm_deg=%.6g\n', pm_deg);
fprintf('[KV] gm_db=%.6g\n', gm_db);
fprintf('[KV] wc_rad_s=%.6g\n', wc);
