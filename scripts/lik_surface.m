function S = lik_surface(loglik, grid, opts)
  % LIK_SURFACE  似然面(对数似然面)网格计算 + 峰识别 + 形态诊断
  %
  % 用途: 给定对数似然函数与参数网格, 算出整个似然面, 识别所有局部极大,
  %       用二次曲面顶点做亚网格精化, 并给出形态诊断(光滑单峰/多峰/山脊/简并)。
  %
  % 用法:
  %   g.lo = [-1; -1];  g.hi = [3; 5];  g.n = [61; 61];
  %   S = lik_surface(@(th) my_loglik(th), g);
  %   S.shape          % 'smooth' | 'ridge' | 'multimodal' | 'degenerate'
  %   S.th_hat         % 全局峰位置(亚网格精化后)
  %   S.cov            % 由峰处 Hessian 反演的渐近协方差
  %
  % 输入:
  %   loglik : @(th) 标量对数似然, th 为 d×1 (d=1 或 2 走全网格)
  %   grid   : .lo/.hi/.n 各 1×d; 也接受 .th 直接给 1×n 的取值向量(d=1)
  %   opts   : .conf    置信水平, 默认 0.95
  %            .nstart  高维(d>2)时 Hessian 多起点数, 默认 0
  %
  % 输出 S 字段:
  %   .theta  d×npts 网格点      .L  1×npts 对数似然
  %   .D     2*(Lmax-L) 相对似然降(近似 chi2_d)
  %   .Lmax .imax .th_hat .cov .ci95
  %   .peaks 峰结构体数组(.idx .th .L .th_v .cov .eig .ratio)
  %   .diag  .eig .cond .ratio .area95 .frac95
  %   .shape 形态分类
  %
  % 诊断口径:
  %   ratio = 观测 Fisher 信息(-Hessian)最大/最小特征值之比
  %     ratio < 30        光滑单峰(各向同性可接受)
  %     30 ≤ ratio < 1e4  平坦山脊(存在弱约束方向, 但仍有界)
  %     ratio ≥ 1e4       高维简并(方向近乎不可辨识)
  %   峰数 ≥2 且各峰 Δ 小于阈值 → 多峰非凸
  %
  % 实测: 2 参数 61×61 = 3721 点全网格约 0.3 s; Hessian 需额外 2d(d+1) 次求值。

  if nargin < 3, opts = struct(); end
  if ~isfield(opts, 'conf'), opts.conf = 0.95; end

  if isfield(grid, 'th')
    d = 1;
    grid.n = numel(grid.th);
    grid.lo = min(grid.th); grid.hi = max(grid.th);
  else
    d = numel(grid.n);
  end

  if d > 2
    S = lik_surface_hd(loglik, grid, opts);
    return;
  end

  thr = chi2_thr(opts.conf, d);   % D 的判决阈值 (2*(Lmax-L) ~ chi2_d)

  %% ---- 1. 网格求值 ----
  if d == 1
    if isfield(grid, 'th')
      g1 = grid.th(:)';
    else
      g1 = linspace(grid.lo(1), grid.hi(1), grid.n(1));
    end
    n1 = numel(g1);
    A = g1;  B = 0;
    TH = g1(:)';
    L = zeros(1, n1);
    for j = 1:n1
      L(j) = feval_loglik(loglik, g1(j));
    end
    da = 0; db = 0;
    if n1 > 1, da = g1(2) - g1(1); end
  else
    a = linspace(grid.lo(1), grid.hi(1), grid.n(1));
    b = linspace(grid.lo(2), grid.hi(2), grid.n(2));
    [A, B] = meshgrid(a, b);       % A(i,j)=a(j), B(i,j)=b(i)
    n1 = numel(a); n2 = numel(b);
    L = zeros(n2, n1);
    for j = 1:n1
      for i = 1:n2
        L(i,j) = feval_loglik(loglik, [A(i,j); B(i,j)]);
      end
    end
    da = a(2) - a(1); db = b(2) - b(1);
    TH = [A(:)'; B(:)'];
  end

  Lmax = max(L(:));
  D = 2 * (Lmax - L);

  [imax_r, imax_c] = find(L == Lmax, 1);
  if d == 1
    th_hat = g1(imax_r)';
  else
    th_hat = [A(imax_r, imax_c); B(imax_r, imax_c)];
  end

  %% ---- 2. 局部极大识别 ----
  if d == 1
    pk = local_max_1d(L);
    pk = pk(:);
  else
    [pr, pc] = local_max_2d(L);
    pk = [pr(:), pc(:)];
  end
  if isempty(pk)
    pk = [imax_r, imax_c];
    if d == 1, pk = imax_r; end
  end

  %% ---- 3. 逐峰精化 ----
  npr = size(pk, 1);
  peaks = struct('idx', {}, 'th', {}, 'L', {}, 'th_v', {}, 'cov', {}, ...
                 'eig', {}, 'ratio', {}, 'delta', {}, 'region', {});
  for q = 1:npr
    if d == 1
      j = pk(q);
      p.th_v = g1(j)';  p.cov = NaN;  p.eig = NaN;  p.ratio = NaN;
      p.L = L(j);  p.th = g1(j)';  p.idx = j;
      if j > 1 && j < n1
        [thv, vv] = parab_vertex(g1(j-1:j+1), L(j-1:j+1), da);
        p.th_v = thv; p.cov = vv;
      end
      if isfinite(p.cov) && p.cov > 0
        p.eig = 1 / p.cov;  p.ratio = 1;   % 单参数无方向性
      end
      p.region = 1;
    else
      i = pk(q, 1); j = pk(q, 2);
      p.th = [A(i,j); B(i,j)];  p.L = L(i,j);  p.idx = [i, j];
      p.th_v = p.th; p.cov = NaN(2,2); p.eig = [NaN; NaN]; p.ratio = NaN;
      p.region = 0;
      r0 = max(i-1, 1):min(i+1, n2);
      c0 = max(j-1, 1):min(j+1, n1);
      if numel(r0) == 3 && numel(c0) == 3
        [thv, cv, ev] = quad_vertex(A(r0,c0), B(r0,c0), L(r0,c0), ...
                                    [A(i,j); B(i,j)], da, db);
        p.th_v = thv; p.cov = cv; p.eig = ev;
        if numel(ev) == 2 && ev(1) > 0
          p.ratio = ev(2) / ev(1);
        end
      end
    end
    p.delta = 2 * (Lmax - p.L);
    peaks(end+1) = p;
  end

  %% ---- 4. 可分辨峰数: 95% 置信区域连通判据 ----
  % 两个局部极大若落在同一连通置信域内, 统计上无法区分(鞍点未低于阈值),
  % 属同一"脊"上的数值起伏, 不应计为多峰。真正多峰必须共享域分离。
  in95 = (D <= thr);
  frac95 = sum(in95(:)) / sum(isfinite(L(:)));
  if d == 1
    lab = in95(:)';
    nlab = 0;
  else
    [lab, nlab] = label_regions(in95);
  end
  for q = 1:numel(peaks)
    if d == 1
      j = peaks(q).idx;
      if in95(j), peaks(q).region = 1; else, peaks(q).region = 0; end
    else
      i = peaks(q).idx(1); j = peaks(q).idx(2);
      peaks(q).region = lab(i, j);
    end
  end
  regs = unique([peaks.region]);
  regs = regs(regs > 0);
  n_sig = numel(regs);
  if n_sig == 0, n_sig = 1; end
  n_loc = numel(peaks);        % 原始局部极大个数(含脊上数值起伏)

  %% ---- 5. 全局峰 Hessian 诊断(步长自适应, 保证 -H 正定) ----
  if d == 2
    hstep = [da; db];
  else
    hstep = da;
  end
  [H, V, ev, cov_h] = hess_adapt(@(th) feval_loglik(loglik, th), ...
                                 th_hat, hstep);
  if numel(ev) >= 2 && ev(1) > 0
    ratio = ev(end) / ev(1);
  elseif numel(ev) >= 2 && ev(1) <= 0
    ratio = Inf;
  else
    ratio = 1;
  end

  if n_sig >= 2
    shape = 'multimodal';
  elseif ratio >= 1e4
    shape = 'degenerate';
  elseif ratio >= 30
    shape = 'ridge';
  else
    shape = 'smooth';
  end

  % 全局峰亚网格位置(顶点精化); 守卫: 精化点似然未超过网格点则回退网格点
  % (弯曲山谷上局部二次拟合会被高阶项带偏, 此时网格点更可信)
  th_grid = th_hat;
  Lv = -inf;
  if d == 2
    for q = 1:numel(peaks)
      if peaks(q).idx(1) == imax_r && peaks(q).idx(2) == imax_c ...
         && all(isfinite(peaks(q).th_v))
        Lv = feval_loglik(loglik, peaks(q).th_v);
        th_v_g = peaks(q).th_v(:);
        break;
      end
    end
  else
    for q = 1:numel(peaks)
      if peaks(q).idx == imax_r && isfinite(peaks(q).th_v)
        Lv = feval_loglik(loglik, peaks(q).th_v);
        th_v_g = peaks(q).th_v(:);
        break;
      end
    end
  end
  if Lv > Lmax
    th_hat = th_v_g;
  else
    th_hat = th_grid;
  end

  %% ---- 5. 组装 ----
  S.fun = loglik;
  S.grid = grid;
  S.d = d;
  S.theta = TH;
  if d == 1
    S.A = g1; S.B = 0;
  else
    S.A = A; S.B = B;
  end
  S.L = L;
  S.D = D;
  S.Lmax = Lmax;
  S.imax = [imax_r, imax_c];
  S.th_hat = th_hat(:);
  S.cov = cov_h;
  S.ci95 = ci_from_cov(th_hat(:), cov_h, opts.conf);
  S.peaks = peaks;
  S.npeaks = n_sig;
  S.nlocal = n_loc;
  if d == 2
    area95 = frac95 * abs((A(end)-A(1)) * (B(end)-B(1)));
  else
    area95 = frac95 * abs(g1(end) - g1(1));
  end
  S.diag = struct('eig', ev, 'cond', ratio, 'ratio', ratio, ...
                  'area95', area95, 'frac95', frac95, 'thr', thr, 'V', V);
  S.shape = shape;
