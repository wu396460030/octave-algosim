1;  % 脚本标记
% pt_T25_newmark_hybrid_stack.m
% 论文测试 T25【多模型叠加的混合仿真】
% 来源: Newmark, N.M. (1959) "A Method of Computation for Structural
%   Dynamics", J. Eng. Mech. Div. ASCE 85(EM3):67-94.
%   doi:10.1061/JMCEA3.0000098   公开链接: https://doi.org/10.1061/JMCEA3.0000098
%   (Newmark-beta 平均加速度法 + 结构动力学模态叠加是"多模型叠加"的
%    经典范式: 总响应 = 各阶模态子模型响应的线性叠加)
% 测试: 三层剪切楼房(无阻尼)受阶跃荷载:
%   (1) 混合引擎: 3 个模态 ODE 子模型块经耦合矩阵叠加成总响应
%       步进荷载为常量 -> ZOH 耦合无误差, 与解析解差应 < 1e-6
%   (2) Newmark 直接积分(beta=1/4) vs 模态叠加解析解, 周期伸长 O(dt^2)
%   (3) 叠加原理: 联合仿真 = 各单模态响应之和(机器精度)
%   (4) 多速率: 模态3 块以 2 倍速率推进, 结果仍一致

sd = fileparts(mfilename('fullpath'));
addpath(fullfile(sd, '..', 'scripts'));
pkg load statistics;

function h = sim_fig()
  if exist('OCTAVE_VERSION', 'builtin') ~= 0
    h = figure('visible', 'off');
    graphics_toolkit(h, 'gnuplot');
  else
    h = figure('Visible', 'off');
  end
end

function s = okstr(ok)
  if ok, s = 'PASS'; else, s = 'FAIL'; end
end

%% ---- 1. 结构: 三层剪切楼, M=I, K 三对角, 阶跃荷载 ----
M = eye(3);
K = 1000 * [2 -1 0; -1 2 -1; 0 -1 1];
F = [10; 10; 10];                     % t>0 阶跃
T = 3.0;  dt = 0.002;

% 广义特征问题: K phi = w2 M phi (M=I 时即 eig(K))
[Vm, W2] = eig(K);
[w2, si] = sort(diag(W2));
Vm = Vm(:, si);
w = sqrt(w2);
fprintf('T25 模态叠加混合仿真 | Newmark 1959, doi:10.1061/JMCEA3.0000098\n');
fprintf('结构: 3 层剪切楼, 自振频率 %s rad/s\n', sprintf('%.2f ', w));

% 模态叠加解析解(无阻尼阶跃): u(t) = sum_i phi_i * Gi/wi^2 * (1-cos wi t)
Gm = (Vm' * F) ./ diag(Vm' * M * Vm);   % 各模态参与系数
t = (0:round(T/dt))' * dt;
u_exact = zeros(3, numel(t));
for i = 1:3
  qi = Gm(i) / w2(i) * (1 - cos(w(i) * t));
  u_exact += Vm(:, i) * qi';          % 外积: 3x1 * 1xN
end

%% ---- 2. 混合引擎: 每阶模态一个 ODE 子模型块 + 静态叠加块 ----
mk = @(name,type,rate,f_,g,h_,x0,nout) struct('name',name,'type',type, ...
     'rate',rate,'f',f_,'g',g,'h',h_,'x0',x0,'nout',nout);
blocks = [];
for i = 1:3
  Gi = Gm(i);  wi = w(i);
  fi = @(tt,xx,uu) [xx(2); Gi - wi^2 * xx(1)];   % 阶跃常量 -> ZOH 精确
  hi = @(tt,xx,uu) xx(1);
  blocks = [blocks, mk(sprintf('mode%d', i), 'ode', 1, fi, [], hi, [0;0], 1)];
end
% 静态块: 总响应 = phi1*q1 + phi2*q2 + phi3*q3 (经耦合矩阵代数求和)
hsum = @(tt,xx,uu) uu(4);
blocks = [blocks, mk('total', 'static', 1, [], [], hsum, [], 1)];
Cmat = [0 0 0 0; 0 0 0 0; 0 0 0 0; Vm(1,1) Vm(1,2) Vm(1,3) 0];
sys.blocks = blocks;
sys.C = Cmat;
sys.T = T;  sys.dt = dt;
R = hybrid_stack(sys);
u_stack = R.Y(4, :);
err_stack = max(abs(u_stack - u_exact(1, :)));   % 行-行相减, 保持标量
fprintf('\n(1) 引擎叠加总响应 vs 解析: 最大误差 %.2e (模态1 位移)\n', err_stack);
ok1 = err_stack < 1e-6;
fprintf('    3 个模态子模型经耦合矩阵叠加 -> %s\n', okstr(ok1));

