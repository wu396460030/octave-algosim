function P = lik_profile(loglik, th_hat, idx, lo, hi, npt, opts)
  % LIK_PROFILE  剖面似然(profile likelihood)与可辨识性判决
  %
  % 逐点固定第 idx 个参数, 对其余参数做多起点极大化, 得到剖面似然曲线
  % D(t) = 2*(Lmax - L_profile(t))。Wilks 定理: D ~ chi2_1, 故
  %   D <= chi2inv(conf, 1)  (95%: 3.841) 的区间为单参数置信区间
  % 注意 1.92 是"未加倍"的对数似然差阈值, 本函数用加倍尺度, 勿混淆。
  %
  % 判决(三分类):
  %   structural  结构不可辨识 — 全剖面平坦(整个搜索域 D<阈值),
  %               Hessian 秩亏, 数据不含该参数的独立信息
  %   practical   实践不可辨识 — 有极小点但 95% 区间到达搜索边界,
  %               区间在一侧或两侧"开", 数据信息不足(典型平坦山脊)
  %   identifiable 可辨识     — 95% 区间有限且闭合在域内
  %
  % 用法:
  %   P = lik_profile(loglik, th_hat, 2, [-3; -3], [3; 3], 41);
  %   P.class      % 'identifiable' | 'practical' | 'structural'
  %   P.int95      % [lo, hi] 或 NaN(无界)
  %
  % 输入:
  %   loglik @(th) 对数似然, th 为 d×1
  %   th_hat d×1 全局极大点(可为网格粗值)
  %   idx    剖面参数下标(1-based)
  %   lo/hi  d×1 全参数搜索域(剖面在该域内)
  %   npt    剖面点数(建议 31~61)
  %   opts   .nstart 逐点极大化起点数(默认 5)
  %          .conf   置信水平(默认 0.95)
  %
  % 实测: d=2, npt=41, nstart=5 约 2 s; d=6 约 8 s(逐点 fminsearch)。

  if nargin < 7, opts = struct(); end
  if ~isfield(opts, 'nstart'), opts.nstart = 5; end
  if ~isfield(opts, 'conf'),  opts.conf = 0.95; end
  if exist('chi2inv', 'file') == 2
    try
      thr = chi2inv(opts.conf, 1);          % 95%: 3.8415 (加倍尺度)
    catch
      thr = 3.8415;
    end
  else
    thr = 3.8415;
  end

  d = numel(th_hat);
  lo = lo(:); hi = hi(:);
  if any(lo >= hi)
    error('lik_profile: lo 必须小于 hi');
  end

  % 全局极大参考: 对全部参数多起点极大化。
  % 不能把 idx 钉在 th_hat(idx) 上求——那只是沿该参数切片的最大值，比全局极大低，
  % 会让整条剖面 D=2(Lmax-L) 系统性偏负，且不报错。
  o = optimset('MaxFunEvals', 20000, 'MaxIter', 20000, ...
               'TolX', 1e-10, 'TolFun', 1e-12, 'Display', 'off');
  [Lmax, th_g] = max_over_all(loglik, th_hat(:), lo, hi, o, opts.nstart);

  % 剖面网格
  tvec = linspace(lo(idx), hi(idx), npt)';
  Lp = zeros(npt, 1);
  th_fit = zeros(d, npt);
  for k = 1:npt
    th_fix = th_g;
    th_fix(idx) = tvec(k);
    [Lk, thk] = max_over_free(loglik, th_fix, idx, tvec(k), lo, hi, o, opts.nstart, 2);
    Lp(k) = Lk;
    th_fit(:, k) = thk;
  end
  Dp = 2 * (Lmax - Lp);

  %% ---- 区间与判决(线性内插 D=thr 穿越点, 消除网格量化) ----
  in95 = (Dp <= thr) & (Lp > -1e100);
  kmin = find(Dp == min(Dp), 1);
  t_hat = tvec(kmin);
  if any(in95)
    klo = find(in95, 1, 'first');
    khi = find(in95, 1, 'last');
    tlo = interp_cross(tvec, Dp, thr, klo, -1);
    thi = interp_cross(tvec, Dp, thr, khi, +1);
  else
    tlo = tvec(kmin);  thi = tvec(kmin);
  end

  tol_edge = (hi(idx) - lo(idx)) * 1e-3;
  open_lo = (tlo <= lo(idx) + tol_edge);
  open_hi = (thi >= hi(idx) - tol_edge);
  flat = all(Dp <= thr);

  if flat
    cls = 'structural';
    int95 = [NaN; NaN];
  elseif open_lo || open_hi
    cls = 'practical';
    int95 = [tlo; thi];
  else
    cls = 'identifiable';
    int95 = [tlo; thi];
  end

  % 剖面最低点与全局最大之差(应 <= thr, 否则说明全局峰不在该参数上)
  P.fun = loglik;
  P.idx = idx;
  P.t = tvec;
  P.L = Lp;
  P.D = Dp;
  P.Lmax = Lmax;
  P.th_hat = th_hat(:);
  P.th_profile_fit = th_fit;
  P.int95 = int95;
  P.t_hat = t_hat;
  P.thr = thr;
  P.class = cls;
  P.open = [open_lo, open_hi];
  P.flat = flat;
  P.conf = opts.conf;
  P.nstart = opts.nstart;
