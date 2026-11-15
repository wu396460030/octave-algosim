function sols = backtracking_nqueens(n)
  % BACKTRACKING_NQUEENS N 皇后回溯搜索(无嵌套函数, Octave 兼容)
  % 输入: n 棋盘大小
  % 输出: sols 为 k×n 矩阵, 每行一个解(列号)
  % 实测: n=8 -> 92 个解(经典已知结果)

  sols = backtrack_loop(1, zeros(1, n), n, zeros(0, n));
end

function sols = backtrack_loop(r, col, n, sols)
  % 逐行放置, 冲突剪枝, 撤销即回溯; sols 经参数传递累积
  if r > n
    sols(end+1, :) = col;                       %#ok<AGROW>
    return
  end
  for c = 1:n
    if feasible(col, r, c)
      col(r) = c;
      sols = backtrack_loop(r + 1, col, n, sols);
      col(r) = 0;                               % 撤销(回溯)
    end
  end
end

function ok = feasible(col, r, c)
  ok = true;
  for rr = 1:r-1
    if col(rr) == c || abs(col(rr) - c) == abs(rr - r)
      ok = false;                               % 同列或同对角线
      return
    end
  end
end
