function [pv, loc] = find_peaks_simple(y, min_h, min_dist)
  % FIND_PEAKS_SIMPLE  简单峰值检测，替代 signal 包的 findpeaks
  %
  % 判据: y(i) 严格大于左右邻居；高度不低于 min_h；与已接受的峰间隔
  %       至少 min_dist 点。平台（连续相等）只取第一个，避免一个峰算两次。
  %
  % 用法:
  %   [pv, loc] = find_peaks_simple(amp);            % 全部局部极大
  %   [pv, loc] = find_peaks_simple(amp, 0.1);       % 只要高度 >= 0.1
  %   [pv, loc] = find_peaks_simple(amp, 0.1, 5);    % 且峰间至少隔 5 点
  %
  % 输出按位置升序；pv 为峰高，loc 为下标（列向量）。

  y = y(:);
  n = numel(y);
  pv = [];  loc = [];
  if n < 3
    return;
  end
  if nargin < 2 || isempty(min_h),    min_h = -Inf; end
  if nargin < 3 || isempty(min_dist), min_dist = 1; end

  is_peak = false(n, 1);
  is_peak(2:n-1) = y(2:n-1) > y(1:n-2) & y(2:n-1) >= y(3:n);
  cand = find(is_peak & y >= min_h);

  for t = 1:numel(cand)
    if isempty(loc) || cand(t) - loc(end) >= min_dist
      loc = [loc; cand(t)];         %#ok<AGROW>
      pv  = [pv;  y(cand(t))];      %#ok<AGROW>
    elseif y(cand(t)) > pv(end)
      loc(end) = cand(t);           % 更近但更高，替换掉刚接受的峰
      pv(end)  = y(cand(t));
    end
  end
end
