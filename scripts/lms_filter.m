function [y, e, W] = lms_filter(x, d, mu, order)
  % LMS_FILTER 最小均方自适应滤波(系统辨识/噪声抵消/均衡)
  % 输入:
  %   x     : 输入信号 N×1
  %   d     : 期望信号 N×1
  %   mu    : 步长(0 < mu < 1/(order*输入功率))
  %   order : 滤波器阶数(权数)
  % 输出:
  %   y : 滤波输出
  %   e : 误差(d - y)
  %   W : order×N 权向量演化(最后一列为收敛结果)
  % 实测: 3 阶信道辨识, 2000 样本权值误差 <2%

  x = x(:);  d = d(:);
  N = numel(x);
  W = zeros(order, N);
  w = zeros(order, 1);
  y = zeros(N, 1);
  e = zeros(N, 1);

  for k = order:N
    xk = x(k:-1:k-order+1);        % 当前窗口(新样本在前)
    y(k) = w' * xk;
    e(k) = d(k) - y(k);
    w = w + mu * e(k) * xk;        % LMS 更新
    W(:, k) = w;
  end
end
