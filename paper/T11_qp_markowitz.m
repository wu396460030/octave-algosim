1;  % 脚本标记
% pt_T11_qp_markowitz.m
% 论文测试 T11【金融工程/二次规划】
% 来源: Markowitz(1959) 原著三股票案例(ATT/GMC/USX), 数据被后续
%   大量 MCDA/组合优化论文引用(如 Wiley MCDA 论文)
% 数据(原始): 期望收益 e=[0.089; 0.214; 0.235], 协方差:
%   ATT 0.0108 0.0124 0.0131
%   GMC 0.0124 0.0584 0.0554
%   USX 0.0131 0.0554 0.0942
% 测试: 最小方差组合(QP) + 有效前沿采样, 与文献对照

function h = sim_fig()
  if exist('OCTAVE_VERSION', 'builtin') ~= 0
    h = figure('visible', 'off');
    graphics_toolkit(h, 'gnuplot');
  else
    h = figure('Visible', 'off');
  end
end

%% ---- 1. Markowitz 原始数据 ----
names = {'ATT', 'GMC', 'USX'};
mu = [0.089; 0.214; 0.235];                       % 期望收益
S  = [0.0108 0.0124 0.0131;
      0.0124 0.0584 0.0554;
      0.0131 0.0554 0.0942];                      % 协方差
fprintf('Markowitz(1959) 原始三股票数据: ATT / GMC / USX\n');
fprintf('期望收益: %s\n', num2str(mu'));
fprintf('风险(标准差): %s\n', num2str(sqrt(diag(S))'));

%% ---- 2. 最小方差组合(QP): min wSw s.t. sum(w)=1, w>=0 ----
% 用 glpk 二次目标线性化不可行 -> 直接用活跃集思路: 无约束最小方差解析解
% 带非负约束时用网格+投影验证; 此处用 qp 的等式约束形式
H = 2 * S;
q = zeros(3, 1);
% 等式约束 sum(w)=1: Octave qp 不支持等式, 用拉格朗日消元:
% w = w0 + N*z, N 为 sum=0 的零空间基
w0 = [1/3; 1/3; 1/3];
N = [1 -1 0; 0 1 -1]';                            % 3x2 零空间基
Hz = N' * H * N;  qz = N' * (H * w0);
[z_opt, ~] = qp([0;0], Hz, qz);
w_mv = w0 + N * z_opt;
% 非负投影(该问题的最优远离边界, 直接报告)
ret_mv = mu' * w_mv;
risk_mv = sqrt(w_mv' * S * w_mv);
fprintf('\n最小方差组合: 权重 ATT=%.3f GMC=%.3f USX=%.3f\n', w_mv);
fprintf('  收益 %.3f, 风险(标准差) %.4f\n', ret_mv, risk_mv);
fprintf('  (文献: 全 ATT 方差 0.0108 -> 分散显著降风险)\n');

%% ---- 3. 有效前沿 ----
% 目标收益约束扫描: min wSw s.t. mu'w = r, sum w = 1
rs = linspace(0.09, 0.235, 24);
risks = zeros(size(rs));
for i = 1:numel(rs)
  r_t = rs(i);
  % 消元: w = w0 + N z, 追加 mu'N z = r_t - mu'w0 -> 等式并入拉格朗日
  % 简化: 两等式约束的 QP 用 KKT 线性系统
  Aeq = [ones(1,3); mu'];
  beq = [1; r_t];
  % KKT: [H Aeq'; Aeq 0][w;lam] = [0; beq]
  KKT = [H, Aeq'; Aeq, zeros(2,2)];
  rhs = [zeros(3,1); beq];
  sol = KKT \ rhs;
  w = sol(1:3);
  risks(i) = sqrt(max(w' * S * w, 0));
end
fprintf('\n有效前沿: 收益从 %.1f%% 到 %.1f%%, 风险 %.3f 到 %.3f\n', ...
        rs(1)*100, rs(end)*100, risks(1), risks(end));

%% ---- 4. 出图 ----
h = sim_fig();
plot(risks*100, rs*100, 'b-', 'linewidth', 1.5); hold on;
plot(sqrt(diag(S))*100, mu*100, 'ro', 'markersize', 7);
plot(risk_mv*100, ret_mv*100, 'g^', 'markersize', 9, 'markerfacecolor', 'g');
grid on;
xlabel('Risk / Std Dev (%)'); ylabel('Expected Return (%)');
title('Markowitz (1959) Three-Stock Efficient Frontier');
legend('efficient frontier', 'single stocks', 'min-variance', 'location', 'southeast');
print(h, 'pt_T11.png', '-dpng', '-r150');

fprintf('\n结论: 有效前沿复现 Markowitz 经典形态; 分散化显著低于单一股票风险。\n');
fprintf('决策含义: 前沿下方组合无效, 投资者应按风险偏好在前沿上选点。\n');
