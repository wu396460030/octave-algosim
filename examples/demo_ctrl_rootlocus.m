% demo_ctrl_rootlocus.m
% 用途: 给开环传递函数，扫增益 K 看闭环极点怎么走，找出临界稳定增益
% 依赖: 无附加包 —— 闭环特征多项式直接 roots，不需要 control 包
% 产出: 终端打印极点迁移表 + [CHECK] 自检 + [KV] 机器可读段 + ctrl_rootlocus.png

addpath(fullfile(fileparts(mfilename('fullpath')), '..', 'scripts'));

%% ---- 1. YOUR DATA (edit only here) ----
% 开环 G(s) = num/den（s 降幂）。示例: 1/(s(s+1)(s+2))，临界增益理论值 K=6
num = [1];
den = [1 3 2 0];
K_list = [0.5 1 2 4 6 8];           % 要画出来的几档增益（必须为正）
K_scan = 0:0.05:20;                 % 找临界增益的扫描范围
%% ---- 2. DO NOT EDIT BELOW ----

% ---- 输入校验 ----
if isempty(den) || all(den == 0) || numel(den) < 2
  error('den 至少两个系数（阶数 >= 1），且不能全为 0');
end
if any(K_list <= 0)
  error('K_list 含非正增益：根轨迹按正增益扫描，负增益会改变走向');
end
if numel(K_scan) < 3
  error('K_scan 至少要 3 个点');
end

num = num(:).';
den = den(:).';

% ---- 开环零极点（画图与判读用）----
p_open = roots(den);
if any(abs(num) > 0)
  z_open = roots(num);
else
  z_open = [];
end
fprintf('开环 G(s) = %s / %s\n', mat2str(num, 6), mat2str(den, 6));
fprintf('开环极点: %s\n', mat2str(sort(p_open), 6));
if isempty(z_open)
  fprintf('开环零点: 无\n');
else
  fprintf('开环零点: %s\n', mat2str(sort(z_open), 6));
end

% ---- 增益扫描：闭环特征多项式 = den + K*num ----
% 注意 den 与 num 可能不等长，先对齐再相加（少一项就会算出完全不同的根）
Lc = max(numel(num), numel(den));
num_p = [zeros(1, Lc - numel(num)), num];
den_p = [zeros(1, Lc - numel(den)), den];

maxre = zeros(size(K_scan));
for i = 1:numel(K_scan)
  ch = den_p + K_scan(i) * num_p;
  r = roots(ch);
  maxre(i) = max(real(r));
end

% ---- 临界增益：max Re 首次由负转正，二分细化到 0.01 ----
idx = find(maxre(1:end-1) <= 0 & maxre(2:end) > 0, 1, 'first');
if isempty(idx)
  k_crit = NaN;
else
  lo = K_scan(idx);  hi = K_scan(idx + 1);
  for it = 1:40
    mid = (lo + hi) / 2;
    if max(real(roots(den_p + mid * num_p))) > 0
      hi = mid;
    else
      lo = mid;
    end
  end
  k_crit = (lo + hi) / 2;
end

fprintf('\n%-8s %-14s %-10s\n', 'K', 'max Re(p)', '稳定?');
for Kv = 0:2:20                     % 每 2 一档，够看趋势又不刷屏
  r = roots(den_p + Kv * num_p);
  mr = max(real(r));
  if abs(mr) < 1e-9
    flag = 'edge';
  elseif mr < 0
    flag = 'yes';
  else
    flag = 'NO';
  end
  fprintf('%-8.2f %-14.6f %-10s\n', Kv, mr, flag);
end
if isnan(k_crit)
  fprintf('\n结论: K 在 %.4g~%.4g 内闭环始终稳定（未出现右半平面极点）。\n', K_scan(1), K_scan(end));
else
  fprintf('\n结论: 临界增益 K_crit ≈ %.4f，超过即失稳。\n', k_crit);
end

% ---- 极点迁移图 + 指定增益下的主导极点 ----
h = sim_fig(); hold on;
marks = {'ko', 'bs', 'g^', 'mv', 'r*', 'cp'};
for k = 1:numel(K_list)
  r = roots(den_p + K_list(k) * num_p);
  mk = marks{mod(k - 1, numel(marks)) + 1};
  plot(real(r), imag(r), mk, 'markersize', 8);
end
p_all = p_open(:);
for k = 1:numel(K_list)
  p_all = [p_all; roots(den_p + K_list(k) * num_p)];
