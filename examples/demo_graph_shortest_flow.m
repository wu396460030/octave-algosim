% demo_graph_shortest_flow.m
% 用途: 给一张运输网络的边表（起点/终点/成本/容量），求最短路、最大流与最小割
% 依赖: 包内 scripts/dijkstra.m, maxflow.m；出图走 sim_fig（Octave/MATLAB 通用）
% 产出: 终端打印路径、流量分配、割集 + [CHECK] 自检 + [KV] 机器可读段 + graph_shortest_flow.png

addpath(fullfile(fileparts(mfilename('fullpath')), '..', 'scripts'));

%% ---- 1. YOUR DATA (edit only here) ----
% 边表：每行 = [起点 终点 单位成本 容量]；节点编号从 1 开始、必须连续
E = [1 2 4 10;
     1 3 2  8;
     2 4 5  6;
     3 2 1  4;
     3 4 7  9;
     4 5 3 12];
src = 1;   % 起点
dst = 5;   % 终点
%% ---- 2. DO NOT EDIT BELOW ----

% ---- 输入校验：说清哪里错、怎么改 ----
if size(E, 2) ~= 4
  error('边表必须是 4 列 [起点 终点 成本 容量]，现在 %d 列', size(E, 2));
end
if isempty(E)
  error('边表为空：至少给一条边');
end
if any(isnan(E(:)))
  error(['边表含 NaN。若 CSV 第 1 行是表头，dlmread 第 3 个参数要写 1（跳过 1 行）；' ...
         '无表头则写 0']);
end
nn = max(max(E(:, 1:2)));
if any(E(:, 1:2) < 1) || any(abs(E(:, 1:2) - round(E(:, 1:2))) > 0)
  error('起点/终点必须是 >= 1 的整数（节点编号从 1 开始）');
end
if nn < 2
  error('至少需要 2 个节点（边表里最大编号是 %d）', nn);
end
if src < 1 || src > nn || dst < 1 || dst > nn
  error('起点/终点编号超出范围：src=%d, dst=%d，节点编号范围 1..%d', src, dst, nn);
end
if src == dst
  error('起点与终点相同（都是 %d）：最短路与最大流都需要不同的源汇', src);
end
if any(E(:, 1) == E(:, 2))
  error('边表存在自环（起点=终点）：自环对最短路无害，但会让最大流统计混乱，请删掉这类行');
end
if any(E(:, 3) < 0)
  error('成本出现负值：Dijkstra 不支持负权，负权请改用 Bellman-Ford');
end
if any(E(:, 4) <= 0)
  error('容量必须为正：容量为 0 的边等于不存在，请从边表里删掉');
end

% ---- 由边表构造成本矩阵 W（无该方向的边为 Inf）与容量矩阵 C（无该方向的边为 0）----
W = Inf(nn);
W(1:nn + 1:end) = 0;
C = zeros(nn);
for r = 1:size(E, 1)
  i = E(r, 1);
  j = E(r, 2);
  W(i, j) = E(r, 3);
  C(i, j) = E(r, 4);
end

% ---- 最短路 ----
[dist, path] = dijkstra(W, src);
if isinf(dist(dst))
  error('从 %d 到 %d 不可达：本 demo 按有向图处理，请检查是否漏了反向边', src, dst);
end
p = path{dst};
seg = zeros(1, numel(p) - 1);
for k = 1:numel(p) - 1
  seg(k) = W(p(k), p(k + 1));
end
seg_sum = sum(seg);

% ---- 最大流 + 最小割（残量图从源可达集 S，S->非S 的容量和即割容量）----
[flow, fval] = maxflow(C, src, dst);
R = C - flow;
S = false(nn, 1);
S(src) = true;
queue = src;
while ~isempty(queue)
  i = queue(1);
  queue(1) = [];
  for j = 1:nn
    if R(i, j) > 1e-12 && ~S(j)
      S(j) = true;
      queue(end + 1) = j;
    end
  end
end
cut_cap = 0;
for i = 1:nn
  for j = 1:nn
    if S(i) && ~S(j)
      cut_cap = cut_cap + C(i, j);
    end
  end
end
out_src = sum(flow(src, :));
in_dst = sum(flow(:, dst));

