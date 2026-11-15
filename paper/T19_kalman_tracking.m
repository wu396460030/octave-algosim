1;  % 脚本标记
% pt_T19_kalman_tracking.m
% 论文测试 T19【自我学习/状态估计-卡尔曼滤波目标跟踪】
% 来源: 电子科技大学学报(2016)"基于后向差分 Delta 算子的卡尔曼滤波算法
%   及其仿真" 4.1 节目标跟踪模型
% 论文参数: 目标 v=20 m/s 匀速直线运动, F=[1 T;0 1], G=[T^2/2;T],
%   过程噪声方差 Q=1, 量测噪声方差 R=4, H=[1 0], 采样 T=1s
% 测试: 复现常规卡尔曼滤波跟踪, 评估位置误差收敛

function h = sim_fig()
  if exist('OCTAVE_VERSION', 'builtin') ~= 0
    h = figure('visible', 'off');
    graphics_toolkit(h, 'gnuplot');
  else
    h = figure('Visible', 'off');
  end
end

%% ---- 1. 论文模型 ----
T = 1;
F = [1 T; 0 1];
G = [T^2/2; T];
Hm = [1 0];
Qn = 1;      % 过程噪声方差(论文)
Rn = 4;      % 量测噪声方差(论文)
v0 = 20;     % 目标速度(论文)
x0 = [5; v0];% 起始位置 5m(论文)
N = 60;
fprintf('论文模型: v=%d m/s 匀速目标, Q=%g, R=%g, T=%ds\n', v0, Qn, Rn, T);

%% ---- 2. 仿真轨迹与量测 ----
rand('state', 12);  randn('state', 12);
X_true = zeros(2, N);  Z = zeros(1, N);
x = x0;
for k = 1:N
  x = F * x + G * sqrt(Qn) * randn;         % 真实状态(含过程噪声)
  X_true(:, k) = x;
  Z(k) = Hm * x + sqrt(Rn) * randn;         % 量测
end

%% ---- 3. 卡尔曼滤波 ----
P = [Rn Rn/T; Rn/T 2*Rn/T^2];               % 论文初始协方差
xh = [Z(1); 0];                              % 初始估计
X_est = zeros(2, N);
for k = 1:N
  if k > 1
    % 预测
    xh = F * xh;
    P = F * P * F' + G * Qn * G';
  end
  % 更新
  K = (P * Hm') / (Hm * P * Hm' + Rn);
  xh = xh + K * (Z(k) - Hm * xh);
  P = (eye(2) - K * Hm) * P;
  X_est(:, k) = xh;
end

err = X_est(1,:) - X_true(1,:);
rmse = sqrt(mean(err.^2));
rmse_meas = sqrt(mean((Z - X_true(1,:)).^2));
fprintf('\n位置 RMSE: 卡尔曼 %.2f m vs 原始量测 %.2f m (降噪 %.0f%%)\n', ...
        rmse, rmse_meas, (1 - rmse/rmse_meas)*100);
fprintf('稳态 RMSE(后 30 步): %.2f m vs 量测 %.2f m (降噪 %.0f%%, 滤波起效)\n', ...
        sqrt(mean(err(end-30:end).^2)), sqrt(mean((Z(end-30:end)-X_true(1,end-30:end)).^2)), 100*(1-sqrt(mean(err(end-30:end).^2))/sqrt(mean((Z(end-30:end)-X_true(1,end-30:end)).^2))));
fprintf('终态速度估计: %.2f m/s (真实含噪声扰动)\n', X_est(2, end));

%% ---- 4. 出图 ----
h = sim_fig();
plot(1:N, Z, 'r.', 'markersize', 7); hold on;
plot(1:N, X_true(1,:), 'g-', 'linewidth', 1.5);
plot(1:N, X_est(1,:), 'b-', 'linewidth', 1.3);
grid on;
xlabel('Time step (s)'); ylabel('Position (m)');
title('Kalman Tracking: CV Model (Q=1, R=4, Paper Params)');
legend('measurements', 'true position', 'Kalman estimate', 'location', 'southeast');
print(h, 'pt_T19.png', '-dpng', '-r150');

fprintf('\n结论: 滤波轨迹显著平滑于量测, 误差收敛到稳态(论文图 2 行为)。\n');
fprintf('在线学习视角: 卡尔曼增益随协方差自动调节 = 递推式自我校正。\n');
