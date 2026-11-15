# Octave / MATLAB 兼容性对照

> 标记说明：✅ = 本机 Octave 11.3.0 实测验证；📄 = Octave Forge 文档记载，待实测确认。

## 1. 环境探测

```matlab
is_oct = (exist('OCTAVE_VERSION', 'builtin') ~= 0);
```

✅ 实测：Octave 返回 5（builtin），MATLAB 返回 0。

## 2. 包加载（必须用函数语法）

| 写法 | 结果 |
|---|---|
| `pkg load control` | 命令语法，字面量，仅适用于硬编码包名 |
| `pkg("load", "control")` | ✅ 函数语法，变量与字面量都正确 |

⚠️ 生成含循环/变量的加载代码时**必须**用函数语法。
实测：命令语法传入 cell 元素会报「package (pkgs{i}) is not installed」。

MATLAB 无 `pkg`，用 `license('test','Control_Toolbox')` 检测工具箱。

## 3. 图形输出（headless 硬规则）

✅ 实测结论：

| 写法 | Octave headless 结果 |
|---|---|
| `graphics_toolkit('gnuplot'); figure('visible','off'); print(...)` | ❌ 失败，figure 内部仍是 fltk |
| `h = figure('visible','off'); graphics_toolkit(h,'gnuplot'); print(h,...)` | ✅ 成功 |
| fltk 工具箱 + headless | ❌ 失败，`DISPLAY=''` |

gnuplot 5.2.8 随 Octave Windows 发行版内置于 `mingw64/bin/`。
统一走 `sim_fig.m` + `sim_export.m`，不手写 figure/print。

### CJK 字形规则（✅ 实测定论）

- **headless PNG 导出会静默丢失图内中文**：标题/轴标签中的汉字完全不出现（非方框、非乱码，是直接消失）
- 已排除的原因：`defaultaxesfontname` 设中文字体无效；`LC_ALL=C.UTF-8` 无效；figure 无 `fontname` 属性
- 已确认的事实：**gnuplot 直接调用走 pngcairo 终端时中文渲染完美**（实测通过），控制台 `fprintf` 中文输出也完全正常
- 判定为 Octave Windows 版 gnuplot 终端链路的编码/字形问题，headless 场景无解

**代码规范（强制）**：
- 图内文字（title/xlabel/ylabel/legend/text）一律用 ASCII（英文/数字）
- 中文只出现在：脚本注释、控制台 `fprintf` 输出、给用户的解读回复中
- 交互式环境（Octave GUI 的 qt 工具箱、MATLAB）中文图内显示正常，但生成的脚本不得依赖该前提

### subplot 间距规则（✅ 实测）

gnuplot headless 下 `subplot(2,1,x)` 的默认垂直间距**不足**：上子图的 `xlabel` 与下子图的 `title` 文字重叠（实测复现于两张图）。

**代码规范（强制）**：一个 figure 只画一张图；需要多张图就开多个 figure、导出多个 PNG 文件。禁止在生成代码中使用 `subplot` 拼图。

## 4. 不存在的函数（Octave 侧需替代）

✅ 实测 `exist() == 0`：

| MATLAB 函数 | Octave 替代 |
|---|---|
| `optimoptions` | `optimset` |
| `envelope` | 自写 Hilbert 包络（见 signal-toolbox-map） |
| `particleswarm` / `simulannealbnd` / `gaoptimset 之外的智能算法` | `ga` 包仅覆盖 GA；PSO/SA/ACO/NSGA-II 需自写 |
| `pdepe` / `pdetool` / `assempde` | 无，FEM 需自写 |
| `simulink` / `simscape` 全系 | 无等价物，走双轨策略 |
| `stepinfo`（待确认） | 📄 control 包有记载，M5 实测确认 |
| `ode23t` / `ode23s` | 📄 有 `ode23`/`ode45`/`ode15s`，刚性方程用 `ode15s` |

## 5. 类方法调用

✅ 实测：`c2d` 用 `exist('c2d')` 探测为 0，但作为类方法可用：

```matlab
sys = tf(1, [1 2 1]);
sysd = c2d(sys, 0.1);   % 正确，不要用 exist() 判断可用性
```

同理适用于 `ss`/`tf`/`zpk` 对象的方法。判断函数可用性时，类方法一律按对象调用验证，不能只看 `exist()`。

## 6. 语法差异

| 项 | 说明 |
|---|---|
| 字符串 | 统一单引号 `'`，双引号在 MATLAB R2017a 前是语法错误 |
| `end` 索引 | 两边一致 |
| 逻辑短路 | 统一用 `&&` / `\|\|`，不用 `&`/`\|` 做标量逻辑 |
| `~` 忽略输出 | ✅ 两边均支持 |
| 函数句柄 | `@(x) x.^2` 两边一致 |
| struct 动态字段 | `s.(name)` 两边一致 |
| `sprintf`/`fprintf` | 两边一致 |
| 命令语法求值 | Octave 命令语法的参数**不求值**（见第 2 节），MATLAB 同理但更宽松；统一用函数语法规避 |

