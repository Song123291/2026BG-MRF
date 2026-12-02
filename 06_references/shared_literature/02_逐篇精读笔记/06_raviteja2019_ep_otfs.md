> **2026-11-24 重读提醒**：本页保留历史，不视为最终研究决策。
> 泄漏核转录、时延保护方向、“已知数据干扰”及“不采纳全保护区”等表述需纠正或撤回作为当前依据。
> 本轮以[正式PDF重读与逐式核查](14_raviteja2019_fractional_ep_revisit.md)为准；
> 全/缩减保护均恢复为待讨论候选，没有覆盖历史记录。

# 06 · Raviteja, Phan, Hong, *IEEE TVT* 68(5):4906–4917, 2019

> **Embedded Pilot-Aided Channel Estimation for OTFS in Delay-Doppler Channels**
> P. Raviteja, Khoa T. Phan, Yi Hong（Monash University / La Trobe University）
> DOI: 10.1109/TVT.2019.2906357
> 原文提取：`03_literature/raw_text/raviteja2019_ep_otfs.txt`（pdftotext -layout，IEEE 双栏，公式编号可读）

> **本篇与本项目的关系**：本项目观测层（DD 域 EP 帧 + 护区）**最直接的先例**。
> 已登记于 `bibliography/references.bib` 的 `raviteja2019ep`，本轮取得原文并纳入笔记。

---

## 1. 一句话概括

在 DD 域把「导频 / 护区 / 数据」三类符号**排布**成两段互不干扰的接收区域
（导频相关区供信道估计、数据相关区供符号检测），
接收端用**阈值法**在导频相关区估计 DD 域信道，再用消息传递（MP）算法做数据检测；
整数多普勒下开销 ≈ **1 %**，分数多普勒下 **8 %**（全护区）或 **≈2.3 %**（缩减护区）。

---

## 2. DD 域信道模型与观测

### 2.1 信道参数化（式 1）

\[
h(\tau,\nu)=\sum_{i=1}^{P} h_i\,\delta(\tau-\tau_i)\delta(\nu-\nu_i),\qquad
\tau_i=\frac{l_i}{M f_c},\quad \nu_i=\frac{k_i+\varepsilon_i}{NT}
\]

- \(P\) = 路径数；\(h_i,l_i,k_i\) = 复增益、时延 tap、多普勒 tap；
- **分数只出现在多普勒轴**：\(-\tfrac12\le\varepsilon_i\le\tfrac12\)；
- **分数时延不处理**（理由：\(1/(M f_c)\) 的时延分辨率在宽带系统中足够细）。

> **与本项目一致**：与 `notes/01`（Ouchikh）同样的"时延取整、多普勒可分数"口径。
> 本项目 `01_constraints/00_dd_research_idea.md` §2.1 的"分数 Doppler 引起的二维扩散响应包含在 H 中"
> 对应的正是 \(\varepsilon_i\) 这一项。

### 2.2 整数多普勒的输入输出关系（式 2）

\[
y[k,l]=\sum_{\kappa=-\kappa_{\max}}^{l}\sum_{\lambda=0}^{k}
b_{\kappa,\lambda}\,\hat h_{\kappa,\lambda}\,x[[k-\kappa]_N,[l-\lambda]_M]+v[k,l]
\]

- \(b_{\kappa,\lambda}\in\{0,1\}\) 为路径指示；\(\hat h_{\kappa,\lambda}=h_{\kappa,\lambda}e^{-j2\pi \kappa l/(Mf_c)}\)；
- \(v[k,l]\sim\mathcal{CN}(0,\sigma^2)\) —— **白**。

### 2.3 分数多普勒的输入输出关系（式 3–4）

\[
y[k,l]=\sum_{\kappa=-\kappa_{\max}}^{l}\sum_{\lambda=0}^{k}\sum_{q=-N/2}^{N/2-1}
b_{\kappa,\lambda}\sum_{q}\tilde h_{\kappa,\lambda,\varepsilon,q}\,
x[[k-\kappa+q]_N,[l-\lambda]_M]+v[k,l]
\]

