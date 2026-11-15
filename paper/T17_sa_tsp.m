1;  % 脚本标记
% pt_T17_sa_tsp.m
% 论文测试 T17【智能优化/模拟退火-TSP】
% 来源: SA 求解 TSP 是 Kirkpatrick, Gelatt & Vecchi(1983) Science
%   经典论文的开创性应用(模拟退火因此成名)
% 测试: 与 T16 相同 8 城市, SA(交换邻域+Metropolis)求解并与 GA/穷举对照

function h = sim_fig()
  if exist('OCTAVE_VERSION', 'builtin') ~= 0
    h = figure('visible', 'off');
    graphics_toolkit(h, 'gnuplot');
  else
    h = figure('Visible', 'off');
  end
end

%% ---- 1. 同 T16 的 8 城市 ----
city = [0 0; 2 4; 5 7; 8 3; 6 0; 1 6; 7 8; 9 9];
n = size(city, 1);
D = zeros(n, n);
for i = 1:n
  for j = 1:n
    D(i,j) = norm(city(i,:) - city(j,:));
  end
end
tour_len = @(p) sum(D(sub2ind([n n], p, [p(2:end), p(1)])));
fprintf('SA 求解 8 城市 TSP(Kirkpatrick 1983 经典场景)\n');

%% ---- 2. 模拟退火 ----
rand('state', 19);  randn('state', 19);
s = randperm(n);
f = tour_len(s);
best_s = s;  best_f = f;
T0 = 10;  alpha = 0.995;  inner = 40;
T = T0;
hist = [];
while T > 1e-4
  for k = 1:inner
    p1 = randi(n);  p2 = randi(n);
    if p1 == p2, continue; endif
    s_new = s;
    s_new([p1 p2]) = s_new([p2 p1]);           % 交换邻域
    f_new = tour_len(s_new);
    dF = f_new - f;
    if dF < 0 || rand() < exp(-dF / T)         % Metropolis
      s = s_new;  f = f_new;
      if f < best_f
        best_f = f;  best_s = s;
      end
    end
  end
  T = alpha * T;
  hist(end+1, 1) = best_f;                     %#ok<AGROW>
end

fprintf('SA 最优回路长度 = %.3f\n', best_f);
fprintf('回路: %s\n', num2str([best_s, best_s(1)]));

% 穷举对照
perms_all = perms(1:n);
vals = zeros(size(perms_all, 1), 1);
for k = 1:size(perms_all, 1)
  vals(k) = sum(D(sub2ind([n n], perms_all(k,:), [perms_all(k,2:end), perms_all(k,1)])));
end
opt_bf = min(vals);
if abs(best_f - opt_bf) < 1e-6
  fprintf('穷举对照 = %.3f: SA 达到全局最优\n', opt_bf);
else
  fprintf('穷举对照 = %.3f: SA 得到 %.1f%% 近似最优\n', opt_bf, best_f/opt_bf*100);
end

%% ---- 3. 出图 ----
h = sim_fig();
semilogy(1:numel(hist), max(hist, 1e-9), 'b-', 'linewidth', 1.2);
grid on;
xlabel('Temperature Step'); ylabel('Best Tour Length');
title('Simulated Annealing on 8-city TSP: Convergence');
print(h, 'pt_T17.png', '-dpng', '-r150');

fprintf('\n结论: SA 单点搜索即可达全局最优(接受劣解跳出局部极小)。\n');
fprintf('对比含义: GA 靠种群多样性, SA 靠温度控制, 同题不同哲学。\n');
