# LIT-E-007 · Ding, Lei, Zhao, Zhao 2023（IEEE MILCOM）· 深度精读与落地规划

> **文献**：Yuejin Ding, Ming Lei, Ming-Min Zhao, Min-Jian Zhao,
> "Turbo-VBI Based Off-Grid Channel Estimation for OTFS Systems with 2D-Clustered Sparsity",
> **IEEE MILCOM 2023, Track 1 – Waveforms and Signal Processing, pp. 629–634.**
> **DOI**：**10.1109/MILCOM58377.2023.10356350**；ISBN 979-8-3503-2181-4/23/$31.00
> 单位：浙江大学 信息科学与电子工程学院 + 浙江省信息处理、通信与网络重点实验室（IPCAN）
>
> **本地原文（2026-12-01 真实入库）**：`SHARED_LITERATURE/01_论文原文/LIT-E-007_ding2023_turbo_vbi_offgrid.pdf`
> SHA-256 `3aa07d6f272cb69ff37a32aa24e0f39694c5ce5151b7befb3b129d6d86f5ccdb`，1 310 365 字节，**6 页**（PDF p.1 = 期刊 629，p.6 = 634）
> 来源：`<USER>\WPS Cloud Files\...\cachedata\69E3F88B6D9A4D4895D85CC3D9C99E21\1.Turbo-VBI_Based_Off-Grid_Channel_Estimation_for_OTFS_Syste.pdf`（真实拷贝；此前库内**只有抽取文本**）
>
> **本轮阅读范围**：**6 页逐页渲染通读**（p.1 身份/摘要/引言论语谱系、p.3–5 三层先验与算法、p.6 式 (42)、Fig. 5/6、结论、参考文献）
> 渲染图：`07_抽取文本_辅助/渲染图_LIT-E-007/p0001…p0006.png`
>
> **既有笔记**：`02_逐篇精读笔记/07_ding2023_turbo_vbi_offgrid.md`（11.3 KB）—— **本轮复核其结论全部成立**，并补上 §0.3 的元数据与 Fig. 5/6 的读图要点

---

## 0. 三条硬结论

### 0.1 ★ 泄漏核（两轴 sinc 之积）的**第四处独立表述** ⇒ 我们口径 (A) 有多方文献支撑

本篇式 (4)–(6) 把"理想脉冲的采样函数"写成

\[
w(\kappa,\lambda)=w(\kappa)\,\tilde w(\lambda),\qquad
w(\kappa)=e^{-j(N-1)\pi\kappa\sin(\pi\kappa)/N}\cdot\frac{1-j(N-1)\pi\kappa\sin(\pi\kappa)/N}{N\sin(\pi\kappa/N)}
\]

（时延轴同理，`M` 换 `N`）。**这与下列三处是同一物**：

| 出处 | 记号 | 场合 |
|---|---|---|
| LIT-E-006（Raviteja 2019 EP） | `α(q,κ)` | 护区与开销 |
| LIT-E-012（刘飞 2021） | `f(q,κ)` | Fisher 信息矩阵 ⇒ CRLB |
| **本篇** | `w(κ,λ)=w(κ)·w̃(λ)` | 三层先验的可分离形式 |
| **E 侧实现** | `D_N(x)`（`src/+ntn/+channel/dd_leakage_kernel.m`） | 口径 (A) 的实现 |

⇒ **我们的"分数多普勒泄漏烘焙进 H"（口径 A）从此有四处独立文献表述** ⇒ 论文里可以写"这一建模方式在文献中有多处独立表达"（X-88）。

### 0.2 ★★ 本篇暴露了 **off-grid 处理的"虚拟网格分辨率"失效模式** —— 而我们的口径 (A) **天然避开它**

本篇采用 **虚拟网格 + 一阶线性化**（式 10–12，`w(κ−κ_i, λ−λ_i) ≈ w(0,0) + ∂_κw(κ_i)·(κ−κ_i) + ∂_λw̃(λ_i)·(λ−λ_i)`）。
**Fig. 6（Virtual resolution comparison）**：横轴是虚拟网格最大分数偏移 `κ'_{max}`（1→8），**κ'_{max} ≤ 2 时所有算法 NMSE 崩塌**（≈ −5 dB 量级），**κ'_{max} ≥ 3 后各曲线趋于平稳**（Turbo-VBI MRF ≈ −27 dB）。

