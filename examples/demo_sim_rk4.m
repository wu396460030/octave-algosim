% demo_sim_rk4.m
% 用途: 给一个一阶常微分方程组（用户只改 f 一行），四阶 RK4 定步长积分，并实测收敛阶
% 依赖: 无附加包；rk4_integrate / sim_fig / sim_export 走包内 scripts
% 产出: 终端打印末态 + 相对误差 + 实测收敛阶 + [CHECK] 自检 + [KV] 机器可读段 + sim_rk4.png

addpath(fullfile(fileparts(mfilename('fullpath')), '..', 'scripts'));

%% ---- 1. YOUR DATA (edit only here) ----
% 默认例子：带阻尼谐振子 x'' = -w^2 x - 2*zeta*w x'，有解析解可对账
w     = 2.0;                        % 自然频率 rad/s
zeta  = 0.1;                        % 阻尼比（0 = 无阻尼，能量应守恒）
wd    = w * sqrt(1 - zeta^2);        % 阻尼振荡频率
f     = @(t, x) [x(2); -w^2 * x(1) - 2 * zeta * w * x(2)];   % 换成你的方程
x0    = [1.0; 0.0];                 % 初值（列向量，维数 = 方程个数）
tspan = [0 10];                     % 积分区间 [起 止]，单位 s
nsteps = 1000;                      % 步数（步长 = (t2-t1)/nsteps）
x_exact = @(t) exp(-zeta*w*t) .* (x0(1)*cos(wd*t) + ...
          (x0(2) + zeta*w*x0(1))/wd * sin(wd*t));   % 没有解析解就写 []
%% ---- 2. DO NOT EDIT BELOW ----

% ---- 输入校验：说清哪里错、怎么改 ----
if numel(x0) < 1
  error('初值 x0 是空的：至少给 1 个分量');
end
if numel(tspan) ~= 2 || tspan(2) <= tspan(1)
  error('tspan 必须是 [起 止] 且 止 > 起，现在是 %s', mat2str(tspan));
end
if nsteps < 10 || nsteps ~= round(nsteps)
  error('nsteps 必须是 >= 10 的整数，现在是 %g（步数太少连一个周期都盖不住）', nsteps);
end
try
  dx0 = f(tspan(1), x0(:));
catch err
  error('f(t, x) 调用失败：%s\n  检查 f 的返回是否是列向量、x 是否按下标 x(1)/x(2) 使用', err.message);
end
if numel(dx0) ~= numel(x0)
  error(['f 返回 %d 个导数，但初值有 %d 个分量：二阶方程要先降阶成 ' ...
         'x'' = [x(2); ...] 这种一阶组'], numel(dx0), numel(x0));
end
if any(~isfinite(dx0))
  error('f 在初值处返回了 Inf/NaN：检查方程里是否有除零（如 1/x）或 sqrt(负数)');
end

% ---- 主积分 ----
[t, X] = rk4_integrate(f, tspan, x0, nsteps);
nvar = size(X, 1);
t_end = t(end);
x_end = X(:, end);

fprintf('方程: %d 个状态分量，%d 步 RK4，步长 h = %.4g s\n', nvar, nsteps, (tspan(2)-tspan(1))/nsteps);
fprintf('末态 t = %.4g s：', t_end);
for j = 1:nvar
  fprintf('x%d = %.8g  ', j, x_end(j));
end
fprintf('\n');

% ---- 收敛阶：步长逐次减半，看误差怎么掉 ----
% RK4 全局误差 O(h^4)：步长减半，误差应降到约 1/16
% 误差尺度用轨迹幅度归一（末态可能恰好接近 0，拿它当分母会把误差放大成假 FAIL）
scale = max(1, max(abs(X(1, :))));
nlist = [nsteps, 2*nsteps, 4*nsteps, 8*nsteps];
errs = zeros(size(nlist));
if isempty(x_exact)
  [~, Xref] = rk4_integrate(f, tspan, x0, 32*nsteps);
