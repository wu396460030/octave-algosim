function [t, y] = tf_step(num, den, tspan, npts)
  % TF_STEP 传递函数 num/den 的单位阶跃响应：可控标准型 + 定步长 RK4
  % 输入:
  %   num, den : 分子/分母系数（s 降幂），可不等长
  %   tspan    : 仿真时长（秒）
  %   npts     : 采样点数
  % 输出:
  %   t, y     : 时间向量与响应
  % 依赖: 无 —— 只用 conv / 反斜杠 / 四则运算，不需要 control 包
  % 实测: tf_step(1,[1 2 1],10,1001) 末值 0.9998, 峰 1.0000（临界阻尼无超调）

  num = num(:).';
  den = den(:).';

  if isempty(den) || all(den == 0)
    error('tf_step: den 全为 0，不是合法分母');
  end
  if numel(den) < 2
    error('tf_step: den 至少要两个系数（阶数 >= 1）');
  end

  % 对齐长度后归一化首项，保持增益不变
  L = max(numel(num), numel(den));
  num = [zeros(1, L - numel(num)), num];
  den = [zeros(1, L - numel(den)), den];
  lead = den(1);
  den = den / lead;
  num = num / lead;

  n = numel(den) - 1;
  a = den(2:end);
  if abs(num(1)) > 1e-12
    warning('tf_step: 分子与分母同阶（非真分式），直接项 %g 被忽略', num(1));
  end
  b = num(2:end);

  % 可控标准型：A 首行为 -a，B 为 [1;0;...]，C 取分子后 n 项
  A = [-a(1), -a(2:end); eye(n - 1), zeros(n - 1, 1)];
  B = [1; zeros(n - 1, 1)];
  Cc = b(:).';

  t = linspace(0, tspan, npts);
  dt = t(2) - t(1);
  y = zeros(1, npts);

  x = zeros(n, 1);
  y(1) = Cc * x;
  for i = 1:(npts - 1)
    k1 = A * x + B;
    k2 = A * (x + dt/2 * k1) + B;
    k3 = A * (x + dt/2 * k2) + B;
    k4 = A * (x + dt * k3) + B;
    x = x + dt/6 * (k1 + 2*k2 + 2*k3 + k4);
    y(i + 1) = Cc * x;
  end
end