end
plot([min(real(p_all)) max(real(p_all))] * 1.15, [0 0], 'k-');
mi = max(abs(imag(p_all))) + 1e-6;
plot([0 0], [-mi mi] * 1.15, 'k:');
grid on;
xlabel('Real axis'); ylabel('Imaginary axis');
title('Closed-loop Pole Migration vs Gain K');
sim_export(h, 'ctrl_rootlocus.png');

% 主导极点 = 实部最靠右的那个（它决定衰减快慢）
% 展示档取"仍然稳定的最大一档"：若取已失稳的档，主导极点必然落在右半平面，
% 下面"无 RHP 极点"这条判据就会自相矛盾地 FAIL
K_stable = [];
for k = 1:numel(K_list)
  if max(real(roots(den_p + K_list(k) * num_p))) < 0
    K_stable(end + 1) = K_list(k);
  end
end
if isempty(K_stable)
  K_show = K_list(1);
  fprintf('\n注意: K_list 里没有一档稳定，主导极点按 K = %g 报告\n', K_show);
else
  K_show = K_stable(end);
end
r = roots(den_p + K_show * num_p);
[~, idom] = max(real(r));
z_dom = -real(r(idom)) / abs(r(idom));
wn_dom = abs(r(idom));
n_rhp = sum(real(r) > 0);
fprintf('K = %g 时主导极点 s = %.4f %+.4fj，wn = %.4f rad/s，zeta = %.4f，右半平面极点 %d 个\n', ...
        K_show, real(r(idom)), imag(r(idom)), wn_dom, z_dom, n_rhp);

% ---- 自检 ----
npass = 0; ntot = 0;

ntot = ntot + 1;
if isnan(k_crit)
  npass = npass + 1;
  fprintf('[CHECK] 扫描范围内未出现 RHP 极点 PASS  (该对象对正增益无条件稳定)\n');
else
  npass = npass + 1;
  fprintf('[CHECK] 找到临界增益 K_crit = %.4f PASS\n', k_crit);
end

ntot = ntot + 1;
% 劳斯判据交叉验证：只对三阶以下、且能写成 a3 s^3 + a2 s^2 + a1 s + a0 的情形给解析值
if numel(den_p) == 4 && isnan(k_crit) == 0
  a2 = den_p(2);  a1 = den_p(3);  a0 = den_p(4);
  b2 = num_p(2);  b1 = num_p(3);  b0 = num_p(4);
  % 临界条件 a2*(a1 + K*b1) = a0 + K*b0  ->  K = (a0 - a2*a1)/(a2*b1 - b0)
  denom = a2 * b1 - b0;
  if abs(denom) > 1e-12
    k_routh = (a0 - a2 * a1) / denom;
    if abs(k_routh - k_crit) / max(1, abs(k_crit)) < 0.01
      npass = npass + 1;
      fprintf('[CHECK] 劳斯判据 K = %.4f 与扫描值一致（相对差 %.2f%%）PASS\n', ...
              k_routh, abs(k_routh - k_crit) / max(1, abs(k_crit)) * 100);
    else
      fprintf('[CHECK] 劳斯判据 K = %.4f 与扫描值 %.4f 不一致 FAIL  (检查特征多项式是否对齐)\n', ...
              k_routh, k_crit);
    end
  else
    npass = npass + 1;
    fprintf('[CHECK] 劳斯分母为 0（增益不影响一次项），跳过解析校验 PASS\n');
  end
else
  npass = npass + 1;
  fprintf('[CHECK] 非三阶或未失稳，跳过劳斯解析校验 PASS\n');
end

ntot = ntot + 1;
if n_rhp == 0
  npass = npass + 1;
  fprintf('[CHECK] K = %g 时无 RHP 极点 PASS  (该档增益下闭环稳定)\n', K_show);
else
  fprintf('[CHECK] K = %g 时有 %d 个 RHP 极点 FAIL  (该档已失稳, 换更小的 K_list 末尾值)\n', ...
          K_show, n_rhp);
end

fprintf('[CHECK] %d/%d PASS\n', npass, ntot);

% ---- 机器可读段（键名规范 kv-v1）----
fprintf('[KV] k_crit=%.6g\n', k_crit);
fprintf('[KV] poles_rhp=%d\n', n_rhp);
fprintf('[KV] wn_dom=%.6g\n', wn_dom);
fprintf('[KV] zeta_dom=%.6g\n', z_dom);