⇒ ★★ **含义**：off-grid 的"虚拟网格"路线有一个**硬性分辨率门槛**，不满足就崩。而**我们的口径 (A)（把泄漏核直接烘焙进 H，不引入虚拟网格）根本不经过这个环节** ⇒ **这是一个明确的方法优势论据**（X-89），且是对 LIT-E-002 的"过采样路线"（Srivastava，需要 G≫N 的过采样）的**同源问题**（都是"用离散化换分辨率"）。

### 0.3 ★ 元数据与谱系补链

- **页码 629–634**（ISBN 前缀 "979" 不是页码——本轮已用 PDF p.1/p.6 的页脚逐字核对，**629 / 634**）⇒ 既有笔记的页码正确。
- 引言把整条 off-grid 谱系一次交代清楚（**这是我们相关工作章最省事、最可靠的一段**）：
  - **[2] Raviteja–Phan–Hong, TVT 2019, 68(5):4906–4917** ⇒ **就是我们读的 LIT-E-006**；
  - **[5] Wei, Yuan, Li, Yuan, Ng, "Off-grid channel estimation with SBL for OTFS", TWC 21(9):7407–7426, 2022** ⇒ 即库内 `references.bib` 的 `wei2022offgrid`（LIT-E-001 引的 [15]）；
  - **[6] Zhang, Wang, Yuan, Chen, "2D structured turbo compressed sensing for channel estimation in OTFS systems", IEEE ICCS 2018, pp. 45–49** ⇒ **就是我们库内 `30_related_work_map.md` 记的"项目 B-GM 先验的前身"那一篇**；
  - [8] Tzikas–Likas–Galatsanos, IEEE SPM 25(6):131–146, 2008（变分近似）；
  - [11] 3GPP TS 36.104 v18.0.0, 2023。
- ⇒ **谱系补链**（X-92）：Zhang 2018（2D turbo CS / MRF 前身）→ Wei 2022 TWC（off-grid SBL）→ **本篇 3LHS**；而 Raviteja 2019（[2]）与 Song/Gehlot/刘飞 是**浙大另一支（韩忠勇组）**。**两个课题组的 off-grid 工作在同一篇里被并置**。

---

## 1. 论文做了什么（一段话）

把 OTFS DD 域信道的两个真实特性 —— **off-grid（分数时延/多普勒）** 与 **2D 簇稀疏** —— 放进同一个 **三层层次化结构先验（3LHS）**，用 **Turbo 框架**把 **稀疏 VBI 估计器（Module A）** 与 **MRF 消息传递估计器（Module B）** 耦合迭代；off-grid 偏移量用 **EM 框架**估计（**一阶线性化 + Armijo 梯度下降渐进更新**）。

**结论（摘要）**：在双选择性衰落信道下，所提算法 NMSE 优于现有方法，尤其在高移动性场景。

---

## 2. 逐节深读（本轮渲染核对）

### 2.1 身份与问题定位（PDF p.1 = 期刊 629）

- 机构：浙江大学信息科学与电子工程学院 + 浙江省 IPCAN 重点实验室；邮箱 `{22031119, lm1029, zmmlblack, mjzhao}@zju.edu.cn`。
- **摘要与索引词**：OTFS、off-grid、2D-clustered sparsity、**Turbo-VBI**、channel estimation。
- **引言给出的谱系**（见 §0.3）：[2] 嵌入式导频 + 阈值法（Raviteja 2019 = LIT-E-006）、[3] 快时变稀疏 DD 估计、[4] LSM 先验的 VBI、[5] off-grid SBL、[6] 2D 结构化 turbo CS（MRF）。
- **原文的问题陈述**：VBI 只考虑 **on-grid** DD 偏移，off-grid 时会失效；off-grid SBL 用**一阶线性近似**，但实际散射信道在**时延与多普勒两个维度都成簇**（2D-clustered），而 VBI 与 off-grid SBL 都用**简单（两层）层次先验** ⇒ 无法处理这种复杂稀疏结构；[6] 的 Turbo-CS 用 MRF 建模 2D 簇稀疏，**但未考虑 off-grid 效应** ⇒ 可能性能退化。
- ⇒ ★ **本文正是把 [5] 的 off-grid 与 [6] 的 MRF 合成一篇**，这就是"3LHS"。

### 2.2 §II 模型与泄漏（式 1–6）

