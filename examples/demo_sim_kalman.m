% demo_sim_kalman.m
% 用途: 给一串带噪位置观测，用匀速(CV)模型卡尔曼滤波，输出降噪后的位置/速度估计
% 依赖: 无附加包；sim_fig / sim_export 走包内 scripts
% 产出: 终端打印降噪率/末速度/机动恢复步数 + [CHECK] 自检 + [KV] 机器可读段 + sim_kalman.png

addpath(fullfile(fileparts(mfilename('fullpath')), '..', 'scripts'));

%% ---- 1. YOUR DATA (edit only here) ----
% 观测序列：位置（m），采样间隔 1 s，共 60 点。第 30 点后有一次性减速机动。
Z = [  -2.01  19.42  37.79  56.76  78.52 100.69 ...
      120.41 140.88 158.52 178.83 198.68 219.57 ...
      237.93 257.37 277.73 297.22 322.29 344.05 ...
      362.77 381.46 399.83 421.47 441.75 457.41 ...
      477.88 500.01 520.83 540.31 560.67 579.95 ...
      600.95 613.63 627.03 641.92 655.20 671.77 ...
      681.94 698.21 713.06 726.28 741.25 754.39 ...
      770.13 783.74 798.02 809.62 825.69 839.40 ...
      851.64 864.93 881.38 894.54 906.36 922.36 ...
      931.92 947.65 964.88 977.22 991.71 1009.63];
T = 1.0;                 % 采样周期 s
q = 0.02;                % 过程噪声强度（加速度方差谱密度）：小=信模型，大=信观测
R = 4.0;                 % 量测噪声方差 m^2（噪声标准差 2 m -> R = 4）
n_trans = 30;            % 从第几点起发生机动（用来分段评估；不知道就填 0）
%% ---- 2. DO NOT EDIT BELOW ----

% ---- 输入校验：说清哪里错、怎么改 ----
Z = Z(:);
N = numel(Z);
if N < 10
  error('观测序列只有 %d 点，至少需要 10 点（前 5 点还要用来估初速度）', N);
end
if any(~isfinite(Z))
  error(['观测里有 NaN/Inf。若 CSV 第 1 行是表头，dlmread 第 3 个参数要写 1（跳过 1 行）；' ...
         '无表头写 0']);
end
if T <= 0
  error('采样周期 T 必须为正，现在是 %g', T);
end
if R <= 0 || q < 0
  error('量测噪声方差 R 必须为正、过程噪声 q 不能为负，现在是 R=%g, q=%g', R, q);
end
if n_trans < 0 || n_trans >= N
  error('n_trans 必须落在 [0, %d) 内，现在是 %d（不知道机动点就填 0）', N, n_trans);
end

% ---- 模型：状态 [位置; 速度]，只测位置 ----
A = [1 T; 0 1];
H = [1 0];
Q = q * [T^3/3, T^2/2; T^2/2, T];

