function y = filtfilt0(b, a, x, npad)
  % FILTFILT0  零相位滤波（正反各一遍），不依赖 signal 包的 filtfilt
  %
  % 原理: 正向滤一遍相位滞后 phi，反向再滤一遍再滞后 phi，总相位 2*phi；
  %       把结果再反序回来，相位恰好抵消 -> 零相位，峰值位置不移动。
  %       代价: 幅频响应变成 |H|^2，等效阶数翻倍（-3dB 点约在原截止的 0.8 倍）。
  %
  % 用法:
  %   y = filtfilt0(b, a, x);
  %   y = filtfilt0(b, a, x, 200);      % 手工指定边界延拓长度
  %
  % 首尾各做镜像延拓再滤，压住起止瞬态；返回与 x 等长的列向量。

  x = x(:);
  n = numel(x);
  if n < 3
    error('filtfilt0: 序列只有 %d 点，少于 3 点无法滤波', n);
  end
  if nargin < 4 || isempty(npad)
    npad = min(n - 1, 3 * max(numel(a), numel(b)));
  end
  npad = max(0, min(npad, n - 1));

  if npad > 0
    xp = [2 * x(1) - x(npad + 1:-1:2); x; 2 * x(n) - x(n - 1:-1:n - npad)];
  else
    xp = x;
  end

  y1 = filter(b, a, xp);
  y2 = flipud(filter(b, a, flipud(y1)));
  y = y2(npad + 1:npad + n);
end
