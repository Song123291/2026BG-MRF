# LIT-E-026 · Shen et al. 2025（IEEE JSAC）· 深度精读与落地规划

> **文献标识（引用即用）**：B. Shen, Y. Wu, S. Gong, H. Liu, B. Ottersten, W. Zhang,
> "**Massive MIMO-OTFS-Based Random Access for Cooperative LEO Satellite Constellations**",
> *IEEE Journal on Selected Areas in Communications*, vol. 43, no. 1, pp. **90–106**, Jan. 2025.
> **DOI: 10.1109/JSAC.2024.3460064**（Crossref 核对，2026-12-01）。
>
> **本地原文**：`SHARED_LITERATURE/01_论文原文/LIT-E-026_shen2025_random_access_cooperative_leo_jsac.pdf`
> （SHA-256 `2497d9b5…`，12 069 403 字节，**17 页**，IEEE 正式排印版，页眉 `VOL. 43, NO. 1, JANUARY 2025`）。
> **页码口径**：**PDF 页 = 印刷页 − 89**（印刷 90 = PDF p1 … 106 = PDF p17）。
> **用户批注版**：`01_论文原文/用户批注版/LIT-E-026_annotated_…pdf`（**84 条**批注，作者「人心难测」）
> ⇒ 批注已逐条提取并落进本文件 §5，是**首要阅读依据**。
> **抽取文本**：`<TMP>\e026_layout.txt`；**渲染图**：`<TMP>\e026/e026_p1…p17.png`。
>
> **本篇在项目里的位置**：**在"结构化耦合先验 + 消息传递 + 在线学超参"这条线上，离我们最近的一篇**；
> 其算法名就叫 **MRF-BGM-AMP** ⇒ **存在名字撞车**（我们的项目叫 BG+MRF）⇒ 本篇的首要目的就是**分清"同名"与"同路"**。
>
> **证据等级**：**文献声称**（本篇的模型/先验/算法）＋ **本项目事实**（我们的先验维度、推断近似与架构）。

---

## 0. 三条硬结论

### 0.1 ★★★ 他们的 MRF 是**角度维邻域**上的 Ising 耦合 ⇒ **与我们的耦合维度不同** ⇒ 不是同一条路线，但**名字撞车必须登记**

印刷 95（PDF p6）逐字：

> "Furthermore, we adopt the **Markov random field (MRF) prior to exploit 2D block sparsity** of the channel,
> and then its support can be modeled by the classic **Ising model** as"

式 (21)：

```
p(s_i^{u,s_a}) ∝ ( ∏_{j=0}^{N_zN_y−1} ∏_{j'∈𝒟_j} Γ(s_{i,j}^{u,s_a}, s_{i,j'}^{u,s_a}) )^{1/2} × ∏_{j=0}^{N_zN_y−1} Ψ(s_{i,j}^{u,s_a})
其中 Γ(s,s') = exp(β_{i,j}^{u,s_a}·s·s'),  Ψ(s) = exp(−γ s_{i,j}^{u,s_a})
```

原文自释（逐字）："**a larger β implies a larger size of each block of nonzeros, and a larger γ encourages a sparser C_sa**"

⇒ ⇒ **耦合发生在角度网格的邻居集合 𝒟_j 上（j = 0…N_zN_y−1，即方位×俯仰的角域网格）**
⇒ ⇒ 而我们的耦合在 **DD 域的多普勒轴/时延轴**（`ALGORITHM_BASELINE.md:588` 的 `Σ_{e∈E_ν} κ_ν s_i s_j + Σ_{e∈E_τ} κ_τ s_i s_j`）
⇒ ⇒ ★★ **⇒ 结论：他们用"耦合"去抓**角度维**的块稀疏，我们用"耦合"去抓**DD 域**的结构 ⇒ 维度不同 ⇒ 不是同一条路线**
⇒ ⇒ ⇒ 但**算法名撞车**（他们 **MRF-BGM-AMP** vs 我们 **BG+MRF**）⇒ ⇒ **论文里凡出现 "MRF" 一词必须写明耦合维度**，否则会被读成同一件事（X-168、N-136、N-137、N-140）。

### 0.2 ★★ 两处**推断近似**与**导频降开销机制**都与我们不同 —— 这三条差异才是可写的定位

