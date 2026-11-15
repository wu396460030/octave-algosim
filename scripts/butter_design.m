function [b, a] = butter_design(n, fcut, fs, type)
  % BUTTER_DESIGN  纯核心 Butterworth 数字滤波器设计（模拟原型 + 双线性变换）
  %
  % 不依赖 signal 包：极点由解析式给出，频带变换在 s 域做，最后用双线性
  % 映射到 z 域。因此任何装了 Octave/MATLAB 的机器都能跑。
  %
  % 用法:
  %   [b, a] = butter_design(4, 30, 1000, 'low');        % 低通 30 Hz
  %   [b, a] = butter_design(4, [500 5000], 12000, 'band'); % 带通
  %
  % 输入:
  %   n    阶数（低通 n 阶 -> 2n 个极点；带通 n 阶原型 -> 2n 阶数字滤波器）
  %   fcut 截止频率 Hz；低通传标量，带通传 [f_lo f_hi]
  %   fs   采样率 Hz
  %   type 'low' | 'band'
  % 输出:
  %   b, a 数字滤波器分子/分母系数（z 的降幂），可直接喂 filter / filtfilt0
  %
  % 归一化: 低通保证直流增益 1；带通保证几何中心频率处增益 1。

  if nargin < 4, type = 'low'; end
  if nargin < 3 || isempty(fs)
    error('butter_design: 必须给采样率 fs');
  end
  if n < 1 || n ~= round(n)
    error('butter_design: 阶数必须是正整数，收到 %g', n);
  end
  type = lower(type);
  k = 2 * fs;                          % 双线性常数（2/T，T = 1/fs）

  % ---- 单位截止模拟低通原型极点：p_k = exp(i*pi*(2k+n-1)/(2n)) ----
  % 角度落在 (pi/2, 3pi/2) 开区间内 -> 实部全为负，即全在左半平面（稳定）
  jj = 1:n;
  th = pi * (2 * jj + n - 1) / (2 * n);
  ph = cos(th) + 1i * sin(th);

  switch type
    case 'low'
      if numel(fcut) ~= 1
        error('butter_design: 低通只接受 1 个截止频率，收到 %d 个', numel(fcut));
      end
      if fcut <= 0 || fcut >= fs / 2
        error('butter_design: 截止频率 %.6g Hz 必须落在 (0, %.6g) 内（Nyquist = fs/2）', ...
              fcut, fs / 2);
      end
      Wc = k * tan(pi * fcut / fs);    % 预畸变：数字频率 -> 模拟角频率
      p = Wc * ph;
    case 'band'
      if numel(fcut) ~= 2
        error('butter_design: 带通需要 [f_lo f_hi] 两个频率，收到 %d 个', numel(fcut));
      end
      f1 = min(fcut);  f2 = max(fcut);
      if f1 <= 0 || f2 >= fs / 2 || f1 >= f2
        error(['butter_design: 带通要求 0 < f_lo < f_hi < %.6g Hz（Nyquist），' ...
               '收到 [%.6g, %.6g]'], fs / 2, f1, f2);
      end
      W1 = k * tan(pi * f1 / fs);
      W2 = k * tan(pi * f2 / fs);
      W0 = sqrt(W1 * W2);              % 几何中心
      BW = W2 - W1;
      p = [];
      for t = 1:n
        q = BW * ph(t);
        d = sqrt(q^2 - 4 * W0^2);        % 低通原型每个极点裂成两个
        p = [p, (q + d) / 2, (q - d) / 2];   %#ok<AGROW>
      end
    otherwise
      error('butter_design: type 只支持 low / band，收到 %s', type);
  end

  % ---- 双线性映射 z = (1 + s/k) / (1 - s/k) ----
  % 零点全部来自 s 域无穷远/原点，映射后是固定位置：
  %   低通: n 个零点在 s=inf -> 全落在 z=-1（分子 [1 1 1 1 ...]，阶数必须补满）
  %   带通: n 个在 s=0 -> z=1，另有 n 个在 s=inf -> z=-1
  % 漏掉这些零点会让阶数不足：低通退化成一阶全极点滤波器，带通在 Nyquist 处虚高。
  zp = (1 + p / k) ./ (1 - p / k);
  a = real(poly(zp));
  if strcmp(type, 'low')
    zz = -ones(1, n);
  else
    zz = [ones(1, n), -ones(1, n)];
  end
  b = real(poly(zz));

  % ---- 增益归一化 ----
  if strcmp(type, 'low')
    b = b * (sum(a) / sum(b));        % H(z=1) = 1，直流增益 1
  else
    w0 = 2 * pi * sqrt(f1 * f2) / fs; % 中心数字角频率（与 W0 一致）
    H0 = polyval(b, exp(1i * w0)) / polyval(a, exp(1i * w0));
    b = b / abs(H0);
  end

  % 极点在单位圆外 -> 数值不稳（只在阶数极高时出现）
  if max(abs(zp)) >= 1 + 1e-9
    error(['butter_design: 阶数 %d 在 fs = %.6g 下数值不稳（极点跑到单位圆外）。' ...
           '降到 2-8 阶再试'], n, fs);
  end
end
