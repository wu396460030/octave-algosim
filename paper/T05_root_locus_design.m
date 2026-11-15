% pt_T05_root_locus_design.m
% 论文测试 T05【控制工程/根轨迹设计】
% 来源: 经典控制设计问题(Franklin Feedback Control 教材风格案例):
%   单位反馈系统增益设计——通过根轨迹确定使闭环主导极点满足
%   阻尼比 zeta>=0.5 的最大开环增益
% 测试: 根轨迹 + 增益扫描 + 阻尼比提取, 验证设计结论

1;  % 脚本标记(防止整文件被识别为函数文件)
function h = sim_fig()
  if exist('OCTAVE_VERSION', 'builtin') ~= 0
    h = figure('visible', 'off');
    graphics_toolkit(h, 'gnuplot');
  else
    h = figure('Visible', 'off');
  end
end

pkg("load", "control");

%% ---- 对象: G(s) = K(s+3) / (s(s+1)(s+5)) ----
G0 = tf([1 3], conv(conv([1 0], [1 1]), [1 5]));
fprintf('设计对象: G(s) = K(s+3) / [s(s+1)(s+5)]\n');
fprintf('设计要求: 闭环主导极点阻尼比 zeta >= 0.5 的最大增益 K\n');

%% ---- 增益扫描: 阻尼比 ----
Ks = 0.1:0.1:60;
zeta_min = zeros(size(Ks));
for i = 1:numel(Ks)
  p = pole(feedback(Ks(i) * G0, 1));
  z = -real(p) ./ abs(p);
  zeta_min(i) = min(z(isfinite(z)));
end
% 找 zeta >= 0.5 的最大 K
idx_ok = find(zeta_min >= 0.5);
K_max = Ks(idx_ok(end));
fprintf('\n结果: 满足 zeta>=0.5 的最大开环增益 K = %.1f\n', K_max);
p = pole(feedback(K_max * G0, 1));
z = -real(p) ./ abs(p);
[~, im] = min(z);
fprintf('该增益下主导极点: s = %.3f %+.3fj, zeta = %.3f, wn = %.2f rad/s\n', ...
        real(p(im)), imag(p(im)), z(im), abs(p(im)));
fprintf('闭环超调预估: %.1f%%  (Mp = exp(-pi*zeta/sqrt(1-zeta^2)))\n', ...
        exp(-pi*z(im)/sqrt(1-z(im)^2)) * 100);

%% ---- 出图: 根轨迹 ----
h = sim_fig();
rlocus(G0); grid on;
title('Root Locus: K(s+3)/[s(s+1)(s+5)]');
print(h, 'pt_T05.png', '-dpng', '-r150');

fprintf('\n结论: 根轨迹法给出满足动态指标的最大增益, 复现经典设计流程。\n');