fprintf('运输网络：%d 个节点，%d 条有向边，源=%d 汇=%d\n', nn, size(E, 1), src, dst);
fprintf('---- 最短路 ----\n');
fprintf('路径 = %s    最短成本 = %.6g\n', mat2str(p), dist(dst));
fprintf('逐段成本 = %s（累加 = %.6g）\n', mat2str(seg), seg_sum);
fprintf('---- 最大流 ----\n');
fprintf('最大流值 = %.6g\n', fval);
for i = 1:nn
  for j = 1:nn
    if flow(i, j) > 1e-12
      fprintf('  %d -> %d : 流 %g / 容量 %g\n', i, j, flow(i, j), C(i, j));
    end
  end
end
fprintf('源总流出 = %.6g    汇总流入 = %.6g\n', out_src, in_dst);
fprintf('最小割：S = %s，割容量 = %.6g\n', mat2str(find(S)'), cut_cap);

% ---- 出图：环形布局 + 边标注 成本/容量 + 高亮最短路 ----
h = sim_fig(); hold on;
ang = 2 * pi * (0:nn - 1)' / nn;
nodes = [cos(ang) sin(ang)];
for r = 1:size(E, 1)
  i = E(r, 1);
  j = E(r, 2);
  plot([nodes(i, 1) nodes(j, 1)], [nodes(i, 2) nodes(j, 2)], '-', ...
       'color', [0.72 0.72 0.72], 'linewidth', 1);
  mx = (nodes(i, 1) + nodes(j, 1)) / 2;
  my = (nodes(i, 2) + nodes(j, 2)) / 2;
  text(mx, my, sprintf('%g/%g', E(r, 3), E(r, 4)), 'fontsize', 9, 'color', [0.35 0.35 0.35]);
end
for k = 1:numel(p) - 1
  plot([nodes(p(k), 1) nodes(p(k + 1), 1)], [nodes(p(k), 2) nodes(p(k + 1), 2)], ...
       'r-', 'linewidth', 3);
end
plot(nodes(:, 1), nodes(:, 2), 'bo', 'markersize', 10, 'markerfacecolor', 'b');
for i = 1:nn
  text(nodes(i, 1) * 1.15, nodes(i, 2) * 1.15, sprintf('N%d', i), ...
       'fontsize', 12, 'horizontalalignment', 'center');
end
axis equal; grid on;
title(sprintf('Shortest path %d-%d (red, cost %.4g)  |  Max flow %.4g', ...
      src, dst, dist(dst), fval));
sim_export(h, 'graph_shortest_flow.png');

% ---- 自检 ----
npass = 0; ntot = 0;

ntot = ntot + 1;
if abs(seg_sum - dist(dst)) < 1e-9
  npass = npass + 1;
  fprintf('[CHECK] 逐段成本累加 = %.6g 与最短距离一致 PASS\n', seg_sum);
else
  fprintf('[CHECK] 逐段成本累加 = %.6g != 最短距离 %.6g FAIL（路径与权重不一致）\n', ...
          seg_sum, dist(dst));
end

ntot = ntot + 1;
if abs(out_src - fval) < 1e-9 && abs(in_dst - fval) < 1e-9
  npass = npass + 1;
  fprintf('[CHECK] 流量守恒：源流出 = 汇流入 = %.6g PASS\n', fval);
else
  fprintf(['[CHECK] 流量守恒失败：源流出 %.6g / 汇流入 %.6g / 最大流 %.6g FAIL ' ...
           '(中间节点有泄漏，检查边表是否重复或反向)\n'], out_src, in_dst, fval);
end

ntot = ntot + 1;
if abs(fval - cut_cap) < 1e-9
  npass = npass + 1;
  fprintf('[CHECK] 最大流 %.6g = 最小割 %.6g（max-flow min-cut 定理）PASS\n', fval, cut_cap);
else
  fprintf(['[CHECK] 最大流 %.6g != 最小割 %.6g FAIL  ' ...
           '(结果不可信：通常是容量矩阵有负值或多重边被覆盖)\n'], fval, cut_cap);
end

fprintf('[CHECK] %d/%d PASS\n', npass, ntot);

% ---- 机器可读段（键名规范 kv-v1）----
fprintf('[KV] dist_%d_%d=%.6g\n', src, dst, dist(dst));
fprintf('[KV] flow_%d_%d=%.6g\n', src, dst, fval);
fprintf('[KV] cost_total=%.6g\n', seg_sum);
