function R = hybrid_stack(sys, opts)
  % HYBRID_STACK  多模型叠加混合仿真引擎(多范式块 + 耦合矩阵 + 代数环迭代)
  %
  % 把不同范式的模型块(连续 ODE / 离散递推 / 静态代数 / 随机源)装进同一个
  % 仿真: 各块按自己的速率推进, 输出经耦合矩阵 C 线性叠加成彼此的输入,
  % 含反馈回路时用阻尼不动点迭代解代数环。
  %
  % "叠加"三义, 本引擎都支持:
  %   1. 输出叠加(并联) — 多个子模型的响应用 C 的行求和合成总输出
  %   2. 范式叠加(混合) — ODE 块 + 离散块 + 噪声块共存于一步进循环
  %   3. 反馈叠加(闭环) — C 中出现环时不动点迭代自动收敛
  %
  % 用法(注意: struct 数组要求所有块字段一致, 请用统一构造器建块):
  %   mk = @(name,type,rate,f,g,h,x0,nout) struct('name',name,'type',type, ...
  %          'rate',rate,'f',f,'g',g,'h',h,'x0',x0,'nout',nout);
  %   b1 = mk('plant','ode',1, @(t,x,u) A*x+B*u, [], @(t,x,u) Cx*x, zeros(2,1), 1);
  %   b2 = mk('dist','noise',10, [], [], @(t,x,u) 0.1*randn, [], 1);
  %   sys.blocks = [b1, b2];
  %   sys.C = [0 1; 0 0];               % u1 = y2(噪声叠加进 plant), u2 = 0
  %   sys.T = 10; sys.dt = 0.01;
  %   R = hybrid_stack(sys);
  %   plot(R.t, R.Y(1,:))               % 第 1 块输出轨迹
  %
  % 块字段:
  %   .name  名称            .type 'ode'|'discrete'|'static'|'noise'
  %   .rate  每 rate 个基步推进一次(默认 1, 多速率用 >1)
  %   .h     @(t,x,u) 输出映射(必需)
  %   .f     @(t,x,u) 导数(ode 必需)
  %   .g     @(t,x,u) 下一状态(discrete 必需)
  %   .x0    初始状态(noise/static 可省)
  %   .nout  输出维数(默认 1)
  %
  % 输出 R:
  %   .t 1×(n+1)  .Y nb 行拼接的输出轨迹  .U M×(n+1) 输入轨迹
  %   .resid 最大代数残差  .iters 每步迭代数  .yidx 各块输出行索引
  %
  % 验证口径:
  %   线性系统叠加原理: 全源仿真 = 各单源仿真之和(逐点误差应 < 1e-9)
  %   ode 块 RK4 子步 = rate, 与解析解对比精度 O(dt^4)

  if nargin < 2, opts = struct(); end
  if ~isfield(opts, 'tol'),   opts.tol = 1e-10; end
  if ~isfield(opts, 'maxit'), opts.maxit = 80; end

  nb = numel(sys.blocks);
  T  = sys.T;
  dt = sys.dt;
  nsteps = round(T / dt);
  if ~isfield(sys, 'C') || isempty(sys.C)
    sys.C = zeros(0, 0);
  end

  %% ---- 1. 预处理: 输出维数与索引 ----
  nout = zeros(1, nb);
  for b = 1:nb
    if isfield(sys.blocks, 'nout') && numel(sys.blocks) >= b ...
       && ~isempty(sys.blocks(b).nout)
      nout(b) = sys.blocks(b).nout;
    else
      nout(b) = 1;
    end
    if ~isfield(sys.blocks, 'rate') || isempty(sys.blocks(b).rate)
      sys.blocks(b).rate = 1;
    end
    if sys.blocks(b).rate < 1
      error('hybrid_stack: 块 %s 的 rate 必须 >= 1', sys.blocks(b).name);
    end
  end
  Nout = sum(nout);
  yidx = zeros(1, nb);
  acc = 0;
  for b = 1:nb
    acc = acc + nout(b);
    yidx(b) = acc;             % 该块输出在拼接向量中的末行索引
  end
  Nin = size(sys.C, 1);
  if Nin == 0, Nin = Nout; end
  if size(sys.C, 2) ~= Nout && ~isempty(sys.C)
    error('hybrid_stack: C 列数(%d)须等于总输出维数(%d)', size(sys.C,2), Nout);
  end

  %% ---- 2. 初始状态 ----
  X = cell(1, nb);
  for b = 1:nb
    if isfield(sys.blocks, 'x0') && ~isempty(sys.blocks(b).x0)
      X{b} = sys.blocks(b).x0(:);
    else
      X{b} = [];
    end
  end

  %% ---- 3. 主循环 ----
  Y = zeros(Nout, nsteps + 1);
  U = zeros(Nin,  nsteps + 1);
  resid_max = 0;
  iters_mean = 0;

  for k = 0:nsteps
    t = k * dt;

    % --- 3a. 代数环: 阻尼不动点 u = C*y(x,u) + w(t) ---
    if isempty(sys.C)
      u = zeros(Nin, 1);
    else
      u = zeros(Nin, 1);
    end
    wv = ext_input(sys, t, Nin);
    it = 0;
    ycur = eval_outputs(sys.blocks, X, u, t, nout, yidx, Nout);
    for it = 1:opts.maxit
      if isempty(sys.C)
        unew = wv;
      else
        unew = sys.C * ycur + wv;
      end
      ynew = eval_outputs(sys.blocks, X, unew, t, nout, yidx, Nout);
      du = max(abs(unew - u));
      u = unew;
      ycur = ynew;
      if du < opts.tol
        break;
      end
    end
    resid = du;
    if resid > resid_max, resid_max = resid; end
    iters_mean = iters_mean + it;

    % --- 3b. 记录 ---
    if ~isempty(sys.C)
      Y(:, k+1) = ycur;
    else
      Y(:, k+1) = eval_outputs(sys.blocks, X, u, t, nout, yidx, Nout);
    end
    U(:, k+1) = u;

    % --- 3c. 推进状态(多速率: 到点才推) ---
    if k == nsteps, break; end
    for b = 1:nb
      if mod(k, sys.blocks(b).rate) ~= 0
        continue;                      % 零阶保持: 未到推进点
      end
      X{b} = advance_block(sys.blocks(b), X{b}, u, t, dt);
    end
  end

  %% ---- 4. 汇总 ----
  R.t = (0:nsteps) * dt;
  R.Y = Y;
  R.U = U;
  R.resid = resid_max;
  R.iters = iters_mean / (nsteps + 1);
  R.yidx = yidx;
  R.nout = nout;
  R.C = sys.C;
  R.names = cell(1, nb);
  for b = 1:nb
    R.names{b} = sys.blocks(b).name;
  end