## 7. 包 shadow 警告

✅ 实测：加载 `statistics` / `nan` 包会 shadow 核心函数（`mean`/`median`/`cov`/`corrcoef`/`iqr`/`mad`/`detrend` 等）。

处理原则：
- 技能生成的脚本若同时需要 signal 与 statistics，先加载 signal，最后加载 statistics
- 若用户脚本依赖核心统计语义，提示该风险
- `matgeom` 加载时有一条 `polynomialCurves2d` 路径警告，不影响功能

## 8. 本技能内嵌脚本

| 脚本 | 作用 |
|---|---|
| `scripts/env_probe.m` | 探测环境/包/函数/图形工具箱 |
| `scripts/sim_fig.m` | 创建 headless 兼容图窗 |
| `scripts/sim_export.m` | 统一 PNG 导出 |

生成给用户的自包含脚本时，将这三个脚本的功能**内联**进用户脚本，不要求用户安装本技能目录。

## 9. 函数语义陷阱（✅ 全部实测复现，2026-10-26）

### 9.1 窗函数返回列向量 → 广播陷阱

`hann(N)` / `hamming(N)` 返回 **N×1 列向量**。行向量信号 `x .* hann(N)` 会**广播成 N×N 矩阵**，FFT 结果全错且**不报错**（MATLAB R2016b+ 同样行为）。

```matlab
x = x(:);                 % 加窗前强制列向量
X = fft(x .* hann(N));    % 列 .* 列, 安全
```
实测症状：Hann 窗频谱峰值检测为空、能量算出 0.0000。

### 9.2 lsim 对含纯积分器的 tf 失败

`lsim` 对分母含零根（1/s 积分器）的 tf 内部走 descriptor 路径，报
`ss: dss2ss: this descriptor system cannot be converted to regular state-space form`。
而 `step` 对同样系统正常。

**规避**：用 tf 代数把要观测的通道都写成闭环传递函数，全部走 `step`：
```matlab
T_w = feedback(C * G, 1);        % 参考->输出
T_u = feedback(C, G);            % 参考->控制量: C/(1+C*G)
T_i = feedback(C, G) * G_i;      % 参考->其他通道: 闭环*前向
```
⚠️ 注意别写成 `feedback(C*G_i, G)`——那是 C·G_i/(1+C·G_i·G)，分母多乘了 G_i（实测踩过：稳态电流错 3.5 倍）。

### 9.3 awgn 的 snr 是采样 SNR，不等于 Eb/N0

实测（10dB、'measured'）：实/复信号的噪声方差均正确。但 BPSK 判决噪声应为 N0/2，而 awgn 给 σ²=10^(-snr/10) → **实 BPSK 单采样时 snr = EbN0dB + 3.01dB**。直接误用 snr=EbN0 会导致 BER 全线偏高 ~3dB（实测复现）。

**规避**：按定义自加噪，双环境行为一致：
```matlab
r = s + sqrt(N0/2) * randn(size(s));    % N0 = 10^(-EbN0dB/10), Eb=1
```

### 9.4 pskmod 默认单位幅值星座

`pskmod(syms, M)` 输出**单位圆**星座（Es=1）。若按 Es=2（±1±j）假设加噪，等效 Eb 减半，SER 偏高 3dB（实测复现）。需要 Es=2 时乘 `sqrt(2)`，解调前除回。

### 9.5 feedback 的多输出反馈要用索引形式

`feedback(sys1, sys2)` 默认假设输出数=输入数。对 2 输出系统只反馈某一路时：
```matlab
T = feedback(sys1, 1, 1, 2);   % (feedin=1, feedout=2)
```
直接传选择矩阵会报 `feedin indices` 错误。

### 9.6 queueing 包 qsmm1 返回结构不兼容

`qsmm1(lambda, mu)` 报 `scalar cannot be indexed with .`（返回结构字段与预期不符）。调用 queueing 包函数一律 try-catch，公式解析解兜底（M/M/1: Ls=ρ/(1-ρ), Lq=ρ²/(1-ρ), Ws=1/(μ-λ), Wq=ρ/(μ-λ)）。

### 9.7 杂项

- `conv([L R],[J b]) + Kt^2*[0 1]`：1×3 加 1×2 报 nonconformant——多项式系数常数项要用 `den(3)=den(3)+Kt^2` 补
- 脚本内函数定义必须在**首次调用之前**（放在文件末尾会 undefined）
- `legend` 的标签数量与曲线数量一致，否则 gnuplot 出图缺图例

