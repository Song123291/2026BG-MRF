# LIT-E-018 · Luo et al. 2021（IEEE TSP）· 深度精读与落地规划

> **文献标识（引用即用）**：M. Luo, Q. Guo, M. Jin, Y. C. Eldar, D. Huang, X. Meng,
> "**Unitary Approximate Message Passing for Sparse Bayesian Learning**",
> *IEEE Transactions on Signal Processing*, vol. 69, pp. **6023–6039**, 2021.
> **DOI: 10.1109/TSP.2021.3114985**（Crossref 核对，2026-12-01）。
> ⚠ **页码口径**：本库 PDF **17 页**，末页（PDF p17）页眉右上角印刷页码 **6039** ⇒ 期刊范围 **6023–6039**
> （E 侧方案31 §1 记的「6023–6038」**少一页**，本轮已实测更正 ⇒ N-107）。
>
> **本地原文**：`SHARED_LITERATURE/01_论文原文/LIT-E-018_luo2021_uamp_sbl.pdf`
> （SHA-256 `e68a1590c57e5edfe743aa5ce85bf1042f6344757690e07ded76ea200997df5d`，2 588 726 字节，**17 页**，
> IEEE 正式排版版；**印刷页码 = PDF 页 + 6022**）。
> **抽取文本**（仅检索入口）：`<TMP>\e018_layout.txt`；**渲染图**：`<TMP>\e018/e018_p1…p17.png`。
>
> **本轮阅读范围**：首页/摘要/引言 + **§II-B (UAMP) + 式 (16)(17)** + **Algorithm 1 (UAMPv2) 与 §III-A 式 (18)(19)** +
> **§IV 全节（式 (29)(30)(31)(32)(33)(34)(35)、Proposition 1、Theorem 1、Remarks 1–4、§IV-C 复杂度）** +
> Fig. 2/3/5 + **§V 结论（p.12）** 逐页核对。
>
> **本篇在项目里的位置**：**E 侧方案31「严格 MF 支撑塌缩文献诊断」五篇来源之一**
> （`<PRIOR_ROOT>\04_experiments\plans\31_physical_bgm_collapse_literature_diagnosis.md`）；
> 方案31 已核过 **PDF p5/印刷 p6027 的 §IV、Proposition 1、Theorem 1**，结论是
> 「**定理针对 A=I 的传统 SBL、η=0，不能冒称本项目定理**」⇒ 本轮**回原文逐条复核，该结论成立**。
>
> **证据等级**：**文献声称**（本篇的模型/定理/数值）＋ **本项目事实**（我们的算子结构、参数化口径与既有结论）。

---

## 0. 三条硬结论

### 0.1 ★★★ 本篇给出**支撑塌缩的闭式逐格判据模板**（对方案31 最值钱的一条），但**前提是 A=I、η=0** ⇒ 是模板，不是我们项目的定理

§IV（PDF p5 = 印刷 6027，本轮逐字）：

> "In this section, we analyze the impact of the hyperparameter ε on the convergence of SBL.
> **We focus on the case of an identity matrix A.** The same results for a general A are demonstrated **numerically**."
> "We consider the **conventional SBL algorithm (η is set to be zero)** [8]. In the case of identity matrix A, it reduces to …"

迭代式（本轮渲染页核对）：

```
Z_{n,n} = (β + γ_n^t)^{-1},   x̂_n = β Z_{n,n} γ_n,   γ_n^{t+1} = (2ε+1)/((|x̂_n|² + Z_{n,n}))     (30)
⇒ γ_n^{t+1} = (2ε+1)(β+γ_n^t)²/((βγ_n)² + β + γ_n^t) ≜ g_ε(γ_n^t)                            (31)
```

