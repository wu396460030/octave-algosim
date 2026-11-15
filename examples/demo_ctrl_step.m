% demo_ctrl_step.m
% 用途: 给一段实测阶跃响应（时间 t、响应 y），提取超调/上升时间/调节时间/稳态值，并反推等效二阶参数
% 依赖: 无附加包 —— 只用内建函数；出图走包内 sim_fig（Octave/MATLAB 通用）
% 产出: 终端打印时域指标 + [CHECK] 自检 + [KV] 机器可读段 + ctrl_step.png

addpath(fullfile(fileparts(mfilename('fullpath')), '..', 'scripts'));

%% ---- 1. YOUR DATA (edit only here) ----
t = 0:0.05:2.0;                     % 采样时间（秒），必须与 y 等长
y = [0.0000 0.0389 0.1464 0.3092 0.4726 0.6539 0.8308 0.9796 ...
     1.0842 1.1800 1.2267 1.2485 1.2420 1.2285 1.1929 1.1561 ...
     1.1194 1.0715 1.0202 0.9887 0.9579 0.9544 0.9407 0.9397 ...
     0.9350 0.9400 0.9563 0.9618 0.9791 0.9960 0.9949 1.0106 ...
     1.0064 1.0134 1.0225 1.0230 1.0124 1.0014 1.0127 1.0050 ...
     1.0071];
% 大量点：注释掉上面两行，改用下面这行读 CSV（第 3 个参数 = 跳过几行表头）
% d = dlmread('step.csv', ',', 1, 0); t = d(:,1); y = d(:,2);
tol_pct = 2;                        % 调节时间误差带（%）：工程常用 2 或 5
%% ---- 2. DO NOT EDIT BELOW ----

% ---- 输入校验：说清哪里错、怎么改 ----
if numel(t) ~= numel(y)
  error('t 与 y 长度不一致（%d vs %d）：请检查是否漏填一行，或 CSV 少了一列', numel(t), numel(y));
end
if any(isnan(y)) || any(isnan(t))
  error(['数据含 NaN。若 CSV 第 1 行是表头，dlmread 第 3 个参数要写 1（跳过 1 行）；' ...
         '无表头则写 0']);
end
if any(~isfinite(y)) || any(~isfinite(t))
  error('数据含 Inf：请检查是否把"没采到"填成了 Inf');
end
if numel(t) < 8
  error('只有 %d 个点，时域指标至少需要 8 个点（覆盖上升段与稳态段）', numel(t));
end
if numel(unique(t)) < numel(t)
  error('时间列有重复值：同一次阶跃只能有一个时间轴，请剔除重复采样');
end

[t, isrt] = sort(t);  y = y(isrt);   % 升序排列，输入乱序也能算
n = numel(y);
dt = median(diff(t));

% ---- 稳态值：取末 10% 段均值，不用末点（末点可能还在爬） ----
n_tail = max(3, round(0.10 * n));
yss = mean(y(end - n_tail + 1:end));
if abs(yss) < 1e-12
  error('末段均值为 0，无法定标：请确认响应是否已经离开零位，或改用增量（y - y(1)）');
end

% ---- 时域指标 ----
[ypeak, ipk] = max(y);
overshoot = (ypeak - yss) / abs(yss) * 100;

band = abs(yss) * tol_pct / 100;
idx_out = find(abs(y - yss) > band, 1, 'last');
if isempty(idx_out)
  ts = 0;
elseif idx_out >= n - 1
  ts = NaN;                          % 末尾仍在误差带外 -> 没收敛
else
  ts = t(idx_out + 1);
end

i10 = find(y >= 0.1 * yss, 1, 'first');
i90 = find(y >= 0.9 * yss, 1, 'first');
if isempty(i10) || isempty(i90) || i90 <= i10
  tr = NaN;
else
  tr = t(i90) - t(i10);
end

% ---- 反推等效二阶参数：超调 -> 阻尼比；峰值时刻 -> 自然频率 ----
if overshoot > 0.1
  lr = log(overshoot / 100);
  zeta = -lr / sqrt(pi^2 + lr^2);
else
  zeta = 1;                          % 无超调时不区分临界/过阻尼
end
tp = t(ipk);
if zeta < 1 && ipk > 1 && ipk < n
  wn = pi / (tp * sqrt(1 - zeta^2));
else
  wn = NaN;
end

