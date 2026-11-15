% demo_graph_assign.m
% 用途: 给 n×n 代价矩阵（人 × 任务），求最小总代价的指派方案，并与穷举最优对照
% 依赖: 包内 scripts/hungarian.m；出图走 sim_fig（Octave/MATLAB 通用）
% 产出: 终端打印指派表与总代价 + [CHECK] 自检 + [KV] 机器可读段 + graph_assign.png

addpath(fullfile(fileparts(mfilename('fullpath')), '..', 'scripts'));

%% ---- 1. YOUR DATA (edit only here) ----
% cost(i,j) = 第 i 个人做第 j 项任务的代价；必须方阵，行列数相同
cost = [9 2 7 8 3;
        6 4 3 7 1;
        5 8 1 8 4;
        7 6 9 4 1;
        8 5 2 9 6];
%% ---- 2. DO NOT EDIT BELOW ----

% ---- 输入校验：说清哪里错、怎么改 ----
if isempty(cost)
  error('代价矩阵为空');
end
if size(cost, 1) ~= size(cost, 2)
  error(['代价矩阵不是方阵（%d×%d）。人数与任务数不等时，先补虚拟行或虚拟列（补 0 表示' ...
         '可以闲着），再调用本 demo'], size(cost, 1), size(cost, 2));
end
if any(isnan(cost(:)))
  error(['代价矩阵含 NaN。若 CSV 第 1 行是表头，dlmread 第 3 个参数要写 1（跳过 1 行）；' ...
         '无表头则写 0']);
end
if any(~isfinite(cost(:)))
  error('代价矩阵含 Inf：把"禁止指派"改成一个大数（如 1e6），不要用 Inf');
end
n = size(cost, 1);
if n < 2
  error('只有 %d 阶：1 人 1 任务无需指派', n);
end
if any(cost(:) < 0)
  warning('代价矩阵含负值：负代价下"最小总代价"可能对应多解，请确认业务含义');
end

% ---- 匈牙利算法求最优指派 ----
[assignment, total_cost] = hungarian(cost);

% ---- 自洽：逐项累加 ----
sum_check = 0;
for i = 1:n
  sum_check = sum_check + cost(i, assignment(i));
end

% ---- 最优性：n<=8 时穷举全部排列对照（8! = 40320，秒级）----
best_bf = Inf;
nperm = 0;
if n <= 8
  P = perms(1:n);
  nperm = size(P, 1);
  for r = 1:nperm
    c = 0;
    for i = 1:n
      c = c + cost(i, P(r, i));
    end
    if c < best_bf
      best_bf = c;
    end
  end
else
  warning('n = %d > 8，跳过穷举校验（%d! 太大）；最优性只能信算法本身', n, n);
end

fprintf('指派问题：%d 人 %d 任务\n', n, n);
fprintf('最优指派（代理人 -> 任务 -> 代价）：\n');
for i = 1:n
  fprintf('  人 %d -> 任务 %d    代价 %g\n', i, assignment(i), cost(i, assignment(i)));
end
fprintf('最小总代价 = %g\n', total_cost);
if n <= 8
  fprintf('穷举对照：%d 种排列，最优 = %g，差距 = %g\n', nperm, best_bf, total_cost - best_bf);
end

% ---- 出图：每人的实际代价 + 平均线 ----
h = sim_fig();
ac = zeros(n, 1);
for i = 1:n
  ac(i) = cost(i, assignment(i));
end
bar(1:n, ac, 0.6); hold on;
plot([0.4 n + 0.6], [total_cost / n total_cost / n], 'r--', 'linewidth', 1.4);
grid on;
xlabel('agent'); ylabel('assigned cost');
title(sprintf('Assignment  n = %d   total = %g', n, total_cost));
sim_export(h, 'graph_assign.png');

% ---- 自检 ----
npass = 0; ntot = 0;

ntot = ntot + 1;
if numel(unique(assignment)) == n && all(assignment >= 1) && all(assignment <= n)
  npass = npass + 1;
  fprintf('[CHECK] 指派是 1..%d 的排列（每任务恰好一人）PASS\n', n);
else
  fprintf(['[CHECK] 指派不是合法排列（%s）FAIL  ' ...
           '(有人被派了同一任务，或编号越界)\n'], mat2str(assignment'));
end

ntot = ntot + 1;
if abs(sum_check - total_cost) < 1e-9
  npass = npass + 1;
  fprintf('[CHECK] 逐项代价累加 = %g 与总代价一致 PASS\n', sum_check);
else
  fprintf('[CHECK] 逐项累加 %g != 总代价 %g FAIL\n', sum_check, total_cost);
end

ntot = ntot + 1;
if n <= 8
  if abs(total_cost - best_bf) < 1e-9
    npass = npass + 1;
    fprintf('[CHECK] 与穷举最优 %g 完全一致（%d 种排列全查过）PASS\n', best_bf, nperm);
  else
    fprintf(['[CHECK] 总代价 %g > 穷举最优 %g，差距 %g FAIL  ' ...
             '(匈牙利实现有问题，请报告这个算例)\n'], total_cost, best_bf, total_cost - best_bf);
  end
else
  fprintf('[CHECK] n = %d > 8，穷举校验跳过（未验证项）\n', n);
end

fprintf('[CHECK] %d/%d PASS\n', npass, ntot);

% ---- 机器可读段（键名规范 kv-v1）----
fprintf('[KV] cost_total=%.6g\n', total_cost);
for i = 1:n
  fprintf('[KV] assign_%d=%d\n', i, assignment(i));
end