- **式 (1)** `h(τ,ν)=Σ_{i=1}^P h_i δ(τ−τ_i)δ(ν−ν_i)`，`P` **未知但很小**（`P ≪ NM`）；`ν_i ∈ (−ν_max, ν_max)`、`τ_i ∈ (0, τ_max]`；`ν_max, τ_max` 视为**已知的长期观测常数**。
- **式 (3)** 采样后的信道 `h_w[κ−κ', λ−λ'] = Σ_i h̃_i · w(κ−κ'−κ_i, λ−λ'−λ_i)` ⇒ **分数偏移 ⇒ 信道被 sinc 型拖尾扩散**（两轴之积）。
- **式 (4)–(6)** 泄漏核的可分离形式（见 §0.1）。

### 2.3 §III–IV 三层先验与算法（式 10–42）

- **3LHS**：第一层（线性测量/变换域）、第二层（**簇结构**：MRF）、第三层（**数值特征**：两层高斯/贝叶斯）。
- **Module A（稀疏 VBI）** 与 **Module B（MRF 消息传递）** 通过 turbo 框架交换外信息。
- **off-grid 偏移量**：虚拟网格 + 一阶线性化（式 10–12）⇒ EM + **Armijo 梯度下降**渐进更新（式 42 给出 `λ^d_{kl}` 的闭式，含 `e^{−α+β}` 归一化与 `π^{in}_{kl;d}` 的 A→B 转移概率定义）。

### 2.4 §V 结果（PDF p.6 = 期刊 634，**逐图核对**）

- **Fig. 5（NMSE vs SNR，0→30 dB）**：对照 **OMP / VBI / Off-grid SBL [5] / Turbo-CS MRF [6] / Turbo-VBI MRF（本文）**。
  读图（**读图估计，非论文数值**）：SNR=30 dB 时 Turbo-VBI MRF ≈ **−27 dB**、Turbo-CS MRF ≈ −25 dB、Off-grid SBL ≈ −24 dB、VBI ≈ −20 dB、OMP ≈ −11 dB ⇒ 本文相对 Turbo-CS MRF 约领先 **2 dB**、相对 OMP 约 **16 dB**。
- **Fig. 6（Virtual resolution comparison）**：横轴 `κ'_{max}`（1→8）。**κ'_{max} ≤ 2 时 NMSE 崩塌**（≈ −5 dB 量级），**≥ 3 后平稳** ⇒ §0.2 的分辨率门槛。
- **结论章**：3LHS 稀疏先验 + MRF 建模 2D 簇稀疏 + 线性近似与梯度下降估 off-grid 参数。

---

## 3. 与两项目的逐项对照

| 本篇 | D 侧 | E 侧 | 判定 |
|---|---|---|---|
| **两轴 sinc 之积泄漏核** | `og_diag_dirichlet.m` 的 Dirichlet 核仅作**诊断**（`EXP-20261122-NTN-OFFGRID/card.md:73-86` 把"匹配滤波（Dirichlet）投影当观测口径"**否决**） | `dd_leakage_kernel.m` 的 `D_N(x)`（口径 A 的实现） | ★ **四处独立表述互证**（LIT-E-006 / LIT-E-012 / 本篇 / E 侧实现）⇒ 口径 A 有文献支撑（X-88） |
| **虚拟网格 + 一阶线性化** | 不用虚拟网格（整数格代理 + 分数格分裂 `og_split.m`） | 不用虚拟网格（口径 A 直接烘焙） | ★ **我们的两条路线都天然避开"虚拟网格分辨率不足"这一失效模式** ⇒ 优势论据（X-89） |
| **MRF（2D 簇稀疏）** | `ALGORITHM_BASELINE.md:588` 的 **Ising 二阶耦合**（E_ν/E_τ 两轴）⇒ D 侧**已用 MRF** | `11_baseline…md:463-464`「**禁止引入任何元素级离散混合状态、马尔可夫转移关系或额外支撑变量**」⇒ E 侧**禁用 MRF** | ★ **两项目在此分岔** ⇒ 论文里必须按项目分写；本篇与 [6] Zhang 2018 是"MRF 路线"的完整谱系（X-91） |
| **对照基线分档** | `stcs_baselines.m` 的 OMP/COSAMP/AMP/DSAMP/TURBOCS | `baseline.m` 的 oracle_ls/ridge/zero | ★ 本篇的**五档分档**（OMP/VBI/off-grid SBL/Turbo-CS/Turbo-VBI）可作我们对照表的**行结构模板**（X-94） |
| **P 未知、ν_max/τ_max 已知** | `case_builder_v1.m` 的固定网格与簇结构 | `dd_support.m` 的谱权支撑 | ⇒ **我们的先验也是"P 未知 + 展宽已知"** ⇒ 结构同构（可正面引） |

---

## 4. 启发 / 冲突 / 融合

