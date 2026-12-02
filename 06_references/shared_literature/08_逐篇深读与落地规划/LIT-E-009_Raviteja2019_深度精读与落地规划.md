# LIT-E-009 · Raviteja, Hong, Viterbo, Biglieri 2019（IEEE TVT）· 深度精读与落地规划

> **文献**：P. Raviteja, Y. Hong, E. Viterbo, E. Biglieri,
> "Practical Pulse-Shaping Waveforms for Reduced-Cyclic-Prefix OTFS",
> *IEEE Transactions on Vehicular Technology*, vol. 68, no. 1, pp. 957–961, Jan. 2019.
> **DOI**：**10.1109/TVT.2018.2878891**（PDF 首页：2018-06-04 投稿，2018-09-08 修回，2018-10-26 接收，2018-10-31 在线发表，2019-01-15 当前版本）
>
> **本地原文（2026-12-01 真实入库）**：`SHARED_LITERATURE/01_论文原文/LIT-E-009_raviteja2019_pulse_shaping.pdf`
> SHA-256 `fb435e7413d2a02f42832622943945aa7a0414c49efb46d0566c37c90282e743`，234 137 字节，**5 页**（印刷 957–961）
> 来源：`<USER>\WPS Cloud Files\.757644119\cachedata\...\tvt19Raviteja.pdf`（真实拷贝；桌面原路径已不存在，见 `01_论文原文/SOURCES.md` P-08 的历史登记）
>
> **本轮阅读范围**：**5 页逐页渲染通读**，式 (1)–(32)、Lemma 1、Theorem 1/2、Fig. 1、参考文献全部核对
> 渲染图：`07_抽取文本_辅助/渲染图_LIT-E-009/p0001…p0005.png`
>
> **既有笔记**：`02_逐篇精读笔记/09_raviteja2019_pulse_shaping.md` —— **本轮发现其 P0-4 裁决的推理链有洞，已精确化修正（见 §0.2）**

---

## 0. 本篇的三条硬结论

### 0.1 本篇在谱系中的位置：它是 **LIT-E-006（Raviteja 2019 TVT 68(5)）的参考文献 [7]**，也是我们观测层两个决定的出处

- 我们的观测层有两个决定：**CP = 1 个符号**（E 侧 `03_guard_and_overhead.md:118`）与 **Dirac 脉冲**（`00_dd_research_idea.md`）。
- 本篇正是这两条的**理论出处**：① **整个 OTFS 帧只在末尾加一个 CP**（长度 L−1），而其他工作用 N 个 ⇒ N 大时频谱效率显著提升；② 矩形/任意脉冲整形下的 DD 域输入–输出关系。
- 也是 **LIT-E-002 的噪声口径**（X-10，把 R_v 放进后验）的波形侧前置条件。

### 0.2 ★★ 对既有笔记 P0-4 裁决的**精确化修正**（本篇核对后的关键发现）

既有笔记 `09_…_pulse_shaping.md` §4 写：

> "**DD 域噪声协方差 = f(接收窗)**：一般窗 → 对角非标量；矩形/Dirac → **标量白**。本项目用 Dirac ⇒ **白噪声假设成立**，Srivastava 的有色协方差不适用" ⇒ P0-4 建议改写为"已判定"。

**本轮逐页核对原文后，这个推理链有两处必须修正**：

**修正一：原文的判据是 `G_rx = I_M`，不是"Dirac"。**
原文 958 页原话：「It can be easily seen that in general `w̃` has a **diagonal** covariance matrix, which becomes a **scalar** matrix (indicating iid noise samples) in the case of **rectangular waveforms, i.e., `G_rx = I_M`**.」
而原文对"矩形"的定义（958 页 §II-A）是：`G_tx = diag[g_tx(0), g_tx(T/M), …, g_tx((M−1)T/M)]`，**"for rectangular waveforms, `G_tx` reduces to the identity matrix `I_M`"** —— 即**脉冲长度恰为一个 OFDM 符号周期 T（M 个采样点全为 1）**，且 `G_rx` 同理。
⇒ **原文没有"Dirac ⇒ 标量白"这句话**。把 `G_rx = I_M` 直接读成"Dirac"是外推 ⇒ 记为 **N-33**。
⇒ 而 E 侧的 Dirac 是**时域 1 采样点的因果 Gabor 脉冲**（`src/+ntn/+obs/otfs_operator.m:17-26`：「The Gabor pulse used by the modulator and the matched demodulator… must return the CAUSAL pulse samples p(1..L_p)… The pulse must satisfy p(1)=1 for the Dirac limit」），它在本篇的**每子载波对角滤波**框架里并不等价于 `G_rx = I_M`。
⇒ **但 E 侧的白性结论本身仍然成立**，因为 E 侧的实测脚本把 Dirac 情形建模为**匹配相关矩阵 = 单位阵**（`tools/check_noise_covariance.m` 注释：「(2) the matched correlation is the identity ONLY for the Dirac pulse」）。
⇒ **正确表述**：**"接收端匹配相关为恒等 ⇒ DD 域噪声白"**（E 侧口径）＋ **"每子载波接收窗 `G_rx = I_M` ⇒ DD 域噪声协方差为标量"**（本篇口径）。二者**在协方差效果上等价、在波形模型上不同源**。

