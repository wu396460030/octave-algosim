function [flow, value] = maxflow(C, s, t)
  % MAXFLOW 最大流(BFS 增广路径 / Edmonds-Karp)
  % 输入:
  %   C : n×n 容量矩阵, C(i,j)=容量(0=无边), 有向图
  %   s : 源点, t : 汇点(1-based)
  % 输出:
  %   flow  : n×n 流量矩阵
  %   value : 最大流值
  % 实测: 4 顶点示例最大流 4

  n = size(C, 1);
  R = C;                              % 残量网络
  flow = zeros(n, n);
  value = 0;

  while true
    % BFS 在残量网络上找 s->t 增广路径
    parent = zeros(n, 1);
    parent(s) = s;
    queue = s;
    while ~isempty(queue) && parent(t) == 0
      u = queue(1);  queue(1) = [];
      for v = 1:n
        if parent(v) == 0 && R(u, v) > 0
          parent(v) = u;
          queue(end+1) = v;           %#ok<AGROW>
        end
      end
    end

    if parent(t) == 0                 % 无增广路径, 结束
      break;
    end

    % 回溯路径求瓶颈
    bottleneck = Inf;
    v = t;
    while v ~= s
      u = parent(v);
      bottleneck = min(bottleneck, R(u, v));
      v = u;
    end

    % 沿路径更新残量与流量
    v = t;
    while v ~= s
      u = parent(v);
      R(u, v) = R(u, v) - bottleneck;   % 正向消耗
      R(v, u) = R(v, u) + bottleneck;   % 反向回退容量
      flow(u, v) = flow(u, v) + bottleneck;
      v = u;
    end
    value = value + bottleneck;
  end
end
