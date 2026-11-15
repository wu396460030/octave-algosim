function M = lik_shapes(kind, varargin)
  % LIK_SHAPES  四类似然面形态的标准测试模型(光滑单峰/多峰非凸/平坦山脊/高维简并)
  %
  % 每个形态配一个**已知真值**的对数似然, 用于验证求解器是否落在正确位置、
  % 协方差是否与解析 Fisher 信息一致。
  %
  % 用法:
  %   M = lik_shapes('smooth');     % 光滑单峰: 二维高斯似然, 解析 MLE 已知
  %   M = lik_shapes('multimodal'); % 多峰非凸: 双高斯混合, 两峰均已知
  %   M = lik_shapes('ridge');      % 平坦山脊: 强相关双参数, 解析主轴已知
  %   M = lik_shapes('ridge', 0.999) % 自定义相关系数
  %   M = lik_shapes('degenerate'); % 高维简并: 三参数仅两方向可辨识
  %   M = lik_shapes('list');       % 列出全部形态
  %
  % 输出 M:
  %   .name .loglik(@(th)) .d .lo .hi .n .truth(真值) .grid
  %   .J(@(th)) 解析 Fisher 信息矩阵(若可得)
  %   .notes 形态要点
  %
  % 参考:
  %   山脊形态  Rosenbrock (1960) Comput J 3:175-184, doi:10.1093/comjnl/3.3.175
  %   可辨识性  Raue et al. (2009) Bioinformatics 25:1923-1929
  %   简并/宽松 Gutenkunst et al. (2007) PLoS Comput Biol 3:e189

  if nargin < 1, kind = 'list'; end
  kind = lower(kind);

  switch kind
    case 'list'
      M = {'smooth', 'multimodal', 'ridge', 'degenerate'};
      fprintf('可选形态:\n');
      fprintf('  smooth     光滑单峰  — 二次型似然, 检验点估计与协方差\n');
      fprintf('  multimodal 多峰非凸  — 双高斯混合, 检验全局搜索与峰分离\n');
      fprintf('  ridge      平坦山脊  — 强相关参数, 检验弱约束方向识别\n');
      fprintf('  degenerate 高维简并  — 三参数两方向可辨识, 检验 profile 判决\n');
      return;

    case 'smooth'
      % 真值 mu, 协方差 Sigma(解析), 对数似然 = -0.5*(th-mu)'*P*(th-mu)
      mu = [0.8; -0.4];
      C  = [0.030, 0.008; 0.008, 0.020];
      P  = inv(C);
      M.name = 'smooth';
      M.d = 2;
      M.lo = [-1.5; -2.0];
      M.hi = [3.0; 1.2];
      M.n  = [81; 81];
      M.truth = mu;
      M.loglik = @(th) -0.5 * (th(:) - mu)' * P * (th(:) - mu);
      M.J = @(th) P;
      M.notes = '各向异性但条件良好的二次型; MLE 与协方差均有解析解, 用于校验引擎精度';

    case 'multimodal'
      % 双高斯混合, 权重不等(0.7/0.3), 检验"全局峰 vs 局部峰"的区分
      if nargin >= 2, sep = varargin{1}; else, sep = 1.6; end
      mu1 = [-sep/2; 0.0];
      mu2 = [ sep/2; 0.25];
      C1 = [0.045, 0.000; 0.000, 0.045];
      C2 = [0.030, 0.010; 0.010, 0.030];
      w1 = 0.70;  w2 = 0.30;
      P1 = inv(C1);  P2 = inv(C2);
      f1 = @(th) w1 * exp(-0.5 * (th(:)-mu1)' * P1 * (th(:)-mu1));
      f2 = @(th) w2 * exp(-0.5 * (th(:)-mu2)' * P2 * (th(:)-mu2));
      M.name = 'multimodal';
      M.d = 2;
      M.lo = [-3.0; -2.0];
      M.hi = [ 3.0;  2.5];
      M.n  = [121; 121];
      M.truth = mu1;            % 权重更大者为全局峰
      M.truth_all = [mu1, mu2];
      M.weights = [w1, w2];
      M.sep = sep;
      M.loglik = @(th) log(f1(th) + f2(th) + 1e-300);
      M.J = [];
      M.notes = '权重 0.7/0.3 的双峰; 局部最优陷阱经典形态, 梯度法从坏初值必落次峰';

    case 'ridge'
      % 强相关双参数: Sigma = [s1^2, rho*s1*s2; rho*s1*s2, s2^2]
      rho = 0.995;
      if nargin >= 2, rho = varargin{1}; end
      rho = min(max(rho, -0.9999), 0.9999);
      s = [1.0; 0.8];
      mu = [1.5; 2.5];
      C = [s(1)^2, rho*s(1)*s(2); rho*s(1)*s(2), s(2)^2];
      P = inv(C);
      M.name = 'ridge';
      M.d = 2;
      M.lo = [-2.5; -1.5];
      M.hi = [ 5.5;  6.5];
      M.n  = [101; 101];
      M.truth = mu;
      M.rho = rho;
      M.loglik = @(th) -0.5 * (th(:) - mu)' * P * (th(:) - mu);
      M.J = @(th) P;
      M.notes = sprintf(['相关系数 %.3f: 似然面沿长轴(近 %.1f 度)极平, ' ...
                         '两个参数单独看都有界, 组合方向近乎无约束'], ...
                        rho, atand(2*rho*s(1)*s(2)/(s(1)^2 - s(2)^2))/2);
      M.span = 4 * sqrt(max(eig(C)));   % 95% 椭圆的近似跨度量级
      M.short = 4 * sqrt(min(eig(C)));

    case 'degenerate'
      % 高维 + 简并: d 个参数只有 m=d-nnull 个线性组合进入似然
      % -> Hessian 秩亏, 存在精确零信息方向(null space), 单参数 CI 无限宽,
      %    但被约束的组合极其精确。这是"结构不可辨识"的标准形态。
      d = 4;  nnull = 1;
      if nargin >= 2, d = varargin{1}; end
      if nargin >= 3, nnull = varargin{2}; end
      d = max(d, 2);
      nnull = min(max(nnull, 1), d - 1);
      m = d - nnull;

      % 约束矩阵: a_j = e_j + e_d  (j=1..m), 秩 = m, 零空间维数 = nnull
      A = zeros(m, d);
      for j = 1:m
        A(j, j) = 1;
        A(j, d) = 1;
      end
      th_true = linspace(0.8, -0.4, d)';
      b = A * th_true;
      % 尺度逐级收紧 -> 信息矩阵在被约束子空间内也呈"宽松谱"(sloppy)
      if m > 1
        s = 0.30 * (0.10 .^ ((0:m-1)' / (m-1)));
      else
        s = 0.30;
      end
      % 归一化每一行的量纲(消掉系数 1 与 1 相加的偶然性)
      A = A ./ sqrt(sum(A.^2, 2));

      M.name = 'degenerate';
      M.d = d;
      M.nnull = nnull;
      M.lo = -3 * ones(d, 1);
      M.hi =  3 * ones(d, 1);
      M.n  = 15 * ones(d, 1);
      M.truth = th_true;
      M.A = A;  M.b = b;  M.s = s;
      M.loglik = @(th) deg_loglik(th, A, b, s);
      % 解析 Fisher: J = A' * diag(1./s.^2) * A
      M.J = @(th) A' * diag(1 ./ s.^2) * A;
      M.notes = sprintf(['d=%d 维, %d 个约束(m=d-nnull), 零空间 %d 维: ' ...
                         '沿零空间方向似然完全平坦, Hessian 秩亏, ' ...
                         '单参数 CI 发散而组合约束精度极高'], d, m, nnull);

    otherwise
      error('lik_shapes: 未知形态 "%s", 可选 smooth/multimodal/ridge/degenerate/list', kind);
  end

  if isfield(M, 'lo')
    M.grid.lo = M.lo(:);
    M.grid.hi = M.hi(:);
    M.grid.n  = M.n(:);
  end
end

function v = deg_loglik(th, A, b, s)
  % 仅依赖 m 个线性组合 A*th, 沿 A 的零空间完全平坦
  r = (A * th(:) - b) ./ s;
  v = -0.5 * sum(r .^ 2);
end