end


function [Lbest, thb] = max_over_all(loglik, th_seed, lo, hi, o, nstart)
  % 对全部参数多起点极大化(不固定任何分量), 得到全局极大参考 Lmax
  d = numel(th_seed);
  f_obj = @(x) -loglik_at(loglik, x);
  seeds = zeros(max(nstart, 1) * 3 + 1, d);
  k = 1;
  seeds(k, :) = max(lo(:)', min(hi(:)', th_seed(:)'));
  for s = 1:max(nstart - 1, 0)
    for p = 1:3
      k = k + 1;
      x0 = th_seed(:)' + (hi(:)' - lo(:)') .* (2*rand(1, d) - 1) * 0.3;
      seeds(k, :) = max(lo(:)', min(hi(:)', x0));
    end
  end
  seeds = seeds(1:k, :);
  Lbest = -inf; thb = th_seed(:);
  for k2 = 1:size(seeds, 1)
    [x, fv] = fminsearch(f_obj, seeds(k2, :), o);
    x = max(lo(:)', min(hi(:)', x));
    v = loglik_at(loglik, x);
    if v > Lbest
      Lbest = v;
      thb = x';
    end
  end
end


function v = loglik_at(loglik, th)
  v = loglik(th(:));
  v = v(1);
  if ~isfinite(v), v = -1e300; end
end


function [Lbest, thb] = max_over_free(loglik, th_seed, idx, tfix, lo, hi, o, nstart, npert)
  % 固定 idx=tfix, 对其余参数多起点极大化
  d = numel(th_seed);
  free = 1:d; free(idx) = [];
  f_obj = @(xf) -neglik_at(loglik, xf, idx, tfix, lo, hi);
  seeds = zeros(numel(free) * max(nstart, 1) + 1, numel(free));
  k = 1;
  seeds(k, :) = th_seed(free)';
  rng = (hi(free) - lo(free))';
  for s = 1:max(nstart - 1, 0)
    for p = 1:npert
      k = k + 1;
      x0 = th_seed(free)' + rng .* (2*rand(1, numel(free)) - 1) * 0.3;
      seeds(k, :) = max(lo(free)', min(hi(free)', x0));
    end
  end
  Lbest = -inf; thb = th_seed;
  for k2 = 1:size(seeds, 1)
    [x, fv] = fminsearch(f_obj, seeds(k2, :), o);
    if -fv > Lbest
      Lbest = -fv;
      thb = th_seed;
      thb(free) = x';
    end
  end
end

function v = neglik_at(loglik, xf, idx, tfix, lo, hi)
  % 把自由参数向量 xf 拼回完整参数(第 idx 位为固定值 tfix), 返回 -loglik
  th = xf(:);
  th = [th(1:idx-1); tfix; th(idx:end)];
  th(idx) = tfix;
  v = loglik(th);
  v = v(1);
  if ~isfinite(v), v = 1e300; end   % 注意此处返回的是 -loglik, 越差应越大
end

function t = interp_cross(tvec, Dp, thr, k, side)
  % 在 tvec(k) 与其相邻外侧点之间线性内插 D=thr 的穿越位置
  % side=-1 取左侧邻点, +1 取右侧邻点
  n = numel(tvec);
  t = tvec(k);
  k2 = k + side;
  if k2 < 1 || k2 > n
    return;                          % 已在端点, 无外邻点(边界开区间)
  end
  d1 = Dp(k); d2 = Dp(k2);
  if d2 <= d1 || (d2 - d1) == 0
    return;
  end
  if d1 <= thr && d2 > thr
    frac = (thr - d1) / (d2 - d1);
    % k2 已含方向(左邻或右邻), 差值自带符号, 勿再乘 side
    t = tvec(k) + frac * (tvec(k2) - tvec(k));
  end
end