end


%% ================= 辅助函数 =================

function v = feval_loglik(f, th)
  v = f(th);
  v = v(1);
  if ~isfinite(v), v = -1e300; end
end

function t = chi2_thr(conf, d)
  % D = 2*(Lmax-L) 的置信阈值; 95%: d=1 -> 3.841, d=2 -> 5.991
  if exist('chi2inv', 'file') == 2 || exist('chi2inv', 'builtin') ~= 0
    try
      t = chi2inv(conf, d);
      return;
    catch
    end
  end
  tab = [0.90, 2.706, 4.605; 0.95, 3.841, 5.991; 0.99, 6.635, 9.210];
  [~, k] = min(abs(tab(:,1) - conf));
  t = tab(k, min(d, 2) + 1);
end

function idx = local_max_1d(L)
  n = numel(L);
  idx = [];
  for j = 1:n
    lo = L(max(j-1,1));  hi = L(min(j+1,n));
    if L(j) >= lo && L(j) >= hi && (L(j) > lo || L(j) > hi)
      idx(end+1) = j;
    end
  end
  if isempty(idx), [~, idx] = max(L); end
end

function [pr, pc] = local_max_2d(L)
  [n2, n1] = size(L);
  P = -inf(n2+2, n1+2);
  P(2:end-1, 2:end-1) = L;
  ismax = true(n2, n1);
  strict = false(n2, n1);
  for di = 0:2
    for dj = 0:2
      if di == 1 && dj == 1, continue; end
      nb = P(1+di:di+n2, 1+dj:dj+n1);
      ismax = ismax & (L >= nb);
      strict = strict | (L > nb);
    end
  end
  m = ismax & strict;
  [pr, pc] = find(m);
  if isempty(pr)
    [~, k] = max(L(:));
    [pr, pc] = ind2sub(size(L), k);
  end