**修正二（更硬）：本篇结论的适用前提是"整帧 + 帧末单 CP"；而两项目的物理链其实都已是整帧单 CP，但估计器与白性实测跑在"符号内循环（cp=0）理想化模型"上 ⇒ 缺口不在 CP 结构本身，而在"算子模型 ≠ 物理链模型"。**
- 本篇（958 页）：「We assume that a cyclic prefix (CP) of length `L−1`… is appended to s before transmission. Note that we assume **only one CP for the entire OTFS frame**, whereas the other works [5]–[9] considered N CPs for one OTFS frame.」
- **D 侧物理链 = 整帧单 CP，与本篇同型**：`项目迁移/experiments/BGMRF_TDLC_OTFS_WAVEFORM_FRACTIONAL_PQ04_03_20261109/src/wf_add_cp.m:2`「**one cyclic prefix per serialised frame**」、`:12` `tx=[s(end-cp+1:end); s]`；`wf_config.m:60` `C.cp_samples=40`（整帧 8192 样本，CP ≈ 0.49 %）；帧内 64 个 OFDM 符号**首尾相接、符号间无 CP**（`wf_modulate.m:11`）；接收端一次性去 CP（`pd_frame_to_dd.m:13`）。
  ⇒ 且 D 侧的脉冲是**真正的矩形 OFDM 波形**（`wf_modulate.m:4-6`「rectangular-pulse OFDM modulation (unitary IFFT over the delay dimension)」，矩形窗长 = 一个 OFDM 符号周期 T），接收端是**精确酉逆、无额外匹配相关**（`wf_demodulate.m:4-5`）⇒ **D 侧波形链与本篇的"矩形 + 整帧单 CP"模型几乎同型 ⇒ 本篇的"标量白 + 稀疏结构不变"对 D 侧直接适用**（而 D 侧**目前没有任何白性/协方差实测**：`wf_config.m:162` 的 `checks_noise_cov_rel_tol=0.15` 是**未被引用的死配置键**）。
- **E 侧物理链也是整帧单 CP**：`src/+ntn/+config/default_config.m:159` `cfg.obs.cp_samples = cfg.grid.M; % one OTFS symbol`；`:143-145`「**FRAME STRUCTURE - each frame is a separate block with its own CP. The CP carries the frame's OWN tail (the self-wrapping frame)**」；`src/+ntn/+obs/reference_waveform_chain.m:112` `cp = u(nf-Lcp+1:nf); stream = [cp; u];`。
  **但 E 侧的真实算子与估计器不在同一模型上**：`otfs_operator.m:42-51`「cp_samples ≥ 信道延迟跨度 ⇒ 延迟轴**线性**（源样本取自前一符号）」⇒ 物理链是"符号内线性 + 帧级循环"；而 `src/+ntn/+est/ep_matrix_model.m:169` 把估计器**硬编码在 `cp_samples=0`**（理想化：符号内循环、DD 算子=二维循环卷积），并在该文件 `:112-118` **拒收 `cp>0`**：「A cyclic prefix makes the delay axis linear and the symbol axis coupled, which destroys the per-column separability that the 08 derivation assumes in (D18)」。
  ⇒ **E 侧的白性实测链也没有 CP**：`tools/check_noise_covariance.m:78-81`（时域白噪 → 匹配相关 → 多普勒 N 点 DFT），**不序列化、不加/去 CP**。
  ⇒ ⇒ **真正的缺口是"估计器/白性验证跑在 cp=0 理想化模型，物理链却是符号内线性"**（E 侧 `08_decisions/OPEN_ISSUES.md` P0-4 的遗留行「**CP 引入的边界效应未测**」正是这条）。
- ⇒ **P0-4 的正确闭合表述**（替换笔记的建议）：**"在已决定的 Dirac 脉冲下，E 侧估计器所用的理想化（cp=0）模型中 DD 域噪声为白；本篇从理论上给出'接收窗匹配相关为恒等 ⇒ 标量白'的一般判据，但本篇的模型是整帧单 CP + 每子载波对角窗，与 E 侧'时域因果 FIR 脉冲 + 符号内线性'的物理链不同源，故其结论不能直接用来给 E 侧背书；D 侧的波形链反而与本篇同型，可直接受益。"**

