% demo_sim_hybrid.m
% 用途: 连续 ODE 块 + 静态环节装进同一个混合仿真，含输出反馈（代数环），并验证叠加原理
% 依赖: 无附加包；hybrid_stack / sim_fig / sim_export 走包内 scripts
% 产出: 终端打印末态/代数残差/叠加误差 + [CHECK] 自检 + [KV] 机器可读段 + sim_hybrid.png

addpath(fullfile(fileparts(mfilename('fullpath')), '..', 'scripts'));

%% ---- 1. YOUR DATA (edit only here) ----
A      = [-0.5 1.0; -2.0 -0.8];   % 主系统状态矩阵（2x2）
B      = [0 1; 1 0];              % 输入矩阵（2x2）
Kfb    = 0.3;                     % 输出反馈增益（>0 才有代数环要解）
u1_amp = 1.0;                     % 外源 1：常值
u2_amp = 0.8;                     % 外源 2：正弦
f_src  = 0.5;                     % 外源 2 频率 Hz
T_end  = 10;                      % 仿真时长 s
dt     = 0.01;                    % 基步长 s
%% ---- 2. DO NOT EDIT BELOW ----

% ---- 输入校验：说清哪里错、怎么改 ----
n = size(A, 1);
if size(A, 2) ~= n
  error('A 必须是方阵（状态维数 x 状态维数），现在是 %dx%d', size(A, 1), size(A, 2));
end
if any(size(B) ~= [n n])
  error('B 必须是 %dx%d，现在是 %dx%d', n, n, size(B, 1), size(B, 2));
end
if dt <= 0 || T_end <= 0 || T_end / dt < 10
  error('dt 与 T_end 要为正，且 T_end/dt >= 10，现在是 dt=%g, T_end=%g', dt, T_end);
end

% ---- 闭环稳定性（先算，避免跑出指数爆炸的图）----
Cmat = zeros(2, 3);                % 输入 2 行 x 输出 3 列（含静态块的 1 维输出）
Cmat(2, 1) = -Kfb;                 % y1 负反馈到 u2：这就是代数环
Acl = A + B * Cmat(:, 1:2);
ev = eig(Acl);
if max(real(ev)) >= 0
  error(['闭环 A+B*C 有特征值实部 >= 0（%s），系统不稳定：' ...
         '把 Kfb 调小，或检查 A 本身是否稳定'], mat2str(max(real(ev)), 4));
end

% ---- 建块（字段必须完全一致，所以用统一构造器）----
mk = @(name, tp, rate, f, g, h, x0, nout) struct('name', name, 'type', tp, ...
        'rate', rate, 'f', f, 'g', g, 'h', h, 'x0', x0, 'nout', nout);
b_plant = mk('plant', 'ode', 1, @(t, x, u) A * x + B * u, [], ...
             @(t, x, u) x, zeros(n, 1), n);
b_obs   = mk('obs', 'static', 1, [], [], @(t, x, u) 0.5 * u(1), [], 1);

sys.blocks = [b_plant, b_obs];
sys.C = Cmat;
sys.T = T_end;
sys.dt = dt;

% ---- 三种外源组合 ----
src_full = @(t) [u1_amp; u2_amp * sin(2*pi*f_src*t)];
src_1    = @(t) [u1_amp; 0];
src_2    = @(t) [0; u2_amp * sin(2*pi*f_src*t)];

sys.w = src_full;  R_full = hybrid_stack(sys);
sys.w = src_1;     R_1    = hybrid_stack(sys);
sys.w = src_2;     R_2    = hybrid_stack(sys);

% ---- 指标 ----
y_end = R_full.Y(:, end);
% 叠加原理：线性系统对输入的响应必须可加（对含反馈的闭环同样成立）
scale = max(1, max(abs(R_full.Y(:))));
err_super = max(abs(R_full.Y(:) - (R_1.Y(:) + R_2.Y(:)))) / scale;

% 步长自检：外源在通信步内被零阶保持（ZOH 冻结），所以收敛是一阶而非四阶
% 口径用"相邻两档之差"：|dt - dt/2| 与 |dt/2 - dt/4| 的比，一阶应收敛到约 2
% （若都以 dt 为基准，两者都会停在 O(h) 上，比值恒为 0.67，看不出收敛）
scale = max(1, max(abs(R_full.Y(:))));
sys.dt = dt / 2;  sys.w = src_full;
R_half = hybrid_stack(sys);
Yh = R_half.Y(:, 1:2:end);                       % 对齐到 dt 的时间网格
err_dt = sqrt(mean((R_full.Y(:) - Yh(:)).^2)) / scale;

sys.dt = dt / 4;
R_quart = hybrid_stack(sys);
Yq = R_quart.Y(:, 1:4:end);
err_dt2 = sqrt(mean((Yh(:) - Yq(:)).^2)) / scale;

ratio_dt = err_dt / max(1e-16, err_dt2);

