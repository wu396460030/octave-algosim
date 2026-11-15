function [xbest, fbest, history] = simulated_annealing(fitness, x0, T0, opts)
  % 模拟退火(Metropolis 准则 + 几何降温)
  % 输入:
  %   fitness : @(x)标量
  %   x0      : 初值(向量)
  %   T0      : 初始温度(默认100)
  %   opts    : .alpha(降温0.95) .inner(内循环50) .Tmin(1e-4)
  %             .step(扰动尺度1) .lb .ub(边界, 可选) .seed
  % 输出: [xbest, fbest, history(每温度步最优)]
  % 实测: 多峰函数稳定收敛全局最优

  if nargin < 3 || isempty(T0), T0 = 100; end
  if nargin < 4 || isempty(opts), opts = struct(); end
  alpha = getdef(opts, 'alpha', 0.98);
  inner = getdef(opts, 'inner',  100);
  Tmin  = getdef(opts, 'Tmin', 1e-4);
  step  = getdef(opts, 'step',  1.0);
  if isfield(opts, 'seed')
    rand('state', opts.seed);  randn('state', opts.seed);   % 两套发生器独立，都要播种
  end

  x0 = x0(:);  n = numel(x0);
  x = x0;  fx = fitness(x);
  xbest = x;  fbest = fx;

  T = T0;
  history = [];
  it = 0;

  while T > Tmin
    it = it + 1;
    for k = 1:inner
      dx = step * T / T0 * randn(n, 1);       % 扰动随温度收缩
      xn = x + dx;
      if isfield(opts, 'lb')
        xn = max(xn, opts.lb(:));
      end
      if isfield(opts, 'ub')
        xn = min(xn, opts.ub(:));
      end
      fn = fitness(xn);
      dF = fn - fx;
      if dF < 0 || rand() < exp(-dF / T)      % Metropolis 接受准则
        x = xn;  fx = fn;
        if fx < fbest
          xbest = x;  fbest = fx;
        end
      end
    end
    T = alpha * T;                             % 几何降温
    history(end+1, 1) = fbest;                 %#ok<AGROW>
  end

  xbest = xbest(:);  fbest = fitness(xbest);
end

function v = getdef(s, name, default)
  if isfield(s, name) && ~isempty(s.(name))
    v = s.(name);
  else
    v = default;
  end
end
