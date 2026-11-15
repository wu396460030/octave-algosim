% test_all_algos.m — 自写算法库回归测试(每个算法配已知解)
% 运行: octave-cli test_all_algos.m --no-gui -q
% 判定: 全部 PASS 才算通过

addpath(fileparts(mfilename('fullpath')));
n_pass = 0;  n_fail = 0;

%% 1. PSO — Sphere 型(已知最优 [3;-2], f=1)
try
  f = @(x) sum((x - [3; -2]) .^ 2) + 1;
  [xb, fb, ~] = pso(f, 2, [-10; -10], [10; 10], struct('seed', 1));
  ok = fb < 1.01 && max(abs(xb - [3; -2])) < 0.05;
  if ok, fprintf('  [PASS] PSO Sphere\n'); n_pass = n_pass + 1;
  else,   fprintf('  [FAIL] PSO Sphere (fb=%.4g)\n', fb); n_fail = n_fail + 1; endif
catch err
  fprintf('  [FAIL] PSO Sphere : %s\n', err.message); n_fail = n_fail + 1;
end

%% 2. SA — 多峰函数(全局最优 (0,0), f=0)
try
  f = @(x) (x(1)^2 + x(2)^2) * (1 + 0.5 * sin(3*x(1)) * cos(3*x(2)));
  [xb, fb] = simulated_annealing(f, [4; 4], 100, ...
           struct('seed', 3, 'lb', [-5;-5], 'ub', [5;5]));
  ok = fb < 0.005 && max(abs(xb)) < 0.1;
  if ok, fprintf('  [PASS] SA 多峰\n'); n_pass = n_pass + 1;
  else,   fprintf('  [FAIL] SA 多峰 (fb=%.4g)\n', fb); n_fail = n_fail + 1; endif
catch err
  fprintf('  [FAIL] SA 多峰 : %s\n', err.message); n_fail = n_fail + 1;
end

%% 3. NSGA-II — 标准 ZDT1(理论前沿 f2 = 1 - sqrt(f1), g=1)
try
  % ZDT1: 9 变量, f1 = x1, g = 1+9/8*sum(x(2:9)), f2 = g*(1-sqrt(f1/g))
  obj = @(x) [x(1);
              (1 + 9/8*sum(x(2:9))) * (1 - sqrt(x(1) / (1 + 9/8*sum(x(2:9)))))];
  [px, pf] = nsga2(obj, 9, zeros(9,1), ones(9,1), ...
                   struct('seed', 5, 'pop', 40, 'gens', 60));
  f1 = pf(:,1);  f2_theo = 1 - sqrt(f1);
  err_med = median(abs(pf(:,2) - f2_theo));
  fprintf('    NSGA-II: %d 前沿点, 理论曲线中位偏差 %.3f\n', numel(px), err_med);
  ok = numel(px) >= 15 && err_med < 0.10;
  if ok, fprintf('  [PASS] NSGA-II ZDT1\n'); n_pass = n_pass + 1;
  else,   fprintf('  [FAIL] NSGA-II ZDT1\n'); n_fail = n_fail + 1; endif
catch err
  fprintf('  [FAIL] NSGA-II ZDT1 : %s\n', err.message); n_fail = n_fail + 1;
end

%% 4. Dijkstra — 已知图 1->6 距离 15(路径 1-2-3-4-5-6: 4+2+3+1+5)
try
  W = [0 4 Inf Inf Inf Inf; 4 0 2 Inf Inf Inf; Inf 2 0 3 6 Inf;
       Inf Inf 3 0 1 Inf; Inf Inf 6 1 0 5; Inf Inf Inf Inf 5 0];
  [dist, path] = dijkstra(W, 1);
  fprintf('    Dijkstra: dist(6)=%g 路径 %s\n', dist(6), num2str(path{6}));
  ok = abs(dist(6) - 15) < 1e-9 && isequal(path{6}, [1 2 3 4 5 6]);
  if ok, fprintf('  [PASS] Dijkstra 最短路\n'); n_pass = n_pass + 1;
  else,   fprintf('  [FAIL] Dijkstra 最短路\n'); n_fail = n_fail + 1; endif
