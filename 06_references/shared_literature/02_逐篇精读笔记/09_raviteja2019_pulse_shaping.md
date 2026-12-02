# 09 · Raviteja, Hong, Viterbo, Biglieri, *IEEE TVT* 68(1):957–961, 2019

> **Practical Pulse-Shaping Waveforms for Reduced-Cyclic-Prefix OTFS**
> P. Raviteja, Yi Hong, Emanuele Viterbo（Monash University）, Ezio Biglieri（Universitat Pompeu Fabra）
> DOI: 10.1109/TVT.2018.2878891
> 原文提取：`03_literature/raw_text/raviteja2019_pulse_shaping.txt`（pdftotext -layout；**矩阵与求和下标被提取器丢失**，引用需回原 PDF 核对）

> **本篇与本项目的关系**：本项目"**CP = 1 符号**"与"**Dirac（矩形类）脉冲**"两个观测层决定的出处，
> 并且是 **P0-4（DD 域噪声白性）最关键的一份证据**。

---

> ⚠ **2026-12-01 逐页渲染核对后的更正**（5 页全读；见 `08_逐篇深读与落地规划/LIT-E-009_Raviteja2019_深度精读与落地规划.md`）
> 1. **★ §4「P0-4 裁决」的推理链有洞**：原文（958 页）给的判据是 **`G_rx = I_M`**，而"矩形波形"在原文里的定义是**脉冲长度恰为一个 OFDM 符号周期 T**（M 个采样点全为 1，`G_tx = diag[g_tx(0),…,g_tx((M−1)T/M)]` ⇒ 矩形时 `G_tx = I_M`）。**原文没有"Dirac ⇒ 标量白"这句话**；把 `G_rx = I_M` 读成"Dirac"属外推。正确表述是：**"接收端匹配相关为恒等 ⇒ DD 域噪声白"**（E 侧 `tools/check_noise_covariance.m` 的 Dirac 情形正是把匹配相关建模为单位阵），**而非"本篇证明 Dirac"**。
> 2. **★ 本篇结论的适用前提被漏掉了**：原文的模型是**整帧只在末尾加一个长度 L−1 的 CP**（"only one CP for the entire OTFS frame"），块循环结构（Lemma 1）才成立，Theorem 1/2 与噪声协方差结论才成立。而 **E 侧生产配置是逐符号 CP**（`src/+ntn/+obs/otfs_operator.m:27-31,42-51`：cp=0 才是延迟轴循环的理想化模型；cp≥延迟跨度则延迟轴线性、DD 算子不再是二维循环卷积）⇒ **本篇的稀疏结构与噪声结论不可直接迁移到我项目生产配置**，只有理想化分支同型。这也从物理上解释了 `src/+ntn/+est/ep_matrix_model.m:112-117` 为何在 `cpSamples>0` 时直接报错。
> 3. **★ §4「P1-21」把不同的量当成了互相验证**：本篇"每行每列恰有 P 个非零"（P=路径数，针对 DD 等效信道矩阵）与我项目"每激活行 9 个非零格"（多普勒 tap ±4 窗口，针对行内支撑）**不是同一个量**，不能互证。
> 4. **"白性"的两种口径不同义**：本篇的"对角非标量"说的是**各延迟轴上噪声功率不等**（不相关）；E 侧 `check_noise_covariance.m` 的白性分数测的是**非对角能量占比**（相关性，阈值 1.5）⇒ 两者**不互证**。
> 5. **本轮新增收录**：961 页「**an arbitrary `g_rx(t)` does not affect the performance of maximum likelihood (ML) detection, since both signal and noise components are equally scaled**」——这是一条此前未收录的原理性结论。
> 6. 参考文献 [17] = Raviteja et al., IEEE TWC 17(10):6501–6515, 2018（= 库内 LIT-E-008，检测侧姊妹篇）；本篇的式 (1)–(32)、Lemma 1、Theorem 1/2 与 Fig. 1 已逐式核对，**式 (12) 与 α_i(m,n) 的转写正确**。