fprintf('系统: %d 个状态 + 1 个静态环节，闭环极点: ', n);
for i = 1:numel(ev)
  fprintf('%.4f%+.4fi  ', real(ev(i)), imag(ev(i)));
end
fprintf('\n');
fprintf('仿真: T = %.4g s，dt = %.4g s，共 %d 步\n', T_end, dt, numel(R_full.t) - 1);
fprintf('末态: ');
for j = 1:n
  fprintf('x%d = %.6g  ', j, y_end(j));
end
fprintf('| 观测量 = %.6g\n', y_end(n+1));
fprintf('代数环: 最大不动点残差 %.3e（tol = 1e-10），平均迭代 %.1f 次/步\n', ...
        R_full.resid, R_full.iters);
fprintf('叠加原理: max|y_full - (y1 + y2)| / 幅度 = %.3e\n', err_super);
fprintf('步长收敛: dt 与 dt/2 差 %.3e，dt/2 与 dt/4 差 %.3e，比值 %.2f（ZOH 一阶应约 2）\n', ...
        err_dt, err_dt2, ratio_dt);

% ---- 出图 ----
h1 = sim_fig();
plot(R_full.t, R_full.Y(1, :), 'b-', 'linewidth', 1.4); hold on;
plot(R_full.t, R_full.Y(2, :), 'r-', 'linewidth', 1.4);
grid on; xlabel('Time (s)'); ylabel('State');
title('Hybrid Simulation: States with Output Feedback');
legend('x1', 'x2');
sim_export(h1, 'sim_hybrid_states.png');

h2 = sim_fig();
plot(R_full.t, R_full.Y(1, :) - (R_1.Y(1, :) + R_2.Y(1, :)), 'k-', 'linewidth', 1.2);
grid on; xlabel('Time (s)'); ylabel('Superposition Residual');
title('Superposition Check: y\_full - (y1 + y2)');
sim_export(h2, 'sim_hybrid_super.png');

% ---- 自检 ----
npass = 0; ntot = 0;

ntot = ntot + 1;
if R_full.resid < 1e-8
  npass = npass + 1;
  fprintf('[CHECK] 代数环残差 %.3e < 1e-8 PASS（不动点迭代收敛）\n', R_full.resid);
else
  fprintf(['[CHECK] 代数环残差 %.3e >= 1e-8 FAIL  ' ...
           '(环路增益过强或 Kfb 太大：先试把 Kfb 减半，' ...
           '或确认 A+B*C 还稳定)\n'], R_full.resid);
end

ntot = ntot + 1;
if err_super < 1e-9
  npass = npass + 1;
  fprintf('[CHECK] 叠加误差 %.3e < 1e-9 PASS（线性系统响应可加，耦合矩阵用对了）\n', err_super);
else
  fprintf(['[CHECK] 叠加误差 %.3e >= 1e-9 FAIL  ' ...
           '(两种可能：模型里有非线性/饱和环节，本就不该可加；' ...
           '或耦合矩阵 C 的列对应错了输出块——检查 C 的列数是否等于总输出维数 %d)\n'], ...
          err_super, size(Cmat, 2));
end

ntot = ntot + 1;
if ratio_dt >= 1.4 && ratio_dt <= 3.0
  npass = npass + 1;
  fprintf(['[CHECK] 步长减半误差比 %.2f 落在 [1.4, 3.0] PASS  ' ...
           '(符合一阶 ZOH 预期；要高阶精度就把时变激励写进 f 内部直接算)\n'], ratio_dt);
elseif ratio_dt > 3.0
  fprintf(['[CHECK] 步长减半误差比 %.2f > 3.0 FAIL  ' ...
           '(收敛比预期慢：先看残差是否收敛，再确认外源是否真的只经 C 进入)\n'], ratio_dt);
else
  fprintf(['[CHECK] 步长减半误差比 %.2f < 1.4 FAIL  ' ...
           '(误差没随步长下降：可能是舍入主导，也可能 dt 已经足够小、' ...
           '解本身对初值敏感)\n'], ratio_dt);
end

ntot = ntot + 1;
if all(isfinite(R_full.Y(:)))
  npass = npass + 1;
  fprintf('[CHECK] 全程无 Inf/NaN PASS（闭环数值稳定）\n');
else
  fprintf('[CHECK] 轨迹出现 Inf/NaN FAIL（闭环虽稳定但数值溢出，减小 dt 或 T_end）\n');
end

fprintf('[CHECK] %d/%d PASS\n', npass, ntot);

% ---- 机器可读段（键名规范 kv-v1）----
fprintf('[KV] err_super=%.6g\n', err_super);
fprintf('[KV] resid_max=%.6g\n', R_full.resid);
fprintf('[KV] err_dt=%.6g\n', err_dt);
fprintf('[KV] t_end=%.6g\n', R_full.t(end));
for j = 1:n
  fprintf('[KV] x_final_%d=%.6g\n', j, y_end(j));
end
