1;  % 脚本标记
% pt_T18_bp_approx.m
% 论文测试 T18【机器学习/BP 神经网络函数逼近】
% 来源: BP 网络函数逼近是神经网络标准课题(Cybenko(1989) 通用近似定理
%   语境; 众多论文用 sin 复合函数验证)
% 测试: 1-8-1 网络逼近 f(x)=sin(x)*exp(-|x|/2), 训练/测试划分 + 泛化

addpath(fullfile(fileparts(mfilename('fullpath')), '..', 'scripts'));

function h = sim_fig_local()
  if exist('OCTAVE_VERSION', 'builtin') ~= 0
    h = figure('visible', 'off');
    graphics_toolkit(h, 'gnuplot');
  else
    h = figure('Visible', 'off');
  end
end

%% ---- 1. 数据 ----
rand('state', 33);  randn('state', 33);
ftrue = @(x) sin(x) .* exp(-abs(x)/2);
X = linspace(-2*pi, 2*pi, 300)';
X = X + 0.02*randn(size(X));
T = ftrue(X) + 0.05*randn(size(X));
idx = randperm(300);
itr = idx(1:240);  ite = idx(241:300);        % 80/20 划分
fprintf('任务: 1-8-1 BP 网络逼近 f(x)=sin(x)exp(-|x|/2)\n');
fprintf('数据: 300 样本(80%% 训练 / 20%% 测试), 噪声 0.05\n');

%% ---- 2. 训练 ----
net = bp_nn([1 8 1]);
[net, hist] = bp_train(net, X(itr)/pi, T(itr), ...
                       struct('epochs', 4000, 'lr', 0.03));
mse_tr = mean((bp_predict(net, X(itr)/pi) - T(itr)).^2);
mse_te = mean((bp_predict(net, X(ite)/pi) - T(ite)).^2);
fprintf('\n训练 MSE = %.5f (噪声地板 0.0025)\n', mse_tr);
fprintf('测试 MSE = %.5f (泛化)\n', mse_te);

%% ---- 3. 出图 ----
h1 = sim_fig_local();
plot(1:numel(hist), hist, 'b-', 'linewidth', 1.2);
grid on;
xlabel('Epoch'); ylabel('Training MSE');
title('BP Network: Learning Curve');
print(h1, 'pt_T18.png', '-dpng', '-r150');

h2 = sim_fig_local();
xs = linspace(-2*pi, 2*pi, 500);
plot(X(itr), T(itr), 'g.', 'markersize', 6); hold on;
plot(X(ite), T(ite), 'm.', 'markersize', 6);
plot(xs, ftrue(xs), 'r-', 'linewidth', 1.5);
plot(xs, bp_predict(net, xs(:)/pi), 'b--', 'linewidth', 1.3);
grid on;
xlabel('x'); ylabel('f(x)');
title('BP Approximation: sin(x)exp(-|x|/2)');
legend('train data', 'test data', 'true function', 'network', 'location', 'northeast');
print(h2, 'pt_T18b.png', '-dpng', '-r150');

if mse_te < 2 * (0.05^2)
  fprintf('\n结论: 测试 MSE 接近噪声地板, 网络学到真实函数(未过拟合)。\n');
else
  fprintf('\n结论: 测试误差偏高, 提示过拟合或欠训练(可调隐层/早停)。\n');
end
fprintf('理论依据: 单隐层网络可逼近任意连续函数(通用近似定理)。\n');

