# 似然面仿真 / 多模型叠加混合仿真

> 定位：似然面是"参数估计的可视化与可辨识性诊断"；多模型叠加是把不同范式
> 子模型装进同一个步进循环。两者共享同一套验证纪律：**与解析解对照**。

## 1. 似然面仿真（Likelihood Surface）

### 1.1 四类标准形态与判据

| 形态 | 特征 | 判据（`lik_surface` 自动输出） | 处理 |
|---|---|---|---|
| 光滑单峰 | 二次型附近，谷底各向同性 | 峰数=1，曲率比 < 30 | 直接 MLE + Hessian 协方差 |
| 多峰非凸 | 多个可分辨局部极大 | 峰数 ≥ 2（95% 置信域分离） | 多起点/全局搜索，声明标签 |
| 平坦山脊 | 存在弱约束方向 | 30 ≤ 曲率比 < 1e4 | 报组合参数与剖面区间 |
| 高维简并 | 零信息方向/谱连续跨越 | 曲率比 ≥ 1e4 或 Hessian 秩亏 | 只报可辨识组合，单参数 CI 发散 |

曲率比 = 观测 Fisher 信息（峰处负 Hessian）最大/最小特征值之比。
峰的可分辨判据：两个局部极大必须落在**互相分离的 95% 置信域**内
（同一连通域内的数值起伏不是多峰，是山脊上的噪声）。

### 1.2 引擎用法（`scripts/lik_surface.m`）

```matlab
ll = @(th) sum(log(0.5*phi(th(1)) + 0.5*phi(th(2))));   % 对数似然
g.lo = [-4; -4];  g.hi = [4; 4];  g.n = [161; 161];
S = lik_surface(ll, g);
S.shape      % 'smooth' | 'ridge' | 'multimodal' | 'degenerate'
S.th_hat     % 亚网格精化的峰位置（精化未提升似然自动回退网格点）
S.cov        % 峰处 Hessian 反演的渐近协方差 = CRLB
S.peaks      % 全部局部极大（含顶点精化与曲率）
S.diag.ratio % 曲率比（形态判据）
```

- d=1/2 走全网格（161×161 约 0.5 s）；d>2 自动走高维路径：
  多起点 MLE + 数值 Hessian 谱 + **零空间基**（`S.nullspace`，秩亏方向）
- 网格最大点未必是峰：引擎用 3×3 二次拟合做顶点精化
  （S(u)≈c+b'u+u'Au，顶点=-A⁻¹b/2，协方差=(-2A)⁻¹），
  弯曲山谷上高阶项会把拟合带偏，**守卫**：精化点似然不升则回退网格点
- Hessian 步长自适应：平坦山脊的短轴尺度远小于网格距，固定步长必错

### 1.3 剖面似然与可辨识性判决（`scripts/lik_profile.m`）

```matlab
P = lik_profile(ll, th_hat, 2, lo, hi, 61);
P.class   % 'identifiable' | 'practical' | 'structural'
P.int95   % 95% 区间（D=thr 穿越点线性内插）
```

- 口径：D = 2(ℓmax − ℓ_profile) ~ χ²₁（Wilks），95% 阈值 **3.841**。
  注意 1.92 是"未加倍"的对数似然差阈值，两者勿混用
- structural：全剖面平坦（数据不含该参数的独立信息，Hessian 秩亏）
- practical：有极小点但区间到达搜索边界（数据信息不足，典型山脊）
- 逐点极大化用多起点 fminsearch；剖面失败会造成区间假性收窄，
  区间应与 Hessian 近似互相校验（smooth 形态下两者应差 < 5%）

### 1.4 标准测试形态（`scripts/lik_shapes.m`）

`lik_shapes('smooth'|'multimodal'|'ridge'|'degenerate', ...)` 返回带**已知真值**
的对数似然与解析 Fisher 信息，用于验证求解器。degenerate 构造：
d 个参数只有 m=d−nnull 个线性组合进入似然 → Hessian 秩亏、
零空间方向似然严格平坦（实测跨度 1e-24）。

