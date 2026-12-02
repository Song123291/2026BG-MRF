# LIT-D-004 · Hobrecht & Hucht（SciPost Physics / arXiv:1803.10155）· 深度精读与落地规划

> **⚠ 身份更正（本轮实测）**：库内 `LIT-D-004_hh2018_phase_transition.pdf` 的实际身份是
> **H. Hobrecht, A. Hucht, "Anisotropic scaling of the two-dimensional Ising model I: the torus"**,
> *SciPost Physics*（Submission），**arXiv:1803.10155v3 [cond-mat.stat-mech], 14 Aug 2019**（PDF 页面标注 August 15, 2019），
> 1 Fakultät für Physik, Universität Duisburg-Essen, Lotharstr. 1, D-47048 Duisburg, Germany。
> **34 页**（SHA `81698effbc00d462cad2edcc94a9d7be45bfe94fb0ba86c8220446813c0f2aa5`，1 989 467 字节）
> ⇒ 登记名"HH 2018 相变"**方向对（Hobrecht–Hucht，2018 年 3 月 arXiv）但过于笼统**，
> 且它**不是**"用 SBL 解读 Ising 相变"的论文 ⇒ 精确化见 X-120。
>
> **本轮阅读范围**：首页/目录/摘要逐字核对 + §3 标度理论的关键式（式 3.19–3.22）+ §4–6 结论段文本 + 34 页渲染。
> 渲染图：`07_抽取文本_辅助/渲染图_LIT-D-004/p0001…p0034.png`
> 抽取文本：`07_抽取文本_辅助/hh2018_pt_layout.txt`
>
> **证据等级**：**文献声称**（本篇的物理结论）＋ **本项目事实**（我们的耦合几何与模型定义）。

---

## 0. 三条硬结论

### 0.1 ★★★ 本篇给出一个**精确已知的临界线**，可以直接对我们的耦合几何下硬结论

§3 标度理论（本轮抽取文本逐字）：

> "Here the **critical point expands to a critical line** as we may rewrite the condition of criticality [80] as
> **`sinh(2K_x) sinh(2K_y) = 1`** (t = z), which again becomes a point by fixing the couplings by a factor …"

⇒ **各向异性耦合下，2D Ising 的临界条件是 `sinh(2K_x)·sinh(2K_y) = 1`**（各向同性时退化为 `K_c = ln(1+√2)/2 = 0.440687`）。

**映射到我们的先验**（`00_research/ALGORITHM_BASELINE.md:588`）：

```
p(s) ∝ exp[ −η Σ_i s_i + Σ_{e∈E_ν} κ_ν s_i s_j + Σ_{e∈E_τ} κ_τ s_i s_j ]
```

⇒ 这**就是**一个二维方格 Ising 模型：两个方向耦合常数 `κ_ν`（多普勒轴）、`κ_τ`（时延轴），外场 `−η`。

> ### ⚠ 关键更正（本轮回源码核对后推翻本节初稿）
> 初稿写的是"**D 侧只沿多普勒轴耦合 ⇒ κ_τ=0 ⇒ 退化为一维链 ⇒ 无相变**"。
> **该前提归错了臂**：`EXP-20261121-NTN-FAIRNESS-AUDIT/report/RESULTS_ZH.md:31` 描述的是
> **PC-SBL 臂**（"a 1-D chain along the DOPPLER axis … THE DELAY AXIS IS **NOT** COUPLED"），
> 而**产出增益的 BG+MRF 臂是二维耦合的**：
> `01_algorithms/bgmrf_package/modified_mrf/mcl_step.m:191` `E = [G.doppler_edges; G.delay_edges]`、
> `:204` `kapE = [bn_used*ones(nd,1); bd_used*ones(nl,1)]`；
> `tud_config.m:18` `C.beta_nu=0.3; C.beta_tau=0.3`；`fa_config.m:140` `beta_box=[0 0.6]`（两轴同框、都在线学习）。