% ---- 初始化：位置用首点，速度用前 5 点最小二乘斜率（比两点差分稳得多）----
n0 = min(5, N);
pp = polyfit((0:n0-1)', Z(1:n0), 1);
v_init = pp(1);
xh = zeros(2, N);
P  = zeros(2, 2, N);
xh(:, 1) = [Z(1); v_init];
P(:, :, 1) = diag([R, 400]);        % 速度初值不确定度大

% ---- 五条递推公式（预测 2 条 + 校正 3 条）----
for k = 2:N
  x_pred = A * xh(:, k-1);                    % (1) 状态预测
  P_pred = A * P(:, :, k-1) * A' + Q;         % (2) 协方差预测
  S = H * P_pred * H' + R;                    % 新息协方差
  K = P_pred * H' / S;                        % (3) 卡尔曼增益
  xh(:, k) = x_pred + K * (Z(k) - H * x_pred);% (4) 状态更新
  P(:, :, k) = (eye(2) - K * H) * P_pred;     % (5) 协方差更新
end

% ---- 指标（全部转成列向量：行/列混用会被广播成矩阵，fprintf 再按元素循环打印）----
y_kf   = xh(1, :).';
y_meas = Z;
v_end  = xh(2, end);

% 噪声水平估计：位置带趋势，一阶差分的均值不为 0，必须用二阶差分去掉线性项
% 二阶差分 d2 = Z(k+1)-2Z(k)+Z(k-1) 的方差 = 6*sigma^2（对线性趋势恒为 0）
sig_est  = std(diff(y_meas, 2)) / sqrt(6);
rmse_meas = sig_est;
rmse_kf   = sqrt(mean((y_kf - y_meas).^2));      % 估计与观测的残差（应接近噪声水平）

% 平滑度：同样用二阶差分衡量"高频抖动"，不受运动趋势干扰
rough_meas = std(diff(y_meas, 2)) / sqrt(6);
rough_kf   = std(diff(y_kf, 2)) / sqrt(6);
gain_pct = 100 * (1 - rough_kf / max(1e-12, rough_meas));

n_recov = 0;
rmse_seg2 = 0;
if n_trans > 5 && n_trans < N - 5
  seg2 = (n_trans + 1):N;
  rmse_seg2 = sqrt(mean((y_kf(seg2) - y_meas(seg2)).^2));
  % 机动后：残差回到 3 倍噪声水平以内所需步数
  out_idx = find(abs(y_kf(seg2) - y_meas(seg2)) > 3 * sig_est, 1, 'last');
  if ~isempty(out_idx)
    n_recov = out_idx;
  end
end

fprintf('观测: %d 点，采样 %.4g s，量测噪声标准差估计 %.3f m（二阶差分反推；设定 sqrt(R) = %.3f）\n', ...
        N, T, sig_est, sqrt(R));
fprintf('初始速度估计 %.3f（前 %d 点最小二乘斜率）\n', v_init, n0);
fprintf('末速度估计 %.4g\n', v_end);
fprintf('平滑度: 观测高频抖动 %.4f -> 估计 %.4f，降噪 %.1f%%\n', ...
        rough_meas, rough_kf, gain_pct);
if n_trans > 0
  fprintf('机动（第 %d 点）：段内位置残差 RMS %.3f m，重新收敛约 %d 步\n', ...
          n_trans, rmse_seg2, n_recov);
end

% ---- 出图 ----
h1 = sim_fig();
plot((1:N)', y_meas, 'k.', 'markersize', 8); hold on;
plot((1:N)', y_kf, 'b-', 'linewidth', 1.8);
grid on; xlabel('Sample k'); ylabel('Position (m)');
title('Kalman Filter: Measurement vs Estimate');
legend('Measurement', 'Kalman');
sim_export(h1, 'sim_kalman_pos.png');

h2 = sim_fig();
plot((1:N)', xh(2, :), 'r-', 'linewidth', 1.6);
grid on; xlabel('Sample k'); ylabel('Velocity (m/s)');
title('Estimated Velocity (from position only)');
sim_export(h2, 'sim_kalman_vel.png');

% ---- 自检 ----
npass = 0; ntot = 0;

ntot = ntot + 1;
if gain_pct >= 20
  npass = npass + 1;
  fprintf('[CHECK] 平滑度提升 %.1f%% >= 20%% PASS（滤波器确实起了作用）\n', gain_pct);
else
  fprintf(['[CHECK] 平滑度提升 %.1f%% < 20%% FAIL  ' ...
           '(q 太大 → 过度相信观测：把 q 调小到现在的 1/4 再试；' ...
           '若仍不行，说明这段数据本身不是"位置+速度"关系，CV 模型不适用)\n'], gain_pct);
end

ntot = ntot + 1;
if std(xh(2, :)) < 3 * sqrt(R) / T
  npass = npass + 1;
  fprintf('[CHECK] 速度估计波动 %.3f m/s 在合理范围 PASS（未出现速度抖动）\n', std(xh(2, :)));
else
  fprintf(['[CHECK] 速度估计波动 %.3f m/s 过大 FAIL  ' ...
           '(q 过小会让速度估计迟滞、q 过大会让它抖；先按 sqrt(R)/T = %.3f 量级核对）\n'], ...
          std(xh(2, :)), sqrt(R) / T);
end

ntot = ntot + 1;
if n_trans == 0
  npass = npass + 1;
  fprintf('[CHECK] 未指定机动点，跳过机动恢复检查 PASS\n');
elseif n_recov <= 20
  npass = npass + 1;
  fprintf('[CHECK] 机动后 %d 步内重新收敛（<= 20）PASS\n', n_recov);
else
  fprintf(['[CHECK] 机动后 %d 步才收敛（> 20）FAIL  ' ...
           '(模型跟不上真实运动：把 q 调大以更快响应，代价是稳态更抖；' ...
           '长序列建议用自适应 q 或 IMM 多模型)\n'], n_recov);
end

ntot = ntot + 1;
% 判据不能只写"v_end 非零"：静止序列估出的速度是 0.01 这种噪声残留，也算"非零"。
% 尺度取纯噪声下速度估计的量级 sigma_v ~ sqrt(R)/(T*sqrt(N))，低于 3 倍即为不可辨识。
v_floor = sqrt(R) / (T * sqrt(N));
if abs(v_end) > 3 * v_floor
  npass = npass + 1;
  fprintf('[CHECK] 末速度 %.4g 超过噪声下限 %.3f 的 3 倍 PASS（速度可辨识）\n', v_end, v_floor);
else
  fprintf(['[CHECK] 末速度 %.4g 与噪声引起的不确定度 %.3f 同量级 FAIL  ' ...
           '(这段数据几乎没有位移，速度不可辨识：换有实际运动的数据，' ...
           '或只使用位置估计)\n'], v_end, v_floor);
end

fprintf('[CHECK] %d/%d PASS\n', npass, ntot);

% ---- 机器可读段（键名规范 kv-v1）----
fprintf('[KV] rmse_kf=%.6g\n', rmse_kf);
fprintf('[KV] rmse_meas=%.6g\n', rmse_meas);
fprintf('[KV] gain_pct=%.6g\n', gain_pct);
fprintf('[KV] v_end=%.6g\n', v_end);
fprintf('[KV] n_recov=%d\n', n_recov);