fprintf('实测阶跃响应：%d 个点，采样间隔 %.4g s，时长 %.4g s\n', n, dt, t(end) - t(1));
fprintf('稳态值 yss = %.6g\n', yss);
fprintf('超调量 = %.4g %%   上升时间(10%%->90%%) = %.4g s\n', overshoot, tr);
fprintf('调节时间(%g%% 带) = %.4g s   峰值 %.6g @ t = %.4g s\n', tol_pct, ts, ypeak, tp);
fprintf('等效二阶：阻尼比 zeta = %.4g   自然频率 wn = %.4g rad/s\n', zeta, wn);

% ---- 出图（图内文字用 ASCII：headless PNG 导出会丢 CJK 字形）----
h = sim_fig();
plot(t, y, 'b-', 'linewidth', 1.6); hold on;
plot(t, yss * ones(size(t)), 'k--', 'linewidth', 1);
plot(t, (yss + band) * ones(size(t)), 'r:', 'linewidth', 1);
plot(t, (yss - band) * ones(size(t)), 'r:', 'linewidth', 1);
plot(t(ipk), ypeak, 'ro', 'markersize', 7);
grid on;
xlabel('Time (s)'); ylabel('Response');
title(sprintf('Step Response   OS = %.1f%%   ts = %.3f s', overshoot, ts));
sim_export(h, 'ctrl_step.png');

% ---- 自检：每条判据一行，用户据此判断"这组数据能不能这么读"----
npass = 0; ntot = 0;

ntot = ntot + 1;
tail = y(end - n_tail + 1:end);
d_tail = (max(tail) - min(tail)) / abs(yss) * 100;
if d_tail <= 3
  npass = npass + 1;
  fprintf('[CHECK] 末段波动 %.3f%% <= 3%% PASS  (末段已平稳)\n', d_tail);
else
  fprintf(['[CHECK] 末段波动 %.3f%% > 3%% FAIL  (还没收敛就取了均值: ' ...
           '把采样时长拉长, 或确认阶跃是否真的加上了)\n'], d_tail);
end

ntot = ntot + 1;
if ipk < n - 1
  npass = npass + 1;
  fprintf('[CHECK] 峰值在 t = %.4g s（序列末尾前 %d 个点）PASS  (已过峰, 稳态值可信)\n', tp, n - 1 - ipk);
else
  fprintf(['[CHECK] 峰值落在序列末尾（t = %.4g s）FAIL  ' ...
           '(响应还在爬升, 这根本不叫峰值: 把采样时长拉到趋于平稳以后, ' ...
           '此时 yss 与超调都不可信)\n'], tp);
end

ntot = ntot + 1;
if overshoot > 1
  npass = npass + 1;
  fprintf('[CHECK] 超调 %.3f%% > 1%% PASS  (欠阻尼特征明显, zeta 可辨识)\n', overshoot);
else
  fprintf(['[CHECK] 超调 %.3f%% <= 1%% FAIL  (无明显超调: 系统接近临界/过阻尼, ' ...
           'zeta 只能报 1, 二阶参数辨识无意义)\n'], overshoot);
end

ntot = ntot + 1;
if ~isfinite(wn)
  fprintf(['[CHECK] 无法确定 wn FAIL  (峰值不在序列内部, 反推不出自然频率: ' ...
           '先按上一条把采样时长补够; 若数据本身无超调, 二阶参数辨识不适用)\n']);
elseif wn * dt <= 0.5 * pi
  npass = npass + 1;
  fprintf('[CHECK] wn*dt = %.4f <= 1.571 PASS  (采样率足以刻画振荡)\n', wn * dt);
else
  fprintf(['[CHECK] wn*dt = %.4f > 1.571 FAIL  (采样太疏: 每个振荡周期不足 4 点, ' ...
           '峰值位置不可信, 请提高采样率)\n'], wn * dt);
end

fprintf('[CHECK] %d/%d PASS\n', npass, ntot);

% ---- 机器可读段（键名规范 kv-v1）----
fprintf('[KV] overshoot=%.6g\n', overshoot);
fprintf('[KV] ts_s=%.6g\n', ts);
fprintf('[KV] tr_s=%.6g\n', tr);
fprintf('[KV] yss=%.6g\n', yss);
fprintf('[KV] zeta=%.6g\n', zeta);
fprintf('[KV] wn_rad_s=%.6g\n', wn);