### 0.3 ★ 第三条：E 侧实测的"白性分数"测的是**相关性**，本篇的"对角非标量"说的是**功率不均** —— 两者不是同一个量

直接读 `<PRIOR_ROOT>\tools\check_noise_covariance.m` 的注释与判决逻辑：

> "(1) the Doppler analysis is a **UNITARY** N-point DFT along the Doppler axis, and a unitary transform of a white vector stays white; (2) the **matched correlation** is the identity ONLY for the Dirac pulse. For a pulse of length L it **correlates the noise along the DELAY axis**, which makes the DD-domain noise COLOURED."
> 判决：`verdict = COLOURED` if `max(rDop,rDel,rBlk) > 1.5`；`rDop/rDel` 是**非对角能量占比**（`2*sum|offdiag|^2 / (M^2 * mean(diag))`），`rBlk` 是 32×32 子块交叉项。

⇒ **E 侧测的是"同格点/跨格点相关"**（相关 ⇒ 非对角能量大）；
⇒ **本篇说的一般波形是"协方差对角但非标量"**（各时延轴位置**功率不等**，**不相关**）；
⇒ **两者不是同一个量，不能互证**（N-34）。本篇提供的是**结构化解释**：非标量对角 ⇒ 不同延迟轴上的噪声功率不等（由 `G_rx` 的对角元决定）。

---

## 1. 论文做了什么（一段话）

用**块循环矩阵分解**（Lemma 1）把 OTFS 的 DD 域等效信道写成 `H_eff = Σ_i h_i T^{(i)}`，每个 `T^{(i)}` **每行每列恰有 1 个非零**；**定理 1**（矩形波形）与**定理 2**（任意波形）共同给出：**DD 域等效信道每行每列恰有 P 个非零**，即**实际（非双正交）脉冲不改变稀疏度，因而不增加检测复杂度**；与理想脉冲相比只差一个**相移因子** `α_i(m,n)`（由非双正交引起）。同时把 CP 从"每 OFDM 符号一个"降为**"整帧末尾一个"**。最后比较矩形与 **扁球球面窗（PSW）**：矩形因**所有符号增益均匀**而比 PSW 好约 **5 dB**，代价是更高的带外辐射 ⇒ 带外功率与 BER 之间的权衡。

---

## 2. 逐节逐图深读

### 2.1 §I 引言 + §II-A 收发（印刷 957–958）

- **贡献自陈**：① 推导**实用脉冲整形**（如矩形）下的 DD 域输入–输出关系，再推广到**任意**波形；② OTFS 输入–输出关系具有**简单稀疏结构** ⇒ 可用低复杂度检测；③ **整帧只加一个 CP**，显著降低开销，且**不因失去双正交而付出代价**；④ 比较不同脉冲整形下的 OTFS 性能，展示**带外功率降低可能引入非均匀信道增益**从而损害整体误码性能。
- **系统设定**：M×N OTFS，P 路径双散射信道，`τ_i < τ_max`，多普勒 `(ν_min, ν_max]`；帧时长 NT，采样间隔 T/M；**`g_tx(t)`、`g_rx(t)` 是时长 [0,T) 的脉冲，在帧内重复 N 次**；`TΔf=1`（临界采样）。
- **链路**：DD→TF 用 **ISFFT**（M 点 FFT 于列、N 点 IFFT 于行）；**Heisenberg 调制器** = M 点 IFFT + 脉冲 `g_tx(t)`；接收端做 **M 点 FFT + SFFT** 得 `Y = F_M^H(F_M X F_N^H) F_N`，再经接收脉冲 `g_rx(t)` 与采样。

### 2.2 §II 系统模型（式 1–11，印刷 958）