| 我们的配置 | 对应的 Ising 几何 | 由临界线得到的结论 |
|---|---|---|
| **BG+MRF 臂（生产，产出增益的那条）：两轴都耦合**（`mcl_step.m:191,204`；`tud_config.m:18`；`fa_config.m:140`），先验图是**有限开放矩形**（`nt6_grid.m:39-54`：多普勒 (K−1)·Lg 条、时延 K·(Lg−1) 条，两轴端点不相邻） | 二维各向异性 Ising，**有限 + 自由边界** | 临界线是**体性质**⇒ 仍适用 ⇒ 给出**"耦合够不够强"的可算判据**；但**有限开放系统没有真正的相变** ⇒ 只能说**伪临界 / 有限尺寸临界** |
| **PC-SBL 臂：`κ_τ=0`，只沿多普勒轴**（`FAIRNESS-AUDIT/RESULTS_ZH.md:31`） | `K_τ = 0` ⇒ 准一维链 | `sinh(2K_ν)·sinh(0) = 0 ≠ 1` ⇒ **永不到临界线** ⇒ 该臂不存在 Ising 意义上的有序相（这条**只对 PC-SBL 成立**） |
| **E 侧：行级门控 + 边缘化标签，无显式耦合**（`11_baseline…md:463-464`） | `κ_ν = κ_τ = 0` ⇒ 独立自旋（只有外场） | 无耦合 ⇒ 稀疏性完全由外场（超参）决定，与耦合无关 |

⇒ ★★★ **这回答了审稿人最可能问的"为什么你们的耦合能工作"，但论证方向与初稿相反**：
我们的增益**可以**用耦合的**临界行为**解释 —— 实测学到的耦合**就压在临界线上**（§0.4）；
而**不能**用"达到有序相"解释 —— 我们的图**有限且开边界**，**不存在真正的相变**。

### 0.2 ★★ 必须区分"**算子嵌入**"与"**先验边集**"两层：我们的先验图是**开放矩形**，不是环面

本篇的主场景是"环面 + 各向异性 + 可变纵横比"。我们的对应关系**只在算子层面成立**：

| 层 | 我们 | 是否环面 |
|---|---|---|
| **DD 算子 / 嵌入** | `nt6_grid.m:9-10`「THE DOPPLER BIN k MAPS ONTO THE GRID ROW mod(k,N)+1 (THE DOPPLER AXIS IS CIRCULAR)」；`nt6_grid.m:29` `G.hidx = sub2ind([N M], mod(G.k,N)+1, G.l+1)` | **行索引环绕** ⇒ 这一层是周期/环形的 |
| **MRF 先验的边集** | `nt6_grid.m:39-54`：`if k<K` 才连多普勒边、`if l<Lg` 才连时延边 ⇒ **两轴端点都不闭合**；冻结臂同构（`tud_grid.m:10-16`：840 点 = 21×40，多普勒 800 + 时延 819）；边数与度数 {2:4, 3:38, 4:60} 与开放矩形逐项相符 | **否**：是**自由边界的开口矩形**，不是环面 |

⇒ ⇒ 本篇的**环面**结果（反周期、表面张力、有限尺寸标度函数）**不能直接套到我们的先验图**；
**我们自己的图本来就有边界**（两轴都有）。论文里描述网格时**必须分层写**，否则审稿人一看图就会问"你的边界条件呢"（X-125、N-87）。

### 0.3 ★ 边界条件 ⇒ E 侧"逐符号 CP（延迟轴线性）"的统计物理后果，但**不是"首次引入边界"**

本篇摘要与结论的核心结果之一：有限系统分解为 **bulk 贡献 + 特征有限尺寸部分 +（若存在）由至少一个反周期边界带来的表面张力**；§5 专门讲 "Antiperiodicity and surface tension"（印刷 p.25 起）。

⇒ 映射（**更正后**）：
- **D 侧**：先验图两轴**本来就是开放边界**（§0.2）⇒ **边界/表面张力项在 D 侧也存在**。
  （初稿写"DD 网格是环形 ⇒ 无表面张力项"**是错的** —— 它把**算子的行环绕**当成了**先验的边界条件**。）