### 9.8 广播方向陷阱（算法实现高频，实测于自写算法库）

- `rand(n,d) .* (ub-lb)`：**列向量与 n×d 不可广播**（n≠d 且都不是 1 时报 nonconformant）——上下界要取**行向量** `ub'-lb'`
- 窗函数 `hann(N)` 返回**列向量**：行向量信号点乘会广播成 N×N 矩阵（见 9.1）——同一族坑的两个方向
- 规范：**矩阵批量初始化一律配行向量**（`lb' + rand(n,d).*(ub'-lb')`）；**逐行/滤波配列向量**（`x(:) .* hann(N)`）

### 9.9 for 循环对列向量只迭代一次（实测于 NSGA-II）

`for i = v` 的语义是**逐列**迭代：`v` 为列向量时循环只执行一次，`i` 得到整个列向量（然后 `S{i}` 之类变成多值列表，报 `invalid type in for loop expression`）。
`find()` 返回**列向量**是常见触发源。

**规范**：`for` 的循环变量表达式必须保证是行向量：`for i = find(...)'` 或 `v(:)'`。

### 9.10 逻辑掩码必须是 logical 类型

`ones(n) .* true` 生成的是 **double 矩阵**（值全 1），用它做索引 `C(mask)` 报 `subscripts must be either integers...`。
**规范**：掩码一律用 `true(n)` / `false(n,1)` / 比较表达式直接生成。

### 9.11 脚本内子函数不能修改脚本主体变量

脚本文件里定义的子函数与主体作用域隔离，子函数内的计数器修改不生效。
**规范**：测试/驱动脚本里的 PASS/FAIL 计数直接内联在主体，不经过子函数。

### 9.12 rand 与 randn 是两套独立发生器（✅ 实测，2026-10-28）

**现象**：只写 `rand('state', 5)` 时，代码里用 `randn` 的部分（NSGA-II 的变异、
模拟退火的扰动、BPSK 的噪声）**每次运行都不同**。实测同一脚本连跑两次，
ZDT1 的 `g 值收敛` 分别为 1.0055 与 1.0901。

**后果**：写进文档的"基准输出"不可复现；回归测试可能这次 PASS 下次 FAIL，
排查时误以为是算法不稳定。

**规范**：两套发生器都要播种，且在同一个种子处。

```matlab
% ✅ 正确：两个都播
rand('state', 5);  randn('state', 5);

% ❌ 错误：randn 未播，含 randn 的部分每次不同
rand('state', 5);
```

MATLAB 侧 `rng(5)` 会同时设定两者，但 Octave 的 `rng` 兼容层行为随版本而异，
**跨平台脚本用上面两行显式写法最稳**。选项结构体里的 seed 分支同理：

```matlab
if isfield(opts, 'seed')
  rand('state', opts.seed);  randn('state', opts.seed);
end
```

### 9.13 Octave 专属语法在 MATLAB 下直接报错（✅ 实测）

本技能面向两边，因此**只写交集语法**。以下写法在 Octave 里合法、在 MATLAB 里是语法错误：

| 不要写 | 改写为 | 说明 |
|---|---|---|
| `endfor` / `endif` / `endwhile` / `endfunction` | `end` | Octave 全部接受 `end`，反方向不成立 |
| `printf(...)` | `fprintf(...)` | MATLAB 没有 `printf`；Octave 两者等价 |
| `a != b` | `a ~= b` | `!=` 在 MATLAB 是语法错误 |
| `#` 行注释 | `%` | MATLAB 不认 `#` |
| `unwind_protect` / `end_try_catch` | `try` / `catch` / `end` | — |

**一个易忽略的坑（本次实测踩到）**：单行 `if` 的 `end` 之后不能再跟语句。

```matlab
% ❌ Octave 与 MATLAB 都可能报语法错误（end 后跟语句）
if isfield(opts,'seed'), rand('state',s); end  randn('state',s);

% ✅ 展开成块
if isfield(opts,'seed')
  rand('state', s);  randn('state', s);
end
```

**一致性检查脚本**（打包前跑一遍，比人眼可靠）：

```bash
grep -rnE '^[[:space:]]*(endif|endfor|endwhile|endfunction)[[:space:]]*$' scripts/ examples/
grep -rnE '(^|[^a-zA-Z_])printf[[:space:]]*\(' scripts/ examples/
grep -rnE '!=' scripts/ examples/
```

另外，脚本内的局部函数在 Octave 中必须定义在**首次调用之前**，MATLAB 则要求放在
**文件末尾**——两者不可兼得。要同时支持两边，就别用局部函数，把辅助逻辑内联进主流程
（`examples/demo_ctrl_pid_tune.m` 就是这么写的）。
