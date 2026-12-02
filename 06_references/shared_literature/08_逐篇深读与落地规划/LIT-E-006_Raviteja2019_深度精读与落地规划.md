# LIT-E-006 · Raviteja, Phan, Hong 2019（IEEE TVT）· 深度精读与落地规划

> **文献**：P. Raviteja, K. T. Phan, Y. Hong,
> "Embedded Pilot-Aided Channel Estimation for OTFS in Delay-Doppler Channels",
> *IEEE Transactions on Vehicular Technology*, vol. 68, no. 5, pp. 4906–4917, May 2019.
> **DOI**：**10.1109/TVT.2019.2906357**（PDF 首页：2018-08-24 投稿，2019-03-16 接收，2019-03-20 在线发表，2019-05-28 当前版本）
>
> **本地原文（权威版本）**：`SHARED_LITERATURE/01_论文原文/LIT-E-021_raviteja2019_ep_original_201914775.pdf`
> SHA-256 `5d74664e4f8e77d321aa8f901aadfd8f06f98a5232221e11db94a03599fd9fa6`，1 914 775 字节，**12 页**（PDF p.1 = 印刷 4906，p.11 = 4916）
> 同文异哈希副本：`LIT-E-020_raviteja2019_ep_desktop_20261130.pdf`（SHA `bcfca1ad…`，1 914 779 字节，差 4 字节）——**引用一律以 LIT-E-021 为准**
>
> **本轮阅读范围**：**12 页逐页渲染通读**，式 (1)–(12)、Fig. 1–18、Table I–III、参考文献全部核对
> 渲染图：`07_抽取文本_辅助/渲染图_LIT-E-006/p0001…p0012.png`（+ `p0003_eq4_crop.png`、`p0003_left_col.png`）
>
> **既有笔记**：`02_逐篇精读笔记/06_raviteja2019_ep_otfs.md`（**首行已自标"历史、需纠正"，不可直接引用**）
> **权威重读**：`02_逐篇精读笔记/14_raviteja2019_fractional_ep_revisit.md`（2026-11-24 正式重读 + 逐式核查）

---

## 0. 本篇在文献谱系中的位置与三条硬结论

### 0.1 ★ LIT-E-006 与 LIT-E-014 是**同一篇的两轮阅读**，不是两篇文献

- `06_raviteja2019_ep_otfs.md` 首行：「**2026-11-24 重读提醒**：本页保留历史，不视为最终研究决策。泄漏核转录、时延保护方向、"已知数据干扰"及"不采纳全保护区"等表述需纠正或撤回作为当前依据。」
- `14_…_revisit.md` 是对**同一篇**（同一 DOI、同一 PDF）的正式重读与逐式核查，**覆盖并纠正**旧笔记。
- ⇒ **总台账里 LIT-E-014 应标注为"LIT-E-006 的逐式重读"**，两篇不得重复计为两条独立证据；**本文件是二者合并后的最终版**。

### 0.2 ★★ 对总台账 X-02 的实质修正：**"时延侧单边"说的是接收观测窗口，不是发射保护区**

逐页核对（PDF p.4 = 印刷 4909 的 Fig. 1、式 (6)(8)；PDF p.5 = 4910 的 Fig. 3；p.6 = 4911 的 Fig. 4）：

| 层面 | 多普勒方向 | **时延方向** |
|---|---|---|
| **发射保护区**（Fig. 1a / 式 (5)(8)） | `k_p−2k_ν ≤ k ≤ k_p+2k_ν` ⇒ **双侧** | `l_p−l_τ ≤ l ≤ l_p+l_τ` ⇒ **双侧** |
| **接收观测窗口**（Fig. 1b / 式 (6)） | `k_p−k_ν ≤ k ≤ k_p+k_ν` ⇒ **双侧** | `l_p ≤ l ≤ l_p+l_τ` ⇒ **单侧** |

原文接收端原话（4909 页）：「At the receiver, we use the received symbols `y[k,l]`, `k_p−k_ν ≤ k ≤ k_p+k_ν`, `l_p ≤ l ≤ l_p+l_τ` for channel estimation.」

**调和结论**：Ouchikh 2022 的"DD 域时延移位非负 ⇒ 护区时延侧单边"与 Raviteja 2019 的"发射双侧、接收单边"**不矛盾，各说一半**：
- **发射**保护区必须**双侧**（路径时延可正可负）；
- **接收**观测窗口在时延轴上**只能单边**（DD 域移位非负，只能往后累加）。

⇒ **X-02 必须改写为这一层**，否则会写出"发射护区单边"这种错误结论。
⇒ **护区几何从此有两个独立来源**，不再单点引用（X-40）。

### 0.3 ★★ 本篇是**我们噪声白性议题的正面文献**：原文把"处理噪声相关"明确列为未来工作

4908 页原话（右上栏）：

> "implementing a window other than the rectangular function at the receiver results in a **correlated noise**. Further, **whitening the noise affects the sparse structure of OTFS** thus increasing the receiver complexity. The study on the effect of a transmitter window is beyond the scope of this paper."

4913 页再写：矩形窗优于扁球窗（prolate window）"due to the **noise correlations** caused by the prolate window… **a better detection scheme that can handle the noise correlations will be considered in future work**."

⇒ **这正好命中我们项目的核心张力**，且给出三条路线的原始出处：

| 路线 | 出处 | 我们的位置 |
|---|---|---|
| ① 白化噪声 | Raviteja 指出**会破坏 OTFS 稀疏结构、增大接收复杂度** | 不采用 |
| ② **不白化、把 R_v 放进后验** | Srivastava 2022 式 (38)（LIT-E-002 X-10） | **我们的路线** |
| ③ 只在理想/Dirac 脉冲下假设白 | Ouchikh 2022 式 (12)（LIT-E-001 X-07） | 我们的 Dirac 口径 |

⇒ **我们路线 = 完成 Raviteja 明确留下的那一项** ⇒ 论文可写成"补齐 Raviteja 等人指出的噪声相关处理缺口"，这是**可引述的增量定位**（X-43）。

---