## 1. 一句话概括

用**块循环矩阵分解**把 OTFS 的有效信道写成
\(\mathbf H_{\rm eff}=\sum_i h_i\,\mathbf T^{(i)}\)，其中每个 \(\mathbf T^{(i)}\) **每行每列恰有 1 个非零**，
因此 \(\mathbf H_{\rm eff}\) **每行每列恰有 \(P\) 个非零**；
与理想脉冲相比只差一个**相移因子** \(\psi_i(m,n)\)——
**结论：实际（非双正交）脉冲不改变稀疏度，因而不增加检测复杂度**；
并且**整个 OTFS 帧只需一个 CP**（而非 N 个）。

---

## 2. 矩阵形式

### 2.1 收发与等效信道（式 1–11）

\[
\mathbf S=\mathbf G_{tx}\,\mathbf F_M^H\big(\mathbf F_M\mathbf X\mathbf F_N^H\big)
=\mathbf G_{tx}\,\mathbf X\mathbf F_N^H,\qquad
\mathbf s=\mathrm{vec}(\mathbf S)=(\mathbf F_N^H\otimes\mathbf G_{tx})\,\mathbf x
\]

\[
\mathbf r=\mathbf H\,\mathbf s+\mathbf w,\qquad
\mathbf H=\sum_{i=1}^{P}h_i\,\boldsymbol\Pi^{l_i}\boldsymbol\Lambda^{\kappa_i}
\]

- \(\boldsymbol\Pi^{l_i}\)：前向循环移位矩阵（\(l_i\) 步）；
- \(\boldsymbol\Lambda^{\kappa_i}=\mathrm{diag}(z_0,\dots,z_{MN-1})\)，\(z_m=e^{j2\pi m\kappa_i/(MN)}\)（多普勒调制）。

\[
\mathbf y=(\mathbf F_N\otimes\mathbf G_{rx})\,\mathbf r
=\underbrace{(\mathbf F_N\otimes\mathbf G_{rx})^H(\mathbf F_N^H\otimes\mathbf G_{tx})}_{\mathbf H_{\rm eff}}\,\mathbf x+\tilde{\mathbf w}
\]

### 2.3 ★★ 噪声协方差（式 11 后的文字，本篇最重要的一句）

> "It can be easily seen that in general \(\tilde{\mathbf w}\) has a **diagonal covariance matrix**,
> which becomes a **scalar matrix** (indicating iid noise samples) in the case of **rectangular waveforms**,
> i.e., \(\mathbf G_{rx}=\mathbf I_M\)."

- **一般波形（PS-OFDM 接收窗）**：DD 域噪声协方差是**对角但非标量**（各 DD 格点噪声功率不等）；
- **矩形波形（\(\mathbf G_{rx}=\mathbf I_M\)）**：**标量白**。

> ★★★ **这是 P0-4 的裁决钥匙**，而且它让本库内部原本"结论相反"的两篇变成**互相兼容**：
>
> | | 接收窗 | DD 域噪声协方差 |
> |---|---|---|
> | Srivastava（`notes/02`） | PS-OFDM 接收窗（\(\mathbf P_{rx}\ne\mathbf I\)） | \(\mathbf R_{v,DD}=\sigma^2\mathbf I_{MN}\mathbf P_{rx}\mathbf P_{rx}^H\) —— **有色** |
> | Ouchikh（`notes/01`） | 矩形 | 白 |
> | **本篇** | 一般 → 对角非标量；矩形 → 标量白 | **给出统一解释** |
>
> **结论：不是文献矛盾，而是接收窗不同。**（★2026-12-01 更正：原文的判据是 `G_rx = I_M`＝**脉冲长度为一个 OFDM 符号周期 T**；**"矩形/Dirac → 标量白"这句里的 Dirac 是笔记自己的外推，原文没有**）
> 本项目用 **Dirac 脉冲**（属矩形类，\(\mathbf G_{rx}=\mathbf I\)）⇒
> **DD 域白噪声假设在本项目的波形下成立**，Srivastava 的有色协方差**不适用**。
> → P0-4 应当由"两篇冲突待裁决"改写为"**由本项目脉冲选择决定，已可判定**"。
> **这是本轮五篇文献里对本项目价值最大的一条。**

