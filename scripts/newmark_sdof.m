function [t, x, v, acc] = newmark_sdof(m, c, k, F, dt, x0, v0, beta, gamma)
  % NEWMARK_SDOF  单自由度结构动力学 Newmark-beta 逐步积分（纯核心）
  %
  % 方程: m*x'' + c*x' + k*x = F(t)
  %
  % 用法:
  %   [t, x, v, acc] = newmark_sdof(1, 0.4, 100, 10, 0.01, 0, 0);
  %   [t, x, v, acc] = newmark_sdof(m, c, k, Fvec, dt, x0, v0);   % Fvec 逐步激励
  %
  % 输入:
  %   m, c, k  质量 / 阻尼 / 刚度（任一单位制，只要自洽）
  %   F        常数激励（标量）或长度 n 的激励序列（列向量）
  %   dt       时间步长 s
  %   x0, v0   初位移 / 初速度（默认 0）
  %   beta,gamma Newmark 参数，默认 1/4 与 1/2（平均加速度法，无条件稳定）
  % 输出:
  %   t, x, v, acc  列向量，长度由 F 决定（标量时默认 1000 步）
  %
  % 稳定性: beta >= 1/2、gamma >= 1/4 时无条件稳定；步长只影响精度。
  % 精度: 对线性系统，dt <= T_min/20（T_min 为最高关注周期）时幅值误差 < 1%。

  if nargin < 6 || isempty(x0),    x0 = 0;    end
  if nargin < 7 || isempty(v0),    v0 = 0;    end
  if nargin < 8 || isempty(beta),  beta = 1/4; end
  if nargin < 9 || isempty(gamma), gamma = 1/2; end

  if m <= 0
    error('newmark_sdof: 质量 m 必须为正，收到 %g', m);
  end
  if dt <= 0
    error('newmark_sdof: 步长 dt 必须为正，收到 %g', dt);
  end
  if numel(F) > 1
    F = F(:);
    n = numel(F);
  else
    F = F * ones(1000, 1);
    n = numel(F);
  end

  % ---- 初始加速度：由 t=0 的平衡方程解出 ----
  a0 = (F(1) - c * v0 - k * x0) / m;

  t = (0:n-1)' * dt;
  x = zeros(n, 1);  v = zeros(n, 1);  acc = zeros(n, 1);
  x(1) = x0;  v(1) = v0;  acc(1) = a0;

  % ---- 有效刚度与增量系数（只算一次）----
  % 增量形式: k_eff * du = dp_eff
  %   k_eff  = k + gamma/(beta*dt)*c + m/(beta*dt^2)
  %   dp_eff = dF + [m/(beta*dt) + (gamma/beta)*c]*v + [m/(2*beta) + dt*(gamma/(2*beta)-1)*c]*a
  % 注意 a 的系数是 1/(2*beta)，不是 1/(2*beta)-1 —— 后者少一半，会让频率偏低约 30%
  c1 = 1 / (beta * dt^2);
  c2 = 1 / (beta * dt);
  c3 = 1 / (2 * beta);
  keff = k + gamma / (beta * dt) * c + c1 * m;
  if keff == 0
    error('newmark_sdof: 有效刚度为 0（k=c=m=0？），方程退化');
  end

  for i = 2:n
    dp = (F(i) - F(i-1)) ...
         + (c2 * m + gamma / beta * c) * v(i-1) ...
         + (c3 * m + dt * (gamma / (2 * beta) - 1) * c) * acc(i-1);
    dx = dp / keff;
    dv = gamma / (beta * dt) * dx - gamma / beta * v(i-1) ...
         + dt * (1 - gamma / (2 * beta)) * acc(i-1);
    da = c1 * dx - c2 * v(i-1) - c3 * acc(i-1);

    x(i)   = x(i-1) + dx;
    v(i)   = v(i-1) + dv;
    acc(i) = acc(i-1) + da;

    if ~isfinite(x(i))
      error(['newmark_sdof: 第 %d 步发散。检查单位是否自洽（N/m 与 kg 混用最常见），' ...
             '或把 dt 调小'], i);
    end
  end
end