catch err
  fprintf('  [FAIL] Dijkstra : %s\n', err.message); n_fail = n_fail + 1;
end

%% 5. 最大流 — 已知答案 5(2+2+1 三条增广路径)
try
  C = [0 3 2 0; 0 0 1 2; 0 0 0 3; 0 0 0 0];
  [flow, val] = maxflow(C, 1, 4);
  ok = val == 5;
  if ok, fprintf('  [PASS] 最大流 (val=%g)\n', val); n_pass = n_pass + 1;
  else,   fprintf('  [FAIL] 最大流 (val=%g)\n', val); n_fail = n_fail + 1; endif
catch err
  fprintf('  [FAIL] 最大流 : %s\n', err.message); n_fail = n_fail + 1;
end

%% 6. 匈牙利算法 — 已知最优 12(穷举 6 种排列最小)
try
  cost = [4 2 8; 4 3 7; 3 1 6];
  [assign, total] = hungarian(cost);
  fprintf('    匈牙利: 指派 %s 总代价 %g\n', num2str(assign'), total);
  ok = total == 12;
  if ok, fprintf('  [PASS] 匈牙利指派\n'); n_pass = n_pass + 1;
  else,   fprintf('  [FAIL] 匈牙利指派 (total=%g)\n', total); n_fail = n_fail + 1; endif
catch err
  fprintf('  [FAIL] 匈牙利 : %s\n', err.message); n_fail = n_fail + 1;
end

%% 7. 0-1 背包 DP — 已知 x=[1 1 0 0], 价值 7
try
  [x, best] = dp_knapsack([2 3 4 5], [3 4 5 6], 5);
  ok = best == 7 && isequal(x(:), [1; 1; 0; 0]);
  if ok, fprintf('  [PASS] 背包 DP\n'); n_pass = n_pass + 1;
  else,   fprintf('  [FAIL] 背包 DP (best=%g)\n', best); n_fail = n_fail + 1; endif
catch err
  fprintf('  [FAIL] 背包 DP : %s\n', err.message); n_fail = n_fail + 1;
end

%% 8. N 皇后回溯 — 8 皇后 = 92 解
try
  sols = backtracking_nqueens(8);
  fprintf('    8 皇后解数 = %d\n', size(sols, 1));
  ok = size(sols, 1) == 92;
  if ok, fprintf('  [PASS] N 皇后回溯\n'); n_pass = n_pass + 1;
  else,   fprintf('  [FAIL] N 皇后 (n=%d)\n', size(sols,1)); n_fail = n_fail + 1; endif
catch err
  fprintf('  [FAIL] N 皇后 : %s\n', err.message); n_fail = n_fail + 1;
end

%% 9. BP 神经网络 — sin 拟合 MSE < 0.01
try
  rand('state', 9);  randn('state', 9);
  X = linspace(-pi, pi, 200)';
  T = sin(X) + 0.05 * randn(size(X));
  net = bp_nn([1 8 1]);
  [net, hist] = bp_train(net, X / pi, T, struct('epochs', 5000, 'lr', 0.05));
  mse = mean((bp_predict(net, X / pi) - T) .^ 2);
  fprintf('    BP: 最终 MSE = %.4f (噪声地板 %.4f)\n', mse, 0.05^2);
  ok = mse < 0.01;
  if ok, fprintf('  [PASS] BP 神经网络\n'); n_pass = n_pass + 1;
  else,   fprintf('  [FAIL] BP 神经网络 (mse=%.4f)\n', mse); n_fail = n_fail + 1; endif
catch err
  fprintf('  [FAIL] BP 神经网络 : %s\n', err.message); n_fail = n_fail + 1;
end

%% 10. LMS — 信道辨识权值误差 < 5%
try
  rand('state', 11);  randn('state', 11);
  x = randn(2000, 1);
  h_true = [0.5; -0.3; 0.2];
  d = filter(h_true, 1, x) + 0.01 * randn(2000, 1);
  [~, ~, W] = lms_filter(x, d, 0.02, 3);
  w_err = max(abs(W(:, end) - h_true));
  fprintf('    LMS: 最终权值 %s, 最大误差 %.4f\n', num2str(W(:,end)'), w_err);
  ok = w_err < 0.05;
  if ok, fprintf('  [PASS] LMS 自适应\n'); n_pass = n_pass + 1;
  else,   fprintf('  [FAIL] LMS (err=%.4f)\n', w_err); n_fail = n_fail + 1; endif
catch err
  fprintf('  [FAIL] LMS : %s\n', err.message); n_fail = n_fail + 1;
end

%% 11. RLS — 同任务 500 样本收敛
try
  rand('state', 11);  randn('state', 11);
  x = randn(500, 1);
  d = filter(h_true, 1, x) + 0.01 * randn(500, 1);
  [~, ~, W] = rls_filter(x, d, 0.99, 3);
  w_err = max(abs(W(:, end) - h_true));
  fprintf('    RLS: 500 样本权值误差 %.4f\n', w_err);
  ok = w_err < 0.05;
  if ok, fprintf('  [PASS] RLS 自适应\n'); n_pass = n_pass + 1;
  else,   fprintf('  [FAIL] RLS (err=%.4f)\n', w_err); n_fail = n_fail + 1; endif
catch err
  fprintf('  [FAIL] RLS : %s\n', err.message); n_fail = n_fail + 1;
end

%% 12. RBF 代理 — Branin 验证相对误差中位数 < 5%
try
  rand('state', 13);  randn('state', 13);
  branin = @(X) (X(:,2) - 5.1*X(:,1).^2./(4*pi^2) + 5*X(:,1)/pi - 6).^2 ...
           + 10*(1 - 1/(8*pi)) * cos(X(:,1)) + 10;
  Xs = [-5 + 15*rand(60,1), 15*rand(60,1)];
  ys = branin(Xs);
  surro = rbf_surrogate(Xs, ys);
  Xv = [-5 + 15*rand(500,1), 15*rand(500,1)];
  yv = branin(Xv);
  yh = surro(Xv);
  rel = abs(yh - yv) ./ (abs(yv) + 1);
  med = median(rel);
  fprintf('    RBF 代理: 500 验证点相对误差中位数 %.4f\n', med);
  ok = med < 0.05;
  if ok, fprintf('  [PASS] RBF 代理模型\n'); n_pass = n_pass + 1;
  else,   fprintf('  [FAIL] RBF 代理 (med=%.4f)\n', med); n_fail = n_fail + 1; endif
catch err
  fprintf('  [FAIL] RBF 代理 : %s\n', err.message); n_fail = n_fail + 1;
end

%% 13. Boids 多智能体 — 凝聚度显著下降
try
  rep = mas_boids(30, 200, struct('seed', 21));
  c_start = mean(rep.cohesion(1:10));
  c_end   = mean(rep.cohesion(end-10:end));
  fprintf('    Boids: 凝聚度 %.2f -> %.2f\n', c_start, c_end);
  ok = c_end < 0.6 * c_start;
  if ok, fprintf('  [PASS] Boids 多智能体\n'); n_pass = n_pass + 1;
  else,   fprintf('  [FAIL] Boids (%.2f -> %.2f)\n', c_start, c_end); n_fail = n_fail + 1; endif
catch err
  fprintf('  [FAIL] Boids : %s\n', err.message); n_fail = n_fail + 1;
end

%% 14. 似然面引擎 — 形态判定(光滑单峰/多峰/山脊)
try
  pkg_ok = true;
  M1 = lik_shapes('smooth');
  S1 = lik_surface(M1.loglik, M1.grid);
  M2 = lik_shapes('multimodal');
  S2 = lik_surface(M2.loglik, M2.grid);
  M3 = lik_shapes('ridge');
  S3 = lik_surface(M3.loglik, M3.grid);
  fprintf('    似然面: smooth(r=%.2f) multimodal(%d峰) ridge(r=%.0f)\n', ...
         S1.diag.ratio, S2.npeaks, S3.diag.ratio);
  ok = strcmp(S1.shape,'smooth') && strcmp(S2.shape,'multimodal') ...
       && strcmp(S3.shape,'ridge') && S2.npeaks == 2 ...
       && max(abs(S1.th_hat - M1.truth)) < 0.01;
  if ok, fprintf('  [PASS] 似然面形态判定\n'); n_pass = n_pass + 1;
  else,  fprintf('  [FAIL] 似然面形态判定\n'); n_fail = n_fail + 1; endif
catch err
  fprintf('  [FAIL] 似然面形态判定 : %s\n', err.message); n_fail = n_fail + 1;
end

%% 15. 剖面似然 — 可辨识性三分类
try
  pkg load statistics;
  M = lik_shapes('smooth');
  S = lik_surface(M.loglik, M.grid);
  P = lik_profile(M.loglik, S.th_hat, 1, M.lo, M.hi, 41);
  M2 = lik_shapes('degenerate', 4, 1);
  S2 = lik_surface(M2.loglik, M2.grid, struct('nstart', 3));
  P2 = lik_profile(M2.loglik, S2.th_hat, 4, M2.lo, M2.hi, 31);
  se1 = sqrt(0.030);
  ci_err = max(abs(P.int95 - [0.8 - 1.96*se1; 0.8 + 1.96*se1]));
  fprintf('    剖面: smooth 区间偏差 %.4f, degenerate 判定 %s\n', ...
         ci_err, P2.class);
  ok = strcmp(P.class, 'identifiable') && ci_err < 0.05 ...
       && strcmp(P2.class, 'structural');
  if ok, fprintf('  [PASS] 剖面似然可辨识性\n'); n_pass = n_pass + 1;
  else,  fprintf('  [FAIL] 剖面似然可辨识性\n'); n_fail = n_fail + 1; endif
catch err
  fprintf('  [FAIL] 剖面似然 : %s\n', err.message); n_fail = n_fail + 1;
end

%% 16. 混合叠加引擎 — 线性叠加原理 + RK4 精度
try
  mk = @(name,type,rate,f_,g,h_,x0,nout) struct('name',name,'type',type, ...
       'rate',rate,'f',f_,'g',g,'h',h_,'x0',x0,'nout',nout);
  f1 = @(t,x,u)[x(2); u(1) - 4*x(1)];
  src0 = @(t,x,u) 0;  srcF = @(t,x,u) cos(3*t);
  hh = @(t,x,u) x(1);
  b1 = mk('m','ode',1,f1,[],hh,[1;0],1);
  b3 = mk('src','static',1,[],[],src0,[],1);
  S = struct('C',[0 1],'T',2,'dt',0.01);  S.w = @(t) 0;   % u1 = y2(激励)
  S.blocks = [b1, b3];  Rf = hybrid_stack(S);          % 自由响应
  b1z = b1; b1z.x0 = [0;0];
  b3F = b3; b3F.h = srcF;
  S.blocks = [b1z, b3F];  Rp = hybrid_stack(S);        % 受迫响应
  S.blocks = [b1, b3F];  Rj = hybrid_stack(S);         % 联合
  err_sup = max(max(abs(Rf.Y + Rp.Y - Rj.Y)));
  tt = Rj.t;
  ya = 1.2*cos(2*tt) - 0.2*cos(3*tt);                  % 行向量
  err_ref = max(abs(Rj.Y(1,:) - ya));                  % ZOH O(dt) 语义
  fprintf('    混合引擎: 叠加 %.2g, 对解析 %.2g (ZOH O(dt))\n', err_sup, err_ref);
  ok = err_sup < 1e-12 && err_ref < 0.05;
  if ok, fprintf('  [PASS] 混合叠加引擎\n'); n_pass = n_pass + 1;
  else,  fprintf('  [FAIL] 混合叠加引擎\n'); n_fail = n_fail + 1; endif
catch err
  fprintf('  [FAIL] 混合叠加引擎 : %s\n', err.message); n_fail = n_fail + 1;
end

%% 17. 传递函数阶跃响应 — 二阶欠阻尼(zeta=0.4, wn=1)，理论超调 25.43%，末值 1
try
  [t17, y17] = tf_step(1, [1 0.8 1], 40, 8001);
  os17 = max(y17) - 1;
  fprintf('    阶跃响应: 峰值 %.4f, 末值 %.4f\n', max(y17), y17(end));
  ok = abs(os17 - 0.2543) < 0.005 && abs(y17(end) - 1) < 1e-3;
  if ok, fprintf('  [PASS] 传递函数阶跃响应\n'); n_pass = n_pass + 1;
  else,  fprintf('  [FAIL] 传递函数阶跃响应\n'); n_fail = n_fail + 1; end
catch err
  fprintf('  [FAIL] 传递函数阶跃响应 : %s\n', err.message); n_fail = n_fail + 1;
end

%% 18. TSP 多起点 2-opt — 单位正方形 4 城，最优巡回长度 4
try
  P = [0 0; 1 0; 1 1; 0 1];
  D18 = zeros(4, 4);
  for i = 1:4
    for j = 1:4
      D18(i, j) = norm(P(i, :) - P(j, :));
    end
  end
  [t18, L18] = tsp_2opt(D18);
  fprintf('    TSP 4 城: 巡回 %s, 长度 %.4f\n', mat2str(t18), L18);
  ok = abs(L18 - 4) < 1e-9 && numel(unique(t18)) == 4;
  if ok, fprintf('  [PASS] TSP 多起点 2-opt\n'); n_pass = n_pass + 1;
  else,  fprintf('  [FAIL] TSP 多起点 2-opt\n'); n_fail = n_fail + 1; end
catch err
  fprintf('  [FAIL] TSP 多起点 2-opt : %s\n', err.message); n_fail = n_fail + 1;
end

%% 19. Butterworth 设计 — 4 阶低通 30Hz@1000Hz：DC 增益 1，-3dB 落在 30Hz
try
  fs19 = 1000;
  [b19, a19] = butter_design(4, 30, fs19, 'low');
  H19 = @(fv) polyval(b19, exp(1i*2*pi*fv/fs19)) / polyval(a19, exp(1i*2*pi*fv/fs19));
  dc19 = abs(H19(0));
  db30 = 20*log10(abs(H19(30)));
  db60 = 20*log10(abs(H19(60)));
  fprintf('    低通: DC %.6f, |H(30)| %.3f dB, |H(60)| %.1f dB\n', dc19, db30, db60);
  ok = abs(dc19 - 1) < 1e-9 && abs(db30 + 3.0103) < 0.05 && db60 < -20;
  if ok, fprintf('  [PASS] Butterworth 低通设计\n'); n_pass = n_pass + 1;
  else,  fprintf('  [FAIL] Butterworth 低通设计\n'); n_fail = n_fail + 1; end
catch err
  fprintf('  [FAIL] Butterworth 低通设计 : %s\n', err.message); n_fail = n_fail + 1;
end

%% 20. 零相位滤波 — 30Hz 低通滤 10Hz 正弦，波形应与原信号重合（相位 0、幅值 1）
try
  fs20 = 1000;  t20 = (0:1/fs20:2-1/fs20)';
  x20 = sin(2*pi*10*t20);
  y20 = filtfilt0(b19, a19, x20);
  seg = 300:1700;                                  % 避开端点过渡带
  amp20 = max(y20(seg));
  dev20 = max(abs(y20(seg) - x20(seg)));           % 零相位 -> 逐点重合，不看峰位置
  fprintf('    零相位: 幅值 %.4f (原 1.0), 与原波形最大偏差 %.2e\n', amp20, dev20);
  ok = abs(amp20 - 1) < 0.02 && dev20 < 0.02;
  if ok, fprintf('  [PASS] 零相位滤波\n'); n_pass = n_pass + 1;
  else,  fprintf('  [FAIL] 零相位滤波\n'); n_fail = n_fail + 1; end
catch err
  fprintf('  [FAIL] 零相位滤波 : %s\n', err.message); n_fail = n_fail + 1;
end

%% 21. Hilbert 包络 — 纯正弦的包络应恒为 1
try
  e21 = hilbert_env(sin(2*pi*20*t20));
  emax = max(abs(e21(200:1800) - 1));
  fprintf('    包络: 与 1 的最大偏差 %.2e\n', emax);
  ok = emax < 1e-10;
  if ok, fprintf('  [PASS] Hilbert 包络\n'); n_pass = n_pass + 1;
  else,  fprintf('  [FAIL] Hilbert 包络\n'); n_fail = n_fail + 1; end
catch err
  fprintf('  [FAIL] Hilbert 包络 : %s\n', err.message); n_fail = n_fail + 1;
end

%% 22. 峰值检测 — 已知 3 个峰（高 1/2/1.5），位置 2/5/9
try
  [pv22, loc22] = find_peaks_simple([0 1 0 0 2 0 0 0 1.5 0], 0.5);
  fprintf('    峰值: 位置 %s, 高度 %s\n', mat2str(loc22(:)'), mat2str(pv22(:)'));
  ok = isequal(loc22(:)', [2 5 9]) && isequal(pv22(:)', [1 2 1.5]);
  if ok, fprintf('  [PASS] 峰值检测\n'); n_pass = n_pass + 1;
  else,  fprintf('  [FAIL] 峰值检测\n'); n_fail = n_fail + 1; end
catch err
  fprintf('  [FAIL] 峰值检测 : %s\n', err.message); n_fail = n_fail + 1;
end

%% 23. RK4 — 谐振子 x''=-4x，10s 末值与解析 cos(2t) 对比 + 收敛阶约 4
try
  f23 = @(t, x) [x(2); -4*x(1)];
  [~, X23] = rk4_integrate(f23, [0 10], [1; 0], 4000);
  e23 = abs(X23(1, end) - cos(20));
  [~, X23b] = rk4_integrate(f23, [0 10], [1; 0], 8000);
  e23b = abs(X23b(1, end) - cos(20));
  p23 = log2(e23 / max(1e-30, e23b));
  fprintf('    RK4: 末值误差 %.2e, 步长减半收敛阶 %.2f\n', e23, p23);
  ok = e23 < 1e-8 && abs(p23 - 4) < 0.6;
  if ok, fprintf('  [PASS] RK4 积分器\n'); n_pass = n_pass + 1;
  else,  fprintf('  [FAIL] RK4 积分器\n'); n_fail = n_fail + 1; end
catch err
  fprintf('  [FAIL] RK4 积分器 : %s\n', err.message); n_fail = n_fail + 1;
end

%% 24. Newmark — 无阻尼自由振动 m=1,k=100,x0=1，与 cos(10t) 对比
try
  [t24, x24] = newmark_sdof(1, 0, 100, 0, 0.001, 1, 0);
  e24 = max(abs(x24 - cos(10*t24)));
  fprintf('    Newmark: 与解析解最大偏差 %.2e, 末值 %.6f\n', e24, x24(end));
  ok = e24 < 1e-4;
  if ok, fprintf('  [PASS] Newmark-beta 积分\n'); n_pass = n_pass + 1;
  else,  fprintf('  [FAIL] Newmark-beta 积分\n'); n_fail = n_fail + 1; end
catch err
  fprintf('  [FAIL] Newmark-beta 积分 : %s\n', err.message); n_fail = n_fail + 1;
end

%% 25. 剖面似然的 Lmax 参考 — 故意给坏初值，D 不得出现负值、区间不得被带偏
try
  M = lik_shapes('smooth');
  bad0 = [M.hi(1) - 0.1 * (M.hi(1) - M.lo(1)); M.hi(2) - 0.1 * (M.hi(2) - M.lo(2))];
  P = lik_profile(M.loglik, bad0, 1, M.lo, M.hi, 21, struct('nstart', 2));
  dmin = min(P.D);
  se25 = 1.96 * sqrt(0.030);
  ci_err = max(abs(P.int95 - [0.8 - se25; 0.8 + se25]));
  fprintf('    剖面(坏初值 %s): D 最小 %.3e, 判定 %s, 区间 [%.3f, %.3f], 与解析差 %.3f\n', ...
          mat2str(bad0', 3), dmin, P.class, P.int95(1), P.int95(2), ci_err);
  ok = dmin >= -1e-6 && strcmp(P.class, 'identifiable') && ci_err < 0.10;
  if ok, fprintf('  [PASS] 剖面似然全局极大参考\n'); n_pass = n_pass + 1;
  else,  fprintf('  [FAIL] 剖面似然全局极大参考\n'); n_fail = n_fail + 1; end
catch err
  fprintf('  [FAIL] 剖面似然全局极大参考 : %s\n', err.message); n_fail = n_fail + 1;
end

%% 汇总
fprintf('\n==== 回归测试汇总: %d PASS / %d FAIL ====\n', n_pass, n_fail);