### 2.4 定理 1（矩形波形，式 20、12）

\[
\mathbf H_{\rm eff}^{\rm rect}=\sum_{i=1}^{P}h_i\,\mathbf T^{(i)}
\]

\[
\mathbf T^{(i)}(p,q)=
\begin{cases}
e^{-j2\pi n/N}\,z^{\kappa_i}([m-l_i]_M), & q=[m-l_i]_M+M[n-\kappa_i]_N\ \text{且}\ m\ge l_i\\
z^{\kappa_i}([m-l_i]_M), & q=[m-l_i]_M+M[n-\kappa_i]_N\ \text{且}\ m<l_i\\
0, & \text{otherwise}
\end{cases}
\]

- 其中 \(p=(m,n)\)，\(n=\lfloor p/M\rfloor,\ m=p-nM\)，\(z^{\kappa}(m)=e^{j2\pi\kappa m/(MN)}\)；
- **每行每列恰有 \(P\) 个非零**（不同路径的 \((\kappa_i,l_i)\) 至少有一个不同）。

### 2.5 定理 2（任意波形，式 31）

\[
\mathbf H_{\rm eff}=\sum_{i=1}^{P}h_i\,(\mathbf I_N\otimes\mathbf G_{rx})\,\mathbf T^{(i)}\,(\mathbf I_N\otimes\mathbf G_{tx})
\]

**仍每行每列恰有 \(P\) 个非零**（因为 \(\mathbf G_{rx},\mathbf G_{tx}\) 是对角阵）。

### 2.6 与理想脉冲的差别 = 一个相移（式 29）

\[
\psi_i(m,n)=
\begin{cases}
e^{-j2\pi n/N}\,z^{\kappa_i}([m-l_i]_M), & m<l_i\\
z^{\kappa_i}([m-l_i]_M), & m\ge l_i
\end{cases}
\]

> 理想脉冲的 DD 域关系是纯二维卷积（式 30）；
> 实际脉冲只是给每个元素乘上 \(\psi_i(m,n)\)。**稀疏结构完全不变。**

### 2.7 其他要点

- **欠扩展信道**：\(l_i<M,\ \kappa_i<N\)（LTE 典型 \(l_i<0.1M,\ \kappa_i<0.1N\)）；
- **分数时延/多普勒**：加**虚拟整数 tap** 即可扩展（引 Fish et al. 2013 / Raviteja et al. 2018）；
- **CP**：**整个 OTFS 帧只加一个 CP**（长度 \(L-1\)），而其他工作用 N 个 ⇒ N 大时频谱效率显著提升。

---

## 3. 仿真设置与结论

| 参数 | 值 |
|---|---|
| 载频 / 子载波间隔 | 4 GHz / 15 kHz |
| 帧尺寸 | \(M=512,\ N=128\) |
| 速度 | 120 kmph |
| 信道 | LTE EVA；\(\nu_i=\nu_{\max}\cos(\theta_i)\) |
| 调制 | 4-QAM |
| 波形对比 | 矩形 vs **prolate spheroidal（PSW）** |

**结论**：

1. **矩形波形比 PSW 好约 5 dB**。原因不是频谱，而是
   **PSW 使边缘符号的信道增益偏低（非均匀）**，拉低整体性能；矩形波形下**所有符号增益均匀**；
2. OTFS 在 BER 曲线的**斜率（分集增益）**上仍优于 CP-OFDM；
3. 两种波形**检测复杂度相同**（有效信道稀疏度相同）。

