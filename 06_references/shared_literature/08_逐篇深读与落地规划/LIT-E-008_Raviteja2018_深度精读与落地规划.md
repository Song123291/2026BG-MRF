# LIT-E-008 · Raviteja, Phan, Hong, Viterbo 2018（IEEE TWC）· 深度精读与落地规划

> **文献**：P. Raviteja, K. T. Phan, Y. Hong, E. Viterbo,
> "Interference Cancellation and Iterative Detection for Orthogonal Time Frequency Space Modulation",
> *IEEE Transactions on Wireless Communications*, vol. 17, no. 10, pp. 6501–6515, **October 2018**.
> **DOI**：**10.1109/TWC.2018.2860011**（PDF 首页逐字核对）；ISSN 1536-1276
> 时间线：2017-11-30 投稿 / 2018-04-28 修回 / 2018-07-14 接收 / 2018-08-02 出版 / **2018-10-09 当前版本**
> 单位：Monash University, ECSE Department, Clayton VIC 3800, Australia
>
> **本地原文（2026-12-01 真实入库）**：`SHARED_LITERATURE/01_论文原文/LIT-E-008_raviteja2018_ic_iterative_detection.pdf`
> SHA-256 `63b272dc814fa149fa227aa32602c7e25bcd096673277a1e78f8440a28aa0b60`，1 570 403 字节，**16 页**（PDF p.1 = 期刊 6501，p.16 = 6516）
> 来源：`<USER>\WPS Cloud Files\...\cachedata\446F36EEF7EB431A942DBBB1BA55874D\...pdf`（真实拷贝；**桌面原路径已失效**）
>
> **本轮阅读范围**：**15 页逐页渲染通读**（p.1 身份/摘要、p.5 式 18–20 与特殊情形、p.9 表 I 与 Fig. 3/4、结论章与附录 B）
> 渲染图：`07_抽取文本_辅助/渲染图_LIT-E-008/p0001…p0016.png`
>
> **既有笔记**：`02_逐篇精读笔记/08_raviteja2018_ic_iterative_detection.md` —— **本轮复核其结论全部成立**，并补上 §0.4 的 M/N 口径陷阱与 Fig. 3/4 的读图要点

---

## 0. 四条硬结论

### 0.1 ★ 干扰三分账（IDI / ICI / ISI）是**观测层建模的骨架**，且给出了各自的**处理方式**

原文摘要逐字：分析 (i) 满足双正交的**理想**波形与 (ii) **不满足**的**实用矩形**波形两种情形 ⇒「**while only inter-Doppler interference (IDI) is present in the former case, additional inter-carrier interference (ICI) and inter-symbol interference (ISI) occur in the latter case**」，且「**ICI and ISI are eliminated through appropriate phase shifting, IDI can be mitigated by adapting the MP algorithm to account for only the largest interference terms**」。

⇒ **可执行的三分账**：

| 干扰 | 何时出现 | DD 域形态 | 处理方式 |
|---|---|---|---|
| **IDI** | **理想脉冲下也存在**（源于分数多普勒） | **sinc 型泄漏**（式 18 的 `G`） | 计入 MP 的少数显著项（`2N_i+1`） |
| **ICI** | 仅矩形脉冲 | **已知相移**（式 21 第二项） | **相移消除** |
| **ISI** | 仅矩形脉冲 | **已知相移**（式 21 第三项） | **相移消除** |

⇒ ★ **对我们的直接后果**：若换用矩形/Dirac 脉冲（E 侧 `pulse_len>1`），**必须同时做 ICI/ISI 相移消除**，否则吃**误差地板**——原文 Fig. 3 蓝线（SNR=15 dB）即使 `N_i=20` 也停在 BER ≈ 2×10⁻⁴（X-95）。

### 0.2 ★★ 泄漏核的**第五处独立表述**（与 LIT-E-006/007/012 及我们的实现同族）

本篇式 (18)：