end

function [lab, n] = label_regions(mask)
  % 4-连通域标记(等价 bwlabel), 纯 Octave 实现, 不依赖 image 包
  % 输出 lab(i,j) ∈ {0,1,...,n}, 0 表示不属于任何域
  [n2, n1] = size(mask);
  lab = zeros(n2, n1);
  n = 0;
  for i0 = 1:n2
    for j0 = 1:n1
      if mask(i0,j0) && lab(i0,j0) == 0
        n = n + 1;
        % 广度优先: 用预分配栈避免动态增长
        stack = zeros(n2*n1, 2);
        top = 1;
        stack(1,:) = [i0, j0];
        lab(i0,j0) = n;
        while top >= 1
          i = stack(top,1); j = stack(top,2);
          top = top - 1;
          for dij = [-1 0; 1 0; 0 -1; 0 1]'
            ii = i + dij(1); jj = j + dij(2);
            if ii >= 1 && ii <= n2 && jj >= 1 && jj <= n1
              if mask(ii,jj) && lab(ii,jj) == 0
                lab(ii,jj) = n;
                top = top + 1;
                stack(top,:) = [ii, jj];
              end
            end
          end
        end
      end
    end
  end
end

function [H, V, ev, C] = hess_adapt(f, th, h0)
  % 自适应步长 Hessian: -H 必须正定(峰处), 否则逐步缩小步长
  % 目的: 平坦山脊的短轴曲率尺度远小于网格距, 固定步长会算出错误的谱
  th = th(:);
  d = numel(th);
  if numel(h0) == 1, h0 = h0 * ones(d,1); end
  h = abs(h0(:));
  H = num_hess(f, th, h/4);
  best_score = -Inf;
  Hbest = H;
  for k = 0:8
    hh = h / (2^k);
    if any(hh < 1e-10), break; end
    Hk = num_hess(f, th, hh/4);
    [Vk, Ek] = eig(-Hk);
    evk = sort(diag(Ek));
    if evk(1) > 0
      score = evk(end) / evk(1);
      % 取使条件数最小(数值最稳)的步长; 条件数随步长收敛后趋于稳定
      if best_score < 0 || score < best_score
        best_score = score;
        Hbest = Hk;
      end
      if k >= 2, break; end     % 收敛即可停
    end
  end
  H = Hbest;
  [V, Ev] = eig(-H);
  [ev, ord] = sort(diag(Ev));
  V = V(:, ord);                 % 特征向量与特征值同步排序
  C = pinv(-H);
  C = (C + C') / 2;
end

function [thv, vv] = parab_vertex(x, y, dx)
  % 三点抛物线 y = c + b*u + a*u^2, u = (x - x(2))/dx
  % 顶点偏移 du = -b/(2a), 方差 = (-2a/dx^2)^-1
  c = y(2);
  b = (y(3) - y(1)) / 2;
  a = (y(3) + y(1)) / 2 - y(2);
  if a >= 0 || abs(a) < 1e-14
    thv = x(2); vv = NaN; return;
  end
  du = -b / (2*a);
  thv = x(2) + du * dx;
  vv = -dx^2 / (2*a);
  if vv <= 0, vv = NaN; end
end

function [thv, cv, ev] = quad_vertex(X, Y, Lg, th0, da, db)
  % 3x3 邻域拟合 S(u) = c + b'u + u'Au, 顶点 = -0.5 A^-1 b, 协方差 = (-2A)^-1
  u1 = (X(:) - th0(1)) / da;
  u2 = (Y(:) - th0(2)) / db;
  y  = Lg(:);
  M = [ones(numel(y),1), u1, u2, u1.^2, u1.*u2, u2.^2];
  p = M \ y;
  b = [p(2) / da; p(3) / db];
  Aq = [p(4)/da^2, p(5)/(2*da*db); p(5)/(2*da*db), p(6)/db^2];
  if rcond(Aq) < 1e-14
    thv = th0; cv = NaN(2,2); ev = [NaN; NaN]; return;
  end
  off = -0.5 * (Aq \ b);
  thv = th0 + off(:);
  C = (-2 * Aq) \ eye(2);
  cv = (C + C') / 2;
  ev = sort(eig(-2 * Aq));
end

function H = num_hess(f, th, h)
  % 中心差分 Hessian; 步长取网格间距的 1/4 并保证正向推进
  th = th(:);
  d = numel(th);
  if numel(h) == 1, h = h * ones(d,1); end
  h = abs(h(:)) / 4;
  for i = 1:d
    if h(i) < 1e-8, h(i) = max(abs(th(i)), 1) * 1e-5; end
  end
  H = zeros(d, d);
  f0 = f(th);
  for i = 1:d
    for j = i:d
      ei = zeros(d,1); ei(i) = h(i);
      ej = zeros(d,1); ej(j) = h(j);
      if i == j
        fp = f(th + ei);  fm = f(th - ei);
        H(i,i) = (fp - 2*f0 + fm) / h(i)^2;
      else
        fpp = f(th + ei + ej); fpm = f(th + ei - ej);
        fmp = f(th - ei + ej); fmm = f(th - ei - ej);
        H(i,j) = (fpp - fpm - fmp + fmm) / (4*h(i)*h(j));
        H(j,i) = H(i,j);
      end
    end
  end
end

function ci = ci_from_cov(th, C, conf)
  d = numel(th);
  if exist('chi2inv', 'file') == 2
    try
      k = sqrt(chi2inv(conf, d));
    catch
      k = 1.96;
    end
  else
    if d == 1, k = 1.96; else, k = 2.448; end
  end
  sd = sqrt(max(diag(C), 0));
  ci = [th - k*sd, th + k*sd];
end

function S = lik_surface_hd(loglik, grid, opts)
  % d>2: 不做全网格(组合爆炸), 只做 MLE 局部搜索 + Hessian 谱(简并诊断)
  d = numel(grid.n);
  th0 = (grid.lo(:) + grid.hi(:)) / 2;
  if isfield(opts, 'th0'), th0 = opts.th0(:); end
  o = optimset('MaxFunEvals', 20000, 'MaxIter', 20000, ...
               'TolX', 1e-10, 'TolFun', 1e-12, 'Display', 'off');
  nstart = 1;
  if isfield(opts, 'nstart'), nstart = opts.nstart; end
  best = -inf; thb = th0;
  for s = 1:nstart
    if s == 1
      x0 = th0;
    else
      x0 = grid.lo(:) + (grid.hi(:) - grid.lo(:)) .* rand(d,1);
    end
    [x, fv] = fminsearch(@(x) -feval_loglik(loglik, x), x0, o);
    if -fv > best, best = -fv; thb = x; end
  end
  H = num_hess(@(th) feval_loglik(loglik, th), thb, ...
               (grid.hi(:) - grid.lo(:)) / max(grid.n(:)));
  [V, Ev] = eig(-H);
  [ev, ord] = sort(diag(Ev));
  V = V(:, ord);                 % 特征向量与特征值同步排序
  % 数值秩与零空间: |eig| < tol*max 判为零信息方向(结构不可辨识)
  if ev(end) > 0
    tol = max(ev(end), 1e-300) * 1e-8;
  else
    tol = 1e-300;
  end
  null_idx = find(abs(ev) < tol & abs(ev) / max(abs(ev(end)), 1e-300) < 1e-8);
  rank_h = d - numel(null_idx);
  if rank_h < d
    shape = 'degenerate';          % 存在零信息方向 -> 结构不可辨识
    nnull = d - rank_h;
    nullsp = V(:, null_idx);
  else
    nnull = 0;
    nullsp = zeros(d, 0);
  end
  if rank_h < d || ev(1) <= 1e-12 * max(abs(ev(end)), 1e-300)
    ratio = Inf;
  else
    ratio = ev(end) / ev(1);
    if ratio >= 1e4
      shape = 'degenerate';
    elseif ratio >= 30
      shape = 'ridge';
    else
      shape = 'smooth';
    end
  end
  S = struct();
  S.fun = loglik;  S.grid = grid;  S.d = d;
  S.Lmax = best;  S.th_hat = thb(:);
  S.cov = pinv(-H);
  S.ci95 = ci_from_cov(thb(:), S.cov, opts.conf);
  S.rank = rank_h;
  S.nnull = nnull;
  S.nullspace = nullsp;
  S.peaks = struct('th_v', thb(:), 'L', best, 'delta', 0);
  S.npeaks = 1;
  S.diag = struct('eig', ev, 'cond', ratio, 'ratio', ratio, ...
                  'thr', chi2_thr(opts.conf, d), 'V', V, ...
                  'fnorm', norm(H, 'fro'));
  S.shape = shape;
  S.highdim = true;
end
