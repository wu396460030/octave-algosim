%% kalman_demo.m —— 卡尔曼滤波状态估计（数字孪生在线同化最小示例）
%
% 场景: 匀速直线运动目标跟踪（constant velocity, CV 模型）
%       状态 x = [位置; 速度]，量测只有位置（含噪声）
%       用 5 条递推公式在线同化，输出降噪后的位置/速度估计
%
% 被 SKILL.md 路由表引用: 数字孪生仿真 / 状态估计
% 实测环境: GNU Octave 11.3.0（无图形界面 headless 出图）
%
% 运行: octave-cli kalman_demo.m

1;  % 脚本标记：防止整个文件被 Octave 识别为函数文件

%% ---- 1. 真实运动（CV 模型, T = 1s）----
T   = 1;        % 采样周期 s
N   = 100;      % 步数
v0  = 20;       % 真实速度 m/s
x0  = [0; v0];  % 初始状态 [位置; 速度]

A = [1 T; 0 1];              % 状态转移矩阵（匀速）
H = [1 0];                   % 观测矩阵（只测位置）
q = 0.1;                     % 过程噪声方差(小 -> 速度基本恒定, 便于教学)
r = 4;                       % 量测噪声方差
Q = q * [T^3/3, T^2/2; T^2/2, T];   % 连续白噪声加速度模型离散化
R = r;

randn('state', 7);  rand('state', 7);
x_true = zeros(2, N);
x_true(:,1) = x0;
for k = 2:N
  x_true(:,k) = A * x_true(:,k-1) + [T^2/2; T] * sqrt(q) * randn();
end

%% ---- 2. 带噪量测 ----
Z = H * x_true + sqrt(R) * randn(1, N);

%% ---- 3. 卡尔曼滤波（5 条公式：预测 2 条 + 校正 3 条）----
x_hat = zeros(2, N);
P     = zeros(2, 2, N);
x_hat(:,1) = [Z(1); 0];      % 初始化: 位置用量测, 速度未知置 0
P(:,:,1)   = diag([R, 100]); % 初始协方差（速度不确定度大）

for k = 2:N
  % --- 预测 ---
  x_pred = A * x_hat(:,k-1);                 % (1) 状态预测
  P_pred = A * P(:,:,k-1) * A' + Q;          % (2) 协方差预测
  % --- 校正 ---
  S = H * P_pred * H' + R;                   % 新息协方差
  K = P_pred * H' / S;                       % (3) 卡尔曼增益
  x_hat(:,k) = x_pred + K * (Z(k) - H * x_pred);  % (4) 状态更新
  P(:,:,k)   = (eye(2) - K * H) * P_pred;    % (5) 协方差更新
end

%% ---- 4. 精度评估 ----
err_pos_meas = Z - x_true(1,:);
err_pos_kf   = x_hat(1,:) - x_true(1,:);
rmse_meas = sqrt(mean(err_pos_meas.^2));
rmse_kf   = sqrt(mean(err_pos_kf.^2));

% 稳态段（后 30 步）—— 滤波收敛后的真实降噪能力
tail = (N-29):N;
rmse_ss_meas = sqrt(mean(err_pos_meas(tail).^2));
rmse_ss_kf   = sqrt(mean(err_pos_kf(tail).^2));
gain_ss = 100 * (1 - rmse_ss_kf / rmse_ss_meas);

fprintf('=== 匀速目标跟踪: 卡尔曼滤波 ===\n');
fprintf('真实速度 %.1f m/s | 过程噪声 q=%g | 量测噪声 R=%g (标准差 %.1f m)\n', ...
        v0, q, R, sqrt(R));
fprintf('\n位置 RMSE 对比:\n');
fprintf('  量测        全程 %.2f m | 稳态 %.2f m\n', rmse_meas, rmse_ss_meas);
fprintf('  卡尔曼估计  全程 %.2f m | 稳态 %.2f m\n', rmse_kf, rmse_ss_kf);
fprintf('  稳态降噪    %.0f%%(量测噪声被平滑掉的比例)\n', gain_ss);
err_vel_kf = x_hat(2,:) - x_true(2,:);
fprintf('\n速度估计:\n');
fprintf('  末步估计 %.2f m/s vs 真值 %.2f m/s (误差 %.2f%%)\n', ...
        x_hat(2,N), x_true(2,N), 100*abs(x_hat(2,N)-x_true(2,N))/abs(x_true(2,N)));
fprintf('  速度 RMSE 全程 %.2f m/s | 稳态 %.2f m/s\n', ...
        sqrt(mean(err_vel_kf.^2)), sqrt(mean(err_vel_kf(tail).^2)));
fprintf('\n解读: 速度由位置差分间接估计(量测只含位置), 故收敛慢于位置;\n');
fprintf('      稳态段 RMSE 显著小于量测 RMSE 即滤波器有效。\n');

%% ---- 5. 出图（图内文字一律 ASCII）----
h = sim_fig();
t = 1:N;
plot(t, x_true(1,:), 'k-', 'linewidth', 2); hold on;
plot(t, Z, 'o', 'markersize', 3, 'color', [0.6 0.6 0.9]);
plot(t, x_hat(1,:), 'r-', 'linewidth', 2);
grid on;
xlabel('Time step k'); ylabel('Position (m)');
title('Kalman: true(black) meas(dots) est(red)');
sim_export(h, 'kalman_position.png');

h2 = sim_fig();
plot(t, x_hat(2,:), 'b-', 'linewidth', 2); hold on;
plot(t, x_true(2,:), 'k--', 'linewidth', 1);
grid on;
xlabel('Time step k'); ylabel('Velocity (m/s)');
title('Velocity: est(blue) vs true(dashed)');
sim_export(h2, 'kalman_velocity.png');

%% ---- 6. 内联出图工具（自包含, 不依赖技能目录其他脚本）----
function h = sim_fig()
  if exist('OCTAVE_VERSION', 'builtin') ~= 0
    h = figure('visible', 'off');
    graphics_toolkit(h, 'gnuplot');   % headless 必须按句柄设置, 全局设置无效
  else
    h = figure('Visible', 'off');
  end
end

function sim_export(h, outfile)
  print(h, outfile, '-dpng', '-r150');
  fprintf('图已导出: %s (%d bytes)\n', outfile, stat(outfile).size);
end