> ★ 第 1 条对本项目有直接含义：**DD 矩阵的边缘行/列可能有增益不均**。
> 本项目 H 的"时延行 0"与"多普勒列边界"是边缘位置 ⇒ 值得在观测层核对是否存在类似不均（P1-20）。

---

## 4. 对本项目的可用结论

| 编号 | 结论 | 落点 |
|---|---|---|
| **P0-4 裁决（★2026-12-01 已精确化）** | **DD 域噪声协方差 = f(接收端匹配相关/接收窗)**：匹配相关为恒等 ⇒ **标量白**；一般每子载波窗 ⇒ **对角非标量**（各延迟轴功率不等）；时域长脉冲 ⇒ **沿时延轴相关**。本项目 Dirac 的匹配相关为恒等 ⇒ **白噪声假设成立**（**依据是 E 侧实测与建模，不是本篇的"Dirac"**——本篇判据是 `G_rx = I_M`）。⚠ **本篇属"整帧末单 CP"模型，与本项目逐符号 CP 不同源，其稀疏结构与噪声结论不可直接迁移** | `02_research/algorithms/11_baseline_a_uamp_bgm_bp_mf.md` §4.1 第 7 条；`06_results/audits/06_observation_audit.md`；`08_decisions/OPEN_ISSUES.md` P0-4（**建议改写为"已判定"**） |
| **P1-20** | ★ **CP = 1 符号的理论依据与开销收益**（其他工作用 N 个 CP） | `02_research/observation_design/03_guard_and_overhead.md`；论文观测层小节的引注 |
| **P1-21** | **DD 信道矩阵每行/每列恰有 P 个非零**（矩形与理想波形共同成立） | 与 `project_analysis/05` 的"每激活行 9 个非零格"对照：说明**每个激活行大致对应 1 条路径**（多普勒 tap ±4 窗口）——一次独立交叉验证 |
| **P1-22** | **边缘符号增益不均**（PSW 情形）——矩形波形下不存在，但 DD 矩阵边缘位置仍需核对 | `src/+ntn/+diag/check_dd_approximation.m` |
| **P2-8** | **分数时延/多普勒可用"虚拟整数 tap"扩展**（本文引 Fish 2013 / Raviteja 2018） | `08_decisions/OPEN_ISSUES.md` P0-1 的实现选项 |

### 明确不采纳

| 不采纳 | 原因 |
|---|---|
| **prolate spheroidal 波形** | 本项目已定 **Dirac 脉冲**（`01_constraints/00_dd_research_idea.md`），换波形等于改观测层；且本文实测矩形比 PSW **好 5 dB**，没有换过去的动机。 |
| **显式物化 \(\mathbf H_{\rm eff}\)** | 本项目的核心设计是**算子不物化**（`src/+ntn/+obs/otfs_operator.m`，NEVER materialised）。本篇的矩阵结构用于**理解**稀疏性与噪声协方差，不能照搬成"物化 \(\mathbf H\)"。 |
| **块循环矩阵分解作为实现路径** | 同上：本项目算子是 forward/adjoint 复合，不是块循环矩阵乘法。 |

---

## 5. 引用与可追溯

- 原文：`03_literature/raw_text/raviteja2019_pulse_shaping.txt`（460 行）
- BibTeX：`bibliography/references.bib` → `raviteja2018pulse`（**本轮修正**：作者应为 Raviteja / Hong / Viterbo / Biglieri，**无 Phan**；出版年应为 **2019**，DOI 10.1109/TVT.2018.2878891）
- 本库相关条目：
  - `notes/08`（Raviteja TWC 2018）—— 同一作者群的**干扰分析**篇，本文是其**波形结构**篇；
  - `notes/06`（Raviteja TVT 2019 EP）—— 同一作者群的**信道估计**篇；
  - `notes/02`（Srivastava）—— 其 \(\mathbf R_{v,DD}=\sigma^2\mathbf I\mathbf P_{rx}\mathbf P_{rx}^H\) 与本文式 (11) 的说法**是同一件事的两种写法**（见 §2.3 的对照表）。