| 维度 | 本篇 | 我们 | 定位含义 |
|---|---|---|---|
| **推断近似** | 「Since exact BP rule is difficult to implement … we resort to **EP**」（印刷 97）＋ **CLT** 把后验均值近似成 MAP ＋ 式 (42) 高斯投影 | **BP + 高斯近似**（因子图 F1–F9，LIT-E-013） | 我们做的是**精确 BP 的高斯近似**，他们做的是**EP 的指数族投影 + CLT** ⇒ 两者的近似误差来源不同（X-170、N-139） |
| **导频开销** | **基展开降维**：BEM 把未知参数从 **MN(L+1) 降到 (Q+1)(L+1)**；R=2 提多普勒量化精度、Q ≥ 2⌈RNν̄_max⌉ | **嵌入式 + 重叠**（LIT-E-022 的块循环 `Z_{c,W}`） | **两种不同的降开销机制**，可写对照表（X-169） |
| **细化所在域** | 式 (40) 在**时-角域**做联合细化（CE 与检测同时精化） | DD 域 | 我们的算子口径与他们的角度展开口径正交（X-170 附条） |
| **耦合/稀疏维度** | **角度维**（二维角域块稀疏 + Ising-MRF 邻域耦合） | **DD 域**（时延行 × 多普勒） | 见 §0.1（X-168、X-171） |

### 0.3 ★★ 我们最核心的 DD 算子，在本篇**又得到一次印证**（两篇独立文献）

印刷 93（PDF p4）**Proposition 1** 的系数仍是**相位补偿的周期卷积**：

```
α_{l,l'}[k,k',q'] = (1/N)·(1 − e^{j2π(k'−(k−q'/R))}) / (1 − e^{j2π(k'−(k−q'/R))/NR})      （l' ≤ l 时）
```

⇒ ⇒ 与 LIT-E-022 的式 (23)/(24)（`Z_c` 二维周期卷积矩阵）**同族** ⇒ ⇒ **我们的 DD 算子（平移 + 源格相位）现在有两篇独立出处**（E-022 + E-026）★★
⇒ ⇒ ⚠ 同时本篇式 (7)(8) 给出 `X^TF_u = F_M X^DD_u F_N^H`（**ISFFT：DD↔TF 由二维 DFT**）⇒ ⇒ **这是对我们"DD 算子不可被二维 DFT 对角化"那条结论的必要限定**：**数据帧本身是 DFT 变换来的，但观测算子不是** ⇒ ⇒ **论文里必须把这两件事分开说**（N-138、★ 见 X-170）。

---

## 1. 本篇做了什么（一段话）

面向**协作多卫星增强的随机接入**（地-星链路 TSL + OTFS + 大规模阵列，为 IoT 覆盖），把**设备识别、信道估计、符号检测**做成一体：
用**广义复指数基展开模型（GCE-BEM）**参数化 TSL ⇒ 未知参数从 MN(L+1) 降到 (Q+1)(L+1)（降导频开销）；
利用 TSL 在**角度域的二维块稀疏性**，先验取 **BEM 系数的 K 分量 BGM 混合**（式 20）＋ **支撑向量上的 Ising 型 MRF**（式 21，耦合 β、外场 γ）；
推断用 **GAMP**（消用户间干扰）+ **MRF 消息**（式 23–25）⇒ **MRF-BGM-AMP**（Algorithm 1），并用 **EM** 学超参（式 32–36）；
协作分**集中式**（边缘卫星把接收信号回传中心）与**分布式**（利用星座内已传数据符号做 AEP）；精化阶段按 **IC（干扰消除）→ CER（信道估计精化）→ SDR（符号检测精化）** 三模块推进（印刷 97，Fig. 3 + Table I 因子节点表）。

---

## 2. 与两项目的逐项对照