- **Proposition 1**（ε=0）：若 `βγ_n² > 1`，γ_n^t 收敛到稳定不动点 `γ_n' = β/(βγ_n²−1)`（式 32）；若 `βγ_n² ≤ 1`，**γ_n^t → +∞**。
- **Theorem 1**（ε>0）：若 `βγ_n² > 1 + 4ε + 4√(ε²+ε/2)`，收敛到稳定不动点（式 33）；若 `βγ_n² < 1 + 4ε + 4√(ε²+ε/2)`，**γ_n^t → +∞**。
- **Remark 1**：βγ_n²≤1 时两种情形都发散，且 **正 ε 会加快发散**（式 34 给出下界）；**Remark 2**：ε>0 比 ε=0 **更"促进稀疏"**（阈值区间更宽）；**Remark 3**：恰在阈值上**可能收敛也可能发散**（中性不动点）；**Remark 4**：阈值之外总收敛，且两种精度之比由式 (35) 给出。
- **Fig. 5**（PDF p6）用 **A 为 i.i.d. 高斯（5000×10000）、ε=1** 数值验证：**小精度之比 ≈ 4（即 1+2ε）**，与式 (35) 一致。

⇒ ⇒ **γ_n → +∞ ⇒ 方差 → 0 ⇒ 该格被"判死"（支撑塌缩）** ⇒ ⇒ **塌缩从经验现象变成"逐格检查 βγ² 是否越过阈值"的可证问题**
⇒ ⇒ ★★ **对我们的直接价值：这是判据的「模板」**——标量有理迭代 + 闭式阈值 ⇒ 我们的逐格塌缩诊断可照此结构做；
但**阈值必须在我们的耦合先验 + Gamma 方差参数化下自己重推**（本篇的式子不能直接用）⇒ X-139、N-103、N-108。

### 0.2 ★★ 酉变换：**让消息传递在"一般算子"上可用**的文献内出路 —— 正是我们 DD 算子的痛点

§II-B（PDF p3 = 印刷 6025，逐字）：

> "AMP **can easily diverge in the case of a generic measurement matrix A** [18]. … it was shown in [21] that the
> robustness of AMP is remarkably improved through **simple pre-processing, i.e., performing a unitary
> transformation** to the original linear model [21], [27]. As any matrix A has an SVD A = **UΛV** with U and V being
> two unitary matrices, performing a unitary transformation with U^H leads to …"

```
r = Φx + ω (16),   r = U^H y,  Φ = U^H A = ΛV,  Λ: M×N 矩形对角阵,  ω = U^H w 仍为零均值高斯、协方差 β^{-1}I
```

⇒ ⇒ 列相关性被**吸收进 Λ** ⇒ AMP 的"标量状态演化"假设变得可用 ⇒ §IV-C：**SVD 只算一次、可以离线做**，
复杂度 O(min{M²N, MN²})；UAMP-SBL 是**单环**（对比 GGAMP-SBL 的双环），每轮两个矩阵–向量乘 O(MN)。
⇒ ⇒ ★★ 对我们：**DD 域算子列相关强、非 i.i.d.** ⇒ 这是文献内给出的**一条现成出路**；
但我们必须先体检条件数（库里已有教训：P1DICT 字典法方程条件数 ~1e48 ⇒ 数值秩亏）⇒ **先做条件数体检再谈落地**（X-140、X-143）。

### 0.3 ★ "shape 参数的更新机制"与"状态演化"**至今是公开难题** ⇒ 我们的超参在线学习困难有文献定位，也是原创空间的证据

§V 结论（PDF p12，逐字）：

> "… **Future work includes rigorous analyses of the state evolution of UAMP-SBL and the update mechanism of the
> shape parameter.**"

⇒ ⇒ ① **本篇没有** UAMP-SBL 的 SE 定理（作者自陈是 future work）⇒ ⇒ **不得把 AMP 的标量 SE 套到我们的 DD 算子**
（X-141、N-105）；② **ε（形状参数）怎么更新**至今无干净答案 ⇒ ⇒ 我们在线学习 η/β_nu/β_delay 的困难**有文献定位**
⇒ ⇒ 这既是我们困难点的合法性证明，也说明"要有原创贡献"不是空话（H-78）。

---

