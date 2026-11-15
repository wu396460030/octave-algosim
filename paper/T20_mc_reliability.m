1;  % 脚本标记
% pt_T20_mc_reliability.m
% 论文测试 T20【仿真/蒙特卡洛-系统可靠性】
% 来源: 机械/电气系统可靠度蒙特卡洛仿真是可靠性工程标准方法
%   (Rubinstein "Simulation and the Monte Carlo Method"; 串联系统
%    可靠度解析式 R=prod(R_i) 为教科书基准)
% 测试: 三单元串联系统(指数寿命), 蒙特卡洛 vs 解析解 + 置信区间

function h = sim_fig()
  if exist('OCTAVE_VERSION', 'builtin') ~= 0
    h = figure('visible', 'off');
    graphics_toolkit(h, 'gnuplot');
  else
    h = figure('Visible', 'off');
  end
end

function s = merge_str(ok)
  if ok, s = '是'; else, s = '否'; endif
end

%% ---- 1. 系统: 三单元串联, 指数寿命 ----
% 单元可靠度(任务时间 t=100h): R_i(t) = exp(-lambda_i * t)
lams = [0.002 0.001 0.0015];         % 失效率 /h
t_m = 100;
R_unit = exp(-lams * t_m);
R_sys = prod(R_unit);                % 解析: 串联乘积
fprintf('系统: 三单元串联, 失效率 %s /h, 任务 %dh\n', num2str(lams), t_m);
fprintf('单元可靠度: %s\n', num2str(R_unit, '%.4f '));
fprintf('解析系统可靠度 R = %.4f\n', R_sys);

%% ---- 2. 蒙特卡洛仿真 ----
rand('state', 66);  randn('state', 66);
NMC = 100000;
survived = 0;
t_sys = zeros(NMC, 1);
for k = 1:NMC
  % 每单元抽寿命(指数), 串联系统寿命 = 最小值
  t_sys(k) = min(-log(rand(3,1)) ./ lams');
end
survived = sum(t_sys > t_m);
R_mc = survived / NMC;
se = sqrt(R_mc * (1 - R_mc) / NMC);              % 二项标准误
fprintf('\n蒙特卡洛(N=%d): R = %.4f (95%% CI: [%.4f, %.4f])\n', ...
        NMC, R_mc, R_mc - 1.96*se, R_mc + 1.96*se);
fprintf('与解析解偏差 = %.4f (在 95%% CI 内: %s)\n', abs(R_mc - R_sys), ...
        merge_str(abs(R_mc - R_sys) < 1.96*se));

%% ---- 3. 收敛过程 ----
R_run = cumsum(t_sys > t_m) ./ (1:NMC)';
fprintf('\n收敛: 前 1000 次误差 %.4f -> 10 万次 %.4f\n', ...
        abs(R_run(1000) - R_sys), abs(R_mc - R_sys));

%% ---- 4. 出图: 收敛 + 系统寿命分布 ----
h = sim_fig();
semilogx(1:NMC, R_run, 'b-', 'linewidth', 1); hold on;
plot([1 NMC], [R_sys R_sys], 'r--', 'linewidth', 1.5);
grid on;
xlabel('Monte Carlo Runs (log)'); ylabel('Estimated Reliability');
title('MC Convergence to Analytical Value (Series System)');
legend('MC estimate', 'analytical', 'location', 'southeast');
print(h, 'pt_T20.png', '-dpng', '-r150');

fprintf('\n结论: 蒙特卡洛与解析解一致(误差 ~1/sqrt(N)); 无解析式时同样可行。\n');
fprintf('工程视角: 复杂网络(表决/储备/相关失效)无解析解, MC 是通用武器。\n');