- **E 侧**：`cp>0` 时延迟轴变线性（`otfs_operator.m:42-51`）⇒ 在 Ising 类比下相当于**破坏按列可分性**；这是 E 侧**额外**的效应，**不是"第一次出现边界"**。
⇒ ⇒ E 侧"cp>0 会破坏结构"仍可引用本篇作统计物理层面的解释，但**表述必须写成"额外/加剧"，不能写成"引入了边界"**（X-122、N-88）。

### 0.4 ★★★ 本篇可被我们**实测**：用已落盘的 (β_nu, β_delay) 直接算临界量（X-124）

**为什么可算**：BP 把逐边耦合**直接当作 Ising 耦合常数**（`v3_mrf_bp.m:71,97,125`：`tanh(kapE)`、`logZ = Σ abar·m + Σ kapE·pair_mean + …`）
⇒ **K_x = β_nu、K_y = β_delay**（无 1/2 因子、无温度因子），与 `exp(K s_i s_j)` 的标准约定同量纲。
**数据**：冻结 MRF 闭环修复轮 `项目迁移/experiments/MRF_CLOSED_LOOP_REPAIR_20261111/results/phase3_trajectories.csv`，
每轮都存了 `the_bn_used` / `the_bd_used` / `the_eta_used`（共 3813 轮）。

**实测结果（2026-12-01 从冻结日志复算，未新增任何调用）**：

| 量 | min | p25 | 中位 | p75 | max |
|---|---|---|---|---|---|
| β_nu | 0.2507 | 0.4496 | **0.4845** | 0.6000 | 0.6000 |
| β_delay | 0.2371 | 0.3926 | **0.4547** | 0.5904 | 0.6000 |
| `crit = sinh(2β_nu)·sinh(2β_delay)` | 0.2572 | 0.9078 | **1.1024** | 2.2262 | 2.2785 |

- 各向同性临界耦合 `K_c = asinh(1)/2 = ln(1+√2)/2 = 0.440687` ⇒ **两轴的中位耦合都高于 K_c**；
- **59.6%** 的轮次 `crit>1`（严格在临界线之上）；**54.8%** 的轮次同时满足 `crit≥1` 且两轴均 ≥ K_c；
- 两轴相等（各向同性）的 581 轮，其 crit 中位 = 2.2785（= 箱上界 0.6 对应的值）⇒ **耦合经常顶到箱上界**。

⇒ ★ 论文可用的一句话：*"我们学到的耦合在约 60% 的迭代中位于二维 Ising 的临界线 `sinh(2K_x)sinh(2K_y)=1` 之上或附近；
由于我们的图是有限且开边界的矩形，不存在真正的相变，我们的增益与**临界（标度无关）相关结构**一致，而非与有序相一致。"*
⇒ ⚠ **口径限定**（三条，缺一不可）：
① 外场 η 中位 0.884（max 2.073）⇒ 先验**不在 h=0 的临界线上**，上述判据只针对**耦合强度**；
② 该数据来自**冻结 MRF 闭环修复轮（TDL-C 840 点）**，**不是** NTN 六臂轮（后者的 (β_nu, β_delay) **未落盘** ⇒ 在 NTN 上复算需一次带 theta 落盘的小轮次，**当前未实测**）；
③ 这是**冻结日志的复算**，不是新实验（**不新增调用额度**）。

---

## 1. 本篇做了什么（一段话）

**二维方格 Ising 模型在方格上的有限系统**（周期与反周期边界条件、**可变纵横比**、**各向异性耦合**）的**配分函数与自由能**的详细计算，并给出相应的**普适自由能有限尺寸标度函数**；文中还**综述了 dimer 映射**（Kasteleyn）以及它的拓扑与各类边界条件之间的相互作用。中心结果：有限系统与标度形式如何分解为 **bulk 贡献 + 特征有限尺寸部分 +（若存在）表面张力**；并把**有限尺寸标度理论推广到各向异性情形**，展示各向异性如何被吸收进合适的标度变量。

