% demo_stat_lik_surface.m
% 用途: 给一批观测值 + "服从正态分布"这个模型，画出 (mu, sigma) 的似然面，给出点估计、曲率诊断与 95% 置信区间
% 依赖: 无附加包；lik_surface / sim_fig / sim_export 走包内 scripts
% 产出: 终端打印 MLE / 曲率比 / 区间 / 形态判定 + [CHECK] 自检 + [KV] 机器可读段 + stat_lik_surface.png
%
% 适用: 手上一批测量值，想知道"均值多少、波动多大"，以及这个结论的不确定度有多大。
%       曲面光滑单峰才说明"一个中心 + 一个宽度"描述得了这批数据；出现多峰或山脊，
%       说明还有别的结构（两批混在一起、或参数之间互相顶替）。

addpath(fullfile(fileparts(mfilename('fullpath')), '..', 'scripts'));

%% ---- 1. YOUR DATA (edit only here) ----
x = [8.8456 8.8095 9.7013 9.2191 9.8321 9.7269 10.1263 10.3787 11.5481 11.4680 ...
     9.3632 9.6378 11.7014 6.8466 8.3436 11.5906 11.4118 10.2108 13.2729 10.1575 ...
     12.2220 11.8247 8.4030 11.2491 10.0220 8.6075 11.1451 10.8738 9.2185 11.9731];
conf = 0.95;                 % 置信水平
%% ---- 2. DO NOT EDIT BELOW ----

% ---- 输入校验：说清哪里错、怎么改 ----
x = x(:);
n = numel(x);
if n < 5
  error('只有 %d 个观测，至少 5 个才谈得上"波动有多大"', n);
end
if any(~isfinite(x))
  error(['观测含 NaN/Inf。若 CSV 第 1 行是表头，dlmread 第 3 个参数要写 1；无表头写 0']);
end
if std(x) == 0
  error('全部观测相同（标准差为 0），sigma 不可辨识，没法画似然面');
end
if conf <= 0 || conf >= 1
  error('conf 必须在 (0,1) 内，现在 %g（要 95%% 就写 0.95）', conf);
end

% ---- 1. 对数似然：正态，两个未知参数 (mu, sigma) ----
xb = mean(x);
s  = std(x);                        % 样本标准差（除以 n-1）
loglik = @(th) -n * log(th(2)) ...
                - 0.5 * sum((x - th(1)).^2) / th(2)^2 ...
                - 0.5 * n * log(2 * pi);

% ---- 2. 网格：均值取 ±4 个样本标准差，sigma 取 0.25~2.5 倍 ----
g.lo = [xb - 4 * s; 0.25 * s];
g.hi = [xb + 4 * s; 2.50 * s];
g.n  = [61; 61];
S = lik_surface(loglik, g, struct('conf', conf));

mu_hat = S.th_hat(1);
sg_hat = S.th_hat(2);
ell_max = S.Lmax;
curv = S.diag.ratio;

% 解析 MLE：mu 用样本均值，sigma 用 n 归一（不是 n-1）
mu_ana = xb;
sg_ana = s * sqrt((n - 1) / n);

% 解析 Wald 区间（二维联合区域内投影，k = sqrt(chi2inv(conf, 2)) = 2.448）
k2 = 2.4481;
ci_mu_ana = [mu_ana - k2 * sg_ana / sqrt(n), mu_ana + k2 * sg_ana / sqrt(n)];

fprintf('观测 %d 个，样本均值 %.6g，样本标准差 %.6g（除以 n-1）\n', n, xb, s);
fprintf('似然面 %d x %d = %d 点，形态判定 = %s\n', g.n(1), g.n(2), prod(g.n), S.shape);
fprintf('点估计: mu = %.6g（解析 MLE %.6g，差 %.3e）\n', mu_hat, mu_ana, abs(mu_hat - mu_ana));
fprintf('        sigma = %.6g（解析 MLE %.6g，差 %.3e）\n', sg_hat, sg_ana, abs(sg_hat - sg_ana));
fprintf('曲率比（Fisher 信息最大/最小特征值）= %.4g\n', curv);
fprintf('%g%% 置信区间（由峰处 Hessian 反演）：\n', 100 * conf);
fprintf('  mu    = [%.6g, %.6g]   解析 Wald = [%.6g, %.6g]\n', ...
        S.ci95(1, 1), S.ci95(1, 2), ci_mu_ana(1), ci_mu_ana(2));
fprintf('  sigma = [%.6g, %.6g]\n', S.ci95(2, 1), S.ci95(2, 2));
fprintf('峰值对数似然 %.6g，95%% 置信域占网格 %.2f%%\n', ell_max, 100 * S.diag.frac95);