end
for i = 1:numel(nlist)
  [~, Xi] = rk4_integrate(f, tspan, x0, nlist(i));
  if isempty(x_exact)
    errs(i) = norm(Xi(:, end) - Xref(:, end)) / scale;   % 自收敛：对最细步长
  else
    xe = x_exact(t_end);
    xe = xe(:);
    if numel(xe) == 1
      errs(i) = abs(Xi(1, end) - xe) / scale;            % 解析解只给第 1 分量
    else
      errs(i) = norm(Xi(:, end) - xe) / scale;
    end
  end
end

p_est = NaN;
if all(errs(1:3) > 0) && all(isfinite(errs(1:3)))
  p_est = median(log2(errs(1:3) ./ errs(2:4)));
end
err_rel = errs(1);

if ~isempty(x_exact)
  fprintf('\n---- 收敛性（参照 = 解析解）----\n');
else
  fprintf('\n---- 收敛性（无解析解，参照 = %d 步的自解）----\n', 32*nsteps);
end
for i = 1:numel(nlist)
  fprintf('  nsteps = %5d  h = %.3e  相对误差 = %.4e\n', ...
          nlist(i), (tspan(2)-tspan(1))/nlist(i), errs(i));
end
fprintf('实测收敛阶 p = %.3f（RK4 理论 4.00）\n', p_est);

% ---- 出图（一 figure 一图：gnuplot headless 下 subplot 的标题会重叠）----
h1 = sim_fig();
plot(t, X(1, :), 'b-', 'linewidth', 1.5);
grid on; xlabel('Time (s)'); ylabel('x1');
title('State Trajectory (RK4)');
sim_export(h1, 'sim_rk4_traj.png');

if nvar >= 2
  h2 = sim_fig();
  plot(X(1, :), X(2, :), 'r-', 'linewidth', 1.2);
  grid on; xlabel('x1'); ylabel('x2');
  title('Phase Portrait');
  sim_export(h2, 'sim_rk4_phase.png');
end

% ---- 自检 ----
npass = 0; ntot = 0;

ntot = ntot + 1;
if abs(p_est - 4) <= 0.5
  npass = npass + 1;
  fprintf('[CHECK] 实测收敛阶 %.3f 落在 [3.5, 4.5] PASS（四阶格式正常工作）\n', p_est);
else
  fprintf(['[CHECK] 实测收敛阶 %.3f 偏离 4.00 FAIL  ' ...
           '(可能原因：方程在区间内不光滑/有间断，或解对初值极敏感；' ...
           '先看轨迹是否出现尖点或跳变)\n'], p_est);
end

ntot = ntot + 1;
if err_rel < 1e-6
  npass = npass + 1;
  fprintf('[CHECK] 相对误差 %.3e < 1e-6 PASS（当前步长足够）\n', err_rel);
else
  fprintf(['[CHECK] 相对误差 %.3e >= 1e-6 FAIL  ' ...
           '(把 nsteps 加大 2 倍，误差应降到约 1/16；若降不下去，方程本身有奇点)\n'], err_rel);
end

ntot = ntot + 1;
if all(isfinite(X(:)))
  npass = npass + 1;
  fprintf('[CHECK] 全程无 Inf/NaN PASS（未发散）\n');
else
  fprintf('[CHECK] 轨迹中出现 Inf/NaN FAIL（方程在区间内爆破解，缩短 tspan 或改模型）\n');
end

fprintf('[CHECK] %d/%d PASS\n', npass, ntot);

% ---- 机器可读段（键名规范 kv-v1）----
for j = 1:nvar
  fprintf('[KV] x_final_%d=%.6g\n', j, x_end(j));
end
fprintf('[KV] err_rel=%.6g\n', err_rel);
fprintf('[KV] p_est=%.6g\n', p_est);
fprintf('[KV] t_end=%.6g\n', t_end);