| 本篇 | D 侧 | E 侧 | 判定 |
|---|---|---|---|
| 式 (21) Ising-MRF（**角度维**邻居耦合，β/γ） | 我们的 Ising 耦合在 **DD 域**（E_ν/E_τ） | 同左 | ★★★ **同名不同维 ⇒ 必须写清**（X-168、N-137） |
| 式 (20) BGM 混合（BGM = Bernoulli + K 分量高斯） | 我们的 B-GM 两分量 + 行级门控 | 同左 | ★ **同族先验**（N-136） |
| 「resort to **EP**」+ **CLT** + 式 (42) 高斯投影 | 我们的 **BP + 高斯近似** | 同左 | ★ **近似口径不同**（X-170、N-139） |
| GCE-BEM 降维（MN(L+1) → (Q+1)(L+1)） | 我们的嵌入式 + 重叠（E-022） | 同左 | ★ **降开销机制不同**（X-169） |
| 式 (40) 在**时-角域**联合细化 | 我们在 DD 域 | 同左 | ★ 域不同（X-170） |
| 式 (7)(8) **ISFFT**（DD↔TF 用 DFT） | 我们的算子口径 | 同左 | ★ **对我们"算子不可对角化"是必要限定**（N-138） |
| 集中式 / 分布式协作 | 我们的 D/E 双架构 | 同左 | ★ 架构对照（X-172） |
| 设备识别靠**共享估计信道能量** | 我们的活跃/活动率用后验 | 同左 | ★ 判据不同（X-172） |

---

## 3. 启发 / 冲突 / 融合

| ID | 内容 |
|---|---|
| **H-92** | **"MRF" 一词在我们的论文里必须自带维度限定**（DD 域耦合 vs 角度域耦合）⇒ 否则与 MRF-BGM-AMP 撞名 |
| **H-93** | **耦合放在哪一层**这个问题现在有了两个可引的**正交**答案：E-016（耦合在先验**超参层**）、E-026（耦合在**支撑的角度维邻域**）⇒ 我们的是**DD 域结构耦合** ⇒ 三者可写成一张"耦合放在哪一层"的对照表 |
| **C-42** | 本篇是**协作 LEO + 随机接入 + 角度域块稀疏 + EP**的组合 ⇒ 与我们「DD 域 + 行级耦合 + BP」**方法不同、耦合维度不同** ⇒ 属邻近工作而非同路线 |
| **F-49** | **"学先验 + 消息传递 + 混合先验"这一族现有五个可引锚点**：Vila & Schniter 2013（EM-GM-AMP）· Ray & Szabó 2022（顺序依赖）· Luo 2021（UAMP-SBL）· Gehlot 2026（GMM-SBL + BCRLB）· **Shen 2025（本篇：MRF-BGM-AMP，角度维耦合 + EP）** ⇒ 相关工作章可写成"**先验放在哪一层、用什么推断近似、有无一致性保证**"三问 |

---

## 4. 落地规划（X-168 … X-172）

| 落点ID | 结论（可写进论文） | 来源 | D 侧落点 | E 侧落点 | 证据等级 | 可否进论文 |
|---|---|---|---|---|---|---|
| **X-168** | **★ 撞名但不同路（定位的硬要求）**：已有工作把**支撑向量上的 Ising 型 MRF 先验**用于消息传递（式 21：耦合系数 β、外场 γ，**耦合在角度网格的邻居上**），其算法名为 **MRF-BGM-AMP**；我们的耦合在 **DD 域**（多普勒轴/时延轴）⇒ **同名、维度不同** ⇒ 论文凡用 "MRF" 一词必须写明耦合维度，并明确"我们的耦合不是角度维耦合" | 本篇印刷 95 式 (21) 及其文字；LIT-E-016（EM-GM-AMP） | 论文**相关工作章 + 方法章（先验定义处）**：先写"耦合维度"再写公式 | E 侧同左 | 文献声称 + 本项目事实 | 是（**必写**） |
| **X-169** | **★ 导频降开销的两种机制可写成对照**：其 **GCE-BEM 基展开**把未知参数从 **MN(L+1) 降到 (Q+1)(L+1)**（R=2 提多普勒量化精度、Q ≥ 2⌈RNν̄_max⌉，过大则分量间干扰上升）；我们靠**嵌入式 + 块循环拼接 + 重叠导频**（LIT-E-022）⇒ ⇒ **不是同一机制**，可并列比较 | 本篇印刷 93（式 5 与其后的开销段）+ 印刷 95 | 论文**观测层/导频设计** | E 侧观测设计 | 文献声称 | 是（**对照项**） |
| **X-170** | **★ 推断近似与细化域的差异（可写的"我们不同在哪"）**：他们明说「exact BP rule is difficult to implement ⇒ resort to **EP**」，并用 **CLT** 把后验均值近似为 MAP、式 (42) 做高斯投影；联合细化在**时-角域**（式 40）；而我们做**精确 BP + 高斯近似**、在 **DD 域** ⇒ ⇒ 两者近似的**误差来源不同**，不可混引 | 本篇印刷 97（EP/CLT/式 42/式 40） | 论文**方法章（推断层）** + 局限讨论 | E 侧方法章 | 文献声称 + 本项目事实 | 是 |
| **X-171** | **★ 角度维的"二维块稀疏"给出了第三维的精确形态，可作我们结构的延伸论证**：式 (5) 的系数只在 `a_z ≈ N_zΘ^z/2` 且 `a_y ≈ N_yΘ^y/2` 处占优 ⇒ **以路径角度为心的二维（方位×俯仰）块**；配合 LIT-E-022 的"角度维突发稀疏" ⇒ ⇒ **时延维（稀疏）+ 多普勒维（块）+ 角度维（突发/块）三维图景完整** ⇒ 我们只取前两维 ⇒ 这正是"**我们的先验是三维结构的角度维退化版**"的延伸说法 | 本篇印刷 93 式 (5) + LIT-E-022 印刷 4205 | 论文**相关工作/引言**（结构图景） | E 侧同左 | 文献声称 | 是（**论证**） |
| **X-172** | **协作与识别两条对照项**：协作分**集中式**（边缘卫星回传接收信号，中心计算）与**分布式**（利用星座内已传数据符号做 AEP）；**设备识别靠共享"估计信道能量"** ⇒ 与我们用后验活动率的判据不同；我们的 D/E 双架构与他们的两种协作模式可并列 | 本篇印刷 90–96（§I/§III） | 论文**相关工作/系统对照** | E 侧架构对照 | 文献声称 | 是（可选） |

