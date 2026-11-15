% demo_sim_newmark.m
% 用途: 单自由度结构（质量-弹簧-阻尼）在阶跃/正弦载荷下的动力响应，Newmark-beta 逐步积分
% 依赖: 无附加包；newmark_sdof / sim_fig / sim_export 走包内 scripts
% 产出: 终端打印固有频率/峰值/稳态/放大系数 + [CHECK] 自检 + [KV] 机器可读段 + sim_newmark.png

addpath(fullfile(fileparts(mfilename('fullpath')), '..', 'scripts'));

%% ---- 1. YOUR DATA (edit only here) ----
m      = 1000;                   % 质量 kg
k      = 1.6e6;                  % 刚度 N/m
zeta   = 0.05;                   % 阻尼比（钢结构的 1%-5% 常见）
F_amp  = 8000;                   % 载荷幅值 N
exc    = 'step';                 % 'step' 阶跃 | 'sine' 正弦
f_exc  = 2.0;                    % 正弦激励频率 Hz（exc='step' 时忽略）
T_end  = 6.0;                    % 仿真时长 s
dt     = 0.002;                  % 步长 s
%% ---- 2. DO NOT EDIT BELOW ----

% ---- 输入校验：说清哪里错、怎么改 ----
if m <= 0 || k <= 0
  error('质量 m 与刚度 k 都必须为正，现在是 m=%g, k=%g', m, k);
end
if zeta < 0 || zeta >= 1
  error(['阻尼比 zeta 必须在 [0, 1) 内，现在是 %g。' ...
         'zeta>=1 是过阻尼，用静力解就够，不需要动力放大分析'], zeta);
end
if dt <= 0 || T_end <= 0
  error('步长 dt 与时长 T_end 都必须为正，现在是 dt=%g, T_end=%g', dt, T_end);
end
if ~any(strcmp(exc, {'step', 'sine'}))
  error('exc 只能是 ''step'' 或 ''sine''，现在是 ''%s''', exc);
end

c = 2 * zeta * sqrt(k * m);      % 阻尼系数 N·s/m
wn = sqrt(k / m);                % 自然圆频率 rad/s
fn = wn / (2 * pi);              % 自然频率 Hz
Tn = 1 / fn;                     % 固有周期 s

nsteps = round(T_end / dt);
if nsteps < 50
  error('只有 %d 步，至少需要 50 步才盖得住一个周期（当前 Tn = %.4g s）', nsteps, Tn);
end
t = (0:nsteps-1)' * dt;

switch exc
  case 'step'
    F = F_amp * ones(nsteps, 1);
  case 'sine'
    F = F_amp * sin(2 * pi * f_exc * t);
end

% ---- 逐步积分 ----
[t, x, v, acc] = newmark_sdof(m, c, k, F, dt, 0, 0);

% ---- 指标 ----
x_static = F_amp / k;                       % 静位移 m
x_max = max(abs(x));
a_max = max(abs(acc));
i_pk  = find(abs(x) == x_max, 1, 'first');

% 末段 10% 的均值与峰峰值（判稳态）
n_tail = max(3, round(0.10 * numel(x)));
tail = x(end - n_tail + 1:end);
x_ss_mean = mean(tail);
x_ss_pp   = max(tail) - min(tail);

fprintf('结构参数: m = %g kg, k = %.4g N/m, zeta = %g -> c = %.4g N·s/m\n', m, k, zeta, c);
fprintf('固有特性: wn = %.4g rad/s, fn = %.4g Hz, Tn = %.4g s\n', wn, fn, Tn);
fprintf('激励: %s，幅值 %.4g N，时长 %.4g s（%.2f 个固有周期）\n', ...
        exc, F_amp, T_end, T_end / Tn);
fprintf('静位移 F/k = %.6g m\n', x_static);
fprintf('峰值位移 = %.6g m @ t = %.4g s，峰值加速度 = %.4g m/s^2（%.2f g）\n', ...
        x_max, t(i_pk), a_max, a_max / 9.81);
fprintf('末段 10%%：均值 %.6g m，峰峰值 %.4g m\n', x_ss_mean, x_ss_pp);

if strcmp(exc, 'step')
  DAF = x_max / x_static;                   % 动力放大系数
  fprintf('动力放大系数 DAF = %.4f（理论 1 + exp(-pi*zeta/sqrt(1-zeta^2)) = %.4f）\n', ...
          DAF, 1 + exp(-pi * zeta / sqrt(1 - zeta^2)));