**目录（34 页）**：1 Introduction (p.2) · 2 The dimer representation (p.4) · 3 Scaling theory (p.13) · 4 The torus (p.16) · 5 Antiperiodicity and surface tension (p.25) · 6 Conclusion (p.27) · References (p.28)。

**方法要点**：Onsager 的环面精确配分函数作为出发点；dimer（Pfaffian）映射；自由能的有限尺寸修正 ⇒ 临界 Casimir 效应。

---

## 2. 与两项目的逐项对照

| 本篇 | D 侧 | E 侧 | 判定 |
|---|---|---|---|
| 环面（周期 BC） | **算子行索引**环绕（`nt6_grid.m:9-10,29` `mod(k,N)`）；**先验边集两轴开放**（`nt6_grid.m:39-54`；`tud_grid.m:10-16`：840=21×40，800+819 边） | 同左（口径 A） | ★ **本篇的"环面"只对应我们的算子嵌入层；先验图是开放矩形** ⇒ 标度理论可作**体性质**参考，环面/表面张力部分**不可直接搬**（X-125、N-87） |
| 各向异性 `K_x ≠ K_y` | **两轴都耦合**（`mcl_step.m:191,204`；`tud_config.m:18`）⇒ `K_x=β_nu`、`K_y=β_delay` | 无显式耦合 | ★ **判据可算且已实测**：crit 中位 1.1024、**59.6% 的轮次 crit>1**（X-124）⇒ **不是**"一维极限无相变"（X-121、N-86） |
| 纵横比 | M×N = 128×64（NTN）/ 128×256 | M×N | 可用于讨论有限尺寸距离 |
| 边界/表面张力项 | **本就存在**（先验图两轴开放） | cp>0 ⇒ 延迟轴线性 ⇒ **额外加剧** | ★ 给"E 侧 cp>0 **加剧**破坏结构"提供统计物理解释（X-122、N-88） |
| Ising 先验的可解基准 | `ALGORITHM_BASELINE.md:588` 的 `p(s) ∝ exp[−ηΣs + Σκ_ν + Σκ_τ]` | 无显式 Ising | ★ **本篇是该先验的精确可解基准** |

---

## 3. 启发 / 冲突 / 融合

| ID | 内容 |
|---|---|
| **H-67** | 各向异性临界线 `sinh(2K_x)sinh(2K_y)=1` ⇒ **"耦合够不够强"的可引判据**，且**可被我们实测**（§0.4）；同时给出"**一轴耦合 ⇒ 无相变**"的硬结论（**只对 PC-SBL 臂成立**） |
| **H-68** | 有限尺寸标度与临界 Casimir ⇒ 我们**有限开放**网格（Q=340/840）离临界区有多远、有限尺寸效应多大；配合 §0.4 的 crit 实测 ⇒ "**有限系统无真相变**"这句必须写进论文 |
| **H-69** | 边界/表面张力项 ⇒ E 侧 cp>0（线性延迟轴）的统计物理解释；**但边界在 D 侧本已存在**（先验图两轴开放）⇒ 只能写"额外/加剧" |
| **C-28** | 本篇**不是**"用 SBL 解读 Ising 相变"的论文 ⇒ 项目若要那一条，**仍需另行获取**（X-123） |
| **F-39** | **"粗结构决定细结构 + 耦合"这一族现在有四个可引锚点**：LIT-D-003（PC-SBL，耦合**超参层**、**一维链**）· LIT-E-007（LIT-E-007 [6] MRF，耦合**信号层**）· **本篇（各向异性 2D Ising 的精确临界线，且可被我们实测）** · 我们行级门控 ⇒ 相关工作章可写成一节"耦合放在哪一层、代价是什么" |

---

## 4. 落地规划（X-120 … X-125）

