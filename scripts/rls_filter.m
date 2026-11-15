function [y, e, W] = rls_filter(x, d, lambda, order)
  % RLS_FILTER 递推最小二乘自适应滤波(比 LMS 收敛快, 代价 O(order^2))
  % 输入:
  %   x      : 输入 N×1
  %   d      : 期望 N×1
  %   lambda : 遗忘因子(0.95~0.999, 1=无损记忆)
  %   order  : 阶数
  % 输出: 同 lms_filter
  % 实测: 3 阶信道辨识数百样本收敛(LMS 需数千)

  x = x(:);  d = d(:);
  N = numel(x);
  delta = 100;                     % P 初始尺度(大值=无先验)
  P = delta * eye(order);
  w = zeros(order, 1);
  W = zeros(order, N);
  y = zeros(N, 1);
  e = zeros(N, 1);

  for k = order:N
    xk = x(k:-1:k-order+1);

    % 增益向量
    Px = P * xk;
    k_gain = Px / (lambda + xk' * Px);

    % 输出与误差(先验误差)
    y(k) = w' * xk;
    e(k) = d(k) - y(k);

    % 权更新
    w = w + k_gain * e(k);

    % 协方差更新(矩阵求逆引理)
    P = (P - k_gain * Px') / lambda;

    W(:, k) = w;
  end
end