## 1. 论文做了什么（一段话 + 六个构件）

在**同一个 OTFS 帧**内把「导频 / 保护 / 数据」三类符号排布在 DD 网格上，使**发射区域与接收区域互不干扰**（不依赖下一帧的数据来估上一帧的信道）。发射端在导频四周留保护区；接收端只在一块**时延单边**的观测窗口内用**阈值法**估计 DD 域信道；其余接收符号交给 MP 算法做数据检测。整数多普勒下导频+保护开销 **0.3 %–4 %**（随最大多普勒增长）；分数多普勒下 full guard **≈8 %**、reduced guard **≈2.3 %**。

| 构件 | 位置 | 关键数字 |
|---|---|---|
| ① 帧内排布（发射保护区 / 接收观测窗口） | 式 (5)(8) + Fig. 1/3/4 | 时延双侧 / 单侧两套 |
| ② 分数多普勒泄漏核 | 式 (3)(4) + Fig. 2 | α(q,κ)=D_N(−q−κ)，Σ_q\|α\|²=1 |
| ③ 阈值信道估计 | 4909 页 + 式 (6)(9) | T ≈ 3σ_p，SNR_p≥30 dB 起步 |
| ④ MP 数据检测 | 式 (2)(3)(7)(10) | 沿用其参考文献 [4][5] |
| ⑤ 矩形波形补偿 | §III-C 式 (β) | 只差一个**已知相移** β[k,l]，阈值不变 |
| ⑥ MIMO / 多用户扩展 | §V + Fig. 15–18 | 靠**时延轴错开 (l_τ+1)** |

---

## 2. 逐节逐图逐表深读

### 2.1 §I 引言 + §II-A/B 基本概念（印刷 4906–4907）

- **贡献自陈**：① 提出 DD 域嵌入式导频方案（**整数与分数多普勒各一套**）；② 接收端**阈值法**估计 + MP 检测；③ **最小开销**（整数 1 %、分数 8 %）；④ 与**完美已知信道**相比只有**边际损失**；⑤ 证明 OTFS+本方案**显著优于 OFDM**（含理想信道）；⑥ 扩展到 MIMO 与多用户上/下行。
- **脚注 2**（4907 页）：联合信道估计与数据检测方案也可配 MP 算法，可能因信道估计不完美而**改善**误差性能——「an interesting future research topic」⇒ **本项目正是"联合估计+检测"方向，可引此句定位**。
- **DD 网格定义**（4907 页）：`Γ = {(k/(NT), l/(MΔf)) : k=0..N−1, l=0..M−1}` ⇒ **多普勒轴步长 1/(NT)、时延轴步长 1/(MΔf)**。
- **OTFS 链路**：DD→TF 用 **ISFFT**；再经 **Heisenberg 变换**与发射脉冲 `g_tx(t)` 得时域信号；接收端用 **Wigner 变换**（匹配滤波 `g_rx(t)`）+ 采样器得 Y[n,m]，再 **SFFT** 得 `y[k,l]`。
  ⇒ ★ 这是 LIT-E-001 中 Ouchikh"脉冲矩阵进字典"的**前驱形态**；对我们项目"DD 算子不能被二维 DFT 对角化"的结论（记忆 `bgmrf-otfs-dd-operator-20261102`）是同源问题。
- **符号约定**：论文用 `x[k,l]`（**先多普勒 k、后时延 l**）；我们用 `X[l,k]`（**先时延、后多普勒**）⇒ **矩阵方向相反，论文图的横纵不能原样搬入项目**（LIT-E-014 已提醒，本轮复核成立）。

### 2.2 §II-C 输入–输出分析（式 1–4，印刷 4907–4909）

- **式 (1)**：`h(τ,ν)=Σ_{i=1}^P h_i δ(τ−τ_i)δ(ν−ν_i)`，`τ_i = l_{τ_i}/(MΔf)`，**`ν_i = (k_{ν_i}+κ_{ν_i})/(NT)`，`−1/2 < κ_{ν_i} ≤ 1/2`**。
  ⇒ 分数只出现在多普勒轴（相对**最近**的多普勒 tap）；**不处理分数时延**（理由：1/(MΔf) 的时延分辨率足够）。
  ⚠ 旧笔记 `06` 把分母写成 `M f_c` ⇒ **已判错**，应为 `M Δf`。
