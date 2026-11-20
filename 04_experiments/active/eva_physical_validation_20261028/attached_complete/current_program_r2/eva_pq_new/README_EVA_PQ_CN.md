# 标准 EVA + 物理 CP-OTFS + P<Q 独立实验支线

## 与原 R2 的关系：冻结原始代码，不覆盖

原 R2 是 `main/main_v599_uamp5_v2.m` → `common/case_builder_v1.m` → 五个算法。其 `P=Q=102`，改造前的矩阵为对角矩阵；旧 `algorithms/bgmrf/fun2_bgmrf_uamp_v2.m` 强制使用 `assets/fig2_v5492_strict_config.mat` 中固定 102 节点邻接图，不能仅换 A 矩阵就运行。`main/r2_entry.m`/`guards/r2_preflight.m` 还有冻结协议、矩阵指纹和实验身份检查。**不要直接篡改这些协议或把这套新代码当作原 R2 的复现。**

新增支线位于 `eva_pq_new`；与 R2 同包保存，但运行新入口即可：

```matlab
cd('current_program_r2')   % 修改为本机解压后的路径
addpath(fullfile(pwd,'eva_pq_new'));
report = eva_pq_smoke();     % 建议先运行，需 Communications Toolbox
T = eva_pq_run();           % 3 seeds × 7 SNR × 3 arms 演示
% eva_pq_plot();           % 可选：真实信道图
```

若直接使用顶层新入口，也可以：

```matlab
run('current_program_r2/run_eva_pq.m')
```

MATLAB 未在此生成环境内安装；**已完成源代码静态检查和独立数值公式检查，尚未 MATLAB 实机执行。** 请先运行 `eva_pq_smoke`，不要跳过里面的断言。

## 文件和对照表

| 旧文件 / 旧语义 | 新支线文件 / 变化 |
|---|---|
| `common/case_builder_v1.m`：人工 8 子径/抽头，修改 EVA PDP | `eva_pq_new/eva_pq_case.m`：标准 EVA 9 抽头 PDP、Jakes、分数时延、`comm.RayleighChannel` |
| 旧 builder 的 64×128、`P=Q=102`、单脉冲导频 | `eva_pq_new/eva_pq_config.m`：128×256、P=128、Q=182、多符号 QPSK 训练 |
| 旧 builder 直接 `Y=A*h+W` | `eva_pq_new/eva_pq_otfs_tx.m`, `_rx.m`, `_geom.m`, `_case.m`：先构造物理发送波形，通过实际时变信道生成接收信号，再检验线性近似 |
| 旧 builder 每一信道 64 列噪声平均 | 新 builder 单物理帧单次接收，时域加复高斯噪声 |
| `assets/fig2_v5492_strict_config.mat`：固定旧图 | 新 `eva_pq_geom.m`：按 13×14 新候选窗自动生成时延/多普勒边表 |
| `algorithms/bgmrf/uamp_bgmrf_eq13_bg_ctrl567_local.m`：固定 κ | 新 `eva_pq_estimate.m`：共享似然和 BP 核心、支持独立 BG、相同 β、不同 β |
| `main/main_v599_uamp5_v2.m`：冻结 5 算法实验 | 新 `eva_pq_run.m`：独立 3 臂实验、记录窗口能量、模型失配、NMSE |

## 主参数

- 4 GHz 载波、80 km/h，最大 Doppler ~296.5 Hz。
- `N=128`、`M=256`、子载波间隔 15 kHz、CP=24 采样点，时延网格采样周期约 260.4 ns。
- 标准 3GPP EVA 9 条抽头：`[0 30 150 310 370 710 1090 1730 2510]` ns；功率 `[0 -1.5 -1.4 -3.6 -0.6 -9.1 -7 -12 -16.9]` dB。
- 9 个路径增益由 Jakes 时变衰落生成，而不是在二维网格上人工投放整数偏移。
- `k=-6:6`、`l=0:13`，Q=182；接收观测候选 16×10，按固定 seed 选择 P=128。
- 发射已知 QPSK 导频位置为 28×23 的 DD tile（644 格），**其余 32768−644 格全部置 0**：这是**导频专用训练帧**，不是约 2% 开销的数据共存方案。若要数据通信和低开销，需要额外设计数据/保护与干扰模型。
- 扫描 0:5:30 dB；**噪声方差固定**为每个已知 QPSK DD 符号能量 `1*10^(-SNR/10)`，不是按当前衰落的接收能量重设噪声；输出另记录实测观测 SNR。
- BG、各向同性 MRF、各向异性 MRF 三臂共享同一观测矩阵、物理信道、噪声，差别仅在 Ising 图权重（当前 β/先验是临时初值，正式发表前在独立验证种子上选定并固定）。

