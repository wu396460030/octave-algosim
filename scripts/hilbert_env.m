function [env, z] = hilbert_env(x)
  % HILBERT_ENV  Hilbert 包络（FFT 法构造解析信号），不依赖 signal 包的 hilbert
  %
  % 原理: 解析信号 z = x + i*y，其中 y 是 x 的 Hilbert 变换。频域做法是把
  %       正频率乘 2、负频率置 0、直流与 Nyquist 保持 1 倍，再反变换。
  %       包络 = |z|，对调制/冲击衰减类信号能直接读出"幅值怎么变"。
  %
  % 用法:
  %   env = hilbert_env(x);
  %   [env, z] = hilbert_env(x);      % 同时要解析信号（相位、瞬时频率）
  %
  % 注意: 端点半周期的包络不可信（正频率/负频率的分离在边界不完整），
  %       做谱分析前通常先掐掉首尾各 1 个周期。

  x = x(:);
  N = numel(x);
  if N < 4
    error('hilbert_env: 序列只有 %d 点，至少需要 4 点', N);
  end

  X = fft(x);
  H = zeros(N, 1);
  if mod(N, 2) == 0
    H(1) = 1;  H(N/2 + 1) = 1;      % 直流与 Nyquist 不翻倍
    H(2:N/2) = 2;
  else
    H(1) = 1;
    H(2:(N+1)/2) = 2;
  end
  z = ifft(X .* H);
  env = abs(z);
end
