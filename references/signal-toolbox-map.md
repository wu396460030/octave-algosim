# 信号处理函数映射（Octave `signal` 包 ↔ MATLAB Signal Processing Toolbox）

> 包加载：`pkg("load", "signal")`（Octave）。✅ = 本机 Octave 11.3.0 实测 `exist()==2`；📄 = 文档记载，M5 实测确认。

## 1. IIR 滤波器设计

| 函数 | 状态 | 用法 |
|---|---|---|
| `butter` | ✅ | `[b, a] = butter(n, Wn)`，Wn 为归一化频率（0~1，1=奈奎斯特） |
| `cheby1` | ✅ | `[b, a] = cheby1(n, Rp, Wn)` |
| `cheby2` | 📄 | `[b, a] = cheby2(n, Rs, Wn)` |
| `ellip` | ✅ | `[b, a] = ellip(n, Rp, Rs, Wn)` |
| `filter` | ✅(核心) | `y = filter(b, a, x)` |
| `filtfilt` | ✅ | `y = filtfilt(b, a, x)` 零相位滤波，优先用这个 |
| `sosfilt` | 📄 | 二阶节级联，数值稳定性更好 |

**类型映射**：低通 `Wn=fc/fs*2`；高通 `butter(n, Wn, 'high')`；带通 `Wn=[f1 f2]`；带阻加 `'stop'`。

## 2. FIR 滤波器设计

| 函数 | 状态 | 用法 |
|---|---|---|
| `fir1` | ✅ | `b = fir1(n, Wn, hamming(n+1))` 窗函数法 |
| `fir2` | 📄 | 任意幅度响应 |
| `kaiserord` | 📄 | Kaiser 窗阶数估计 |
| `remez` / `firpm` | 📄 | 等波纹设计 |

## 3. 频谱分析

| 函数 | 状态 | 用法 |
|---|---|---|
| `fft` | ✅(核心) | `Y = fft(x)` |
| `fftshift` | ✅(核心) | 零频居中 |
| `pwelch` | ✅ | `[Pxx, f] = pwelch(x, window, noverlap, nfft, fs)` 功率谱 |
| `specgram` | ✅ | `[S, f, t] = specgram(x, nfft, fs)` 时频谱图 |
| `psd` | 📄 | 旧接口，优先 `pwelch` |
| `xcorr` | ✅ | 自/互相关 |

**FFT 频谱标准套路**（必须加窗，否则泄漏）：

```matlab
N   = length(x);
win = hamming(N);
xw  = x .* win;
X   = fft(xw);
f   = (0:N-1) * fs / N;
amp = abs(X) / N * 2;      % 单边幅值谱
half = 1:floor(N/2);
plot(f(half), amp(half));
```

## 4. 信号生成与操作

| 函数 | 状态 | 用法 |
|---|---|---|
| `sin` / `square` / `sawtooth` | ✅(核心/signal) | 标准测试信号 |
| `chirp` | 📄 | 扫频信号 |
| `pulstran` | 📄 | 脉冲串 |
| `resample` | ✅ | `y = resample(x, p, q)` 采样率转换 |
| `decimate` | 📄 | 抽取 |
| `interp` | 📄 | 插值 |
| `buffer` | 📄 | 分帧 |
| `medfilt1` | ✅(核心=3) | 中值滤波 |

## 5. 信号测量与特征

| 函数 | 状态 | 用法 |
|---|---|---|
| `findpeaks` | ✅ | `[pks, locs] = findpeaks(data)` |
| `rms` | 📄 | 均方根 |
| `peak2peak` | 📄 | 峰峰值 |
| `sgolayfilt` | ✅ | Savitzky-Golay 平滑 |
| `envelope` | ❌ **不存在** | 见下方自写实现 |

## 6. 包络谱（`envelope` 不存在，必须自写）

✅ 实测 Octave `signal` 包无 `envelope` 函数。轴承故障诊断等场景需要的包络谱用 Hilbert 变换自写：