% ---- 正态性检验：似然面只说"最像的正态在哪"，说不出"正态根本不合适" ----
% 单样本 KS 统计量 D = max|经验分布 - 拟合正态分布|，5% 临界值约 1.36/sqrt(n)
xs = sort(x);
F_emp = ((1:n)' - 0.5) / n;
F_fit = 0.5 * (1 + erf((xs - mu_hat) / (max(sg_hat, 1e-12) * sqrt(2))));
ks_d = max(abs(F_emp - F_fit));
ks_crit = 1.36 / sqrt(n);
fprintf('正态性: KS 统计量 D = %.4f（5%% 临界值 %.4f）\n', ks_d, ks_crit);

% ---- 出图：相对似然降 D=2(Lmax-L) 的等高线 ----
h1 = sim_fig();
contour(S.A, S.B, S.D, [2.30 5.99 11.83]);
hold on;
plot(mu_hat, sg_hat, 'kp', 'markersize', 12, 'markerfacecolor', 'k');
plot([mu_ana mu_ana], [0.2 * s, 2.6 * s], 'r--', 'linewidth', 1.0);
grid on; xlabel('mu'); ylabel('sigma');
title('Likelihood surface: D = 2(Lmax - L), contours at 68/95/99.5%');
sim_export(h1, 'stat_lik_surface.png');

% ---- 自检 ----
npass = 0; ntot = 0;

% 网格步长（判断峰是否被网格量化）
dmu = (g.hi(1) - g.lo(1)) / (g.n(1) - 1);
dsg = (g.hi(2) - g.lo(2)) / (g.n(2) - 1);

ntot = ntot + 1;
if abs(mu_hat - mu_ana) <= dmu && abs(sg_hat - sg_ana) <= dsg
  npass = npass + 1;
  fprintf(['[CHECK] 网格峰与解析 MLE 相差 (%.3e, %.3e)，不超过一个网格步长 ' ...
           '(%.3e, %.3e) PASS\n'], abs(mu_hat - mu_ana), abs(sg_hat - sg_ana), dmu, dsg);
else
  fprintf(['[CHECK] 网格峰与解析 MLE 相差 (%.3e, %.3e)，超过网格步长 (%.3e, %.3e) FAIL  ' ...
           '(峰被网格锁住了：把 g.n 加大到 121，或缩小 g.lo/g.hi 的范围)\n'], ...
          abs(mu_hat - mu_ana), abs(sg_hat - sg_ana), dmu, dsg);
end

ntot = ntot + 1;
if mu_hat > g.lo(1) + 2 * dmu && mu_hat < g.hi(1) - 2 * dmu ...
   && sg_hat > g.lo(2) + 2 * dsg && sg_hat < g.hi(2) - 2 * dsg
  npass = npass + 1;
  fprintf('[CHECK] 峰在网格内部，置信域没被边界切断 PASS\n');
else
  fprintf(['[CHECK] 峰贴到网格边界 FAIL  ' ...
           '(范围开窄了：把 g.lo/g.hi 放宽，否则区间是假的)\n']);
end

ntot = ntot + 1;
if strcmp(S.shape, 'smooth')
  npass = npass + 1;
  fprintf('[CHECK] 形态 %s（曲率比 %.4g < 30）PASS  (一个中心 + 一个宽度就描述得了这批数据)\n', ...
          S.shape, curv);
elseif strcmp(S.shape, 'ridge')
  fprintf(['[CHECK] 形态 ridge（曲率比 %.4g >= 30）FAIL  ' ...
           '(存在弱约束方向: mu 与 sigma 在互相顶替，' ...
           '常见于数据只覆盖分布的一小段；加样本或扩大取值范围)\n'], curv);
elseif strcmp(S.shape, 'multimodal')
  fprintf(['[CHECK] 形态 multimodal（%d 个可分辨峰）FAIL  ' ...
           '(数据里有不止一个中心: 多半是两批不同来源混在一起，先分组再各拟合一次)\n'], ...
          S.npeaks);
else
  fprintf(['[CHECK] 形态 %s（曲率比 %.4g）FAIL  ' ...
           '(参数近乎不可辨识: 这批数据对 sigma 几乎没有信息)\n'], S.shape, curv);
end

ntot = ntot + 1;
w_num = S.ci95(1, 2) - S.ci95(1, 1);
w_ana = ci_mu_ana(2) - ci_mu_ana(1);
if abs(w_num - w_ana) / w_ana < 0.2
  npass = npass + 1;
  fprintf('[CHECK] mu 区间宽 %.6g 与解析 Wald %.6g 相差 %.1f%% < 20%% PASS  (Hessian 反演可信)\n', ...
          w_num, w_ana, 100 * abs(w_num - w_ana) / w_ana);
else
  fprintf(['[CHECK] mu 区间宽 %.6g 与解析 Wald %.6g 相差 %.1f%% >= 20%% FAIL  ' ...
           '(峰附近不是二次形: 曲率被离群点带偏，先剔除离群点或改用剖面似然)\n'], ...
          w_num, w_ana, 100 * abs(w_num - w_ana) / w_ana);
end

ntot = ntot + 1;
if ks_d < ks_crit
  npass = npass + 1;
  fprintf('[CHECK] 正态性 KS D = %.4f < %.4f PASS  (这批数据和正态分布不矛盾)\n', ks_d, ks_crit);
else
  fprintf(['[CHECK] 正态性 KS D = %.4f >= %.4f FAIL  ' ...
           '(形状不是正态: 双峰、偏态或离群点。似然面给出的 mu/sigma 只是"最像的正态"，' ...
           '不代表描述得了这批数据——先画直方图，双峰就分组各自拟合)\n'], ks_d, ks_crit);
end

fprintf('[CHECK] %d/%d PASS\n', npass, ntot);

% ---- 机器可读段（键名规范 kv-v1）----
fprintf('[KV] ell_max=%.6g\n', ell_max);
fprintf('[KV] mu_hat=%.6g\n', mu_hat);
fprintf('[KV] sigma_hat=%.6g\n', sg_hat);
fprintf('[KV] curv_ratio=%.6g\n', curv);
fprintf('[KV] ks_d=%.6g\n', ks_d);
fprintf('[KV] ci_lo_mu=%.6g\n', S.ci95(1, 1));
fprintf('[KV] ci_hi_mu=%.6g\n', S.ci95(1, 2));
fprintf('[KV] n_obs=%d\n', n);