### 不得声称

| ID | 内容 | 来源 |
|---|---|---|
| **N-136** | 不得声称我们首创「**MRF/结构先验 + 消息传递 + 混合先验 + 在线学超参**」这一族（Vila & Schniter 2013、Shen 2025、Gehlot 2026 已在先） | X-168、F-49 |
| **N-137** | 不得把本篇的 **MRF Module / Ising-MRF 先验**说成与我们的先验是同一个（**耦合维度不同**：他们在**角度维邻居**上，我们在 **DD 域**） | X-168、§0.1 |
| **N-138** | 不得因为式 (7)(8) 的 **ISFFT（DD↔TF 用二维 DFT）**就说我们的**观测算子**可被二维 DFT 对角化（**数据帧是 DFT 变换来的，算子不是**） | X-170、§0.3 |
| **N-139** | 不得把本篇基于 **EP + CLT** 的结论套到我们的 **BP + 高斯近似**（近似族与误差来源都不同） | X-170 |
| **N-140** | 不得在论文里不加限定地使用 "MRF" 指代我们的先验（**同名不同义** ⇒ 必须写明耦合维度） | X-168、H-92 |

---

## 5. 用户批注要点（★ 显式登记：批注是本篇的首要阅读依据）

来源：`01_论文原文/用户批注版/LIT-E-026_annotated_…pdf`（作者「人心难测」，**84 条**）。