```matlab
% 依赖 signal 包的 hilbert 解析信号
function [env, f_env, amp_env] = envelope_spectrum(x, fs)
  z  = hilbert(x);              % 解析信号（✅ 已在 CWRU 真实数据上实测通过）
  env = abs(z);                 % 包络
  env = env - mean(env);        % 去直流，突出故障特征
  N  = length(env);
  E  = fft(env .* hamming(N));
  f_env = (0:N-1) * fs / N;
  amp_env = abs(E) / N * 2;
  half = 1:floor(N/2);
  f_env = f_env(half);  amp_env = amp_env(half);
end
```

⚠️ `hilbert` 已实测可用（2026-10-26，CWRU 105.mat 真实轴承数据，12 万点）。注意判断它前必须先 `pkg("load","signal")`，否则 `exist('hilbert')==0` 造成假阴性——**所有包函数的可用性探测都必须在加载对应包之后进行**。

## 6.1 真实数据验证记录（CWRU 公开数据集）

数据：Case Western Reserve University Bearing Data Center（公开、免费、注明出处即可用）。
- `105.mat`：内圈故障 0.007"，0HP，1797rpm，12kHz，DE 通道 121265 点
- `97.mat`：正常基线，1796rpm，12kHz，DE 通道 243938 点
- 下载：`https://engineering.case.edu/sites/default/files/{97,105}.mat`（文件是 2000 年的 MATLAB 5.0 格式，Octave `load` 可读；**注意下载易截断，读报错时先核对文件大小**）

验证结果（方法链已固化为 `examples/demo_sig_envelope.m`，用自带合成冲击信号可直接跑；
下表是 2026-10-26 用上面两组真实数据跑出的结果）：

| 特征频率 | 故障突出度 | 正常突出度 | 对比 |
|---|---|---|---|
| BPFI 162.2 Hz | 282.9× | 2.6× | 109.9 倍 |
| 2×BPFI 324.4 Hz | 81.1× | 2.7× | 29.7 倍 |
| 3×BPFI 486.6 Hz | 48.4× | 1.2× | 41.9 倍 |

方法链：butter 4 阶 500–5000Hz 带通 → filtfilt 零相位 → hilbert 包络 → 去直流 → Hann 窗 FFT → 与背景中位数比突出度。
轴承参数（官网系数，多论文交叉一致）：SKF 6205，9 滚珠，BPFI=5.4152·fr，BPFO=3.5848·fr，BSF=4.7135·fr，FTF=0.39828·fr；自洽校验 BPFO+BPFI=9·fr ✓。

## 7. 去噪套路（默认参数）

1. **宽带噪声 + 已知频带** → IIR/FIR 带通或低通，用 `filtfilt` 保相位
2. **脉冲噪声** → `medfilt1`
3. **平滑** → `sgolayfilt`，阶数取 3，窗长取 11~31
4. **未知频带** → 先 `pwelch` 看功率谱定位，再设计滤波器
5. 滤波器阶数默认从 4 阶起步，检查 `freqz` 幅频响应确认阻带衰减够用

## 8. 典型代码骨架

```matlab
% 依赖: Octave signal 包（pkg load signal）或 MATLAB Signal Processing Toolbox
pkg("load", "signal");

fs = 1000;  t = (0:1/fs:2)';
x  = sin(2*pi*10*t) + 0.5*sin(2*pi*120*t) + 0.2*randn(size(t));

% 50 Hz 低通，4 阶 Butterworth，零相位滤波
Wn = 50 / (fs/2);
[b, a] = butter(4, Wn);
y = filtfilt(b, a, x);

% 频谱对比
h = sim_fig();
subplot(2,1,1); pwelch(x, hamming(256), 128, 512, fs); title('滤波前功率谱');
subplot(2,1,2); pwelch(y, hamming(256), 128, 512, fs); title('滤波后功率谱');
sim_export(h, 'signal_result.png');
```