end


%% ================= 辅助函数 =================

function w = ext_input(sys, t, Nin)
  w = zeros(Nin, 1);
  if isfield(sys, 'w') && ~isempty(sys.w)
    wv = sys.w(t);
    w = wv(:);
  end
end

function yall = eval_outputs(blocks, X, u, t, nout, yidx, Nout)
  yall = zeros(Nout, 1);
  nb = numel(blocks);
  for b = 1:nb
    yb = blocks(b).h(t, X{b}, u);
    yb = yb(:);
    if numel(yb) ~= nout(b)
      error('hybrid_stack: 块 %s 输出维数 %d ~= nout %d', ...
            blocks(b).name, numel(yb), nout(b));
    end
    yall(yidx(b)-nout(b)+1:yidx(b)) = yb;
  end
end

function xnew = advance_block(blk, x, u, t, dt)
  type = blk.type;
  h = blk.rate * dt;                 % 该块的时间片
  switch type
    case 'ode'
      nsub = blk.rate;               % RK4 子步, 子步长 = dt
      hs = dt;
      xc = x;
      for s = 1:nsub
        ts = t + (s-1) * hs;
        k1 = blk.f(ts,      xc,      u);
        k2 = blk.f(ts+hs/2, xc+hs/2*k1, u);
        k3 = blk.f(ts+hs/2, xc+hs/2*k2, u);
        k4 = blk.f(ts+hs,   xc+hs*k3,   u);
        xc = xc + hs/6 * (k1 + 2*k2 + 2*k3 + k4);
      end
      xnew = xc;
    case 'discrete'
      xnew = blk.g(t + h, x, u);     % 整片推进一次
    case {'static', 'noise'}
      xnew = x;                      % 无状态
    otherwise
      error('hybrid_stack: 未知块类型 "%s"', type);
  end
end