## 1. 本篇做了什么（一段话）

把**稀疏贝叶斯学习（SBL）**放到 **AMP 的消息传递框架**里做，并解决 AMP 在一般观测矩阵上发散的老问题：
先用 **SVD 的酉变换**把模型变成 `r = ΛV x + ω`（行列相关被吸进对角 Λ），再用 **AMP 近似推断**（式 17 的高斯近似消息）
实现 **SVI 的 E 步**，用 **SVMP（奇异值消息传递）** 组织因子图（式 19：先验 `p(x_n|0, γ_n^{-1})`，
精度 `γ_n ~ Ga(ε,η)`，噪声精度 `p(β) ∝ 1/β`）⇒ 得到 **UAMP-SBL**（Algorithm 2），
另有 MMV 版本 **UAMP-TSBL**（Algorithm 4）。理论部分给出 §IV 的**收敛/发散闭式判据**（A=I、η=0）与数值验证（一般 A）。

---

## 2. 与两项目的逐项对照

| 本篇 | D 侧 | E 侧 | 判定 |
|---|---|---|---|
| 式 (31) + Prop.1 + Thm.1 的塌缩阈值 | 我们的严格 MF 塌缩诊断 | 方案31 的塌缩诊断主线 | ★ **判据模板可迁移、阈值需自己重推**（X-139、N-103） |
| 式 (19) `Ga(γ_n|ε,η)`（Gamma 作用在**精度**） | 我们的 Gamma 先验作用在**方差**（方案31 §0 口径） | 同左 | ★ **口径差，必须写明**（X-142、N-104） |
| §II-B 酉变换（SVD→ΛV，SVD 一次可离线） | 我们的 DD 算子列相关强 ⇒ AMP 假设不成立 | 同左 | ★ **一条文献内出路**（X-140） |
| §V：SE 与 shape 更新机制是 future work | 我们的超参在线学习（η/β）反复漂移 | 同左 | ★ 困难有文献定位 ⇒ 原创空间证据（X-141、H-78） |
| UAMPv2 用平均操作把矩阵–向量乘 4→2 | 我们的成本对照口径 | 同左 | ★ 可引（X-143） |
| 页码 6023–6039（17 页） | 方案31 记 6023–6038 | 方案31 §1 | ★ **方案31 少一页**（N-107） |

---

## 3. 启发 / 冲突 / 融合

| ID | 内容 |
|---|---|
| **H-76** | **塌缩判据的模板**：A=I 下精度迭代是标量有理映射 `γ↦g_ε(γ)`，稳定/发散由 `βγ²` 与阈值比较决定 ⇒ 我们的逐格塌缩诊断可照此结构做（阈值自己重推） |
| **H-77** | **非 iid 算子的补救**：酉变换把行列相关吸收进对角 Λ ⇒ 把 AMP 的适用性从"iid 高斯"放宽到"任意 A"，代价是**一次离线 SVD** |
| **H-78** | **shape 参数的更新机制是公开难题** ⇒ 我们在线学习 η/β 的困难有文献定位，也说明该处必须有原创贡献 |
| **C-33** | **不可直接比数**：目标量（本篇是 SBL 的 NMSE）、算子、SNR 定义、先验族（无耦合、单分量）都与我们不同 |
| **C-34** | 本篇给的是**模板**（判据结构 + 补救路线），**不是我们项目的定理** ⇒ 方案31 的塌缩诊断结论**不变** |
| **F-43** | **"让消息传递在非 iid 算子上可用"这一族现有四个可引锚点**：UTAMP/UAMP（酉变换，Luo 2021 及其前身）· UAMP-SBL（本篇，SVI 框架）· Gehlot 2026（GMM-SBL + BCRLB）· 我们（DD 算子上的行级结构先验）⇒ 相关工作章可写成一节"**算子结构 ⇒ 消息传递适用性 ⇒ 先验设计**" |

---

## 4. 落地规划（X-139 … X-143）