- **式 (1)**：`S = G_tx F_M^H (F_M X F_N^H) = G_tx X F_N^H`；**`G_tx = diag[g_tx(0), g_tx(T/M), …, g_tx((M−1)T/M)] ∈ C^{M×M}`**，**"for rectangular waveforms, `G_tx` reduces to the identity matrix `I_M`"**。
- **式 (2)**：`s = vec(S) = (F_N^H ⊗ G_tx) x`。
- **CP**：**长度 `L−1` 的 CP 加在 s 前面**；「we assume **only one CP for the entire OTFS frame**, whereas the other works [5]–[9] considered N CPs for one OTFS frame. This design assumption considerably increases the spectral efficiency…（e.g., N=64, 128）or the CP overhead is large (e.g., 802.11ac requires 25 % CP)」。
- **式 (3)–(5)**：`r(t)=∫∫h(τ,ν)s(t−τ)e^{j2πν(t−τ)}dτdν+w(t)`；`h(τ,ν)=Σ h_i δ(τ−τ_i)δ(ν−ν_i)`；**`τ_i = l_i/(MΔf)`，`ν_i = κ_i/(NT)`**，且假设 `l_i, κ_i` 为整数（分数情形可用**虚拟整数 tap** 扩展，引 [4][16]）。
- **式 (6)(7)**：采样后 `r(n) = Σ_i h_i e^{j2π(k_i/(MN))(n−l_i)} s([n−l_i]_{MN}) + w(n)`；`r = H s + w`，**`H = Σ_i h_i Π^{l_i} Δ^{κ_i}`**（式 8），`Π` 为前向循环移位置换阵（式 9），`Δ = diag[z^0, z^1, …, z^{MN−1}]`，`z = e^{j2π/(MN)}`（式 10）⇒ **时延 = 循环移位、多普勒 = 对角调制**。
- **式 (11)**：`y = (F_N ⊗ G_rx) r = (F_N ⊗ G_rx) H (F_N^H ⊗ G_tx) x + w̃`，`H_eff = (F_N ⊗ G_rx) H (F_N^H ⊗ G_tx)`，**`w̃ = (F_N ⊗ G_rx) w`**。
  ⇒ ★★ **噪声协方差原句**（本篇对我们最关键的一句，已逐字核对）：
  > "It can be easily seen that in general `w̃` has a **diagonal covariance matrix**, which becomes a **scalar matrix** (indicating iid noise samples) in the case of **rectangular waveforms, i.e., `G_rx = I_M`**."

### 2.3 §III 输入–输出关系（式 12–32，印刷 959–961）

- **式 (13)**：矩形波形下 `H_eff^rect = (F_N ⊗ I_M) H (F_N^H ⊗ I_M)`。
- **Lemma 1**（块循环分解，式 14–19）：`A = circ[A_0,…,A_{N−1}]`（M×M 阶子块）；`A = (F_N^H⊗I_M) D (F_N⊗I_M) = (F_N⊗I_M) D̃ (F_N^H⊗I_M)`；`a^{(i,j)} = (1/√N) F_N [D_0(i,j),…,D_{N−1}(i,j)]^T`。
- **式 (12)**（页底）：**`T^{(i)}(p,q)` 的闭式**
  - `e^{-j2π(n/N)}·z^{κ_i}([m−l_i]_M)`，若 `q=[m−l_i]_M + M[n−κ_i]_N` 且 `m<l_i`
  - `z^{κ_i}([m−l_i]_M)`，若同上且 `m≥l_i`
  - 0 否则
  其中 `p=(m,n)`，`n=⌊p/M⌋`，`m=p−nM`，`z^κ(m)=e^{j2πκm/(MN)}`。
- **Theorem 1（式 20）**：`H_eff^rect = Σ_{i=1}^P h_i T^{(i)}` ⇒ **"H_eff^rect has only P nonzero entries in each row and column"**。
- **式 (21)–(28)**：`P^{(i)}`、`Q^{(i)}` 的块对角/块循环分解与 `T^{(i)}(p,q)=Σ_e P^{(i)}(p,e)Q^{(i)}(e,q)`；**Example（M=2, N=2 的四种通道情形）**：零延迟零多普勒 / 纯延迟 / 纯多普勒 / 延迟+多普勒，各给一个 4×4 矩阵。
- **式 (29)(30)**：非零位置条件 `[m−l_i]_M + nM = m' + M[n'+κ_i]_N`；**Remark 1**：理想波形的 DD 域关系是**二维卷积** `Y(m,n)=Σ_i h_i X([m−l_i]_M,[n−κ_i]_N)`。
- **★ 修正因子（式 29 之后）**：
  \[
  \alpha_i(m,n)=\begin{cases}e^{-j2\pi(n/N)}\,z^{\kappa_i}([m-l_i]_M), & m<l_i\\ z^{\kappa_i}([m-l_i]_M), & m\ge l_i\\ 0,&\text{otherwise}\end{cases}
  \]
  原文：**"The extra phase shifts, `α_i(m,n)`, are caused by imperfect bi-orthogonality of the non-ideal waveforms. Note that **sparsity of OTFS is not affected by the `α_i(m,n)`'s, hence the complexity of any detection algorithm does not change**, when practical waveforms are used."**
- **Theorem 2（式 31）**：任意波形 `H_eff = Σ_i h_i [(I_N ⊗ G_rx) T^{(i)} (I_N ⊗ G_tx)]`；**式 (32)** 的证明末句：「Moreover, `H_eff` has also exactly P nonzero elements in each row as `(I_N⊗G_rx)` and `(I_N⊗G_tx)` are **diagonal** matrices.」⇒ **任意波形下稀疏度不变**。

### 2.4 §A 扁球球面窗（PSW）特例 + Fig. 1 + 结论（印刷 961）

