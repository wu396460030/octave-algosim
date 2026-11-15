% demo_ctrl_pid_tune.m
% 用途: 给被控对象 G(s) 与一组 P/PI/PID 增益，算闭环阶跃响应，对比超调/调节时间/稳态误差
% 依赖: 无附加包 —— 只走包内 tf_step（多项式卷积 + RK4），不需要 control 包
% 产出: 终端打印三控制器对比表 + [CHECK] 自检 + [KV] 机器可读段 + ctrl_pid_tune.png

addpath(fullfile(fileparts(mfilename('fullpath')), '..', 'scripts'));

%% ---- 1. YOUR DATA (edit only here) ----
% 被控对象 G(s) = g_num/g_den（s 降幂）。示例: 1/(s^3+6s^2+11s+6)，极点 -1,-2,-3
g_num = [1];
g_den = [1 6 11 6];

% 三种控制律的增益（写成 PID 标准型 C(s) = Kd*s + Kp + Ki/s）
kp = [2,   2,   10];                % 第 1 列 P，第 2 列 PI，第 3 列 PID
ki = [0,   1.5, 8];
kd = [0,   0,   4];
t_end = 25;                         % 仿真时长（秒）：要够长，否则"还没收敛"会被误算成稳态误差
%% ---- 2. DO NOT EDIT BELOW ----

% ---- 输入校验 ----
if numel(g_den) < 2 || all(g_den == 0)
  error('g_den 至少要两个系数（系统阶数 >= 1）');
end
if numel(kp) ~= 3 || numel(ki) ~= 3 || numel(kd) ~= 3
  error('kp / ki / kd 必须各含 3 个数（依次对应 P、PI、PID）');
end
if any(kp < 0) || any(ki < 0) || any(kd < 0)
  error('增益出现负值：正反馈不在本例范围，请检查符号');
end
if t_end <= 0
  error('t_end 必须为正');
end

names = {'P', 'PI', 'PID'};
colors = {'r-', 'g-', 'b-'};
n_t = 5000;
t = linspace(0, t_end, n_t);

fprintf('被控对象 G(s) = %s / %s，直流增益 %.6g\n', ...
        mat2str(g_num, 6), mat2str(g_den, 6), g_num(end) / g_den(end));
fprintf('%-6s %8s %8s %8s %10s %10s %12s %10s\n', ...
        '控制器', 'Kp', 'Ki', 'Kd', '超调%', '调节时间s', '上升时间s', '稳态误差%');

res = zeros(3, 5);                  % [超调, 调节时间, 上升时间, 稳态误差, 稳态值]
h = sim_fig(); hold on;

for k = 1:3
  % C(s) = Kd*s + Kp + Ki/s  ->  num = [Kd Kp Ki], den = [1 0]
  c_num = [kd(k) kp(k) ki(k)];
  c_den = [1 0];
  c_num = c_num(find(abs(c_num) > 0 | (1:numel(c_num)) == numel(c_num), 1, 'first'):end);

  % 闭环 T = CG/(1+CG)：分子取 CG 分子，分母 = CG 分母 + CG 分子
  cg_num = conv(c_num, g_num);
  cg_den = conv(c_den, g_den);
  L = max(numel(cg_num), numel(cg_den));
  cg_num = [zeros(1, L - numel(cg_num)), cg_num];
  cg_den = [zeros(1, L - numel(cg_den)), cg_den];
  cl_num = cg_num;
  cl_den = cg_den + cg_num;

  [~, y] = tf_step(cl_num, cl_den, t_end, n_t);

  % 稳态值取末 10% 段均值，不用末点（末点可能还在爬）
  i_tail = max(1, round(0.90 * n_t));
  yss = mean(y(i_tail:end));

  os = (max(y) - yss) / abs(yss) * 100;
  band = abs(yss) * 0.02;
  idx_out = find(abs(y - yss) > band, 1, 'last');
  if isempty(idx_out)
    ts = 0;
  elseif idx_out >= n_t - 1
    ts = NaN;
  else
    ts = t(idx_out + 1);
  end
  i10 = find(y >= 0.1 * yss, 1, 'first');
  i90 = find(y >= 0.9 * yss, 1, 'first');
  if isempty(i10) || isempty(i90)
    tr = NaN;
  else
    tr = t(i90) - t(i10);
  end
  ess = abs(1 - yss) * 100;
  res(k, :) = [os, ts, tr, ess, yss];

  if isnan(ts)
    ts_str = '未收敛';
  else
    ts_str = sprintf('%.3f', ts);
  end
  fprintf('%-6s %8.4g %8.4g %8.4g %10.3f %10s %12.3f %10.3f\n', ...
          names{k}, kp(k), ki(k), kd(k), os, ts_str, tr, ess);

  plot(t, y, colors{k}, 'linewidth', 1.5);
  % 曲线标注：图内只用 ASCII；legend 在 headless gnuplot 下会被丢弃
  ip = round(0.2 * n_t);
  y_off = [-0.10, 0.06, 0.10];
  text(t(ip), y(ip) + y_off(k), names{k}, 'fontsize', 10);
