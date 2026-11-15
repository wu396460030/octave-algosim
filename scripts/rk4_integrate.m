function [t, X] = rk4_integrate(f, tspan, x0, nsteps)
  % RK4_INTEGRATE  定步长四阶 Runge-Kutta 积分器（纯核心，无工具箱依赖）
  %
  % 用法:
  %   f = @(t, x) [x(2); -sin(x(1)) - 0.1*x(2)];   % 用户只改这一行
  %   [t, X] = rk4_integrate(f, [0 10], [1; 0], 2000);
  %
  % 输入:
  %   f      @(t,x) 返回 dx/dt，x 为列向量，返回同长度列向量
  %   tspan  [t0 t1]
  %   x0     初值（列向量或行向量，内部统一成列）
  %   nsteps 步数（步长 h = (t1-t0)/nsteps）
  % 输出:
  %   t (nsteps+1)×1   X  nvar×(nsteps+1)
  %
  % 精度: 全局误差 O(h^4)。验证方法见 demo_sim_rk4：步长减半，误差应降到 1/16。

  if nargin < 4 || isempty(nsteps), nsteps = 1000; end
  if numel(tspan) ~= 2 || tspan(2) <= tspan(1)
    error('rk4_integrate: tspan 必须是 [t0 t1] 且 t1 > t0，收到 %s', mat2str(tspan));
  end
  if nsteps < 1 || nsteps ~= round(nsteps)
    error('rk4_integrate: 步数必须是正整数，收到 %g', nsteps);
  end

  t0 = tspan(1);  t1 = tspan(2);
  h = (t1 - t0) / nsteps;
  x0 = x0(:);
  nv = numel(x0);

  t = linspace(t0, t1, nsteps + 1)';
  X = zeros(nv, nsteps + 1);
  X(:, 1) = x0;

  for i = 1:nsteps
    ti = t(i);
    xi = X(:, i);
    k1 = f(ti, xi);
    k2 = f(ti + h / 2, xi + h / 2 * k1);
    k3 = f(ti + h / 2, xi + h / 2 * k2);
    k4 = f(ti + h, xi + h * k3);
    X(:, i + 1) = xi + (h / 6) * (k1 + 2 * k2 + 2 * k3 + k4);
    if any(~isfinite(X(:, i + 1)))
      error(['rk4_integrate: 第 %d 步发散（出现 Inf/NaN）。' ...
             '常见原因：方程在有限时间内爆破解（如 x'' = x^2）、' ...
             '单位不一致（把 mm 当 m 用）、或步长过大'], i);
    end
  end
end