### 4.1 启发（H）

| ID | 内容 | 用处 |
|---|---|---|
| **H-54** | **两轴 sinc 之积泄漏核**（可分离） | 口径 (A) 的**行内形状可精确预测**（不再只是"连续拖尾"）⇒ 呼应既有 P1-15 |
| **H-55** | **虚拟网格分辨率门槛**（κ'_{max} ≤ 2 ⇒ 崩塌） | 我们路线的**失效模式对照** ⇒ 优势论据 |
| **H-56** | **P 未知 + 展宽已知的先验结构** | 与我们先验同构 ⇒ 可正面引为"结构一致性" |
| **H-57** | **五档基线分档**（OMP / VBI / off-grid SBL / Turbo-CS MRF / Turbo-VBI MRF） | 我们对照表的行结构模板 |

### 4.2 冲突（C）

| ID | 冲突内容 | 处置 |
|---|---|---|
| **C-38** | **MRF 的取舍在两项目不同**：D 侧用 Ising 二阶耦合；E 侧明令禁止 MRF/显式标签/马尔可夫转移 | 论文按项目分写（X-91）；E 侧以"边缘化 + 行级两高斯"回应 |
| **C-39** | 本篇的 3LHS 粒度（网格上逐格点 + MRF）与我们的行级粒度不同 | 不得混用（X-90、N-62） |

### 4.3 融合（F）

| ID | 内容 |
|---|---|
| **F-29** | **off-grid 处理路线全景（六条）**：① on-grid 代理（整数格代理 / Raviteja EP）② **过采样**（Srivastava，需 G≫N）③ **泄漏烘焙**（我们口径 A）④ **CP 改写泄漏间隔**（Wang 2026，`c=(M+M_cp)/M`）⑤ **搜索**（Wang 渐进细化）⑥ **虚拟网格 + 一阶线性化**（Wei 2022 / 本篇）⇒ off-grid 章可写成**路线综述**，并指出各条的代价（分辨率门槛 / 过采样代价 / 搜索代价） |
| **F-30** | **浙大两个课题组的 off-grid 工作被本篇并置**：[5] Wei 2022（off-grid SBL，浙大韩组）与 [6] Zhang 2018（2D turbo CS，浙大 Yuan 组）合成 3LHS；而 Raviteja 2019（LIT-E-006）与 Song/Gehlot/刘飞 是**另一支（韩忠勇组）** ⇒ 我们的相关工作章可按"两条平行谱系"组织，**我们的位置**（行级 + 边缘化 + UAMP/BP–MF）两条都不属于，正是可辩护的差异化点 |

---

## 5. 落地规划（X-88 … X-94）

| 落点ID | 结论（可写进论文） | 来源 | D 侧落点 | E 侧落点 | 证据等级 | 可否进论文 |
|---|---|---|---|---|---|---|
| **X-88** | **★ 分数多普勒/时延泄漏核有四处独立表述**：本篇 `w(κ,λ)=w(κ)w̃(λ)` ＝ Raviteja 2019 的 `α(q,κ)` ＝ 刘飞 2021 的 `f(q,κ)` ＝ E 侧实现的 `D_N(x)` ⇒ **"把扩散响应包含进 H"是有文献共识的建模，不是我方特例** | 本篇 式 (4)–(6) + LIT-E-006 式 (4) + LIT-E-012 式 (4.4.9) | 论文 off-grid/观测层的建模依据 | `00_dd_research_idea.md` §2.1 的外部支撑 | 文献声称 + 本项目事实 | 是（**必写**） |
| **X-89** | **★ 虚拟网格路线有分辨率门槛**：`κ'_{max} ≤ 2` 时 NMSE 崩塌（≈ −5 dB），≥ 3 后平稳 ⇒ **我们的口径 (A) 与 D 侧的整数格代理都不经过虚拟网格，天然避开该失效模式** | 本篇 Fig. 6 | 论文 off-grid 章的**失效模式对照与优势论据** | 同左 | 文献声称 | 是 |
| **X-90** | **off-grid 六条路线全景**：on-grid 代理 / 过采样 / 泄漏烘焙 / CP 改写泄漏间隔 / 搜索 / 虚拟网格+线性化；各条代价不同 | 六篇合并 | 论文 off-grid/局限章的**路线综述** | 同左 | 文献声称 | 是 |
| **X-91** | **MRF 的取舍按项目分写**：D 侧用 Ising 二阶耦合（`ALGORITHM_BASELINE.md:588`），E 侧**禁用** MRF 与显式标签（`11_baseline…md:463-464`）；本篇与 [6] Zhang 2018 是 MRF 路线的完整谱系 | 本篇 §I + 两项目定义 | 论文方法章按项目分写 | 同左 | 文献声称 + 本项目事实 | 是 |
| **X-92** | **浙大 off-grid 谱系补链**：Zhang 2018（2D turbo CS）→ Wei 2022 TWC（off-grid SBL）→ 本篇 3LHS；与韩忠勇组一支（Raviteja/Song/Gehlot/刘飞）并行 | 本篇 §I 参考文献 [2][5][6] | 相关工作章按"两条平行谱系"组织 | 同左 | 文献声称 | 是 |
| **X-93** | **元数据登记**：pp. **629–634**（ISBN 前缀 979 不是页码）；DOI 10.1109/MILCOM58377.2023.10356350；MILCOM 2023 Track 1；作者四人 + IPCAN | 本篇 PDF 页脚逐字核对 | `references.bib` `ding2023turbo` 条目核对 | 同左 | 文献声称 | 是（登记项） |
| **X-94** | **基线分档模板**：OMP / VBI / off-grid SBL / Turbo-CS MRF / Turbo-VBI MRF 五档 | 本篇 Fig. 5 | D 侧 `stcs_baselines.m` 对照表按此分档 | E 侧 `baseline.m` 对照表按此分档 | 文献声称 | 是 |