- **原理性结论（笔记未收录，本轮新增）**：「It can be easily shown that **an arbitrary `g_rx(t)` does not affect the performance of maximum likelihood (ML) detection, since both signal and noise components are equally scaled**.」⇒ **接收脉冲不影响 ML 检测性能**（信号与噪声同比例缩放）★ 这是一条可直接引用的原理。
- 因此**发射端**仍选矩形 `g_tx(t)`（决定带外功率）。
- **Fig. 1**：BER vs `E_b/N_0`（已计入 CP-OFDM 的 CP 开销损失），fc=4 GHz、Δf=15 kHz、**M=512, N=128**、120 Kmph、4-QAM、EVA（每时延 tap 单一多普勒 `ν_i=ν_max cos θ_i`），检测用其早期工作 [16][17] 的 MP 检测器。
  - **OTFS-Rect 比 OTFS-PSW 好约 5 dB**；OFDM 最差。
  - 原因：**"some of the symbols (edge symbols, see (32)) experience lower channel gains, which degrades the overall performance, while with rectangular waveforms all symbols experience uniform channel gains."** ⇒ ★ **PSW 下边缘符号增益偏低 ⇒ 非均匀增益**。
  - ⇒ **"there is a trade-off between out-of-band power and error performance"**；且 **"OTFS with PSW can still be able to outperform OFDM in terms of diversity gain (the BER curve slope)"**。
- **结论章**：块循环分解给出任意脉冲整形 OTFS 的输入–输出关系 ⇒ 简单稀疏 ⇒ 低复杂度检测；仿真显示**带外辐射与 BER 的权衡**。
- **参考文献 [17] = Raviteja et al., "Interference cancellation and iterative detection for OTFS", IEEE TWC 17(10):6501–6515, Oct. 2018, DOI 10.1109/TWC.2018.2860011** ⇒ **即 LIT-E-008**（检测侧那篇）⇒ 同一作者组的姊妹篇。

---

## 3. 与两项目的逐项对照（已核到文件行号）

| 本篇 | D 侧 | E 侧 | 判定 |
|---|---|---|---|
| **整帧末单 CP（长度 L−1）**，块循环成立 | `wf_add_cp.m:2`「one cyclic prefix per serialised frame」、`wf_config.m:60` `cp_samples=40`；符号间无 CP ⇒ **与本篇同型** | `default_config.m:159` `cp_samples=M`、`:143-145`「each frame is a separate block with its own CP」；但 `otfs_operator.m:42-51` 物理链为"符号内线性"，而 `ep_matrix_model.m:169` 估计器**硬编码 cp=0** | ★ **D 侧物理链与本篇同型 ⇒ 可直接受益**；**E 侧的真缺口是"算子模型 ≠ 物理链模型"**（估计器/白性实测跑在 cp=0），而非 CP 结构本身 |
| **G_tx/G_rx 是每子载波对角滤波**；矩形 = 长度 T ⇒ G=I_M | `wf_modulate.m:4-6`「rectangular-pulse OFDM modulation (unitary IFFT over the delay dimension)」，接收端 `wf_demodulate.m:4-5` 精确酉逆 ⇒ **D 侧就是本篇的"矩形"** | `otfs_operator.m:17-26,96-113,123-126`：**延迟轴上的因果 FIR**（`P1(m,l)=p(m-l+1)`，跨符号部分 `P2`），`'rect'`=`ones(1,pulseLen)` ⇒ **E 侧的 rect L=32 不是本篇的"矩形"那一档** | ★ **两套噪声模型不同源**：本篇/D 侧＝每子载波对角窗 ⇒ DD 域**对角（可能非标量）**；E 侧＝时域匹配相关 ⇒ DD 域**沿时延轴相关**。**E 侧的 1.617 不因本篇而改变，本篇也不能否定它** |
| **每行每列恰有 P 个非零**（任意波形） | DD 矩阵 `H ∈ C^{N×M}`（行=多普勒、列=时延） | `H ∈ C^{M×N}`（行=时延、列=多普勒） | 既有笔记 P1-21 说"每激活行 9 个非零格"与本篇"每行每列 P 个非零"是"一次独立交叉验证"—— **这两个是不同量**（见 N-35）。⚠ 另：既有笔记"明确不采纳"行指向 `00_dd_research_idea.md`，但该文件**不含任何脉冲/CP 决定**（检索"脉冲|波形|Dirac|CP"零命中）⇒ **死指针**，真实出处是 `03_guard_and_overhead.md:118` 与 `default_config.m:157` |
| **相移因子 α_i(m,n)**（非双正交） | — | `ep_matrix_model.m:169` 硬编码 `struct('pulse','dirac','pulse_len',1,'cp_samples',0)` | Dirac 极限下 α≡1 ⇒ 与本篇一致（**但只在 cp=0 时**） |
| **接收脉冲不影响 ML 性能**（信号噪声同缩放） | — | — | ★ 新增可引用原理（H-30） |
| **矩形比 PSW 好 5 dB**（边缘符号增益不均） | — | — | 支持"不换波形"的既有决定（E 侧已决定 Dirac） |
| 分数时延/多普勒 ⇒ 加**虚拟整数 tap** 即可扩展 | `og_split.m` 的四格分裂是另一种做法 | `00_dd_research_idea.md` P0-1 已裁决口径 (A) | 记为可选实现路径（既有 P2-8） |

