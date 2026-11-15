function sim_export (h, outfile)
  % SIM_EXPORT 将图窗导出为 PNG
  %
  % 用法:
  %   h = sim_fig();
  %   plot(t, y);
  %   sim_export(h, 'result.png');
  %
  % 说明:
  %   统一用 print，Octave 与 MATLAB 均支持；分辨率 150 dpi。

  print(h, outfile, '-dpng', '-r150');
  s = stat(outfile);
  fprintf('图已导出: %s (%d bytes)\n', outfile, s.size);
end