| 落点ID | 结论（可写进论文） | 来源 | D 侧落点 | E 侧落点 | 证据等级 | 可否进论文 |
|---|---|---|---|---|---|---|
| **X-120** | **★ 身份精确化**：LIT-D-004 = Hobrecht & Hucht, "Anisotropic scaling of the 2D Ising model I: the torus", SciPost Physics (Submission), arXiv:1803.10155v3, 2019, 34 页；登记名"HH 2018 相变"过于笼统 ⇒ 索引与导航按此题名更正 | PDF 首页/目录逐字核对 | `LITERATURE_INDEX.csv` LIT-D-004 行 + `文献总目录_中文导航.md` 行 | 同左（共享库） | 文献声称 | 是（登记项） |
| **X-121** | **★ 更正后的核心论证（初稿的"一轴耦合"前提已推翻）**：我们的先验 `p(s) ∝ exp[−ηΣs + κ_νΣ_{E_ν} + κ_τΣ_{E_τ}]` 是二维方格 Ising 模型；各向异性临界线为 `sinh(2K_x)sinh(2K_y)=1`；**BG+MRF 臂两轴都耦合**（`mcl_step.m:191,204`；`tud_config.m:18`；`fa_config.m:140`）⇒ 满足临界线**是可能的**；但先验图**有限且开边界** ⇒ **无真正的相变** ⇒ 论文**只能**说"伪临界 / 有限尺寸临界"，**不得**说"达到有序相" | 本篇式 (3.19) + `ALGORITHM_BASELINE.md:588` + `mcl_step.m:191,204` + `tud_config.m:18` + `fa_config.m:140` + `nt6_grid.m:39-54` | **论文方法/相关工作章的论证方向必须改写**（初稿"一轴耦合⇒增益不能来自耦合"**已撤回**）⇒ 改为"耦合强度落在临界线附近 ⇒ 与临界相关结构一致" | 论文相关工作章（E 侧无显式耦合 ⇒ 该论证**不适用于 E 侧**） | 文献声称 + 本项目事实 | 是（**必写**） |
| **X-122** | **边界条件 ⇒ 表面张力项（更正）**：**D 侧先验图两轴本来就是开放边界**（`nt6_grid.m:39-54`；`tud_grid.m:10-16`）⇒ 边界/表面张力项在 D 侧**已存在**；**E 侧 cp>0** 使延迟轴变线性 ⇒ 是**额外/加剧**按列可分性的破坏，**不是"首次引入边界"** ⇒ 为"E 侧 cp>0 破坏结构"提供统计物理层面的解释 | 本篇摘要与 §5（印刷 p.25 起）+ `nt6_grid.m:39-54` | — | `otfs_operator.m:42-51` 与 `ep_matrix_model.m:112-118` 的报错可加此注（措辞按"额外/加剧"） | 文献声称 + 本项目事实 | 是（可选，措辞受限） |
| **X-123** | **缺口登记**：项目真正想要的"**用 SBL 解读 Ising 相变**"那篇（如 Hierarchical, Ben-Yami, Eldar, *Phase transitions for spatial coupling in sparse Bayesian learning*, IEEE TIT 2019）**库里既无原文也无 bib 条目** ⇒ 需另行获取 | 本轮检索（Crossref/arXiv 均未定位到确切条目） | 登记为待获取 | 同左 | 文献声称 | 是（缺口登记） |
| **X-124** | **★★ 临界线可算判据 + 冻结日志实测**：BP 把逐边耦合直接当 Ising 耦合（`v3_mrf_bp.m:71,97,125`）⇒ `K_x=β_nu`、`K_y=β_delay`；**冻结 MRF 闭环修复轮 3813 轮实测**（`MRF_CLOSED_LOOP_REPAIR_20261111/results/phase3_trajectories.csv`）：β_nu 中位 **0.4845**、β_delay 中位 **0.4547**，**均高于各向同性 K_c=0.440687**；`crit=sinh(2β_nu)·sinh(2β_delay)` 中位 **1.1024**，**59.6% 的轮次 crit>1**，54.8% 的轮次同时满足 crit≥1 且两轴均 ≥K_c ⇒ **我们的耦合确实压在临界区**；因图有限且开边界 ⇒ 表述为"**伪临界/有限尺寸临界**" | 本篇式 (3.19) + `v3_mrf_bp.m:71,97,125` + `MRF_CLOSED_LOOP_REPAIR_20261111/results/phase3_trajectories.csv`（本轮复算，2026-12-01） | 论文方法章加一小段"耦合与 Ising 临界线的关系"+ 一张 crit 随轮次的图（数据已在冻结日志里，**无需新增调用**） | 可作对照（E 侧无耦合 ⇒ 无此判据） | 文献声称 + **本项目实测（冻结日志复算）** | 是（**新增可写点**） |
| **X-125** | **★ 两层几何必须分开写**：**算子嵌入**的行索引环绕（`nt6_grid.m:9-10,29` `mod(k,N)`）与**先验边集**两轴开放（`nt6_grid.m:39-54`；`tud_grid.m:10-16`：840 点=21×40，多普勒 800 + 时延 819）**不是同一件事** ⇒ 论文描述网格/边界条件时必须分层写，否则审稿人一定会问边界条件 | 本篇（环面 vs 开放边界的前提差异）+ 本项目源码 | 论文方法章"网格与邻居图"小节 + `ALGORITHM_BASELINE.md` 的图结构处 | E 侧同左（E 侧无显式耦合，但网格描述同样要分层） | 文献声称 + 本项目事实 | 是（**必写**） |