---

## 4. 启发 / 冲突 / 融合

### 4.1 启发（H）

| ID | 内容 | 用处 |
|---|---|---|
| **H-30** | **接收脉冲不影响 ML 检测性能**（信号与噪声同比例缩放） | 一条可直接引用的原理性结论，可用于说明"换接收窗不改变 ML 性能但改变后验协方差结构" |
| **H-31** | **任意脉冲整形下 DD 稀疏度不变**（Theorem 2）⇒ 检测复杂度与理想波形相同 | 支撑我们"只换观测层细节、不改估计器结构"的工程主张 |
| **H-32** | **整帧只加一个 CP**（长度 L−1）比每符号 CP 省开销 | 与我们"逐符号 CP"形成**可引述的对照**：本项目若能改成整帧单 CP，可同时拿到块循环结构 + 标量白噪声 + 低复杂度检测 |
| **H-33** | **边缘符号增益不均**是 PSW 的代价（矩形则均匀） | 提示我们核对 DD 矩阵边缘位置是否存在类似不均（既有 P1-22） |
| **H-34** | **非双正交只带来相移、不改变稀疏度** | 与 LIT-E-001 X-07（Ouchikh 的"矩形只差已知相移"）、LIT-E-006 X-42（β[k,l] 闭式）**三篇互证** |

### 4.2 冲突（C）

| ID | 冲突内容 | 处置 |
|---|---|---|
| **C-27** | **P0-4 裁决的推理链有洞**：把本篇的 `G_rx = I_M`（脉冲长 T）读成"Dirac" | ★ 已按 §0.2 精确化：改为"**接收端匹配相关为恒等 ⇒ DD 域噪声白**"；并加"本篇属整帧单 CP 模型，不可直接迁移"的限定 |
| **C-28** | **"白性"的两种口径不同义**（E 侧测相关性；本篇讲对角非标量的功率不均） | 两者**不互证**（N-34）；论文里必须分别表述 |
| **C-29** | **CP 模型不同源**（整帧末单 CP vs 逐符号 CP） | 本篇结论对本项目生产配置**不可迁移**；须在论文观测层显式声明我们的 CP/延迟轴语义 |
| **C-30** | **既有笔记 P1-21 的"交叉验证"说法不准确** | "每行每列 P 个非零"（本篇）与"每激活行 9 个非零格"（我们）是不同的量 ⇒ 不得互证（N-35） |

### 4.3 融合（F）

| ID | 内容 |
|---|---|
| **F-16** | **噪声白性链最终形态（第五篇）**：Ouchikh（白 + 已知相移）＋ Srivastava（有色但照算，R_v 进后验）＋ Raviteja 2019 EP（白化破坏稀疏结构 ⇒ 留作未来工作）＋ **Raviteja 2019 PSW（接收窗 = I ⇒ 标量白；一般窗 ⇒ 对角非标量）** ＋ 本项目实测（D-022：Dirac 白、rect L=32 沿时延轴相关）⇒ **统一表述**：白性由**接收端匹配相关是否恒等**决定；白化会破坏稀疏结构；正确路线是**不白化、显式代入协方差** |
| **F-17** | **波形/CP 口径的三方对照**：文献最优（整帧末单 CP + 每子载波对角窗）↔ E 侧生产（逐符号 CP + 时域 Gabor 脉冲）↔ D 侧波形链 ⇒ 论文观测层必须**显式声明本项目的口径**，并说明哪些文献结论因此不可直接迁移 |
| **F-18** | **"实际波形不改变稀疏度"三篇互证**：Ouchikh（相移补偿）＋ Raviteja EP（β[k,l]）＋ Raviteja PSW（α_i(m,n)，Theorem 2）⇒ 该结论可作为我们"换波形不换估计器"主张的稳固引用链 |

---

## 5. 落地规划（X-49 … X-58）