## 物理与数学一致性

令 `coeff = info(chan).ChannelFilterCoefficients`，`pg` 为通道输出的逐样本路径增益，则实际离散时变冲激响应是

`g(n,l) = sum_i pg(n,i)*coeff(i,l)`。

经过正向样本时间傅里叶变换定义真值 `h(k,l) = FFT_n{g(n,l)}/nSamples`，截取候选 `k,l`。每一个 A 的列是在**相同 OTFS 导频波形**上施加对应的 `exp(j2πkn/nSamples)` 多普勒调制与 `l` 采样延迟，经过同一个 CP 去除和 OTFS 解调、再选择 P 行所得。

此时 `A*h` 是真实时变波形模型按截断基展开的预测值，而 `yClean` 直接来自 `comm.RayleighChannel`。二者差值是 `model_resid`，不能省略，也不能向估计算法泄露真值。`window_energy` 是**样本时间傅里叶系数在候选 (k,l) 窗口内的能量占比**，不是路径数占比。

## 使用前必须跑的检查

1. `eva_pq_smoke()` 的正反 OTFS 变换误差、`Phi` 物理字典一致性误差须小于 1e-10。
2. 基于 `pg` 与真实 FIR 的时间响应重构误差须小于 1e-7。
3. `P=128<Q=182` 且 `Phi` 满行秩，记录条件数。
4. `beta_iso=0` 与独立 BG 一致（数值误差 <1e-9）。
5. 检查物理 window_energy 和 noiseless model_resid，当前 95% 和 15% 仅为**演示级警告**，不是论文级验收标准。若能量泄漏或失配过大，应增加 `k_bins`/`l_bins`、重新设计 P 和训练位置，而不是继续声称算法性能成立。
6. 只有通过上述模型一致性验证，才在**干净的新随机种子**上运行 300+ 信道实例；误差条、配对对照和参数选择协议另行建立。

## 已知局限

- 这是标准 EVA PDP+Jakes 的物理统计信道模拟，利用 MATLAB 的内置分数时延滤波；它不是对某条真实高速公路传播环境的实测复现。
- `h` 是 182 维离散时间频域投影，不是 9 条物理路径本身，分数 Doppler 泄漏会使 h 近似稠密。BG/MRF 未必有优势。
- `Phi` 定义在具有整帧 Doppler 指数基的时变 FIR 模型上，不直接等于用户所上传 WCL 的整数 Doppler 理想矩阵；已经清楚记录模型差异。
- 新 `eva_pq_estimate.m` 是从 R2 的 UAMP+BG 证据与 Ising-BP 结构改写出来的**独立研究代码**，新增了 g/h 阻尼，故不能声称与原冻结 R2 算法逐位一致。
- 在没有 MATLAB 的环境中未能实际验证 `comm.RayleighChannel` 所在版本的具体 FIR 长度。`eva_pq_case` 会在 `CP` 不够时主动报错，不会静默修改滤波器。
- 目前只有初始三组 β 设置，尚未实现正确的各向异性 β 学习或严格的统计显著性验证。

## 公开依据

- 3GPP TS 36.104 Annex B.2: https://www.itecspec.com/3gpp/36.104/s/b.2
- MathWorks `comm.RayleighChannel` 和 `ChannelFilterCoefficients`: https://www.mathworks.com/help/comm/ref/comm.rayleighchannel-system-object.html
- MathWorks OTFS modulation and Zak transform: https://www.mathworks.com/help/comm/ug/otfs-modulation.html

## 绘图和可选的原文 SBL 基线

运行 `T=eva_pq_run()` 后，可调用 `eva_pq_plot_results()` 绘制三臂的探索性平均 NMSE 曲线（先平均线性 NMSE，再转 dB）。

可选地将 R2 自带 `GMD-GAMP-SBL` 放到同一个新观测上评估（**未经 MATLAB 验证；需单独记录预算与复杂度**）：

```matlab
C=eva_pq_config(); G=eva_pq_geom(C);
CASE=eva_pq_case(C,G,610001,15,910001);
gmdResult=eva_pq_gmd_baseline(CASE);
nmseGMD=norm(gmdResult.h_hat-CASE.truth.h)^2/CASE.truth.h2;
fprintf('GMD-GAMP-SBL NMSE = %.2f dB\n',10*log10(nmseGMD));
```

旧 GMD SBL 为 30 外层上限，新三臂为 60 轮，不能把这个快捷基线称为“统一迭代预算比较”；正式对照还需要补齐迭代收敛、公平运算资源与先验调优。