### 1.5 锚点文献（公开链接已核实）

| 文献 | 形态 | 链接 |
|---|---|---|
| Fisher 1922, Phil.Trans.A 222:309 | 光滑单峰/CRLB/效率 | doi:10.1098/rsta.1922.0009 |
| Rosenbrock 1960, Comput J 3:175 | 平坦弯曲山脊 | doi:10.1093/comjnl/3.3.175 |
| Richardson & Green 1997, JRSS-B 59:731 | 多峰/label switching | doi:10.1111/1467-9868.00095 |
| Gutenkunst 2007, PLoS Comput Biol 3:e189 | 高维宽松谱 | doi:10.1371/journal.pcbi.0030189 |
| Raue 2009, Bioinformatics 25:1923 | 剖面可辨识性方法 | doi:10.1093/bioinformatics/btp358 |

复现脚本：`paper/T21..T25`（全部实跑，见 paper/README.md 索引）。

## 2. 多模型叠加的混合仿真（`scripts/hybrid_stack.m`）

### 2.1 引擎语义

不同范式子模型块（ode / discrete / static / noise）装进同一步进循环，
输出经耦合矩阵 C 线性叠加成彼此的输入，含反馈环时用阻尼不动点迭代：

```
u = C·y(x, u) + w(t)        % 代数环, 收敛判据 max|Δu| < tol
每块按自己的 rate 推进(多速率, 零阶保持); ode 块内部 RK4 子步
```

**struct 数组要求所有块字段一致**——用统一构造器建块（见脚本头示例），
否则拼接报 "field names mismatch"。

```matlab
mk = @(name,type,rate,f,g,h,x0,nout) struct(...);   % 统一构造器
b1 = mk('plant','ode',1, @(t,x,u)[x(2); u(1)-4*x(1)], [], @(t,x,u)x(1), [1;0], 1);
b2 = mk('noise','noise',10, [], [], @(t,x,u) 0.1*randn, [], 1);
sys.blocks = [b1, b2];  sys.C = [0 1];   % 噪声叠加进 plant 输入
sys.T = 10;  sys.dt = 0.01;
R = hybrid_stack(sys);
```

### 2.2 三种"叠加"

1. **输出叠加（并联）**：C 的行做加权求和，总输出 = Σ 子模型贡献
2. **范式叠加（混合）**：ODE + 离散递推 + 随机源 + 静态代数共存
3. **反馈叠加（闭环）**：C 出现环时不动点迭代自动解（残差 R.resid 可查）

### 2.3 精度语义（最容易踩的坑）

- **耦合输入在一个通信步内冻结（ZOH）**——这是 FMI 联合仿真的标准语义，
  时变外激励经 C 耦合会引入 **O(dt) 误差**（实测 dt=0.002 时约 1.4e-3）
- 要 RK4 级精度：把时变激励写进块内 f(t,x,u)（如阶跃常量 → ZOH 无差），
  或减小通信步长
- 多速率块的耦合误差同为 O(rate·dt)
- **线性叠加原理是免费的自检**：联合仿真必须等于各单源仿真之和
  （实测 3.8e-15，机器精度）；不等 = 引擎用错（常见：忘设 C、
  或分解时两个源都打进同一块）

### 2.4 验证规范（交付必附）

1. 线性系统：叠加原理残差 < 1e-12
2. 有解析解：报告与解析解的最大误差及其 O(dt) / O(dt²) 标度
3. 多速率：对比 rate=1 基准，容差按 ZOH 语义给出
4. 代数环：报告 R.resid（应 < tol）与平均迭代数

锚点文献：Newmark 1959（模态叠加 + 直接积分互证，
doi:10.1061/JMCEA3.0000098），复现脚本 `paper/T25`。