| 落点ID | 结论（可写进论文） | 来源 | D 侧落点 | E 侧落点 | 证据等级 | 可否进论文 |
|---|---|---|---|---|---|---|
| **X-49** | **噪声白性的正确判据是"接收端匹配相关是否恒等"**：恒等 ⇒ DD 域噪声白；否则沿时延轴相关；一般每子载波窗 ⇒ 协方差**对角但非标量**（各延迟轴功率不等） | 本篇 958 页式 (11) 后文字；E 侧 `check_noise_covariance.m` 注释 | 论文观测层白性小节的**判据句** | `08_decisions/OPEN_ISSUES.md` P0-4 与 `DECISIONS.md` D-022 的**表述改写**（**不推翻结论，只精确化依据**） | 文献声称 + 本项目实测 | 是 |
| **X-50** | **★ P0-4 的闭合表述须加限定**：本篇判据属**整帧末单 CP + 每子载波对角窗**模型。**D 侧波形链与本篇同型**（整帧单 CP + 真矩形 OFDM 波形 + 精确酉逆）⇒ 本篇结论**对 D 侧直接适用**，而 D 侧目前**无任何白性实测**；**E 侧的真缺口不是 CP 结构（物理链也是整帧单 CP）而是"算子模型 ≠ 物理链模型"**：估计器与白性实测都跑在 `cp_samples=0` 的符号内循环理想化模型上，而物理链是符号内线性 | 本篇 958 页 CP 段；D 侧 `wf_add_cp.m:2`/`wf_modulate.m:4-6`/`wf_demodulate.m:4-5`；E 侧 `default_config.m:159`、`:143-145`、`otfs_operator.m:42-51`、`ep_matrix_model.m:112-118,169`、`check_noise_covariance.m:78-81` | **D 侧受益 + 补白性实测**（`checks_noise_cov_rel_tol` 是死键） | `03_guard_and_overhead.md`、`19_ah_exact_interface_spec.md` 的波形/CP 口径小节 | 文献声称 + 本项目事实 | 是（**必写**） |
| **X-51** | **任意脉冲整形下 DD 等效信道每行每列恰有 P 个非零** ⇒ 检测复杂度不因实际波形改变 | 本篇 Theorem 1/2、式 (20)(31)(32) | 论文方法章的"波形无关性"论据 | 同左 | 文献声称 | 是 |
| **X-52** | **非双正交只引入一个相移因子**（本篇 α_i(m,n)） | 本篇式 (29) 后 | 论文波形/观测层 | 与 LIT-001 X-07、LIT-006 X-42 合并成三篇互证链 | 文献声称 | 是 |
| **X-53** | **接收脉冲不影响 ML 检测性能**（信号与噪声等比例缩放） | 本篇 961 页 §A | 论文相关工作/设计讨论 | 同左 | 文献声称 | 是 |
| **X-54** | **整帧只加一个 CP**（长度 L−1）比每符号 CP 省开销（N=128 时尤其明显） | 本篇 958 页 | 若 D 侧波形链可评估整帧单 CP，作为备选方案登记 | `03_guard_and_overhead.md` 的 CP 口径小节 | 文献声称 | 是（**设计备选**） |
| **X-55** | **矩形波形比 PSW 好约 5 dB**（边缘符号增益不均）；PSW 带外更低 ⇒ 带外/BER 权衡 | 本篇 Fig. 1 + 961 页 | 波形选择的外部依据 | 支持"维持 Dirac"的既有决定 | 文献声称 | 是 |
| **X-56** | **分数时延/多普勒可用"虚拟整数 tap"扩展**（本篇引 [4][16]） | 本篇 958 页 | `EXP-20261122-NTN-OFFGRID` 的实现选项之一 | `OPEN_ISSUES.md` P0-1 的实现选项（既有 P2-8） | 文献声称 | 是（备选） |
| **X-57** | **DD 矩阵边缘位置可能存在增益不均**（PSW 情形的观察）⇒ 值得在观测层核对 | 本篇 Fig. 1 说明 | `src/+ntn/+diag/check_dd_approximation.m`（既有 P1-22） | 同左 | 文献声称 | 是（诊断项） |
| **X-58** | **E 侧噪声白性实测的口径须在论文里写明是"相关性"**（非对角能量占比，阈值 1.5），而非"功率均匀性" | E 侧 `check_noise_covariance.m` 注释与判决逻辑 | — | 论文观测层白性小节的度量定义 | 本项目实测 | 是 |
| **X-59** | **★ 白性在 E 侧有三种不同口径，论文里必须分开写**：① **注入域白**（`19_ah_exact_interface_spec.md:22`「噪声注入域：接收 DD 网格为白复高斯 CN(0,σ_W²)」；验收行 `:241` 的对角/非对角 ≤1e-12 也在注入侧）② **物理链实测白**（`check_noise_covariance.m:78-81`：时域白 → 匹配相关 → 多普勒 DFT，**不含 CP**，分数 = 非对角能量占比 / 样本量期望，阈值 1.5）③ **模型内白**（估计器跑在 `cp_samples=0` 的理想化算子上）⇒ 三者**不是同一件事** | E 侧 `19_ah_exact_interface_spec.md:22,241`；`check_noise_covariance.m:78-81,92-106`；`ep_matrix_model.m:169` | 论文观测层白性小节 | 论文观测层白性小节 + `OPEN_ISSUES.md` P0-4 表述 | 本项目实测 | 是（**必写**） |