| 批注位置 | 批注（用户） | 对应原文 | 落到哪一条 |
|---|---|---|---|
| p1 FreeText | **「地-星链路」** | TSL（terrestrial-satellite link）建模与基展开参数化 | §1、X-169 |
| p1 Highlight | 「…expansion model to parameterize TSLs, thereby reducing the [pilot overhead]」 | GCE-BEM 降维 | **X-169** |
| p1 Highlight | 「the angular domain, a **message passing** algorithm is designed for initial channel estimation」 | GAMP + MRF 消息 | X-170 |
| p1 Highlight | 「mode, **edge satellites share channel information** and exchange…」 | 集中式协作 | X-172 |
| p2 Highlight | 「**random field aided message passing algorithm with EM**」 | MRF-BGM-AMP + EM 学超参 | **X-168、N-136** |
| p2 Highlight | 「…conducts the **device identification** by sharing the estimated **channel energy**」 | 设备识别判据 | X-172 |
| p2 Highlight | 「…information regarding **transmitted data symbols** within the constellation, leading to the **distributed AEP** method」 | 分布式 AEP | X-172 |
| p3 FreeText | **「均匀平面阵列」** | UPA（方位×俯仰 ⇒ 角度二维网格） | X-171 |
| p3 Highlight | 「(DFT) is applied for transforming the channel from space[ to angle domain]」 | **ISFFT / 角域变换** | **N-138、X-170** |
| p3 Highlight | 「θ_{i,u,s_a} = θ_{u,s_a} and ψ_{i,u,s_a} = ψ_{u,s_a}」 | 各卫星共享角度参数 | X-171 |
| p4 FreeText | **「二维角度域块稀疏结构」** | 式 (5)：系数只在 a_z≈N_zΘ^z/2、a_y≈N_yΘ^y/2 占优 | **X-171** |
| p7 FreeText | **「多卫星联合用户活跃检测」** | 协作下的活跃/设备识别 | X-172 |
| p7 FreeText | **「EM 学习混合分布参数」** | 式 (32)–(36)：EM 更新 {σ, κ, ζ, …} | **X-168、N-136** |
| p7 FreeText | **「集中式协作模式」** | 边缘卫星回传 + 中心计算 | X-172 |
| p8 FreeText | **「IC 干扰消除模块」** | IC module（抑制用户间与分量间干扰） | X-170 |
| p8 FreeText | **「CER 信道估计精细化」** | CER module（用 IC 软信息精化 CE） | X-170 |
| p8 FreeText | **「SNR 数据检测精细化」** | SDR module（符号检测精化） | X-170 |
| p10 FreeText | 「分布式协作模式」 | 分布式 AEP | X-172 |

---

## 6. 阅读边界（明示）

- 本轮**逐页渲染核对**了 PDF p1–p2（问题与贡献）、p3–p4（系统模型、角度域块稀疏式 5、ISFFT 式 7–8、护区与 CP、Proposition 1 的 α 系数）、
  **p6（式 20–30：BGM 先验 + Ising-MRF 先验 + MRF 消息）**、p7（Algorithm 1：AMP 模块 + MRF 模块 + EM）、
  p8（式 39–42、Table I 因子节点、Fig. 3 的 IC/CER/SDR 三模块）；**未逐式推导**：附录 A/B 的消息推导、§V 的数值实验、分布式模式的完整算法。
- 抽取文本**丢希腊字母与部分上下标** ⇒ **公式一律以渲染页为准**；批注与正文冲突时**以正文为准**。
- 本篇的**数值结果与复杂度未逐图复核**（Fig. 4–9 未读）。

---

## 7. BibTeX 与引用措辞

```bibtex
@article{shen2025mimootfsra,
  author  = {Boxiao Shen and Yongpeng Wu and Shiqi Gong and Heng Liu and
             Bjorn Ottersten and Wenjun Zhang},
  title   = {Massive {MIMO}-{OTFS}-Based Random Access for Cooperative {LEO}
             Satellite Constellations},
  journal = {IEEE Journal on Selected Areas in Communications},
  volume  = {43}, number = {1}, pages = {90--106}, year = {2025}, month = jan,
  doi     = {10.1109/JSAC.2024.3460064},
  note    = {本库权威副本: 01_论文原文/LIT-E-026_shen2025_random_access_cooperative_leo_jsac.pdf；
             另有用户批注版 01_论文原文/用户批注版/LIT-E-026_annotated_*.pdf（84 条批注）。
             深读规划: 08_逐篇深读与落地规划/LIT-E-026_Shen2025_深度精读与落地规划.md}
}
```

**正文措辞**

- 中文（定位）：*"已有工作将支撑向量上的 Ising 型马尔可夫随机场先验嵌入消息传递框架，以刻画角度域的二维块稀疏 [Shen et al., IEEE JSAC, 2025, 式 (21)]；我们的耦合则作用在时延–多普勒平面的邻接格上，维度与对象均不同。"*
- 中文（推断近似）：*"该文因精确 BP 难以实现而改用期望传播并借中心极限定理做近似 [Shen et al., 2025]；我们保留精确 BP 的高斯近似，两者的近似误差来源不同。"*
- 英文：*"Prior work has embedded an Ising-type Markov random field prior on the support into message passing to capture two-dimensional block sparsity in the angular domain [Shen et al., IEEE JSAC, 2025, Eq. (21)]; our coupling instead acts on neighbouring cells of the delay-Doppler plane, a different dimension and a different object."*
