function h = sim_fig (varargin)
  % SIM_FIG 创建兼容 Octave headless 与 MATLAB 的图窗
  %
  % 用法:
  %   h = sim_fig();          % 单图
  %   subplot(2,1,1); plot(t,y1);
  %   subplot(2,1,2); plot(t,y2);
  %   sim_export(h, 'result.png');
  %
  % 说明:
  %   Octave 无显示环境下，全局 graphics_toolkit('gnuplot') 不生效，
  %   必须按句柄设置；fltk 工具箱在 headless 下无法 print。

  if exist ('OCTAVE_VERSION', 'builtin') ~= 0
    % 这两个工具箱在 Octave 里会各打一段 discouraged 警告，属预期行为。
    % 只关闭这两条，不碰其他警告，避免掩盖用户数据本身的问题。
    w1 = warning('off', 'Octave:fltk-graphics');
    h = figure('visible', 'off');
    warning(w1);
    w2 = warning('off', 'Octave:gnuplot-graphics');
    graphics_toolkit(h, 'gnuplot');
    warning(w2);
  else
    h = figure('Visible', 'off');
  end
end