| 落点ID | 结论（可写进论文） | 来源 | D 侧落点 | E 侧落点 | 证据等级 | 可否进论文 |
|---|---|---|---|---|---|---|
| **X-139** | **★ 塌缩的闭式逐格判据（本篇给的是模板）**：在 identity 算子、零均值单分量 SBL 下，精度迭代为标量有理映射 `γ_n^{t+1}=g_ε(γ_n^t)`，**βγ_n² 越过阈值即 γ→+∞（方差→0、该格被判死）**；ε=0 阈值为 1，ε>0 抬到 `1+4ε+4√(ε²+ε/2)`；两种情形下的不动点与精度之比有闭式，Fig.5（i.i.d. 高斯、ε=1）给出小精度比 ≈ 1+2ε 的数值验证 | 本篇式 (30)–(35)、Proposition 1、Theorem 1、Remarks 1–4、Fig. 5 | 论文**诊断/局限章**：可写"支撑塌缩可化为逐格阈值问题（文献模板在 A=I、无耦合下）"；我们的阈值**须自推** | 方案31 §2 的塌缩诊断主线可引本条作为**判据来源** | 文献声称 + 本项目事实 | 是（**须写明前提**） |
| **X-140** | **★ 酉变换：给非 iid 算子的一条文献内出路**：AMP 在一般观测矩阵上易发散，而用 SVD 的酉变换 `A=UΛV ⇒ r=U^H y, Φ=ΛV` 可把行列相关吸收进对角 Λ，噪声仍为 β^{-1}I 的零均值高斯 ⇒ **SVD 只需算一次、可离线** ⇒ ⇒ 我们的 DD 域算子（列相关强、非 iid）可沿此路获得 AMP 的适用性 | 本篇 §II-B 式 (16)、§IV-C | 论文**观测层/方法章**（若采纳须先做条件数体检：库里 P1DICT 曾测得字典法方程条件数 ~1e48） | E 侧同左 | 文献声称 + 本项目事实 | 是（**作为路线，不是已验证结论**） |
| **X-141** | **★ 两条"公开难题"可直接引**：本篇自陈**状态演化的严格分析**与**形状参数（shape）的更新机制**都是 future work ⇒ ⇒ ① 不得把 AMP 的标量 SE 套到我们的 DD 算子；② 超参（shape 类参数）如何在线更新**文献上尚无干净答案** ⇒ 这既是我们困难的合法性证明，也是必须原创的证据 | 本篇 §V 结论 | 论文**局限章/未来工作** | E 侧方案31 的"待验证"清单 | 文献声称 | 是（**必写**） |
| **X-142** | **★ 两处口径必须写明**：① 本篇的 **UAMP = Unitary AMP**（源自 UTAMP，文献 [21]；会议前身 [22] = APWCS 2019, DOI 10.1109/VTS-APWCS.2019.8851644）⇒ **与我们项目自己的 "UAMP" 同名不同义**；② 本篇的 Gamma **作用在精度**上（`Ga(γ_n|ε,η)`，shape=ε、rate=η），我们作用在**方差**上 ⇒ ⇒ 两处都要写清，否则读者误引 | 本篇 p1（命名沿革）、p3 式 (19)、方案31 §0 口径 | 论文**相关工作/方法章** | E 侧同左 | 文献声称 + 本项目事实 | 是（**必写**） |
| **X-143** | **★ 复杂度口径可引**：UAMP-SBL 是**单环**（对比 GGAMP-SBL 双环），每轮两个矩阵–向量乘 O(MN)；UAMPv2 用平均操作把矩阵–向量乘由 4 降到 2；SVD 复杂度 O(min{M²N, MN²}) 且可离线 ⇒ ⇒ 可作我们成本对照的文献量级 | 本篇 §IV-C、Algorithm 1 | 论文**实验章/成本对照** | E 侧同左 | 文献声称 | 是（可引） |

### 不得声称