### 不得声称（随文献增长）

| ID | 内容 | 来源 |
|---|---|---|
| **N-60** | 不得把 MILCOM 的 ISBN 前缀 "979" 当页码（**629–634**） | §0.3、X-93 |
| **N-61** | 不得把本篇 Fig. 5/6 的数值当作我们方案的对照数字（域、波形、簇结构不同；且**读图数字须标注为读图估计**） | §2.4 |
| **N-62** | 不得把 3LHS/MRF 结构当作 E 侧主线的候选实现（`11_baseline…md:463-464` 明令禁止 MRF 与显式标签） | C-39 |
| **N-63** | 不得把"虚拟网格 + 一阶线性化"说成 off-grid 的唯一路线（已读五篇共六条路线） | X-90 |
| **N-64** | 不得把本篇的"簇稀疏（MRF）"与我们的"行级两高斯 + 边缘化"混为一谈（粒度与随机变量族都不同） | C-39 |

---

## 6. 待用户裁决（两项）

1. **X-88 / X-89**：是否把"泄漏核的四处独立互证"与"虚拟网格分辨率失效模式（我们的路线天然避开）"两条写进论文的方法章/off-grid 章（建议写，这是本项目相对文献的**正面差异论据**）。
2. **X-91**：MRF 的取舍在论文里如何措辞——D 侧用、E 侧不用，建议**按项目分写并说明理由**（E 侧理由：显式离散标签与行级结构冲突 ⇒ 改用边缘化数值责任权重）；是否照此执行？

---

## 7. BibTeX 与引用措辞

```bibtex
@inproceedings{ding2023turbo,
  author    = {Yuejin Ding and Ming Lei and Ming-Min Zhao and Min-Jian Zhao},
  title     = {Turbo-{VBI} Based Off-Grid Channel Estimation for {OTFS} Systems
               with 2D-Clustered Sparsity},
  booktitle = {2023 IEEE Military Communications Conference (MILCOM)},
  pages     = {629--634}, year = {2023},
  doi       = {10.1109/MILCOM58377.2023.10356350}
}
```

**正文措辞**

- 中文（泄漏核）：*"分数时延与多普勒在 DD 域引起的扩散响应可写成两轴 sinc 型泄漏核之积 \(w(\kappa,\lambda)=w(\kappa)\tilde w(\lambda)\) [Ding et al., MILCOM 2023, 式 (4)–(6)]；该形式亦见于嵌入式导频方案的护区分析 [Raviteja et al., TVT 2019] 与克拉美罗下界推导中的 Fisher 信息矩阵 [刘飞, 2021]。"*
- 中文（失效模式）：*"采用虚拟网格与一阶线性化的 off-grid 方案存在分辨率门槛：虚拟网格最大分数偏移不足 3 时 NMSE 显著恶化 [Ding et al., Fig. 6]；本文把扩散响应直接计入等效信道，因而不经过该环节。"*
- 英文：*"The DD-domain spreading caused by fractional delay and Doppler admits a separable two-axis sinc kernel, \(w(\kappa,\lambda)=w(\kappa)\tilde w(\lambda)\) [10, Eq. (4)–(6)]."*