- **理想脉冲假设**：`g_tx/g_rx` 满足**双正交**（cross-ambiguity `A_{g_rx,g_tx}(t,f)=0`，除 `(0,0)` 外）⇒ 这是式 (2) 无额外相移的前提。
- **式 (2)**（整数多普勒）：`y[k,l] = Σ_{k'=−k_ν}^{k_ν} Σ_{l'=0}^{l_τ} b[k',l'] ĥ[k',l'] x[[k−k']_N,[l−l']_M] + v[k,l]`，其中 `ĥ[k',l']=h[k',l']e^{−j2π(k'/(NT))(l'/(MΔf))}`，`v[k,l]~CN(0,σ²)`（**白噪声**），路径数 `Σ_k' Σ_l' b[k',l'] = P`。
- **式 (3)**（分数多普勒）：`y[k,l] = Σ_{k'} Σ_{l'} b[k',l'] Σ_{q=−N/2}^{N/2−1} h̄[k',l',κ',q] x[[k−k'+q]_N,[l−l']_M] + v[k,l]`。
- **式 (4)**：`h̄[k',l',κ',q] = α(q,κ')·h[k',l']·(相位因子)`，其中
  `α(q,κ') = (e^{j2π(−q−κ')}−1)/(N e^{j(2π/N)(−q−κ')}−N)`。
  - 令 `D_N(x)=N^{-1}Σ_{t=0}^{N−1}e^{j2πxt/N}` ⇒ **`α(q,κ')=D_N(−q−κ')`，且 `Σ_q|α|²=1`**（有限几何级数的**精确恒等式**）。
  - 整数极限只留 `q=0`（mod N），式 (3) 退化为式 (2)。
  - **Fig. 2（4909 页）**：|α(q,κ')| 对 q，N=128、κ'=0.1 与 0.5。原文："**|α(q,κ')| reduces by −15 to −20 dB around q=−10,10**"；**κ' 越大衰减越慢**（κ'=0.5 时 |q|=10 仍约 −14.5 dB，κ'=0.1 时约 −20 dB）。
  - ⚠ **单格幅度衰减 ≠ 全尾能量界**，不能据图断言截断误差可忽略。
  - ⚠ **本轮的一处待核**：式 (4) 的**相位因子**中是否含 `κ'`——本轮在渲染页上的一次读数看起来只含 `k'`，而 LIT-E-014 的转写为 `(k'+κ')`。**两读不一致，本轮不选边**，裁剪图已留库（`p0003_eq4_crop.png`）供复核。
  ⇒ 与本项目互证：E 侧 `src/+ntn/+channel/dd_leakage_kernel.m` 的 Dirichlet 核 `D_N(x)=exp(1jπx(N−1)/N)·sin(πx)/(N sin(πx/N))`，并有「**unit energy: sum_m |D_N(a−k_m)|²=1 for every a**」与「**仅整数偏移处严格为 0，分数偏移处处非零**」的显式说明 ⇒ **与 Raviteja 的 Σ_q|α|²=1 和 Fig. 2 逐条互证**。

### 2.3 §III-A 整数多普勒情形（式 5–7，印刷 4908–4910）

- **式 (5)** 发射排布：`x_p`（k=k_p,l=l_p）；`0`（`k_p−2k_ν ≤ k ≤ k_p+2k_ν` **且** `l_p−l_τ ≤ l ≤ l_p+l_τ`）；其余 `x_d`。
  ⇒ **发射保护区：两轴双侧**。
- **护区符号数**：`N_n = (2l_τ+1)(4k_ν+1) − 1`；**开销** `(N_n+1)/(MN)`。
- **式 (6)** 接收观测（`k ∈ [k_p−k_ν,k_p+k_ν]`、**`l ∈ [l_p,l_p+l_τ]`**）：
  `y[k,l] = b[k−k_p, l−l_p]·ĥ[k−k_p,l−l_p]·x_p + v[k,l]`
  ⇒ **观测里没有其它路径的干扰**（保护区保证）⇒ 阈值法可直接用。
- **阈值法**：`|y[k,l]| ≥ T` ⇒ `b=1`、`ĥ=y[k,l]/x_p`；否则 `b=0`、`ĥ=0`。
  **`SNR_p = |x_p|²/σ²`，`σ_p² = 1/SNR_p`（导频端有效噪声功率）**，`SNR_d = E[|x_d|²]/σ²`；仿真取 `σ²=1`。
- **式 (7)** 数据检测（用剩余接收符号，`k∉[k_p−k_ν,k_p+k_ν]` 或 `l∉[l_p,l_p+l_τ]`）。
- **§II-D**：若信道参数已知，用 MP 算法在 MN 个线性方程上检测数据（引用其 [4]）。

### 2.4 §III-B 分数多普勒情形（式 8–12，印刷 4910–4911）

- **式 (8)** full guard 发射排布：`x_p`；`0`（`l_p−l_τ ≤ l ≤ l_p+l_τ`，**全多普勒列**）；其余 `x_d`。护区符号数 `N_n=(2l_τ+1)N−1` ⇒ **开销 ≈8 %**。
  原文机制句：「to guarantee no interference between the received symbols for channel estimation and data detection, **the guard symbols need to expand over a wider range over the Doppler axis**, when compared to the integer Doppler case.」
  ⇒ ★ **这与我们 E 侧"口径 (A) ⇒ 多普勒方向需覆盖整个多普勒轴（256 格）"独立同构**：两方从不同路径得出同一结论，说明我们口径 (A) 的高开销**不是怪癖，而是文献机理**。
- **式 (9)** 接收观测（`0 ≤ k ≤ N−1`、`l_p ≤ l ≤ l_p+l_τ`）：
  `y[k,l] = b̃[l−l_p]·h̃[[k−k_p]_N, l−l_p]·x_p + v[k,l]`
  其中 `b̃[l−l_p]=1` 当 `Σ_{k'=−k_ν}^{k_ν} b[k',l−l_p] ≥ 1`，`h̃[...] = Σ_{k'} b[k',l−l_p]·h̄[k',l−l_p,κ',[k_p+k'−k]_N]`。
  ⇒ ★★ **分数多普勒下阈值判据从"逐（时延,多普勒）格点"变成"按时延 tap"**，且同一时延 tap 上的多条路径在多普勒上**折叠成一个有效增益** h̃。这是本篇最容易被误抄的一处结构差别。
- **式 (10)** 分数情形的数据检测（用 `l ∉ [l_p, l_p+l_τ]` 的格）。
- **式 (11)** reduced guard 的接收观测：`y[k,l] = b̃[l−l_p]·h̃[...][x_p + I[k,l]] + v[k,l]`，**`I[k,l]` 是来自邻近数据符号的干扰** ⇒ full guard 没有这一项，reduced guard 必须容忍它。
- **reduced guard 排布（Fig. 4, 4911）**：发射保护区 `k_p−2k_ν−2k̂ ≤ k ≤ k_p+2k_ν+2k̂` 且 `l_p−l__τ ≤ l ≤ l_p+l_τ`；接收窗口 `k_p−k_ν−k̂ ≤ k ≤ k_p+k_ν+k̂` 且 `l_p ≤ l ≤ l_p+l_τ`。
  原文：「as **k̂ becomes larger**, the performance improves… For larger k̂, smaller interference from neighboring data symbols improves the channel estimation accuracy. Hence, there is a **tradeoff between spectral efficiency and error performance**.」
  ⇒ **k̂ = 最大分数偏移的上界估计**：k̂ 越大 ⇒ 护区越宽 ⇒ 干扰越小 ⇒ 开销越大（与表 III 一致）。
- **式 (12)** 干扰项 `I[k,l] = Σ_{k'}Σ_{l'} b[k',l'] Σ_{q∈{k_p−2k_ν−2k̂, k_p+2k_ν+2k̂}} h̄[k',l',κ',q] x_d[[k−k'+q]_N,[l−l']_M]`
  ⚠ **本轮渲染核对确认**：q 的求和被限定为一个**只有两个端点的集合**，而实际数据源是 `[[k−k'+q]_N]` ⇒ **原文式 (12) 的索引与数据源不自洽**（LIT-E-014 已给反例）⇒ 记为**原文公式索引疑点**，**不得当作可直接照抄的实现契约**（N-27）。
- **§III-C 矩形波形**：矩形脉冲**不满足双正交**，但输入–输出关系可重写为 `y[k,l]=Σ b·ĥ·β[k,l]·x[[k−k']_N,[l−l']_M]+v[k,l]`，其中
  `β[k,l] = e^{j2π((l−l')/M)(k'/N)}`（l'≤l<M）或 `(N−1)/N·e^{j2π((l−l')/M)(k'/N)}·e^{−j2π(((k−k')/N)(k'/N))}`（0≤l<l'）。
  ⇒ ★ **矩形波形只差一个**已知相移** β[k,l]** ⇒ 与 LIT-001 的 X-07（Ouchikh 式 (12)(13)）**互证**，且本篇给出了 **β 的闭式**；原文并明确「**thresholds for the rectangular waveforms remain the same as the ideal waveforms**, since the channel differs only by a phase」。
  ⚠ 但该讨论是**在整数多普勒情形下**给出的（"Consider the integer Doppler case for simplicity"）⇒ **矩形 + 分数多普勒的联合情形原文未给**，不得推广（N-31）。

### 2.5 §IV 数值结果（印刷 4911–4914）—— 逐图核对

**设置**：fc=4 GHz、Δf=15 kHz、**M=512, N=128**、4-QAM（部分 16-QAM）；**LTE EVA**（[19]），"each delay tap has a single Doppler shift generated by using **Jakes' formula**, `ν_i = ν_max cos(θ_i)`"，θ_i 均匀分布于 [−π,π]；`l_τ=20`；`T=3σ_p`；`σ²=1`。

| 图 | 内容 | 读到的关键结论 |
|---|---|---|
| **Fig. 5** | LTE EVA 的典型 DD 信道 3D 图（UE 120 Kmph, k_ν=4） | 少数多径，多数多普勒在 **±4 附近** |
| **Fig. 6** | 整数多普勒 BER vs SNR_d，SNR_p=30/35/40 dB | **SNR_p=40 dB 时与理想信道几乎重合**；原文："**at least 20 dB higher than the data SNR_d**" |
| **Fig. 7** | 不同速度（30/120/500 Kmph ⇒ k_ν=1/4/16）BER vs SNR_d | 高多普勒时**略优**（护区多、数据少）；原文："the pilot and guard symbols overhead is **independent of the pilot and data SNR** and it depends only on the maximum delay and Doppler of the channel" |
| **Fig. 8** | 整数多普勒 BER vs 阈值 T（σ_p…5σ_p） | **最低点在 3σ_p**；过阈 ⇒ 弱路径漏检 |
| **Fig. 9** | 分数多普勒 full guard BER vs SNR_d（SNR_p=40/45/50 dB） | **SNR_p=50 dB 才接近理想** ⇒ "**a larger pilot power is required for channels with fractional Doppler shifts than integer Doppler shifts**" |
| **Fig. 10** | 分数多普勒 full guard BER vs 阈值（SNR_p=50 dB） | **最低点同样在 3σ_p** ⇒ 与 Fig. 8 **独立复现** |
| **Fig. 11** | 分数多普勒 reduced guard（k̂=2 / 5 / full guard / ideal） | k̂=2 最差；**k̂=5 接近 full guard**；开销 1.5 % / 2.3 % / 8 % |
| **Fig. 12** | 16-QAM reduced guard（k̂=5 / 10 / full / ideal） | **k̂=10 才追平 full guard（≈3.6 %）**，而 4-QAM 只需 k̂=5（≈2.3 %）⇒ "the data detection of 16-QAM case is more sensitive and hence **requires more guard symbols**" |
| **Fig. 13** | 矩形波形下不同速度 BER vs SNR_d + OFDM 理想 | OTFS(EP,矩形) **显著优于 OFDM(理想+ICI 消除)**；三条 key observations：相同导频结构与小开销、相同估计/检测复杂度、相同 BER |
| **Fig. 14** | 低时延（N=16, M=128，帧长 1.1 ms，120 Kmph, k_ν=1） | **SNR_p=60 dB 才接近理想** ⇒ 小 N 时 full guard 相对开销不划算，故用 reduced guard |

**阈值机理的原文表述**（4912 页末）：「For small threshold values, the path false detection probability is higher… However, at the same time, increasing the threshold beyond a certain value may cause the likely **miss detection of paths with small path-gains**… Hence, there is an optimal threshold to balance… **the optimal threshold is approximately 3σ.**」
⚠ 该处印作 "3σ"，而 Fig. 6–10 用的是 `T=3σ_p` ⇒ 原文此处混用了 σ 与 σ_p（记为小不一致）。

**§IV 的三条 key observations（4914 页）**：
1. OTFS + **真实矩形波形** 在不同多普勒下表现一致，并**显著优于 OFDM + 理想信道**（同 numerology）；
2. **OTFS + 非理想信道估计 > OFDM + 理想信道（含已知 ICI 系数）**，且 OFDM 实际还要大导频开销与高复杂度；
3. 未给 OFDM + 非理想 LTE 信道估计的 BER（必然更差）。

### 2.6 表 I / 表 II / 表 III 逐格核对

**表 I（MPAPR，M=512, N=128, 120 Kmph, SNR_d=18 dB）**：
OTFS 导频功率 18/30/40/50 dB → MPAPR **20.5258 / 20.7386 / 21.3253 / 22.9563 dB**；OFDM → **27.0927 dB**。
⇒ 原文归因：OTFS 用 **M 点 FFT（时间维）**而 OFDM 用 N 点 FFT（频率维）⇒ OTFS 低约 **4 dB**。

**表 II（不同速度的信道估计开销）**：

| UE speeds | Pilot + Guard symbols | Data symbols | Channel estimation overhead |
|---|---|---|---|
| 30 Kmph (k_ν=1) | 205 | 65331 | **0.3 %** |
| 120 Kmph (k_ν=4) | 697 | 64839 | **1 %** |
| 500 Kmph (k_ν=16) | 2665 | 62871 | **4 %** |

⇒ **自洽性复算**：`41×5=205`✓、`41×17=697`✓、`41×65=2665`✓（l_τ=20 ⇒ 2l_τ+1=41）⇒ **开销随最大多普勒线性增长**。

**表 III（导频 + 保护符号总数）**：
| Method | Pilot + guard symbols |
|---|---|
| SISO – integer Doppler | `(2l_τ+1)(4k_ν+1)` |
| SISO – fractional Doppler, **full** guard | `(2l_τ+1)(N)` |
| SISO – fractional Doppler, **reduced** guard | `(2l_τ+1)(4(k_ν+k̂)+1)` |
| MIMO – `N_t` transmit antennas | `((N_t+1)l_τ+N_t)(4(k_ν+k̂)+1)` |
| Multiuser uplink – `N_u` users | `((N_u+1)l_τ+N_u)(4(k_ν+k̂)+1)` |
| Multiuser downlink – BS with 1 antenna | `(2l_τ+1)(4(k_ν+k̂)+1)` |

**代入 LTE 例并复算（总格 65536）**：整数 697 ⇒ **1.0640 %**（原文正文 "approximately 1 %" ✓）；分数 full 5248 ⇒ **8.008 %**（原文 "about 8 %" ✓）；分数 reduced：k̂=2 → 1025 ⇒ **1.5640 %**；k̂=5 → 1517 ⇒ **2.3148 %**；k̂=10 → 2337 ⇒ **3.5660 %**（原文 16-QAM 段写 "about 3.6 %" ✓）。

### 2.7 §V MIMO 与多用户扩展（印刷 4915–4916）

- **Fig. 15（Tx）**：第 n_t 根发射天线的导频放在 `k=k_p`、`l = l_p + (n_t−1)(l_τ+1)`；保护区 `k_p−2k_ν ≤ k ≤ k_p+2k_ν`、`l_p−l_τ ≤ l ≤ l_p+N_t l_τ+N_t−1` ⇒ **天线间靠时延轴错开 (l_τ+1)**。
- **Fig. 16（Rx）**：第 n_r 根接收天线用 `k_p−k_ν ≤ k ≤ k_p+k_ν`、`l_p ≤ l ≤ l_p+n_t l_τ+n_t−1` 估第 n_t 根发射天线到它的信道 ⇒ **每个 (n_r,n_t) 对用不同的时间窗口**；数据检测联合做。
- **§V-B 多用户**：上行每用户占 `k_p−2k_ν ≤ k ≤ k_p+2k_ν`、`l_p−l_τ ≤ l ≤ l_p+N_u l_τ+N_u−1`，用户间再放零 guard 防资源重叠；下行由基站导频被护区包围，各用户用它估自己到基站的信道。

⇒ **对本项目**：D/E 两侧都是**单天线链路、无天线维** ⇒ 这些扩展是"未来工作/相关工作"素材，**不可直接移植**（与 LIT-E-004 C-18 同类）。

---

## 3. 与两项目的逐项对照（已核到文件行号）

| 原文 | D 侧 | E 侧 | 判定 |
|---|---|---|---|
| **发射保护区两轴双侧** | `wf_config.m:78-81` `reserved_row0=[12 52]`（多普勒 ±20 **对称**）、`reserved_col0=[25 103]`（相对导频 (32,64) ⇒ 时延 −39…+39 **双侧**） | `src/+ntn/+obs/ep_frame.m:9-16`「GUARD region the cells that are **transmitted as ZEROS**」+ `:96-119`（`for dl=0:lSpan` ⇒ 时延**单边**；多普勒对称/全轴） | **D 侧与原文发射保护区同构**；**E 侧时延侧单边**（口径 (A) 下时延支撑本来就单边） |
| **接收观测窗口时延单边** | `07_documents/嵌入式导频代码与公式_20261116.md:191-196`「接收窗 `W={(k_p+k, l_p+B_0+l): k∈[−10,10], l∈[0,39]}`」⇒ **时延单边** ✓ | `src/+ntn/+est/ep_matrix_model.m:43-56,257-258`「The observed rows are O = 1..K」+ `:135,142-143` `K=dMax+Mp`；设计文档 `17_single_pilot_complete_design.md:88`「缩减护区有**两个独立自由度**：发送端禁止数据的区域，和接收端实际保留的观测窗口」 | **两侧都已有"接收观测窗口"概念**，且都是时延单边 ⇒ **与原文 Ω_F 同形** |
| **开销 = (导频+保护)/总格** | `项目迁移/docs/论文精读_信道模型参数与算法借鉴_20261112.md:104` `ρ=(N_p+2N_g)(M_p+2M_g)/(MN)`（结构同口径但转录自他人论文）；自算只到绝对格数 | `src/+ntn/+obs/guard_region_plan.m:153` `e.overhead=(pilots+guard)/total;` ⇒ **与 Raviteja 表 III 完全同口径**；另有 `ep_pilot_mask.m:98`（仅导频）与 `tools/ep_ah_interface_check.m:321`（(2L+1)/M） | **E 侧已有同口径字段**；D 侧需按表 III 公式复算一次 |
| **分数多普勒 ⇒ 护区须覆盖整个多普勒轴** | `CHANGELOG.md:1649`「本轮**没有**测带分数时延估计器；地板是**坚持用整数格表示**的代价」 | 口径 (A)：`03_guard_and_overhead.md:7-12`「多普勒方向的保护区不再是 9 格，而是**全部 256 格**」⇒ 开销 **17.5 %–50.4 %** | **★ 两项目独立得出与原文同构的结论** ⇒ 口径 (A) 有文献机理支撑 |
| **泄漏核单位能量、仅整数偏移为零** | `og_split.m` 是**四格分裂**而非泄漏核；Dirichlet 核仅作诊断（`EXP-20261122-NTN-OFFGRID/card.md:73-86`），另有 `02_channels/synthetic/fractional_grid/…/README_ZH.md:215`「分数多普勒的泄漏形状与**狄利克雷核**逐位吻合」 | `dd_leakage_kernel.m:20-22`「unit energy: `sum_m|D_N(a−k_m)|²=1`」；`:38-49` 仅整数偏移处严格为 0 | **E 侧与原文逐条互证**；D 侧是"诊断级"实现 |
| **阈值法 T=3σ_p、SNR_p≥30 dB** | 无实现；`OPEN_ISSUES.md:463`（OI-016d）称"全树无 GOMP/OMP/阈值法"——**该表述对 OMP/COSAMP 已过时**（`stcs_baselines.m:37-55` 有 OMP/COSAMP/AMP/DSAMP/TURBOCS） | 无实现；`03_横向综合/00_overview.md:253` 已登记"阈值法 T≈3σ_p（需 SNR_p≥30 dB）" | **规格现成，实现缺位** ⇒ 是最便宜的一个对照臂 |
| **护区与 SNR 解耦** | 护区由 k_min/k_max 固定，`SNRp` 是独立实验变量（`case_builder_v1.m:6,71` `tau_w=10^(−snrp_db/10)`；`figs_fixednames_r1.m:79` xlabel 'SNRp (dB)'） | 噪声固定为显式输入（`ep_matrix_model.m:100`），非扫描变量 | 与原文"开销与 SNR 无关"一致 |

---

## 4. 启发 / 冲突 / 融合

### 4.1 启发（H）

| ID | 内容 | 用处 |
|---|---|---|
| **H-22** | **reduced guard 的 `k̂` 收缩机制**：分数多普勒下护区随"最大分数偏移上界 k̂"收缩，k̂=2/5/10 ⇒ 1.56 %/2.31 %/3.57 %；**k̂ 越大干扰越小但开销越大** | 与 E 侧口径 (A) 的"全轴护区 17.5 %–50.4 %"形成**同一权衡的两端**；也是 D 侧 og_split"坚持整数格"的代价叙事的对照 |
| **H-23** | **表 III 的六个公式** + 表 II 的三行实测（0.3 %/1 %/4 %） | 我们复算自己开销的**模板**；且**开销随最大多普勒线性增长**是可引用的定量结论 |
| **H-24** | **阈值法完整规格**：T=3σ_p、判据 `|y/x_p|≥T`、`SNR_p=|x_p|²/σ²`、`σ_p²=1/SNR_p`；**Fig. 8 与 Fig. 10 独立复现最优阈在 3σ_p**；过阈 ⇒ 弱路径漏检 | 阈值对照臂的最小可复现规格；**与 LIT-E-001 的"阈值法需 SNR_p ≥ 30 dB"是同一口径家族**（原文 SNR_p 从 40/50 dB 起） |
| **H-25** | **分数多普勒 ⇒ 阈值判据从"逐格点"变成"按时延 tap"**（式 9 的 b̃ 与折叠增益 h̃） | 我们若做分数多普勒下的对照臂，**不能照抄整数情形的逐格点判据** |
| **H-26** | **矩形波形只差一个已知相移 β[k,l]（有闭式），且阈值不变** | 与 LIT-E-001 X-07 互证；给出可实现的补偿项 |
| **H-27** | **调制阶数 ⇒ 护区宽度**：16-QAM 需 k̂=10（3.6 %）才追平 full guard，4-QAM 只需 k̂=5（2.3 %） | 我们的对照实验若用 QPSK/16-QAM，护区口径须相应说明 |
| **H-28** | **分数多普勒需要更高导频 SNR**（50 dB 才接近理想；低时延小 N 需 60 dB） | 与我们的 SNR_p 扫描设计直接相关 |
| **H-29** | **MPAPR：OTFS 比 OFDM 低约 4 dB**（表 I，20.5–23.0 vs 27.1 dB） | 波形层论证的可用数字 |

### 4.2 冲突（C）

| ID | 冲突内容 | 处置 |
|---|---|---|
| **C-23** | **旧笔记 06 的多处错误**（分母 `M f_c` 应为 `MΔf`；求和上下限与重复 q 求和；核几何比；"时延单边保护"；"I 为已知干扰"；"不采纳全保护区"） | 一律以 LIT-E-014 + 本文件为准；旧笔记已自标为历史 |
| **C-24** | **原文式 (12) 的排除域索引不自洽**（本轮渲染确认 q 求和被限定为两元素集合，而数据源是 `[[k−k'+q]_N]`） | 记为**原文公式索引疑点**（非勘误）；不得当作可直接照抄的实现契约（N-27） |
| **C-25** | **E 侧护区口径（多普勒整轴、时延单边）与原文（±2k_ν / 时延双侧发射）不同** | 论文里必须写明各自口径，禁止并列比较数字（N-29） |
| **C-26** | **符号/矩阵方向相反**：论文 `x[k,l]`（先多普勒），我们 `X[l,k]`（先时延） | 引用其图/公式时必须标注方向，避免矩阵转置错误 |

### 4.3 融合（F）

| ID | 内容 |
|---|---|
| **F-11** | **导频设计四要素闭环**：序列正交性（Ouchikh μ_avg）＋ **布局几何（Raviteja：发射双侧保护区 / 接收单边窗口 / reduced-guard 的 k̂ 收缩）** ＋ **开销记账（Raviteja 表 III 的 (导频+保护)/总格 + 表 II 的 0.3 %–4 % + Srivastava 的 ρ/ρ_EP）** ＋ 能量记账（Wang 2026）⇒ 四者都有**可复算的第一手数字** |
| **F-12** | **"护区 vs 免护区"的完整权衡**有了两端：Raviteja 2019（DD 域嵌入式导频 ⇒ 必须留护区，代价 0.3 %–8 %）↔ Srivastava 2022（TF 域导频 ⇒ 免护区，代价转移到观测算子与字典）⇒ 缺一端都会被审稿人追问 |
| **F-13** | **分数多普勒处理的第三种路线**：过采样（Srivastava）/ **泄漏核 + 护区加宽（Raviteja + 我们口径 A）** / sinc 两轴积核（Ding，未读）⇒ 三条路线可并列写进 off-grid 章 |
| **F-14** | **噪声白性的三方证据链升级为四方**：Ouchikh（白 + 已知相移补偿）＋ Srivastava（有色但照算，R_v 进后验）＋ **Raviteja（白化会破坏稀疏结构 ⇒ 把噪声相关留作未来工作）** ＋ 本项目实测（D-022）⇒ **我们的路线正是 Raviteja 明确留下的那一项** |
| **F-15** | **E 侧口径 (A) 的高开销获得文献级背书**：本篇独立地指出"分数多普勒下护区必须扩到整个多普勒轴"，与我们"多普勒方向需覆盖整个轴（256 格）"同构 ⇒ 论文里可把它写成**文献支持的必然代价**，而非设计缺陷 |

---

## 5. 落地规划（X-35 … X-48）

| 落点ID | 结论（可写进论文） | 来源 | D 侧落点 | E 侧落点 | 证据等级 | 可否进论文 |
|---|---|---|---|---|---|---|
| **X-35** | **发射保护区两轴双侧、接收观测窗口时延单边**（多普勒两侧均双侧：发射 ±2k_ν、观测 ±k_ν） | 本篇 Fig. 1/3/4、式 (5)(6)(8) | `07_documents/嵌入式导频代码与公式_20261116.md` 补"发射保护区 vs 接收观测窗口"两栏 | `03_guard_and_overhead.md` L30/L44-45 补同一区分（**E 侧 `ep_frame.m:9-16` 与 `17_single_pilot_complete_design.md:88` 已有一半，只需对齐**） | 文献声称 | 是（**X-02 的修正版**） |
| **X-36** | **开销可复算模板**：`(2l_τ+1)(4k_ν+1)`（整数）/`(2l_τ+1)N`（分数 full）/`(2l_τ+1)(4(k_ν+k̂)+1)`（分数 reduced）；MIMO `((N_t+1)l_τ+N_t)(4(k_ν+k̂)+1)`；**开销随最大多普勒线性增长（表 II：0.3 %/1 %/4 %）** | 本篇表 II、表 III | 按 D 侧自身保护区零基**复算一次**（`wf_config.m:78-81`）并与 `论文精读_…:104` 的口径并列给出 | `guard_region_plan.m:153` 已是同口径，只需补"表 III 公式形式"对照列 | 文献声称 + 本项目事实 | 是 |
| **X-37** | **reduced guard 的 k̂ 收缩**：护区随最大分数偏移上界收缩，1.56 %/2.31 %/3.57 %（k̂=2/5/10）；**k̂ 越大干扰越小、开销越大** | 本篇 §III-B + 表 III | `EXP-20261122-NTN-OFFGRID` 的"分数分裂"轮与本条合并成"过采样 vs 泄漏 vs 收缩护区"三路对照 | `20_actionable_for_project.md` P2-2（过采样轴）旁新增"护区收缩"轴 | 文献声称 | 是 |
| **X-38** | **阈值法对照臂的完整规格**：T=3σ_p、判据 `|y/x_p|≥T`、`SNR_p=|x_p|²/σ²`、`σ_p²=1/SNR_p`；**整数与分数两处独立复现最优阈在 3σ_p**；过阈 ⇒ 弱路径漏检；**分数多普勒下判据改为按时延 tap（式 9）** | 本篇 4909/4911/4913 页 | `stcs_baselines.m` 加 `'THRESH'` 一档（整数）；分数版另立 | §13 基线清单补"阈值法（T=3σ_p）"一档 | 文献声称 | 是（对照表） |
| **X-39** | **泄漏核与项目一致**：α(q,κ)=D_N(−q−κ)、Σ_q\|α\|²=1；**幅度不严格为零且 κ 越大尾越重**（N=128：|q|≈10 处 κ=0.1 约 −20 dB、κ=0.5 约 −14.5 dB，读图） | 本篇式 (4) + Fig. 2 | `og_diag_dirichlet.m` 与 `02_channels/synthetic/fractional_grid/…/README_ZH.md:215` 的实测吻合可引本条 | `dd_leakage_kernel.m:20-22`（单位能量）、`:38-49`（仅整数偏移为零）⇒ 论文可写"与文献一致" | 文献声称 + 本项目事实 | 是 |
| **X-40** | **护区几何有两个独立来源**（Ouchikh 的单边性论证 + Raviteja 的双层几何），且**两说互补不矛盾** | LIT-E-001 + 本篇 | 论文相关工作章 | 同左 | 文献声称 | 是 |
| **X-41** | **该文对照臂只有"完美已知信道"，指标是 BER/PAPR** ⇒ 我们的 NMSE 数字**不可**与之对标 | 本篇结论章（4916） | 论文对比节加一句 | 同左 | 文献声称 | 是（防误引） |
| **X-42** | **矩形脉冲"只差已知相移"是带分支条件的结论**（整数多普勒情形），且给出 β[k,l] 闭式，**阈值不变** | 本篇 §III-C | 论文波形/观测层引用须带条件 | 同左 | 文献声称 | 是 |
| **X-43** | **★ 我们的噪声路线 = 完成 Raviteja 明确留下的那一项**：原文指出白化会破坏 OTFS 稀疏结构并把"能处理噪声相关的检测方案"列为未来工作；我们走"不白化、把 R_v 放进后验" | 本篇 4908 页 + 4913 页 + LIT-E-002 式 (38) | 论文方法章/相关工作章的定位句 | 同左（与 X-10、YANG 的 R_v 论述合并） | 文献声称 + 本项目事实 | 是（**增量定位**） |
| **X-44** | **口径 (A) 的高开销有文献机理支撑**：原文独立指出分数多普勒下护区必须扩到整个多普勒轴 ⇒ 我们"多普勒整轴护区"不是设计缺陷而是必然代价 | 本篇 4909 页 §III-B | 论文 off-grid/开销章 | `03_guard_and_overhead.md:7-12` 的 17.5 %–50.4 % 可加此注 | 文献声称 + 本项目事实 | 是 |
| **X-45** | **调制阶数 ⇒ 护区宽度与导频 SNR**：16-QAM 需 k̂=10（3.6 %）、4-QAM 需 k̂=5（2.3 %）；分数多普勒需 SNR_p≈50 dB、低时延小 N 需 60 dB | 本篇 Fig. 11/12/14 + 4913 页 | 实验设计：护区/导频 SNR 的取值须按调制阶数说明 | 同左 | 文献声称 | 是 |
| **X-46** | **MPAPR：OTFS 较 OFDM 低约 4 dB**（表 I：OTFS 20.53–22.96 dB vs OFDM 27.09 dB，归因于时间维 M 点 FFT） | 本篇表 I | 论文波形层可用数字 | 同左 | 文献声称 | 是（可选） |
| **X-47** | **MIMO/多用户靠时延轴错开 (l_τ+1) 排布**，每个 (n_r,n_t) 对用不同接收窗口 | 本篇 §V、Fig. 15/16 | 我们无天线维 ⇒ 登记为未来工作 | 同左 | 文献声称 | 是（未来工作） |
| **X-48** | **原文的联合估计+检测方向被其本人列为 future research**（脚注 2：联合 CE+DD 方案可配 MP 并因估计不完美而**改善**性能） | 本篇 4907 页脚注 2 | 论文相关工作/未来工作 | 同左 | 文献声称 | 是 |

### 不得声称（随文献增长）

| ID | 内容 | 来源 |
|---|---|---|
| **N-25** | 不得把本篇的 BER/PAPR 数字当作我们 NMSE 的对照参照（该文不报 NMSE，对照臂是完美信道） | §0/§2.5 |
| **N-26** | 不得引用旧笔记 `06_raviteja2019_ep_otfs.md` 的公式与结论（已自标为历史，错误清单见 LIT-E-014） | C-23 |
| **N-27** | 不得把原文式 (12) 的排除域当可直接照抄的实现契约（索引与数据源不自洽，有反例） | C-24 |
| **N-28** | 不得写"发射保护区在时延侧单边"（**发射双侧、接收单边**） | X-35 |
| **N-29** | 不得把 E 侧"多普勒轴整轴 + 时延单边"与本篇的"发射 ±2k_ν / 时延双侧"并列比较或换算 | C-25 |
| **N-30** | 不得把 LIT-E-006 与 LIT-E-014 当作两篇独立证据重复计数（同一篇的两轮阅读） | §0.1 |
| **N-31** | 不得把"矩形波形只差已知相移"推广到**分数多普勒 + 矩形波形的联合情形**（原文只在整数情形下给该结论） | §2.4 |
| **N-32** | 不得把本篇的 MIMO/多用户时延错开排布当作本项目可直接移植的方案（我们无天线维） | X-47 |

---

## 6. 待用户裁决（三项）

1. **X-36 的复算**：是否让 D 侧按表 III 口径对自己的保护区**复算一次**并与现有 `ρ=(N_p+2N_g)(M_p+2M_g)/(MN)` 并列给出？（D 侧现有：保护区 `k=12…52`、`l=25…103`，导频 (32,64)，N=64/M=128 ⇒ 总格 8192。）
2. **LIT-E-014 与 LIT-E-006 的台账关系**：建议把 LIT-E-014 标注为"LIT-E-006 的逐式重读"并在总台账**合并计一条**（避免两条证据被当成互相独立的互证）。
3. **X-38 阈值臂**：是否把"阈值法（整数版，T=3σ_p）"作为下一轮最便宜的一个对照臂？实现只需在现有 OMP/COSAMP 骨架上加一个判据分支。

---

## 7. BibTeX 与引用措辞

```bibtex
@article{raviteja2019ep,
  author  = {Pavol Raviteja and Khoa T. Phan and Yi Hong},
  title   = {Embedded Pilot-Aided Channel Estimation for {OTFS} in
             {Delay-Doppler} Channels},
  journal = {IEEE Transactions on Vehicular Technology},
  volume  = {68}, number = {5}, pages = {4906--4917}, month = may, year = {2019},
  doi     = {10.1109/TVT.2019.2906357}
}
```

**正文措辞**

- 中文（护区几何）：*"Raviteja 等人在同一 OTFS 帧内排布导频、保护与数据符号：发射侧保护区在时延与多普勒两轴均为双侧，而接收端仅在时延单边的观测窗口内用阈值法估计时延–多普勒信道，从而避免导频与数据符号间的互干扰 [Raviteja et al., IEEE TVT 2019, DOI 10.1109/TVT.2019.2906357, 式 (5)(6)(8)]。"*
- 中文（开销）：*"该文给出导频与保护符号总数的闭式：整数多普勒为 \((2l_\tau+1)(4k_\nu+1)\)，分数多普勒全护区为 \((2l_\tau+1)N\)，缩减护区为 \((2l_\tau+1)(4(k_\nu+\hat{k})+1)\)；在 LTE 例参数下分别为 1.064 %、8.008 % 与 2.315 %，且开销随最大多普勒线性增长（0.3 %→1 %→4 %）。"*
- 中文（噪声）：*"该文指出接收端采用非矩形窗会产生相关噪声，而白化噪声会破坏 OTFS 的稀疏结构并增大接收复杂度，因而把可处理噪声相关的检测方案留作未来工作 [Raviteja et al., 2019, 印刷页 4908/4913]；本文以'不白化、把观测噪声协方差显式代入后验'的路线回应这一缺口。"*
- 英文：*"Raviteja et al. arranged pilot, guard, and data symbols within a single OTFS frame, with a two-sided guard region on both axes at the transmitter and a one-sided delay observation window at the receiver, where a threshold rule estimates the delay–Doppler channel [5, Eq. (5)–(8)]."*
