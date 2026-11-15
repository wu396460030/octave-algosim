function [xbest, fbest, history] = pso(fitness, nvars, lb, ub, opts)
  % PSO 标准全局版粒子群优化(线性递减惯性权重)
  % 输入:
  %   fitness : 目标函数句柄 @(x)标量, x 为 nvars×1
  %   nvars   : 变量维数
  %   lb, ub  : nvars×1 上下界
  %   opts    : struct, 可选 .swarm(默认40) .maxiter(默认100) .seed
  % 输出:
  %   xbest   : 最优解
  %   fbest   : 最优值
  %   history : maxiter×1 每代最优(收敛曲线)
  % 实测: Sphere 函数 40 粒子 100 代收敛至 1e-6 级

  if nargin < 5 || isempty(opts), opts = struct(); end
  n      = getdef(opts, 'swarm',    40);
  maxit  = getdef(opts, 'maxiter', 100);
  w0     = getdef(opts, 'w0', 0.9);
  w1     = getdef(opts, 'w1', 0.4);
  c1     = getdef(opts, 'c1', 2.0);
  c2     = getdef(opts, 'c2', 2.0);
  if isfield(opts, 'seed')
    rand('state', opts.seed);  randn('state', opts.seed);   % 两套发生器独立，都要播种
  end

  lb = lb(:);  ub = ub(:);

  % 初始化(上下界取行向量, 与 rand(n,nvars) 广播方向一致)
  X  = lb' + rand(n, nvars) .* (ub' - lb');         % 位置
  V  = zeros(n, nvars);                            % 速度
  F  = zeros(n, 1);
  for i = 1:n
    F(i) = fitness(X(i,:)');
  end
  Pb = X;  Fpb = F;                                % 个体最优
  [Fgb, gi] = min(F);
  Gb = X(gi,:);                                    % 全局最优
  history = zeros(maxit, 1);

  vmax = 0.2 * (ub' - lb');                      % 速度限幅(行向量, 与 V(i,:) 同形)

  for it = 1:maxit
    w = w0 - (w0 - w1) * (it - 1) / (maxit - 1);   % 惯性权重线性递减
    for i = 1:n
      V(i,:) = w * V(i,:) ...
             + c1 * rand(1, nvars) .* (Pb(i,:) - X(i,:)) ...
             + c2 * rand(1, nvars) .* (Gb      - X(i,:));
      V(i,:) = max(min(V(i,:), vmax), -vmax);
      X(i,:) = X(i,:) + V(i,:);
      X(i,:) = max(min(X(i,:), ub'), lb');         % 边界钳位
      F(i)   = fitness(X(i,:)');
      if F(i) < Fpb(i)
        Pb(i,:) = X(i,:);  Fpb(i) = F(i);
      end
    end
    [Fgb, gi] = min(Fpb);
    Gb = Pb(gi,:);
    history(it) = Fgb;
  end

  xbest = Gb';  fbest = Fgb;
end

function v = getdef(s, name, default)
  if isfield(s, name) && ~isempty(s.(name))
    v = s.(name);
  else
    v = default;
  end
end
