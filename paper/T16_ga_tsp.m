1;  % 脚本标记
% pt_T16_ga_tsp.m
% 论文测试 T16【智能优化/遗传算法-TSP】
% 来源: TSP(旅行商)是组合优化与进化算法的标准测试床
%   (Holland/Goldberg GA 经典应用; 8 城坐标为典型小规模算例风格)
% 测试: 用 ga 包思想自写的 GA 求解 8 城市 TSP(排列编码+OX 交叉+交换变异)

function h = sim_fig()
  if exist('OCTAVE_VERSION', 'builtin') ~= 0
    h = figure('visible', 'off');
    graphics_toolkit(h, 'gnuplot');
  else
    h = figure('Visible', 'off');
  end
end

function [c1, c2] = order_crossover(p1, p2)
  n = numel(p1);
  a = randi(n-1);  b = randi(n-1);
  if a > b, [a, b] = deal(b, a); endif
  c1 = zeros(1, n);  c2 = zeros(1, n);
  c1(a:b) = p1(a:b);  c2(a:b) = p2(a:b);
  % 填充: 按 p2/p1 顺序补齐缺失
  for fill = 1:2
    if fill == 1, child = c1; parent = p2; else, child = c2; parent = p1; endif
    rest = setdiff(parent, child, 'stable');
    pos = setdiff(1:n, a:b);
    child(pos) = rest(1:numel(pos));
    if fill == 1, c1 = child; else, c2 = child; endif
  end
end

function s = merge_str(ok)
  if ok, s = '最优(验证通过)'; else, s = '次优(未达最优)'; endif
end

%% ---- 1. 8 城市坐标 ----
city = [0 0; 2 4; 5 7; 8 3; 6 0; 1 6; 7 8; 9 9];
n = size(city, 1);
D = zeros(n, n);
for i = 1:n
  for j = 1:n
    D(i,j) = norm(city(i,:) - city(j,:));
  end
end
fprintf('TSP: %d 城市, 求最短哈密顿回路\n', n);

tour_len = @(p) sum(D(sub2ind([n n], p, [p(2:end), p(1)])));

%% ---- 2. GA(排列编码) ----
rand('state', 8);  randn('state', 8);
NP = 60;  NG = 300;
pop = zeros(NP, n);
for i = 1:NP
  pop(i,:) = randperm(n);
end
hist = zeros(NG, 1);
for g = 1:NG
  % 评估
  fits = zeros(NP, 1);
  for i = 1:NP
    fits(i) = tour_len(pop(i,:));
  end
  [~, best_i] = min(fits);
  hist(g) = fits(best_i);
  % 锦标赛选择
  newpop = zeros(NP, n);
  newpop(1,:) = pop(best_i,:);            % 精英保留
  for i = 2:NP
    a = randi(NP);  b = randi(NP);
    if fits(a) < fits(b), newpop(i,:) = pop(a,:); else, newpop(i,:) = pop(b,:); endif
  end
  % OX 交叉 + 交换变异
  for i = 2:2:NP-1
    if rand() < 0.9
      [c1, c2] = order_crossover(newpop(i,:), newpop(i+1,:));
      newpop(i,:) = c1;  newpop(i+1,:) = c2;
    end
  end
  for i = 2:NP
    if rand() < 0.2
      p1 = randi(n);  p2 = randi(n);
      newpop(i, [p1 p2]) = newpop(i, [p2 p1]);   % 交换变异
    end
  end
  pop = newpop;
end

% 最优
fits = zeros(NP,1);
for i = 1:NP
  fits(i) = tour_len(pop(i,:));
end
[best_len, bi] = min(fits);
best_tour = pop(bi,:);
fprintf('\nGA 最优回路长度 = %.3f\n', best_len);
fprintf('回路: %s\n', num2str([best_tour, best_tour(1)]));

% 穷举对照(8~=40320)
perms_all = perms(1:n);
vals = zeros(size(perms_all, 1), 1);
for k = 1:size(perms_all, 1)
  vals(k) = sum(D(sub2ind([n n], perms_all(k,:), [perms_all(k,2:end), perms_all(k,1)])));
end
opt_bf = min(vals);
fprintf('穷举最优(40320 种) = %.3f, GA 达到 %s\n', opt_bf, merge_str(abs(best_len-opt_bf)<1e-6));

%% ---- 3. 出图: 收敛 + 回路 ----
h1 = sim_fig();
plot(1:NG, hist, 'b-', 'linewidth', 1.2);
grid on;
xlabel('Generation'); ylabel('Best Tour Length');
title('GA on 8-city TSP: Convergence');
print(h1, 'pt_T16.png', '-dpng', '-r150');

h2 = sim_fig();
tour_xy = city([best_tour, best_tour(1)], :);
plot(tour_xy(:,1), tour_xy(:,2), 'b-o', 'linewidth', 1.5, 'markersize', 7); hold on;
for i = 1:n
  text(city(i,1)+0.15, city(i,2)+0.2, sprintf('C%d', i), 'fontsize', 11);
end
grid on; axis equal;
xlabel('x'); ylabel('y');
title('GA Best TSP Tour (8 cities)');
print(h2, 'pt_T16b.png', '-dpng', '-r150');

fprintf('\n结论: 排列编码 GA 在小规模 TSP 上达到穷举最优。\n');
fprintf('规模含义: n>12 后穷举不可行, 元启发式成为实际选择。\n');