\[
\tilde h_{\kappa,\lambda,\varepsilon,q}
=\psi(q,\varepsilon)\,h_{\kappa,\lambda}e^{-j2\pi\kappa_i/(NTMf_c)},\qquad
\psi(q,\varepsilon)=\frac{e^{j2\pi(-q-\varepsilon)}-1}{N\!\sum_{\ell}e^{j2\pi(-q-\varepsilon)\ell/N}}
\]

- \(\psi(q,\varepsilon)\) 是**多普勒维的 sinc 型泄漏核**：
  \(|\psi(q,\varepsilon)|\) 随 \(|q|\) 衰减，N = 128、\(\varepsilon=0.1/0.5\) 时在 \(q=\pm10\) 处降 **15–20 dB**；
- **分数多普勒 ⇒ 一个接收符号被更多发射符号影响**（式 3 比式 2 多了 \(\sum_q\)）。

> ★ 这与 `notes/08`（Raviteja TWC 2018）式 (18) 的 IDI 核 \(G_{\!NT}(\kappa-\kappa',\varepsilon)\)
> 属**同一族公式**，与 `notes/07`（Ding 2023）式 (5) 的采样函数 \(w(\kappa)\) 同族。
> 三篇独立文献给出的泄漏核形状一致，**这是本项目"分数多普勒泄漏"口径的外部佐证**。

### 2.4 ★ EP 排布（本项目观测层最直接的对照）

**整数多普勒**（式 5）：

\[
x[k,l]=\begin{cases}
x_p, & k=k_p,\ l=l_p\\
0, & k_p-2\kappa_{\max}\le k\le k_p+2\kappa_{\max},\quad l_p-\ell_{\max}\le l\le l_p+\ell_{\max}\\
x_d[k,l], & \text{otherwise}
\end{cases}
\]

- 护区数 \(N_n=(2\ell_{\max}+1)(4\kappa_{\max}+1)-1\)；
- **开销**：\(\ell_{\max}=20,\ \kappa_{\max}=4,\ M=512,\ N=128\) 时 ≈ **1 %**。

**接收端分区**（这是最关键的一张图）：

| 用途 | 观测范围 |
|---|---|
| 信道估计 | \(k\in[k_p-\kappa_{\max},k_p+\kappa_{\max}]\)，\(l\in[l_p,\,l_p+\ell_{\max}]\) |
| 数据检测 | 其余全部（\(k\notin[k_p-\kappa_{\max},k_p+\kappa_{\max}]\) 或 \(l\notin[l_p,l_p+\ell_{\max}]\)） |

> ★ **护区在时延方向是单边的**（只到 \(l_p-\ell_{\max}\) 为止，下界不为负）：
> 因为时延 tap 非负，护区只需要布置在导频"更早"的一侧。
> 这与 `notes/01`（Ouchikh §2.1）给出的同一物理结论**独立互证**，
> 并与本项目 `02_research/observation_design/03_guard_and_overhead.md` 的实算口径一致。
> **至此"时延单边保护"已有两个外部文献 + 本项目实测三重一致。**

**分数多普勒 · 全护区**（式 8）：护区扩展到**整个多普勒轴**（宽度 \(N\)），
\(l\in[l_p-\ell_{\max},l_p+\ell_{\max}]\)，护区数 \(N_n=(2\ell_{\max}+1)N-1\)，开销 ≈ **8 %**。

**分数多普勒 · 缩减护区**（式 11–12）：多普勒轴再向外扩 \(\hat\kappa\) 格，
信度估计用的观测变成

\[
y[k,l]=\tilde b_{[l-l_p]}\tilde h_{[k-k_p]_N,[l-l_p]}\,x_p+\underbrace{I[k,l]}_{\text{邻近数据符号干扰}}+v[k,l]
\]

\[
I[k,l]=\sum_{\kappa=-\kappa_{\max}}^{l}\sum_{\lambda=0}^{k}\sum_{q}
b_{\kappa,\lambda}\,\tilde h_{\kappa,\lambda,\varepsilon,q}\,
x_d[[k-\kappa+q]_N,[l-\lambda]_M],\quad q\in[k_p-2\kappa_{\max}-2\hat\kappa,\ k_p+2\kappa_{\max}+2\hat\kappa]
\]

- **\(\hat\kappa\) 越小 → 干扰 \(I[k,l]\) 越大**；
- 开销：\(\hat\kappa=2\) 约 **1.5 %**，\(\hat\kappa=5\) 约 **2.3 %**（4-QAM），全护区约 8 %。

> ★ **这是本项目 P0-1 分支 (a) 的定量代价表**：
> "分数多普勒进 H"不是免费的，观测层必须付出「护区变宽」或「引入已知干扰项」二者之一。
> 本项目当前观测层是否已经承担了 \(I[k,l]\)（靠 `src/+ntn/+obs/otfs_operator.m` 的 Gabor 环节隐式承担）
> **必须核对**——见 §6 的 P0-1 补充条目。

---

## 3. 阈值法信道估计

**整数多普勒**（式 6）：在估计区内 \(y[k,l]=b_{[k-k_p],[l-l_p]}\hat h_{[\cdot]}x_p+v[k,l]\)，
判据 \(|y[k,l]|>\mathcal T\) 即判定路径存在并取 \(\hat h=y[k,l]/x_p\)，否则置零。

**分数多普勒**（式 9、11）：估计的是"**是否存在至少一条具有该时延 tap 的路径**"
（\(\tilde b_{[l-l_p]}=\mathbf 1\{\sum_\kappa b_{\kappa,[l-l_p]}\ge1\}\)），
**不再逐 (多普勒, 时延) 格点判断**；\(I[k,l]\) 被当作加性噪声处理。

**矩形脉冲**（§III-C）：输入输出关系只多一个**已知相移** \(\psi_{k,l}\)，
阈值与理想脉冲情形相同。

---

## 4. 仿真设置与结论

| 参数 | 值 |
|---|---|
| 载频 / 子载波间隔 | 4 GHz / 15 kHz |
| 帧尺寸 | \(M=512,\ N=128\) |
| 调制 | 4-QAM（另测 16-QAM） |
| 信道 | LTE EVA，\(\nu_i=\nu_{\max}\cos(\theta_i)\)，\(\theta_i\) 均匀分布于 \([-\theta_{\max},\theta_{\max}]\) |
| 速度 | 30 / 120 / 500 kmph（对应 \(\kappa_{\max}=1/4/16\)） |
| 导频 SNR | \(\mathrm{SNR}_p=30/35/40/50/60\) dB；数据 \(\mathrm{SNR}_d\) |
| 阈值 | 最优 \(\mathcal T\approx3\sigma_p\) |

**主要结论**：

1. \(\mathrm{SNR}_p=40\) dB 时，OTFS + 本文估计方案 **≈ 理想已知信道**；
2. **最优阈值 ≈ \(3\sigma_p\)**；阈值过小 → 虚警多；过大 → 漏检小增益路径；
3. 分数多普勒需要**更高的导频功率**（50 dB 才接近理想）；
4. 16-QAM 比 4-QAM 需要**更多护区**（\(\hat\kappa=10\)，约 3.6 %，才能逼近全护区）；
5. 低时延（\(N=16,M=128\)，帧长 1.1 ms）：\(\mathrm{SNR}_p=60\) dB 时仍接近理想；
6. **OTFS（本文 CE + MP 检测）显著优于 OFDM（理想 ICI 已知）**；
7. 导频 + 护区开销**只取决于最大时延/多普勒，与 SNR 无关**。

> ★ 与 `notes/01`（Ouchikh）§5.3 的两条阈值基线数字**独立一致**：
> 阈值法要求 \(\mathrm{SNR}_p\ge30\) dB；\(\mathrm{SNR}_p=\mathrm{SNR}_d<20\) dB 时检测不到全部路径。
> 两篇不同团队、不同模型得到同一组经验阈值，**说明这是阈值法的结构性局限，不是实现问题**。

---

## 5. MIMO 与多用户扩展（§V）

- **MIMO**：每个 Tx 天线各放一个导频，沿**时延轴错开** \((\ell_{\max}+1)\)；
  Rx 天线 \(n_r\) 用 \(y_{n_r}[k,l]\)（\(k\in[k_p-\kappa_{\max},k_p+\kappa_{\max}]\)，\(l\in[l_p+(n_t-1)(\ell_{\max}+1),\,l_p+n_t(\ell_{\max}+1)-1]\)）
  估计第 \(n_t\) 个 Tx 的信道；其余符号联合检测。
- **上行多用户**：各用户导频沿时延轴错开 \(N_u(\ell_{\max}+1)\)，数据段正交分配，用户间需插零护区。
- **下行**：基站发一个带护区的导频，所有用户共用。

---

## 6. 对本项目的可用结论

| 编号 | 结论 | 落点 |
|---|---|---|
| **P1-11** | **护区在时延方向单边**的第二个外部独立佐证（与 Ouchikh 互证） | `02_research/observation_design/03_guard_and_overhead.md`；可直接写进论文 related work |
| **P1-12** | **EP 开销的三个可比数字**：整数多普勒 1 % / 分数多普勒全护区 8 % / 缩减护区 2.3 %（4-QAM, \(\hat\kappa=5\)） | 与本项目 `03_guard_and_overhead.md` 的开销实算并列对照 |
| **P1-13** | **阈值法作为对照基线**：\(\mathcal T=3\sigma_p\)，\(\mathrm{SNR}_p\ge30\) dB 才可用 | `02_research/algorithms/11_baseline_a_uamp_bgm_bp_mf.md` §13 基线清单（"阈值 + LS/OMP"） |
| **P0-1 补** | **分数多普勒的观测层代价表**：全护区 8 % vs 缩减护区 2.3 % + 已知干扰项 \(I[k,l]\) | `08_decisions/OPEN_ISSUES.md` P0-1；须核对 `otfs_operator` 是否已承担 \(I[k,l]\) |
| **P1-14** | **分数多普勒的 sinc 泄漏核** \(\psi(q,\varepsilon)\)（q=±10 时降 15–20 dB） | 与 `notes/08` 式 (18)、`notes/07` 式 (5) 构成同一族；可作为本项目 H 吸收泄漏时的**行内形状预言** |
| **P2-7** | **高阶调制需要更多护区**（4-QAM \(\hat\kappa=5\) vs 16-QAM \(\hat\kappa=10\)） | 观测层规划的调制相关性 |

### 明确不采纳

| 不采纳 | 原因 |
|---|---|
| **阈值法作为主估计器** | 要求 \(\mathrm{SNR}_p\gtrsim30\) dB，等于把大部分 SNR 让给导频；本项目目标是 NTN 少导频工况下的亚最优观测，不走这条路。保留为**对照基线**（P1-13）。 |
| **分数多普勒的"全护区"方案** | 8 % 开销相对本项目的少导频预算不可接受。 |
| **逐 (多普勒,时延) 格点判断（整数多普勒情形）** | 本项目是**行级**判断（时延行整体空/整体激活），粒度不同（见 P1-5）；本文的 \(\tilde b_{[l-l_p]}\) 是"该时延 tap 至少一条路径"，比行级粗、比格点级粗，是**第三种粒度**，需在论文里明确区分。 |

---

## 7. 引用与可追溯

- 原文：`03_literature/raw_text/raviteja2019_ep_otfs.txt`（777 行）
- BibTeX：`bibliography/references.bib` → `raviteja2019ep`（本轮补 DOI 与页码）
- 本库相关条目：
  - `notes/01`（Ouchikh）—— 同用"DD 域 EP + 单边护区"，但导频图案来自 Wang et al.；
  - `notes/08`（Raviteja TWC 2018）—— 同一作者群的信号检测篇；
  - `notes/09`（Raviteja TVT 2019 脉冲成型）—— 同一作者群的波形篇；
  - `synthesis/30_related_work_map.md` §3 —— 本篇原列在"未获取"里，本轮已获取。