end

plot(t, ones(size(t)), 'k--', 'linewidth', 1);
grid on;
xlabel('Time (s)'); ylabel('Amplitude');
title('Closed-loop Step Response: P vs PI vs PID');
sim_export(h, 'ctrl_pid_tune.png');

% ---- 自检 ----
npass = 0; ntot = 0;

ntot = ntot + 1;
if any(isnan(res(:, 2)))
  fprintf('[CHECK] 至少一档未收敛 FAIL  (%.1f s 内没进 2%% 误差带: 加大 t_end, 或降低积分增益)\n', t_end);
else
  npass = npass + 1;
  fprintf('[CHECK] 三档均在 %.1f s 内收敛 PASS\n', t_end);
end

ntot = ntot + 1;
if res(1, 4) > 0.5
  npass = npass + 1;
  fprintf('[CHECK] P 稳态误差 %.3f%% > 0.5%% PASS  (有限增益消不掉余差, 符合预期)\n', res(1, 4));
else
  fprintf(['[CHECK] P 稳态误差 %.3f%% <= 0.5%% FAIL  (与"比例控制必有差"矛盾: ' ...
           '核对对象是否自带积分环节, 或稳态值取法是否过早)\n'], res(1, 4));
end

ntot = ntot + 1;
if max(res(2:3, 4)) < 0.5
  npass = npass + 1;
  fprintf('[CHECK] PI/PID 稳态误差 %.4g%% / %.4g%% < 0.5%% PASS  (积分作用消除余差)\n', ...
          res(2, 4), res(3, 4));
else
  fprintf('[CHECK] PI/PID 稳态误差 %.4g%% / %.4g%% >= 0.5%% FAIL  (积分增益不足, 或仿真时长不够)\n', ...
          res(2, 4), res(3, 4));
end

ntot = ntot + 1;
if res(3, 2) < res(2, 2)
  npass = npass + 1;
  fprintf('[CHECK] PID 调节时间 %.3f s < PI %.3f s PASS  (微分项加快响应)\n', res(3, 2), res(2, 2));
else
  fprintf(['[CHECK] PID 调节时间 %.3f s >= PI %.3f s FAIL  (微分没起作用: ' ...
           '检查 Kd 是否相对 Kp 太小, 或对象噪声被放大)\n'], res(3, 2), res(2, 2));
end

fprintf('[CHECK] %d/%d PASS\n', npass, ntot);
fprintf('口径: 调节时间取 2%% 误差带, 上升时间取 10%%->90%%, 稳态值取末 10%% 段均值\n');

% ---- 机器可读段（键名规范 kv-v1）----
fprintf('[KV] kp_p=%.6g\n', kp(1));
fprintf('[KV] kp_pi=%.6g\n', kp(2));
fprintf('[KV] ki_pi=%.6g\n', ki(2));
fprintf('[KV] kp_pid=%.6g\n', kp(3));
fprintf('[KV] ki_pid=%.6g\n', ki(3));
fprintf('[KV] kd_pid=%.6g\n', kd(3));
fprintf('[KV] overshoot_p=%.6g\n', res(1, 1));
fprintf('[KV] overshoot_pi=%.6g\n', res(2, 1));
fprintf('[KV] overshoot_pid=%.6g\n', res(3, 1));
fprintf('[KV] ts_p=%.6g\n', res(1, 2));
fprintf('[KV] ts_pi=%.6g\n', res(2, 2));
fprintf('[KV] ts_pid=%.6g\n', res(3, 2));
fprintf('[KV] ess_p=%.6g\n', res(1, 4));
fprintf('[KV] ess_pi=%.6g\n', res(2, 4));
fprintf('[KV] ess_pid=%.6g\n', res(3, 4));