\[
\mathcal G\!\left(\frac{k-k'}{NT},\,\nu_i\right)
=\frac{e^{-j2\pi(k-k'-k_{\nu_i}-\kappa_{\nu_i})}-1}{e^{-j\frac{2\pi}{N}(k-k'-k_{\nu_i}-\kappa_{\nu_i})}-1}
\]

与 LIT-E-006 的 `α(q,κ)`、LIT-E-007 的 `w(κ)`、LIT-E-012 的 `f(q,κ)`、E 侧 `dd_leakage_kernel.m` 的 `D_N(x)` **是同一个 Dirichlet 核的不同写法** ⇒ **五处独立表述 + 我们的实现**（X-99）。

**同时给出上界（式 19）**：`|sin(Nθ)|/(N|sinθ|) ≤ (N−1)/N·|cosθ| + 1/N`，峰值在 `θ→0`（即 `k'=k−k_νi`），远离时以约 `π/N` 的斜率衰减 ⇒ **N 越大衰减越快**（这就是"N_i=10 对 N=128 足够"的依据）。

### 0.3 ★ `N_i` 截断判据有**量纲陷阱**，不能直接搬到我们项目

原文：式 (20) 只保留峰值附近 `2N_i+1` 项；「**for N = 128, by choosing N_i = 10, negligible performance loss is incurred**」；Fig. 3 佐证（`N_i` 0→10 显著改善、之后饱和；`N_i ≤ 5` 显著恶化）。

⚠ 但**我们的多普勒格数与论文的 N 不是同一量级**（论文 N=128 是 OTFS 符号数；我们的 N 是 DD 网格的多普勒列数）⇒ **`2N_i+1` 这个判据必须按我们的 N 与实际分数偏移重新标定**，不可照抄（X-96、N-66）。

### 0.4 ⚠ 同一作者组的不同论文里 **M/N 的物理含义相反**

- **本篇表 I**：`No. of subcarriers (M) = 512`、`No. of OTFS symbols (N) = 128`（**M=频率维**、N=时间维）；
- **LIT-E-006（Raviteja 2019 EP）**：`M=512` 是**延迟**格、`N=128` 是**多普勒**格（**DD 维**）。

⇒ **引用本篇公式到 DD 域时，M/N 必须互换**（X-98、N-65）。

---

## 1. 论文做了什么（一段话）

推导 OTFS 调制解调的**显式输入输出关系**（理想脉冲与矩形脉冲两套），并把 DD 域干扰**干净地分成三类**：**IDI**（理想脉冲下就存在，源于分数多普勒，呈 sinc 型泄漏）、**ICI**（载波间，仅矩形脉冲）、**ISI**（符号间，仅矩形脉冲）；前两类在 DD 域可化为**简单相移**从而消除，IDI 则通过**只保留最大 `2N_i+1` 项**近似抑制；据此提出**低复杂度 MP 算法**做联合干扰抵消与符号检测。

**结论**：① IDI 可用少量显著项有效抑制（`N_i=10` 足够）；② ICI/ISI 用相移消除 ⇒ **实用矩形波形的 OTFS 可达到理想（不可实现）波形的性能**；③ MP 的**最优阻尼 `Δ=0.7`**（BER 与迭代数双最优）；④ OTFS 较 OFDM 优约 **15 dB @ BER 10⁻⁴**。

---

## 2. 逐节深读（本轮渲染核对）

### 2.1 身份与定位（PDF p.1 = 期刊 6501）

- TWC 17(10), Oct. 2018, 6501–；作者四人（Viterbo 为 Fellow、通讯作者）；DOI 10.1109/TWC.2018.2860011 ✓。
- **摘要要点**（逐字）：推导显式输入输出关系；分析理想 vs 实用矩形两种波形；「only IDI is present in the former case, additional ICI and ISI occur in the latter case」；「ICI and ISI are **eliminated through appropriate phase shifting**, IDI can be mitigated by adapting the MP algorithm to account for **only the largest interference terms**」；「OTFS using **practical rectangular waveforms** can achieve the performance of OTFS using ideal but non-realizable pulse-shaping waveforms」。
- ★ **前提**：原文明确「**Unlike previous works [10],[11],[12], we assume no CP in the second case.**」⇒ **矩形脉冲情形假设无 CP**（我们的模型每符号/整帧都有 CP ⇒ 不同源，X-100、N-68）。

### 2.2 IDI 的核与截断（式 18–20，PDF p.5 = 期刊 6505）

- **式 (18)**：见 §0.2。原文强调「for the fractional `κ_{νi}`，we can see that for a given `k_i`, `G((k−k')/(NT), ν_i) ≠ 0` for all `k'`」⇒ **分数多普勒 ⇒ 全 k' 都有非零泄漏**。
- **式 (19)**：上界与斜率（见 §0.2）。
- **式 (20)**：只保留 `2N_i+1` 项的接收信号表达式；随后指出「the received signal is a linear combination of `S = Σ_i(2N_i+1)` transmitted symbols… the graph (or linear system) describing (20) is **sparsely-connected**」⇒ 因子图稀疏 ⇒ MP 可行。
- **特殊情形 (iii)**：
  - **理想信道** `h(τ,ν)=δ(τ)δ(ν)` ⇒ `y[k,l]=x[k,l]`，AWGN；
  - **无分数多普勒**（`κ_{νi}=0`）⇒ `y[k,l]=Σ_i h_i e^{−j2πν_iτ_i} x[[k−k_{νi}]_N,[l−l_{τi}]_M]` ⇒ **只有循环移位 + 相移，无 IDI** ⇒ ★ 这正是我们"整数格代理"下 DD 算子的形态。

### 2.3 矩形脉冲与 ICI/ISI（式 21）

- 矩形脉冲幅度 `1/√T`（t∈[0,T]），单位能量；**不满足双正交** ⇒ 交叉模糊项在 `|τ|<τ_max`、`|ν|<ν_max` 内非零。
- **式 (21)**：`Y[n,m] = H_{n,m}[n,m]X[n,m] + Σ_{m'≠m} H_{n,m}[n,m']X[n,m'] + Σ_{m'} H_{n,m}[n−1,m']X[n−1,m']`
  ⇒ **第二项 = ICI**（同时隙、不同载波）、**第三项 = ISI**（前一 OFDM 时隙、跨载波求和）。

### 2.4 §VI 仿真（表 I、Fig. 3/4/5，PDF p.9 = 期刊 6509）

- **表 I**：fc=4 GHz、**M=512 子载波 / N=128 OTFS 符号**、Δf=15 kHz、**OFDM CP=2.6 μs**、4-QAM/16-QAM、UE 30/120/500 Kmph、**信道估计 = Ideal**；EVA [22]，每时延 tap 单一多普勒移位（Jakes）；7×10⁴ 次 MC。
- **Fig. 3（BER vs N_i）**：18 dB 时 `N_i` 0→2→5→10 ⇒ BER ≈ 2×10⁻¹ → 2×10⁻³ → 2×10⁻⁵ → 1.4×10⁻⁵，**10 之后饱和**；`N_i ≤ 5` 显著恶化；**15 dB 蓝线即使 N_i=20 仍停在 ≈2×10⁻⁴（误差地板）**。
- **Fig. 4（BER 与平均迭代数 vs Δ）**：`Δ ≤ 0.7` BER 几乎不变、`Δ>0.7` 恶化；平均迭代数 Δ=0.1→45、0.7→**12.5（最少）**、1.0→35 ⇒ **最优阻尼 Δ=0.7**。
- **Fig. 5**：OTFS 理想脉冲 vs OFDM ⇒ **OTFS 优约 15 dB @ BER 10⁻⁴**，且不同多普勒速度下 OTFS 性能一致（IDI 抵消所致）。

### 2.5 结论章（VII）

「we have characterized the IDI, ICI, and ISI using sparse representation of the channel in the delay-Doppler domain… **the ISI and ICI can be canceled by using appropriate phase shifting, while the IDI can be mitigated by accounting for a small number of significant interference terms only**」。

---

## 3. 与两项目的逐项对照

| 本篇 | D 侧 | E 侧 | 判定 |
|---|---|---|---|
| **IDI 在理想脉冲下也存在** | 整数格代理下 DD 算子=二维循环卷积（无 IDI）⇒ 只在**分数格分裂**时出现 | 口径 (A) ⇒ **始终**有 sinc 泄漏 | ★ **我们的模型天然含 IDI**，而文献的"理想脉冲无 IDI"只在 on-grid 时成立 ⇒ 论文里必须写明我们的 IDI 来源（X-95） |
| **ICI/ISI = 已知相移（可消除）** | 波形链为矩形 OFDM 波形（`wf_modulate.m:4-6`）⇒ **有 ICI/ISI** | Dirac + `pulse_len>1` ⇒ 有 ICI/ISI | ★ **换矩形脉冲必须同时做相移消除**，否则吃误差地板（Fig. 3 蓝线）（X-95） |
| **`2N_i+1` 截断** | `og_split.m` 的四格分裂（**不是**截断） | 口径 (A) 全部泄漏都算 | ★ **判据量级不可照搬**（X-96、N-66） |
| **阻尼 Δ=0.7 最优** | `mcl_arm` / `fa_config.m` 有阻尼 | `uamp_bgm_bp_mf.m:73-77`：`lambda=0.5`、`lambdaQ=0.5`、`lambdaSchedule` const/adaptive、`lambdaMin=0.05`、`lambdaDecay=0.5` | ★ 外部依据（X-97） |
| **M/N 物理含义** | DD 维：M=延迟、N=多普勒 | DD 维：M=时延行、N=多普勒列 | ⚠ **与本篇（TF 维）相反** ⇒ 引用必须互换（X-98、N-65） |
| **因子图稀疏 + MP** | `v3_mrf_bp.m`（Ising BP） | `19_uamp_bgm_bp_mf_formal_record.md` 的因子图与 BP–MF 规则 | ★ **本篇是 MP 在 OTFS 上的干净范式**（且是 LIT-E-011 的 MP 检测器出处） |

---

## 4. 启发 / 冲突 / 融合

### 4.1 启发（H）

| ID | 内容 | 用处 |
|---|---|---|
| **H-58** | **干扰三分账 + 各自的处理方式**（IDI⇒少数显著项；ICI/ISI⇒已知相移消除） | 观测层/检测层的**统一框架**；换脉冲时的检查表 |
| **H-59** | **IDi 核的第五处独立表述 + 上界与斜率**（`(N−1)/N·|cosθ|+1/N`，斜率约 π/N） | 泄漏核族的文献支撑再增一条；且给出"截断窗口该多大"的量化依据 |
| **H-60** | **最优阻尼 Δ=0.7**（BER 与迭代数双最优） | 我们 BP–MF 阻尼参数的外部依据 |
| **H-61** | **ICI/ISI 是"确定项"而非随机噪声** | ⇒ 观测层可把矩形脉冲的 ICI/ISI **显式建模为确定相移**，不必塞进协方差 |

### 4.2 冲突（C）

| ID | 冲突内容 | 处置 |
|---|---|---|
| **C-40** | **M/N 物理含义在本篇与 LIT-E-006 相反** | 引用必须互换（X-98、N-65） |
| **C-41** | **矩形脉冲情形原文假设无 CP** | 与我们的 CP 模型不同源（X-100、N-68） |
| **C-42** | **`2N_i+1` 判据的量级不可搬** | 按我们的 N 重新标定（X-96、N-66） |

### 4.3 融合（F）

| ID | 内容 |
|---|---|
| **F-31** | **观测层"干扰预算"表成型**：白噪声（E 侧 D-022 实测口径）＋ ICI/ISI 已知相移（LIT-E-008 式 21、本篇；LIT-001 X-07、LIT-006 X-42 同族）＋ IDI sinc 泄漏（LIT-E-006 α / LIT-E-007 w / LIT-E-012 f / 本篇 G / E 侧 D_N）⇒ **五处同族 + 一处实现**，仍**没有一篇给出联合量化** ⇒ 这正是我们可补的空白（X-95、P1-25） |
| **F-32** | **"ID I 永远存在"这一条把 on-grid 代理与我们的口径 A 统一起来**：文献的"理想脉冲无 IDI"只在**整数多普勒**时成立；一旦有分数多普勒，ID I 必在 ⇒ **我们的口径 (A) 不是保守，而是文献一致** |

---

## 5. 落地规划（X-95 … X-100）

| 落点ID | 结论（可写进论文） | 来源 | D 侧落点 | E 侧落点 | 证据等级 | 可否进论文 |
|---|---|---|---|---|---|---|
| **X-95** | **★ 干扰三分账与处理方式**：IDI（理想脉冲下即存在，sinc 泄漏，靠少数显著项）／ICI、ISI（仅矩形脉冲，**已知相移，可消除**）⇒ **换矩形/Dirac 脉冲必须同时做相移消除，否则吃误差地板**（原文 Fig. 3：SNR=15 dB 时 BER 停在 ≈2×10⁻⁴） | 本篇 摘要 + 式 (21) + Fig. 3 | 波形链为矩形波形 ⇒ 需核对是否已做 ICI/ISI 相移消除 | 口径 (A) 天然含 IDI；`pulse_len>1` 时另有 ICI/ISI | 文献声称 | 是（**必写**） |
| **X-96** | **`2N_i+1` 截断判据须按我们的 N 重新标定**：论文 N=128 时 `N_i=10` 足够，**但我们的多普勒格数与之不同量级** ⇒ 不可照抄 | 本篇 式 (20) + Fig. 3 | `og_split.m` 的分裂方案与截断不同 | 口径 (A) 全部泄漏计入 | 文献声称 + 本项目事实 | 是（**核对项**） |
| **X-97** | **MP 阻尼最优值 Δ=0.7**（BER 与平均迭代数双最优；Δ≤0.7 BER 几乎不变、>0.7 恶化）⇒ 我们 BP–MF 的 `lambda=0.5/lambdaQ=0.5` 有外部参照 | 本篇 Fig. 4 | `fa_config.m` 的阻尼参数 | `uamp_bgm_bp_mf.m:73-77` 的阻尼调度 | 文献声称 | 是 |
| **X-98** | **同一作者组不同论文的 M/N 物理含义相反**（本篇 M=子载波、N=OTFS 符号；LIT-E-006 M=延迟、N=多普勒）⇒ 引用到 DD 域必须互换 | 本篇 表 I vs LIT-E-006 表 II | 引用检查表 | 同左 | 文献声称 | 是（登记项） |
| **X-99** | **★ 泄漏核的第五处独立表述**：本篇式 (18) 的 `G` ＝ `α(q,κ)` ＝ `w(κ)` ＝ `f(q,κ)` ＝ `D_N(x)`；并给出上界 `(N−1)/N·|cosθ|+1/N` 与约 π/N 的衰减斜率 | 本篇 式 (18)(19) | 论文 off-grid 章的建模依据 | `dd_leakage_kernel.m` 的外部支撑 | 文献声称 | 是（与 X-88 合并） |
| **X-100** | **矩形脉冲情形的"无 CP"前提**：原文明确假设 no CP ⇒ 与我们的每符号/整帧 CP 模型不同源，数字不可对标 | 本篇 §I | 论文观测层声明 | 同左 | 文献声称 + 本项目事实 | 是 |

### 不得声称（随文献增长）

| ID | 内容 | 来源 |
|---|---|---|
| **N-65** | 不得把本篇的 M/N 直接代入 DD 域公式（物理含义相反） | C-40、X-98 |
| **N-66** | 不得把 "`N_i=10` 足够"直接搬到我们的多普勒格数（量级不同） | C-42、X-96 |
| **N-67** | 不得把"OTFS 比 OFDM 优约 15 dB"当作我们方案的对照数值 | §2.4 |
| **N-68** | 不得忽略"矩形脉冲情形原文假设无 CP"这一前提 | C-41、X-100 |
| **N-69** | 不得说 IDI 只在矩形脉冲下出现（**理想脉冲下也存在**，只要有分数多普勒） | §0.1 |
| **N-70** | 不得把本篇的 Fig. 3/4 数值当作我们的对照数值（**读图数字须标为读图估计**） | §2.4 |

---

## 6. 待用户裁决（三项）

1. **X-95**：是否把"ICI/ISI 是已知相移、可消除"写进观测层，并据此**核对 E 侧 `pulse_len>1` 与 D 侧矩形波形链是否已做相移消除**（若未做，换脉冲会吃误差地板）？
2. **X-96**：`2N_i+1` 截断判据是否按我们的 N 与实际分数偏移**重新标定**（列入 P0-1 的实现选项）？
3. **X-97**：阻尼是否把 Δ=0.7 列为**候选参照值**（不直接改现有 `lambda=0.5`）。

---

## 7. BibTeX 与引用措辞

```bibtex
@article{raviteja2018ic,
  author  = {Pavol Raviteja and Khoa T. Phan and Yi Hong and Emanuele Viterbo},
  title   = {Interference Cancellation and Iterative Detection for Orthogonal
             Time Frequency Space Modulation},
  journal = {IEEE Transactions on Wireless Communications},
  volume  = {17}, number = {10}, pages = {6501--6515}, month = oct, year = {2018},
  doi     = {10.1109/TWC.2018.2860011}
}
```

**正文措辞**

- 中文（三分账）：*"Raviteja 等人指出，理想脉冲下 DD 域只存在多普勒间干扰（IDI），而实用矩形波形额外产生载波间干扰（ICI）与符号间干扰（ISI），后两者在 DD 域可化为已知相移从而被消除，IDI 则只能通过只计入少数显著泄漏项来近似抑制 [Raviteja et al., IEEE TWC 2018, 式 (21)]。"*
- 中文（截断）：*"该文证明 IDI 的核幅度以约 \(\pi/N\) 的斜率远离峰值衰减，故对 \(N=128\) 只需保留峰值附近 \(2N_i+1=21\) 项即可忽略性能损失 [同上, 式 (19)(20)]。"*
- 英文：*"Raviteja et al. showed that with ideal pulse-shaping only inter-Doppler interference survives, whereas practical rectangular waveforms also produce inter-carrier and inter-symbol interference, which reduce to known phase shifts in the delay-Doppler domain and can therefore be cancelled [11, Eq. (21)]."*