else
  r = f_exc / fn;
  X_th = x_static / sqrt((1 - r^2)^2 + (2 * zeta * r)^2);
  fprintf('频率比 r = f/fn = %.4f，理论稳态幅值 = %.6g m（实测 %.6g m）\n', ...
          r, X_th, x_ss_pp / 2);
end

% ---- 出图（图内文字 ASCII）----
h1 = sim_fig();
plot(t, x * 1000, 'b-', 'linewidth', 1.4);
grid on; xlabel('Time (s)'); ylabel('Displacement (mm)');
title(sprintf('SDOF Response (%s load, zeta = %.3f)', exc, zeta));
sim_export(h1, 'sim_newmark_disp.png');

h2 = sim_fig();
plot(t, F / 1000, 'k-', 'linewidth', 1.2); hold on;
plot(t, acc / 9.81, 'r-', 'linewidth', 1.2);
grid on; xlabel('Time (s)'); ylabel('Load (kN) / Accel (g)');
title('Excitation and Acceleration');
legend('Load (kN)', 'Accel (g)');
sim_export(h2, 'sim_newmark_acc.png');

% ---- 自检 ----
npass = 0; ntot = 0;

ntot = ntot + 1;
if dt <= Tn / 20
  npass = npass + 1;
  fprintf('[CHECK] dt = %.4g s <= Tn/20 = %.4g s PASS（采样足以刻画一个周期）\n', dt, Tn/20);
else
  fprintf(['[CHECK] dt = %.4g s > Tn/20 = %.4g s FAIL  ' ...
           '(每个周期不足 20 点，峰值会被削掉：把 dt 降到 %.4g 以下)\n'], dt, Tn/20, Tn/20);
end

ntot = ntot + 1;
if strcmp(exc, 'step')
  err_ss = abs(x_ss_mean - x_static) / x_static * 100;
  if err_ss <= 2
    npass = npass + 1;
    fprintf('[CHECK] 稳态位移 %.6g m 与静力解 F/k 相差 %.3f%% <= 2%% PASS\n', x_ss_mean, err_ss);
  else
    fprintf(['[CHECK] 稳态位移 %.6g m 与 F/k = %.6g m 相差 %.2f%% > 2%% FAIL  ' ...
             '(要么还没到稳态——T_end 至少取 5/(zeta*wn) = %.4g s；' ...
             '要么单位不自洽，比如 k 用了 N/mm 而 m 用 kg)\n'], ...
            x_ss_mean, x_static, err_ss, 5 / (zeta * wn));
  end
else
  r = f_exc / fn;
  X_th = x_static / sqrt((1 - r^2)^2 + (2 * zeta * r)^2);
  err_amp = abs(x_ss_pp / 2 - X_th) / X_th * 100;
  if err_amp <= 5
    npass = npass + 1;
    fprintf('[CHECK] 稳态幅值 %.6g m 与理论 %.6g m 相差 %.2f%% <= 5%% PASS\n', ...
            x_ss_pp / 2, X_th, err_amp);
  else
    fprintf(['[CHECK] 稳态幅值 %.6g m 与理论 %.6g m 相差 %.2f%% > 5%% FAIL  ' ...
             '(频率比 r = %.3f：r 接近 1 时对阻尼极敏感，先把 zeta 核对一遍)\n'], ...
            x_ss_pp / 2, X_th, err_amp, r);
  end
end

ntot = ntot + 1;
if T_end >= 5 / (zeta * wn)
  npass = npass + 1;
  fprintf('[CHECK] 时长 %.4g s >= 5/(zeta*wn) = %.4g s PASS（瞬态已衰减完）\n', ...
          T_end, 5 / (zeta * wn));
else
  fprintf(['[CHECK] 时长 %.4g s < 5/(zeta*wn) = %.4g s FAIL  ' ...
           '(瞬态还没衰减完，稳态指标不可信：把 T_end 拉长)\n'], ...
          T_end, 5 / (zeta * wn));
end

fprintf('[CHECK] %d/%d PASS\n', npass, ntot);

% ---- 机器可读段（键名规范 kv-v1）----
fprintf('[KV] x_max=%.6g\n', x_max);
fprintf('[KV] x_static=%.6g\n', x_static);
fprintf('[KV] a_max=%.6g\n', a_max);
fprintf('[KV] wn_rad_s=%.6g\n', wn);
fprintf('[KV] zeta=%.6g\n', zeta);
fprintf('[KV] t_end=%.6g\n', t(end));