%% ---- 3. Newmark beta=1/4 直接积分 vs 解析(标准增量式) ----
beta_n = 1/4;  gam = 1/2;
n = numel(t);
u_nm = zeros(3, n);  v_nm = zeros(3, n);  a_nm = zeros(3, n);
a_nm(:, 1) = M \ F;
Keff = M / (beta_n * dt^2) + K;
for k = 1:n-1
  dp = v_nm(:,k) + dt * (0.5 - beta_n) * a_nm(:,k);   % u* = u + dt*dp
  rhs = F + M / (beta_n * dt^2) * (u_nm(:,k) + dt * dp);
  u_next = Keff \ rhs;
  a_next = (u_next - u_nm(:,k)) / (beta_n * dt^2) - dp / (beta_n * dt);
  v_next = v_nm(:,k) + dt * ((1 - gam) * a_nm(:,k) + gam * a_next);
  u_nm(:,k+1) = u_next;  v_nm(:,k+1) = v_next;  a_nm(:,k+1) = a_next;
end
err_nm = max(abs(u_nm(1,:) - u_exact(1,:)));
fprintf('(2) Newmark(b=1/4, dt=%.3f) vs 解析: 最大误差 %.2e (相对 %.3f%%)\n', ...
       dt, err_nm, 100 * err_nm / max(abs(u_exact(1,:))));
ok2 = err_nm / max(abs(u_exact(1,:))) < 0.005;
fprintf('    无条件稳定, 周期伸长 O(dt^2) -> %s\n', okstr(ok2));

%% ---- 4. 叠加原理: 联合 = 各模态单独响应之和 ----
Yi = zeros(3, numel(t));
for i = 1:3
  b1 = blocks(i);
  bs = b1;
  bsum = mk('total', 'static', 1, [], [], @(tt,xx,uu) uu(2), [], 1);
  Cs = [0 0; Vm(1,i) 0];
  sys1.blocks = [bs, bsum];
  sys1.C = Cs;  sys1.T = T;  sys1.dt = dt;
  R1 = hybrid_stack(sys1);
  Yi(i, :) = R1.Y(2, :);
end
err_sup = max(abs(sum(Yi, 1) - u_stack));
fprintf('(3) 叠加原理 |sum_i(单模态) - 联合| = %.2e\n', err_sup);
ok3 = err_sup < 1e-12;
fprintf('    线性系统精确叠加 -> %s\n', okstr(ok3));

%% ---- 5. 多速率: 模态3 用 2 倍速率推进 ----
blocks2 = blocks;
blocks2(3).rate = 2;
sys.blocks = blocks2;
R2 = hybrid_stack(sys);
err_mr = max(abs(R2.Y(4,:) - u_stack));
fprintf('(4) 模态3 子模型 rate=2(零阶保持): 总响应最大差 %.2e\n', err_mr);
ok4 = err_mr < 5e-4;    % ZOH 语义下的 O(dt) 耦合误差(模态3 快频)
fprintf('    多速率容差内一致 -> %s\n', okstr(ok4));

%% ---- 6. 出图: 楼顶位移三口径对比 ----
h = sim_fig();
plot(t, u_exact(1,:), 'b-', 'linewidth', 1.4); hold on;
plot(t, u_nm(1,:), 'r--', 'linewidth', 1.2);
plot(t, u_stack, 'g:', 'linewidth', 1.6);
grid on;
xlabel('time (s)'); ylabel('top floor displacement (m)');
title('3-Story Building, Step Load: Exact vs Newmark vs Hybrid Stack');
legend('modal exact', 'Newmark beta=1/4', 'hybrid stack (3 mode blocks)', ...
       'location', 'southeast');
print(h, 'pt_T25.png', '-dpng', '-r150');

%% ---- 汇总 ----
n_pass = ok1 + ok2 + ok3 + ok4;
fprintf('\n==== T25 汇总: %d/4 PASS ====\n', n_pass);
fprintf('判据: 引擎叠加 %.0f | Newmark %.0f | 叠加原理 %.0f | 多速率 %.0f\n', ...
       ok1, ok2, ok3, ok4);
if n_pass == 4
  fprintf('结论: "多模型叠加"三口径全部成立: 引擎叠加=解析, Newmark=解析(O(dt^2)),\n');
  fprintf('      线性联合=单模态之和; ZOH 耦合误差 O(dt) 是多速率的固有代价。\n');
end
