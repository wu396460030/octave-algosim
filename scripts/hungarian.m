function [assignment, total_cost] = hungarian(cost)
  % HUNGARIAN 匈牙利算法(最小代价指派问题, O(n^3) 矩阵法)
  % 输入:
  %   cost : n×n 代价矩阵, cost(i,j) = 代理人 i 完成任务 j 的代价
  % 输出:
  %   assignment : n×1, assignment(i) = i 被指派的任务编号(1-based)
  %   total_cost : 总代价
  % 实测: [4 2 8; 4 3 7; 3 1 6] -> 总代价 10
  % 非方阵输入请先补 0 填充成方阵

  C = double(cost);
  n = size(C, 1);

  % 步骤1: 行归约 + 列归约
  for i = 1:n
    C(i,:) = C(i,:) - min(C(i,:));
  end
  for j = 1:n
    C(:,j) = C(:,j) - min(C(:,j));
  end

  % 步骤2: 迭代寻找完备匹配
  while true
    M = false(n);                      % 当前零元素的匹配
    row_cov = false(n, 1);
    col_cov = false(n, 1);

    % 2a: 找独立零(每行每列至多一个)
    for i = 1:n
      for j = 1:n
        if C(i,j) == 0 && ~row_cov(i) && ~col_cov(j)
          M(i,j) = true;
          row_cov(i) = true;
          col_cov(j) = true;
        end
      end
    end
    row_cov(:) = false;
    col_cov(:) = false;

    if sum(M(:)) == n
      break;                           % 完备匹配, 结束
    end

    % 2b: 标记过程(找最小未覆盖元素并调整)
    % 未覆盖零 -> 打勾行 -> 打勾列 -> ...
    marked_row = false(n, 1);
    marked_col = false(n, 1);
    % 找无匹配的行
    for i = 1:n
      if ~any(M(i,:))
        marked_row(i) = true;
      end
    end
    changed = true;
    while changed
      changed = false;
      for i = 1:n
        if marked_row(i)
          for j = 1:n
            if C(i,j) == 0 && ~marked_col(j)
              marked_col(j) = true;
              changed = true;
              % 该列有匹配的行也打勾
              for i2 = 1:n
                if M(i2, j)
                  marked_row(i2) = true;
                  changed = true;
                end
              end
            end
          end
        end
      end
    end

    % 覆盖 = 未打勾的行 + 打勾的列; 找未覆盖最小值
    % 注意: 必须用 true(n) 生成 logical 矩阵; ones(n).*true 是 double, 不能做索引
    uncovered = true(n);
    uncovered(marked_row == false, :) = false;   % 覆盖未打勾行
    uncovered(:, marked_col) = false;            % 覆盖打勾列
    minval = min(C(uncovered));
    if isempty(minval)
      minval = 1e-12;
    end
    if minval == 0
      minval = 1e-12;
    end
    % 未覆盖行减 minval, 双覆盖(打勾列中未打勾行? 语义: 覆盖列加回)加 minval
    for i = 1:n
      if marked_row(i)
        C(i,:) = C(i,:) - minval;
      end
    end
    for j = 1:n
      if marked_col(j)
        C(:,j) = C(:,j) + minval;
      end
    end
  end

  % 输出指派
  assignment = zeros(n, 1);
  for i = 1:n
    assignment(i) = find(M(i,:), 1);
  end
  total_cost = 0;
  for i = 1:n
    total_cost = total_cost + cost(i, assignment(i));
  end
end