### 不得声称

| ID | 内容 | 来源 |
|---|---|---|
| **N-82** | 不得引用本篇 §2 的 dimer 推导与 §5 的表面张力计算的具体结果而未回原文对应页核对（本轮只逐字核对了 §3 标度式与 §4–6 结论段） | LIT-D-004 §5 阅读边界 |
| **N-83** | 不得把本篇说成"用 SBL 研究 Ising 相变"（它是纯统计物理：dimer 映射 + 有限尺寸标度） | §0 身份更正 |
| **N-84** | 不得声称我们的耦合"达到了 Ising 有序相/发生了相变"（**有限开放系统没有真正的相变**，只能说伪临界/有限尺寸临界） | X-121、X-124 |
| **N-85** | 不得把本篇的结论直接搬到我们的先验图而不说明"我们的图是**有限开放矩形**，本篇主场景是**环面**"（边界条件不同） | X-121、X-125 |
| **N-86** | 不得声称"**我们的耦合是一维链/只沿多普勒轴**"（那是 **PC-SBL 臂**的结构，`FAIRNESS-AUDIT/RESULTS_ZH.md:31`）；**BG+MRF 臂两轴都耦合**（`mcl_step.m:191,204`） | X-121 |
| **N-87** | 不得声称"我们的 DD 网格是环面/周期边界"（`nt6_grid.m:9-10` 的 CIRCULAR 只指**算子行索引** `mod(k,N)`；**先验边集两轴都开放**：`nt6_grid.m:39-54`、`tud_grid.m:10-16`） | X-125 |
| **N-88** | 不得把 E 侧 cp>0 说成"**引入了**边界/表面张力项"（边界在 D 侧本就存在；cp>0 是**额外/加剧**按列可分性的破坏） | X-122 |
| **N-89** | 不得声称"NTN 六臂轮上已实测该临界线判据"（该轮的 (β_nu, β_delay) **未落盘**；实测来自**冻结 MRF 闭环修复轮**） | X-124、§5 |

---

## 5. 阅读边界（明示）

- 本轮**逐字核对**了首页/目录/摘要、§3 的式 (3.19)–(3.22) 及其上下文、§4–§6 的结论段文本；
  §2 的 dimer 推导与 §5 的表面张力计算**未逐式推导**（只读结论段与结构）⇒ 引用其具体计算结果前需回原文对应页。