| ID | 内容 | 来源 |
|---|---|---|
| **N-103** | 不得把 §IV 的收敛/发散判据当成本项目的定理（前提是 **A=I**、**η=0** 的传统单分量 SBL；一般 A 只有数值验证） | X-139 |
| **N-104** | 不得把本篇的 ε/η 直接映射到我们的 Gamma 先验参数（本篇作用在**精度**、shape–rate；我们是**方差**参数化 ⇒ 阈值须重推） | X-142 |
| **N-105** | 不得把 AMP/UTAMP 的标量状态演化套到我们的 DD 算子（**本篇自陈 SE 是 future work**；且我们的算子非 iid） | X-141 |
| **N-106** | 不得把本篇的 UAMP 与我们项目的 UAMP 当作同一个东西（**Unitary AMP** vs 我们自己的命名） | X-142 |
| **N-107** | 不得引用页码 **6023–6038**（实测与 Crossref 均为 **6023–6039**，17 页） | §0 抬头、方案31 §1 |
| **N-108** | 不得把本篇当作"支撑塌缩已被文献解释"的依据（其判据只覆盖**无耦合、零均值、identity 算子**；我们的耦合先验不在其范围内） | X-139、C-34 |

---

## 5. 阅读边界（明示）

- 本轮**逐页渲染核对**了首页/摘要/引言、Algorithm 1 (UAMPv2)、§II-B 式 (16)(17)、§III-A 式 (18)(19)、
  §IV 全节（式 29–35、Prop. 1、Thm. 1、Remarks 1–4、§IV-C）、Fig. 2、Fig. 3/5 的说明文字、§V 结论与附录 A 的框架；
  **未逐式推导**：附录 A 的消息传递推导（式 44–54）、§III-B 的 SVI 细节、MMV 部分（Algorithm 4 与 Fig. 10–16）。
- **可辨识性/一致性**本篇未涉（SBL 的可辨识性另有文献）⇒ 不替它补。
- 抽取文本**丢希腊字母与部分上下标** ⇒ 公式一律以渲染页为准。

---

## 6. BibTeX 与引用措辞

```bibtex
@article{luo2021uampsbl,
  author  = {Man Luo and Qinghua Guo and Ming Jin and Yonina C. Eldar and
             Defeng Huang and Xiangming Meng},
  title   = {Unitary Approximate Message Passing for Sparse Bayesian Learning},
  journal = {IEEE Transactions on Signal Processing},
  volume  = {69},
  pages   = {6023--6039},
  year    = {2021},
  doi     = {10.1109/TSP.2021.3114985},
  note    = {本库 PDF 为 IEEE 正式排版版 17 页（末页印刷页码 6039）；印刷页码 = PDF 页 + 6022。
             深读规划: 08_逐篇深读与落地规划/LIT-E-018_Luo2021_UAMPSBL_深度精读与落地规划.md}
}
```

**正文措辞**

- 中文（塌缩判据）：*"稀疏贝叶斯学习的支撑塌缩可化为逐格的阈值问题：在单位算子、零均值单分量的传统 SBL 下，精度迭代是标量有理映射，当 \(\beta\gamma_n^2\) 越过阈值时 \(\gamma_n\to+\infty\)，该系数被判决为零 [Luo et al., IEEE TSP, 2021, 式 (31)–(35)]。这一判据在我们的耦合先验下须重新推导。"*
- 中文（非 iid 算子）：*"由于 AMP 在一般观测矩阵上容易发散，可用 SVD 的酉变换把模型写为 \(r=\Lambda Vx+\omega\)，从而把列相关性吸收进对角阵 \(\Lambda\) [Luo et al., 2021, 式 (16)]；该变换只需一次离线 SVD。"*
- 英文：*"Support collapse in sparse Bayesian learning can be cast as a per-cell threshold problem: for the identity matrix and the conventional zero-mean single-component SBL, the precision iteration is a scalar rational map whose divergence threshold is determined by \(\beta\gamma_n^2\) [Luo et al., IEEE TSP, 2021]. Our coupled prior requires re-deriving the threshold."*
