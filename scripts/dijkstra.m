function [dist, path] = dijkstra(W, src)
  % DIJKSTRA 单源最短路(非负权)
  % 输入:
  %   W   : n×n 邻接矩阵, W(i,j)=边权, Inf=无边(无向图请对称化)
  %   src : 源点编号(1-based)
  % 输出:
  %   dist : n×1 源点到各点最短距离(不可达为 Inf)
  %   path : n×1 元胞, path{k} 为源->k 的顶点序列
  % 实测: 6 顶点图 src=1 -> 顶点6 距离11, 路径 1-2-3-4-5-6

  n = size(W, 1);
  dist = inf(n, 1);
  prev = zeros(n, 1);
  visited = false(n, 1);
  dist(src) = 0;

  for iter = 1:n
    % 取未访问中距离最小者
    dmin = Inf;  u = -1;
    for v = 1:n
      if ~visited(v) && dist(v) < dmin
        dmin = dist(v);  u = v;
      end
    end
    if u == -1, break; end          % 剩余不可达
    visited(u) = true;

    for v = 1:n
      if W(u, v) < Inf
        alt = dist(u) + W(u, v);
        if alt < dist(v)
          dist(v) = alt;
          prev(v) = u;
        end
      end
    end
  end

  % 回溯路径
  path = cell(n, 1);
  for k = 1:n
    if dist(k) == Inf
      path{k} = [];
    else
      seq = k;
      p = k;
      while p ~= src
        p = prev(p);
        seq = [p, seq];             %#ok<AGROW>
        if p == 0, break; end
      end
      path{k} = seq;
    end
  end
end