- 本篇**没有**给出 SBL 视角的相变理论 ⇒ 那个缺口是 X-123，不是本篇能补的。
- **本轮回源码核对的落点**（全部逐行核对过）：
  `mcl_step.m:191,204`（两轴耦合）、`tud_config.m:18`（β 初值）、`fa_config.m:140,161`（β 箱与初值）、
  `v3_mrf_bp.m:71,97,125`（kapE 即 Ising 耦合）、`nt6_grid.m:9-10,29,39-54`（算子环绕 vs 边集开放）、
  `tud_grid.m:10-16`（840 点 = 21×40 开放矩形）、`ALGORITHM_BASELINE.md:588`（Ising 先验式）、
  `EXP-20261121-NTN-FAIRNESS-AUDIT/report/RESULTS_ZH.md:31`（**PC-SBL** 的一维链）。
- **§0.4 的数字是从冻结日志复算的**（`MRF_CLOSED_LOOP_REPAIR_20261111/results/phase3_trajectories.csv`，3813 轮），
  **不是新实验**；NTN 六臂轮的 (β_nu, β_delay) **未落盘** ⇒ NTN 上的同一判据**当前未实测**（N-89）。

---

## 6. BibTeX 与引用措辞

```bibtex
@article{hobrecht2019ising,
  author  = {H. Hobrecht and A. Hucht},
  title   = {Anisotropic scaling of the two-dimensional Ising model {I}:
             the torus},
  journal = {SciPost Physics},
  year    = {2019},
  eprint  = {1803.10155},
  archivePrefix = {arXiv},
  primaryClass  = {cond-mat.stat-mech},
  note    = {v3, 14 Aug 2019；34 页；SciPost Physics Submission}
}
```

**正文措辞**

- 中文（临界线）：*"对于各向异性耦合，2D Ising 模型的临界点退化为临界线 \(\sinh(2K_x)\sinh(2K_y)=1\) [Hobrecht & Hucht, SciPost Phys., arXiv:1803.10155, 式 (3.19)]。"*
- 中文（我们的情形）：*"我们的等效 Ising 先验 \(\propto\exp[-\eta\sum_i s_i+\sum_{E_\nu}\kappa_\nu s_is_j+\sum_{E_\tau}\kappa_\tau s_is_j]\) 是二维方格模型，在**多普勒轴与时延轴上都有耦合**；耦合常数即学到的 `\beta_\nu`、`\beta_\tau`。由该临界线可得一个可算判据：`\sinh(2\beta_\nu)\sinh(2\beta_\tau)` 与 1 的关系刻画耦合是否处在临界区。我们实测（冻结日志 3813 轮）两轴耦合的中位数为 0.484/0.455，均高于各向同性临界值 `K_c=\ln(1+\sqrt2)/2=0.4407`，且约 60% 的迭代满足 crit>1 `\sinh(2\beta_\nu)\sinh(2\beta_\tau)\ge1`。由于我们的邻居图是**有限且开边界的矩形**（840 点、21×40、两轴端点不相邻），系统中不存在真正的相变，因此我们的增益与**临界（标度无关）相关结构**一致，而非与有序相一致。"*
- 英文：*"For anisotropic couplings the critical point of the two-dimensional Ising model expands into the critical line \(\sinh(2K_x)\sinh(2K_y)=1\) [Hobrecht & Hucht, arXiv:1803.10155, Eq. (3.19)]. Our prior is coupled along both the Doppler and the delay axis, with coupling constants equal to the learned \(\beta_\nu,\beta_\tau\), so that \(\sinh(2\beta_\nu)\sinh(2\beta_\tau)\) provides a computable criterion for whether the coupling sits in the critical regime. Because our neighbour graph is a finite open rectangle (840 cells, 21x40, open on both axes), no true phase transition exists; the observed gain is therefore consistent with critical (scale-free) correlation structure rather than with an ordered phase."*
- ⚠ **禁止使用的措辞**（初稿版本，已撤回）："实现中耦合只沿多普勒轴，因而退化为一维链，无法满足上述临界条件"（归错了臂，见 N-86）；"我们的 DD 网格是环面"（先验图不是环面，见 N-87）。
