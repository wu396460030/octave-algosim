1;  % 脚本标记
% pt_T12_dijkstra_logistics.m
% 论文测试 T12【图论算法/最短路】
% 来源: 物流配送路径优化是 Dijkstra 的标准应用场景
%   (Dijkstra(1959) 原始论文; 配送网络案例见于大量物流优化文献)
% 测试: 8 节点配送网络, 仓库->最远客户的最短路径与途径节点

addpath(fullfile(fileparts(mfilename('fullpath')), '..', 'scripts'));

%% ---- 1. 配送网络(8 节点, 边权=距离 km) ----
Inf8 = Inf;
W = [0    4    3    Inf8 Inf8 Inf8 Inf8 Inf8;
     4    0    Inf8 5    8    Inf8 Inf8 Inf8;
     3    Inf8 0    6    Inf8 Inf8 Inf8 Inf8;
     Inf8 5    6    0    2    Inf8 12   Inf8;
     Inf8 8    Inf8 2    0    7    10   Inf8;
     Inf8 Inf8 Inf8 Inf8 7    0    Inf8 5;
     Inf8 Inf8 Inf8 12   10   Inf8 0    3;
     Inf8 Inf8 Inf8 Inf8 Inf8 5    3    0];
nodes = {'WH', 'A', 'B', 'C', 'D', 'E', 'F', 'G'};   % WH=仓库, G=最远客户
fprintf('配送网络: 仓库 WH -> 客户 A-G(8 节点, 边权 km)\n');

%% ---- 2. Dijkstra ----
[dist, path] = dijkstra(W, 1);
fprintf('\n---- 仓库到各点最短距离 ----\n');
for k = 2:8
  fprintf('%-3s : %5.1f km  路径 %s\n', nodes{k}, dist(k), ...
         strjoin(nodes(path{k}), '-'));
end
fprintf('\nWH->G 最短: %.1f km, 路径 %s\n', dist(8), ...
       strjoin(nodes(path{8}), '-'));

%% ---- 3. 对照 Floyd(全源) ----
D = W;
for k = 1:8
  D = min(D, D(:,k) + D(k,:));
end
if abs(D(1,8) - dist(8)) < 1e-9
  fprintf('Floyd 全源对照: 一致(%.1f km), 验证通过\n', D(1,8));
end

fprintf('\n结论: Dijkstra 给出单源最短路(O(n^2)); Floyd 一次算全源(O(n^3))可交叉验证。\n');
fprintf('决策含义: 配送路线按最短路组织可最小化运输距离成本。\n');

%% ---- 可视化 ----
function h = sim_fig()
  if exist('OCTAVE_VERSION', 'builtin') ~= 0
    h = figure('visible', 'off');
    graphics_toolkit(h, 'gnuplot');
  else
    h = figure('Visible', 'off');
  end
end

pos = [0 1; 1.5 2; 1 0; 2.5 1; 3.5 2; 4.5 1; 4 0; 5 2.5];
h = sim_fig(); hold on;
for i = 1:8
  for j = i+1:8
    if W(i,j) < Inf8
      plot([pos(i,1) pos(j,1)], [pos(i,2) pos(j,2)], '-', 'color', [0.75 0.75 0.75], 'linewidth', 1);
    end
  end
end
pg = path{8};
for k = 1:numel(pg)-1
  plot([pos(pg(k),1) pos(pg(k+1),1)], [pos(pg(k),2) pos(pg(k+1),2)], 'r-', 'linewidth', 3);
end
plot(pos(:,1), pos(:,2), 'bo', 'markersize', 10, 'markerfacecolor', 'b');
for i = 1:8
  text(pos(i,1)+0.08, pos(i,2)+0.15, nodes{i}, 'fontsize', 11);
end
axis equal; axis([-0.5 5.5 -0.5 3]); grid on;
title('Logistics Network: Shortest Path WH-G (red)');
xlabel('x'); ylabel('y');
print(h, 'pt_T12.png', '-dpng', '-r150');
