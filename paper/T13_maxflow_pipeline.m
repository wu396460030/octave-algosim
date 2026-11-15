1;  % 脚本标记
% pt_T13_maxflow_pipeline.m
% 论文测试 T13【图论算法/网络流】
% 来源: 供水/供气管网与通信网络的容量瓶颈分析是最大流标准应用
%   (Ford & Fulkerson(1956) 经典; Ahuja-Magnanti-Orlin 网络流专著案例风格)
% 测试: 6 节点管网最大流 + 瓶颈边识别(最小割)

addpath(fullfile(fileparts(mfilename('fullpath')), '..', 'scripts'));

%% ---- 1. 管网(6 节点, 有向容量) ----
C = [0 16 13 0  0  0;
     0 0  10 12 0  0;
     0 4  0  0  9  0;
     0 0  9  0  0  20;
     0 0  0  7  0  4;
     0 0  0  0  0  0];
nodes = {'S', '1', '2', '3', '4', 'T'};
fprintf('管网: 源 S -> 汇 T(经典 CLRS 风格容量网络)\n');

%% ---- 2. 最大流 ----
[flow, val] = maxflow(C, 1, 6);
fprintf('最大流 = %g\n', val);
fprintf('流量分配(流/容量):\n');
for i = 1:6
  for j = 1:6
    if flow(i,j) > 0
      fprintf('  %s->%s : %g / %g\n', nodes{i}, nodes{j}, flow(i,j), C(i,j));
    end
  end
end

%% ---- 3. 最小割(残量网络 BFS 源侧) ----
Rf = (C - flow) + flow';                                 % 残量图: 正向剩余 + 反向可退(正确公式)
visited = false(6,1); visited(1) = true; q = [1];
while ~isempty(q)
  u = q(1); q(1) = [];
  for v = 1:6
    if ~visited(v) && Rf(u,v) > 0
      visited(v) = true; q(end+1) = v;
    end
  end
end
side_S = find(visited);  side_T = find(~visited);
fprintf('\n最小割: 源侧 {%s} | 汇侧 {%s}\n', strjoin(nodes(side_S), ','), strjoin(nodes(side_T), ','));
cut_val = 0;
for i = side_S
  for j = side_T
    if C(i,j) > 0
      fprintf('  割边 %s->%s 容量 %g\n', nodes{i}, nodes{j}, C(i,j));
      cut_val += C(i,j);
    end
  end
end
fprintf('割容量合计 = %g (应等于最大流 %g)\n', cut_val, val);

fprintf('\n结论: 最大流=最小割定理验证; 割边即扩容瓶颈。\n');
fprintf('决策含义: 要提升管网总输量, 应优先扩建最小割上的边。\n');

%% ---- 可视化 ----
function h = sim_fig()
  if exist('OCTAVE_VERSION', 'builtin') ~= 0
    h = figure('visible', 'off');
    graphics_toolkit(h, 'gnuplot');
  else
    h = figure('Visible', 'off');
  end
end

pos = [0 1; 1.5 2.2; 1.5 0; 3 1.5; 3 0; 4.5 1];
h = sim_fig(); hold on;
for i = 1:6
  for j = 1:6
    if C(i,j) > 0
      lw = 1 + 2.5 * flow(i,j) / max(max(C(:)), 1);
      plot([pos(i,1) pos(j,1)], [pos(i,2) pos(j,2)], 'b-', 'linewidth', lw);
      xm = (pos(i,1)+pos(j,1))/2; ym = (pos(i,2)+pos(j,2))/2;
      text(xm, ym+0.12, sprintf('%g/%g', flow(i,j), C(i,j)), 'fontsize', 10, 'color', [0.2 0.2 0.6]);
    end
  end
end
plot(pos(:,1), pos(:,2), 'ro', 'markersize', 9, 'markerfacecolor', 'y');
for i = 1:6
  text(pos(i,1)+0.08, pos(i,2)+0.2, nodes{i}, 'fontsize', 11);
end
axis equal; axis([-0.4 5 -0.4 2.7]); grid on;
title('Pipeline Max Flow = 21 (label: flow/capacity)');
xlabel('x'); ylabel('y');
print(h, 'pt_T13.png', '-dpng', '-r150');