### 不得声称（随文献增长）

| ID | 内容 | 来源 |
|---|---|---|
| **N-33** | 不得写"本篇证明 Dirac ⇒ 标量白"（原文的判据是 `G_rx = I_M`，即脉冲长度 = 一个 OFDM 符号周期 T；原文没有 Dirac 的说法） | §0.2 修正一 |
| **N-34** | 不得把本篇的"对角非标量"与 E 侧实测的"白性分数"混为一谈：前者是**功率不均**、后者是**相关性** | §0.3 |
| **N-35** | 不得把本篇"每行每列恰有 P 个非零"与我们"每激活行 9 个非零格"当作互相验证（不同的量） | C-30 |
| **N-36** | 不得把本篇结论直接套到 **E 侧**的物理链上（它用的是延迟轴因果 FIR 脉冲，模型不同源）；也不得说"我项目是逐符号 CP"（**两侧物理链都是整帧单 CP**，真缺口是估计器跑在 cp=0） | C-29、X-50 |
| **N-37** | 不得把本篇的"接收脉冲不影响 ML 性能"读成"换接收窗对任何估计器都没有影响"（它只保证 ML 检测的信号与噪声同缩放，不保证后验协方差仍为白） | X-53 |
| **N-38** | 不得用本篇的 PSW-vs-矩形 5 dB 数字当作我们波形的实测数字（那是本篇的 LTE EVA、MP 检测器配置） | X-55 |
| **N-39** | 不得把既有笔记 `09_raviteja2019_pulse_shaping.md` 的 P0-4/P1-21 结论原样引用（前者推理链有洞、后者交叉验证说法不准确） | §0.2、C-30 |

---

## 6. 待用户裁决（三项）

1. **P0-4 的改写**：建议按 X-49/X-50 把 E 侧 `OPEN_ISSUES.md` 的 P0-4 与 `DECISIONS.md` 的 D-022 表述**精确化**（结论"Dirac 下白"不变，但依据改为"接收端匹配相关恒等"，并加"本篇结论属整帧单 CP 模型"的限定）。是否照此改写？
2. **CP 口径是否作为设计备选正式登记**：本篇的"整帧末单 CP"可同时带来块循环结构 + 标量白噪声 + 低复杂度检测；建议在 E 侧 `03_guard_and_overhead.md` / `19_ah_exact_interface_spec.md` 登记为**候选路线 B**（不实现，只登记）？
3. **既有笔记 `09` 的更正方式**：建议在笔记顶部加核对横幅（与 LIT-E-003 的 `03` 笔记同样处理），把 P0-4 的推理链与 P1-21 的说法就地更正 —— 是否照此执行？

---

## 7. BibTeX 与引用措辞

```bibtex
@article{raviteja2019pulse,
  author  = {Pavol Raviteja and Yi Hong and Emanuele Viterbo and Ezio Biglieri},
  title   = {Practical Pulse-Shaping Waveforms for Reduced-Cyclic-Prefix {OTFS}},
  journal = {IEEE Transactions on Vehicular Technology},
  volume  = {68}, number = {1}, pages = {957--961}, month = jan, year = {2019},
  doi     = {10.1109/TVT.2018.2878891}
}
```

**正文措辞**

- 中文（稀疏结构）：*"Raviteja 等人用块循环矩阵分解证明：对任意实际脉冲整形波形，OTFS 的时延–多普勒域等效信道每行每列恰有 \(P\) 个非零，与理想双正交波形相比仅相差一个由非双正交引起的相移因子，因此实际波形不改变稀疏度、也不增加检测复杂度 [Raviteja et al., IEEE TVT 2019, DOI 10.1109/TVT.2018.2878891, 定理 1–2]。"*
- 中文（噪声）：*"同一工作的推导表明：接收端等效窗为恒等矩阵时，时延–多普勒域噪声协方差为标量（iid 噪声）；一般脉冲整形下协方差为对角但非标量（不同延迟轴上的噪声功率不等），而白化噪声会破坏时延–多普勒域的稀疏结构，因此本文路线是不白化、显式代入观测噪声协方差。"*
- 英文：*"Raviteja et al. showed, via a block-circulant decomposition, that the delay–Doppler effective channel of OTFS has exactly \(P\) non-zero entries per row and column for arbitrary pulse-shaping waveforms, differing from the ideal bi-orthogonal case only by a phase factor; hence practical waveforms neither alter the sparsity nor the detection complexity [9, Theorems 1–2]."*
