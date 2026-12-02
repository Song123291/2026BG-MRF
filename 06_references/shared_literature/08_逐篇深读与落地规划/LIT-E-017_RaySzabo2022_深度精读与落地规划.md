# LIT-E-017 · Ray & Szabó（arXiv:1904.07150v3 / JASA 2022）· 深度精读与落地规划

> **文献标识（引用即用）**：K. Ray, B. Szabó,
> "**Variational Bayes for High-Dimensional Linear Regression With Sparse Priors**",
> *Journal of the American Statistical Association*, vol. 117, no. 539, pp. 1270–1281, 2022
> （在线发表 2021-01-14）。**DOI: 10.1080/01621459.2020.1847121**（Crossref 核对，2026-12-01）。
> **本库所查为作者预印本 arXiv:1904.07150v3 [stat.ME]，2020-11-19，42 页**（与 JASA 版同名，页码体系不同 ⇒ 引用式号须注明版本）。
>
> **本地原文**：`SHARED_LITERATURE/01_论文原文/LIT-E-017_ray2020_sparse_vb.pdf`
> （SHA-256 `d88fd3d99e97d9acf7a1f83b631d8663e597356e22aba9c77e66c8583a901c50`，1 221 500 字节，**42 页**）。
> **抽取文本**（仅检索入口）：`<TMP>\e017_layout.txt`；**渲染图**：`<TMP>\e017/e017_p1…p42.png`。
> ⚠ 本篇 pdftotext **丢希腊字母与部分上下标** ⇒ 公式一律回渲染页读。
>
> **本篇在项目里的位置**：**E 侧方案31「严格 MF 支撑塌缩文献诊断」五篇来源的最后一篇**
> （`<PRIOR_ROOT>\04_experiments\plans\31_physical_bgm_collapse_literature_diagnosis.md`；方案31 §1 记「§4.2 p12、Algorithm 1 p13、§5 p14、Table 1 p15（均 PDF 页）」）。
> ⇒ **读完本篇，方案31 的五篇来源全部完成**（Vila=E-016 ✓、Luo=E-018 ✓、Song=E-003 ✓、Raviteja EP=E-006 ✓、Ray=E-017 ✓）。
>
> **证据等级**：**文献声称**（本篇的定理/算法/数值）＋ **本项目事实**（我们的更新顺序实现、停止准则与既往漂移诊断）。

---

## 0. 三条硬结论

### 0.1 ★★★ 本篇给出了一个**与我们既往"漂移/停滞"诊断高度吻合的机制**：坐标式 VB 的**更新顺序**会决定落在哪个局部极小 ⇒ 并给出**可低成本试的修法**

§4.2（PDF p12，本轮逐字）：

> "The VB objective function is generally **non-convex** and so CAVI can be sensitive to **initialization** [5].
> It turns out the algorithm is also **highly sensitive to the order of the component-wise updates**. In fact,
> **naively updating the coordinates in lexicographic order i = 1,…,p is typically suboptimal in our setting.**
> We demonstrate in the next section on various simulated data sets that, unless the significant non-zero
> coefficients are located at the beginning of the signal, the procedure typically **converges to a poor local
> minimum and gives misleading, inconsistent answers.**"

机制（p12）：

> "when CAVI begins by updating indices whose signal coefficients are small or zero in the target VB posterior,
> it may **incorrectly assign signal strength to such indices** to better fit the data … Consequently, the
> estimates of the significant non-zero signal components may be **overly small** since part of the signal
> strength has already been falsely assigned … **This can trap the algorithm near a poor local minimum from
> which it cannot escape.**"

修法（**prioritized update scheme**）：

> "In a first preprocessing step, we compute an initial estimator **μ̂⁽⁰⁾** of the mean vector μ of the variational
> class. We then place the coefficients in **decreasing order with respect to the absolute value of their estimate**
> and update the parameters coordinate-wise in the corresponding order … the algorithm is given in Algorithm 1,
> where the function **order(|μ|)** returns the indices of |μ| in descending order."

⇒ ⇒★ **对我们的直接意义（⚠ 按实测口径收紧）**：本轮**回源码核对**了我们的实现——`modified_mrf/mcl_step.m` 的阶段是
**UAMP 扫描 → 后验 BP → E 步 → v 更新（EM 块）→ M 步（学习）→ 状态更新**，
而 `v3_mrf_bp.m`（166 行、仅 1 个 for、无 parfor）**完全向量化 ⇒ 坐标并行更新**，
`v3_mrf_mstep.m` 唯一的顺序循环是 `for i=1:numel(sg)`（**线搜索步长网格**，不是坐标）
⇒ ⇒ **文献那个「坐标字典序 ⇒ 劣局部极小」的机制对我们不直接适用**；
**可迁移的是「非凸目标下更新调度是隐藏自由度」这层含义**，而我们的自由度在**阶段顺序**与 **M 步的步长网格/接受判据**上
⇒ ⇒ 与库内既有诊断的对应关系也更精确了：我们的"漂移 = 周期为 4 轮的闭合轨道""**停滞真因是线搜索步长**"
正落在**步长网格**这一层 ⇒ ⇒ **下一步该做的是"阶段顺序置换 + 步长网格"这两个自由度的对照，而不是照搬坐标降序**（X-144、X-145、N-115）。

### 0.2 ★★ 定量锚点 + **可直接搬到我们 DD 域的四场景对照设计**

§5.1（PDF p14）：n=100、p=200、s=20、非零系数取值 θ_i=10、X_ij ~ N(0,1)、ζ=1 已知、
**四种"非零分量的位置"场景**：在信号**开头 / 中间 / 末尾 / 均匀随机**；每种 200 次重复；
报 ℓ₂ 距离、FDR、TPR（系数入选判据 γ_i > 0.5）、运行时间；初始化统一用**岭估计**。
另："**the runtime is comparable for the three updating orders**"。

**Table 1（PDF p15，本轮读图逐格核对；★ 注意列序以图注为准：图注为 (i) beginning; (ii) middle; (iii) end; (iv) uniformly random）**：

| 指标 | 方法 | (i) 开头 | (ii) 中间 | (iii) 末尾 | (iv) 随机 |
|---|---|---|---|---|---|
| **ℓ₂ 误差** | **prioritized** | 1.03 ± 3.39 | **1.18 ± 3.86** | **1.06 ± 3.48** | **0.61 ± 1.65** |
| | lexicographic | **0.71 ± 2.14** | **26.61 ± 15.04** | **45.72 ± 5.45** | **37.91 ± 5.63** |
| | randomized | 27.81 ± 13.30 | 27.26 ± 13.78 | 25.14 ± 14.70 | 35.08 ± 8.28 |
| **FDR** | **prioritized** | 0.02 ± 0.12 | **0.02 ± 0.13** | **0.02 ± 0.12** | **0.05 ± 0.18** |
| | lexicographic | 0.01 ± 0.08 | 0.63 ± 0.35 | 0.87 ± 0.03 | 0.54 ± 0.38 |
| | randomized | 0.68 ± 0.31 | 0.66 ± 0.32 | 0.62 ± 0.35 | 0.69 ± 0.30 |
| **TPR** | **prioritized** | **1.00 ± 0.00** | **1.00 ± 0.01** | **1.00 ± 0.01** | **1.00 ± 0.01** |
| | lexicographic | 1.00 ± 0.00 | 0.93 ± 0.06 | **0.75 ± 0.11** | 0.95 ± 0.05 |
| | randomized | 0.93 ± 0.07 | 0.92 ± 0.06 | 0.93 ± 0.07 | 0.91 ± 0.07 |
| 运行时间 (s) | prioritized / lexicographic / randomized | 0.28 / 0.22 / 0.24 | 0.24 / 0.21 / 0.22 | 0.26 / 0.21 / 0.23 | 0.24 / 0.23 / 0.25 |

⇒ ⇒★ **定量结论**：非零分量**不在开头**时，字典序更新的 ℓ₂ 误差是优先序的 **23–43 倍**、FDR 高 10–40 倍、TPR 掉到 0.75；
而**运行时间相当** ⇒ ⇒ **改序几乎不要钱**。
⇒ ⇒⇒ **我们 DD 域的对应实验极便宜**：把强径/大系数放到 DD 网格的**前 / 中 / 后 / 随机**四处，
用我们现有的三种更新顺序（当前顺序 / 按预估计幅度降序 / 随机）各跑一遍，看 NMSE/活动率召回是否复现同型差异。

### 0.3 ★★ 两个可直接抄走的实现细节：收敛判据用「二元熵变化」、预估计必须**非稀疏化**

- **停止准则**（p12）："we terminate the procedure once the coordinate-wise maximal change in **binary entropy of the
  posterior inclusion probabilities** falls below a prescribed small threshold ε (e.g., ε = 10⁻³), i.e., stop when
  **Δ_H := max_{i=1,…,p} |H(γ_i) − H(γ'_i)| ≤ ε**, where H(p) = −p log p − (1−p) log(1−p)"（数值实验取 Δ_H = 10⁻⁵）。
  ⇒ ⇒ **我们的停止准则（残差门/概率变化/学习门）与"后验包含概率的二元熵变化"是不同口径** ⇒ 值得做一次口径对照（X-146）。
- **预估计的选择**（p14）："we take the **ridge regression estimator μ̂⁽⁰⁾ = (XᵀX + I)^{-1}XᵀY** as initialization.
  Given the sparsity framework, it may be tempting to take the LASSO as initialization, however **this is not
  recommended**. The LASSO shrinks some coordinates to exactly zero and so is not suitable for μ, which represents
  the estimated coefficients **given** that they are included in the model."
  ⇒ ⇒★ **若我们采用优先排序，预估计必须非稀疏化**（LASSO/硬阈值会把格子压到恰为 0 ⇒ 破坏排序）⇒ ⇒ 这直接决定我们该用
  岭型/软阈值的初值，而不是 OMP/LASSO 的支撑集（X-147）。

---

## 1. 本篇做了什么（一段话）

研究**高维线性回归的 spike-and-slab 贝叶斯模型选择先验**下的**均值场（mean-field）VB 近似**：
把每个坐标的"是否入模"（γ_i）与"入模时的系数"（μ_i, σ_i）分开变分，坐标式（CAVI）更新；
在**设计矩阵满足 compatibility 条件**时给出 VB 后验到稀疏真值的 **oracle 不等式 / 收缩率**（§3）；
并指出坐标式 VB 的**更新顺序**是隐藏自由度：字典序常停在劣局部极小 ⇒ 提出**按预估计幅度降序的 prioritized update**
并给出对照数值（Table 1）与一个公开实现（R 包）。

---

## 2. 与两项目的逐项对照

| 本篇 | D 侧 | E 侧 | 判定 |
|---|---|---|---|
| §4.2 更新顺序敏感性 + prioritized 修法 | 我们的 MRF/BG 臂坐标式分阶段在线更新；既往"漂移=周期 4 轮闭合轨道""停滞=线搜索步长" | 同左 | ★★ **同一现象的文献级命名 + 现成修法**；先查我们的更新顺序（X-144） |
| §5.1 四场景（开头/中间/末尾/随机）+ Table 1 | 我们可在 DD 域做同型对照（强径放在网格前/中/后/随机） | 同左 | ★ **低成本高信息量实验设计** + 定量锚点（X-145） |
| Δ_H 二元熵停止准则 | 我们的残差门/学习门 | 同左 | ★ 口径对照项（X-146） |
| 岭估计作预估计（不用 LASSO） | 我们的初始化（多种） | 同左 | ★ 若采纳优先序则必须非稀疏化（X-147） |
| compatibility 条件（φ̄/φ̃，p7 Def.2/3） | 我们的 DD 算子（密集 + 嵌入式导频保护区） | 同左 | ★ **算子体检指标**；且我们的定理前提不满足（N-109） |

---

## 3. 启发 / 冲突 / 融合

| ID | 内容 |
|---|---|
| **H-79** | **更新顺序是超参之外的隐藏自由度**：VB 目标非凸 ⇒ 顺序决定局部极小 ⇒ "我们学到的参数对不对"要连"我们按什么序学的"一起回答 |
| **H-80** | 收敛判据可按**后验包含概率的二元熵变化**来定义（Δ_H），与我们现有残差/概率门形成口径对照 |
| **H-81** | compatibility 常数（φ̄(s)/φ̃(s)）是**设计矩阵的稀疏子阵最小奇异值型体检量** ⇒ 可迁移为我们的算子体检指标 |
| **C-35** | 本篇是**线性回归/变量选择**（设计矩阵 X、n 样本 p 变量），我们是**结构化逆问题**（DD 算子 + 行级耦合先验）⇒ 机制可迁移、定理不可迁移 |
| **C-36** | **本篇内部不一致**：Table 1 图注的场景顺序为 beginning/middle/end/random，而 §5.1 正文写的是 beginning/end/middle/random ⇒ 引用数字必须按图注（X-145、N-110） |
| **F-44** | **"超参怎么学、按什么序学"这一族现有四个可引锚点**：Vila & Schniter 2013（EM 学分布，闭式 M 步）· Ray & Szabó 2022（VB 的顺序敏感性与修法）· Luo 2021（UAMP-SBL + 塌缩阈值）· 我们（结构化耦合 + 在线学习 + DD 算子）⇒ 相关工作章可写成"**超参学习的三件事：学什么参数、怎么更新、按什么顺序更新**" |

---

## 4. 落地规划（X-144 … X-148）

| 落点ID | 结论（可写进论文） | 来源 | D 侧落点 | E 侧落点 | 证据等级 | 可否进论文 |
|---|---|---|---|---|---|---|
| **X-144** | **★★ 更新顺序依赖是可引的机制，但**我们不是坐标序 CAVI** ⇒ 机制不直接适用（按实测口径写）**：文献侧：均值场 VB 目标非凸 ⇒ 坐标式更新**高度依赖更新顺序**；字典序在"显著系数不在序列开头"时**收敛到劣局部极小**（机制：先更新本应很小的坐标会**错误分配信号强度** ⇒ 真系数被低估 ⇒ 无法逃离）；修法：**按预估计 |μ̂| 降序更新**，运行时间基本不变。**我们侧（本轮实测源码）**：`modified_mrf/mcl_step.m` 的阶段是 **UAMP 扫描 → 后验 BP → E 步 → v 更新（EM 块）→ M 步（学习）→ 状态更新**，而 `v3_mrf_bp.m`（166 行、仅 1 个 for、无 parfor）**完全向量化 ⇒ 坐标并行更新**；`v3_mrf_mstep.m` 唯一的顺序循环是 `for i=1:numel(sg)`，即**线搜索步长网格**，不是坐标 ⇒ ⇒ **文献那个"坐标字典序"机制对我们不直接适用**；可迁移的是"**非凸目标下更新调度是隐藏自由度**"这层含义，而我们的自由度在**阶段顺序**与**M 步的步长网格/接受判据**上 | 本篇 §4.2（PDF p12）逐字 + 本项目源码（`mcl_step.m` 阶段注释、`v3_mrf_bp.m` 向量化、`v3_mrf_mstep.m:216`） | 论文**方法章**：可写"我们按块（坐标并行）更新，故文献所指的坐标序依赖不适用；我们额外核对阶段顺序与步长网格的影响"；**并据此决定是否做阶段序置换实验** | E 侧同左（**先查实现再决定**） | 文献声称 + 本项目事实 | 是（**口径已按实测收紧**） |
| **X-145** | **★ 四场景对照设计 + 定量锚点（可直接搬到 DD 域，但**我们的对应实验是"阶段序置换"**）**：把显著分量放在序列**开头/中间/末尾/随机**四处，对比三种更新顺序，200 次重复，报 ℓ₂ 误差、FDR、TPR（γ_i>0.5 入选）与运行时间：字典序在非开头场景 ℓ₂ 误差 **26.61 / 45.72 / 37.91**，优先序 **1.18 / 1.06 / 0.61**（**23–43 倍**），FDR **0.63/0.87/0.54 vs 0.02/0.02/0.05**，TPR 字典序最低 **0.75**、优先序四场景 **1.00±0.01**，**运行时间相当**。⚠ 因我们是**坐标并行**（X-144），其"坐标位置"维度对我们**不直接对应**；对我们的对应实验是**置换阶段顺序**（如 M 步在 v 更新之前/之后、不同 BP 扫描数），并可叠加"强径放在网格前/中/后/随机"作辅助维度 | 本篇 §5.1（p14）+ Table 1（p15，读图逐格核对） | **实验设计章**可写"我们对**阶段顺序**做了置换对照"（**尚未跑 ⇒ 只能写设计，不能写结果**） | 同左 | 文献声称 | 是（**设计可抄，结果待测**） |
| **X-146** | **★ 收敛判据口径**：本篇以**后验包含概率的二元熵变化**作为停止准则（Δ_H = max_i\|H(γ_i)−H(γ'_i)\| ≤ ε，ε 取 10⁻³/10⁻⁵，H 为二元熵）⇒ 我们现有的残差门/概率变化门与之**口径不同** ⇒ 可做一次口径对照（同一算法、两种判据） | 本篇 §4.2/Algorithm 1 | 论文**实验章/验收门**（若采用需说明口径差异） | E 侧验收门对照 | 文献声称 | 是（口径对照项） |
| **X-147** | **★ 预估计必须非稀疏化**：本篇用**岭估计** μ̂⁽⁰⁾ = (XᵀX+I)^{-1}XᵀY 作预估计，并明确**不推荐 LASSO 初始化**（它把坐标压到恰为 0，而 μ 表示"给定入模"下的系数估计）⇒ ⇒ 我们若采纳优先排序，预估计须用**非稀疏化**的初值 | 本篇 §5.1（p14）逐字 | 实现细节：**若做 prioritized updates，预估计选岭型而非 OMP/LASSO 支撑集** | E 侧同左 | 文献声称 | 是（**实现细节**） |
| **X-148** | **★ 算子体检指标（compatibility）**：本篇的 oracle 结论以设计矩阵的**稀疏子阵最小奇异值型下界**为前提（Def.2 的 φ̄(s)、Def.3 的 φ̃(s)），只有对角阵、正交设计、i.i.d.（含高斯）随机阵与强不可表示条件类设计才保证远离零；结论为**渐近**（n,p→∞）且假设高斯噪声（对误差分布误设稳健）⇒ ⇒ 我们可用 φ̄/φ̃ 型量**体检我们的 DD 算子**（含嵌入式导频保护区的影响），但**不得引用其定理** | 本篇 p7 Def.1–3、§3 | 论文**观测层/局限章**（算子体检 + "为何只能实证"） | E 侧同左 | 文献声称 + 本项目事实（体检未做） | 是（**指标可算，结论不可搬**） |

### 不得声称

| ID | 内容 | 来源 |
|---|---|---|
| **N-109** | 不得把本篇的 oracle 不等式/收缩率当成本项目的结论（前提：compatibility 条件 + 渐近 n,p→∞ + 设计矩阵线性回归） | X-148 |
| **N-110** | 不得按 §5.1 正文的顺序读 Table 1 的列（**正文写 beginning/end/middle/random，图注是 beginning/middle/end/random ⇒ 两者不一致**） | X-145、C-36 |
| **N-111** | 不得把本篇 spike-and-slab + Laplace slab 的结论直接搬到我们的行级 Ising/MRF 先验（先验族不同） | C-35 |
| **N-112** | 不得忽略「更新顺序」这一自由度就声称我们的超参在线学习是收敛的/稳定的（顺序是隐藏的超参） | X-144、H-79 |
| **N-113** | 不得声称 prioritized 修法在我们的 DD 域同样有效（**未实测**；本篇的证据只在 iid 高斯设计 + 线性回归下） | X-145 |
| **N-114** | 不得说"本篇证明了 CAVI 收敛"（它给的是 **oracle 界/收缩率**；作者自陈 CAVI 常停在 VB 目标的劣局部极小） | §0.1、X-144 |
| **N-115** | 不得把本篇「**坐标字典序 ⇒ 劣局部极小**」的机制直接套到我们的实现（我们是**坐标并行**的块更新，`v3_mrf_bp.m` 向量化）⇒ 也不得据此宣称"我们应当改成按幅度降序更新坐标" ⇒ 我们的顺序自由度在**阶段顺序**与**线搜索步长网格** | X-144、§0.1 |

---

## 5. 阅读边界（明示）

- 本轮**逐页渲染核对**了首页/摘要、§2.3 设计矩阵、p7 的 Def.1–3 与 §3 开头、§4 的停止准则与 **§4.2 全节（p12）**、
  §5 的实验协议（p14）与 **Table 1 / Figure 1（p15，读图逐格核对）**；**未逐式推导**：§3 的全部定理证明（p8–11）、
  附录 B/C/D（p22–42，含 oracle 界的证明与设计矩阵例子）。
- **compatibility 条件的具体判例**在附录 D（p33 以后），本轮未逐条读 ⇒ 引用"哪些设计满足"时以本篇 p7 的列举为准。
- 抽取文本**丢希腊字母与部分上下标**、且**双栏表格抽取会错位**（Table 1 必须读图）⇒ 公式与表格一律以渲染页为准。

---

## 6. BibTeX 与引用措辞

```bibtex
@article{ray2022vbspikeandslab,
  author  = {Kolyan Ray and Botond Szabo},
  title   = {Variational {Bayes} for High-Dimensional Linear Regression With
             Sparse Priors},
  journal = {Journal of the American Statistical Association},
  volume  = {117}, number = {539}, pages = {1270--1281}, year = {2022},
  doi     = {10.1080/01621459.2020.1847121},
  note    = {本库所查为作者预印本 arXiv:1904.07150v3（2020-11-19, 42 页），页码体系与 JASA 版不同。
             深读规划: 08_逐篇深读与落地规划/LIT-E-017_RaySzabo2022_深度精读与落地规划.md}
}
```

**正文措辞**

- 中文（机制）：*"坐标式变分推断的目标函数是非凸的，因此更新顺序会显著影响收敛点：若先更新那些在真解中取值很小的坐标，算法会把信号强度错误地分配给它们，使显著系数被低估，并可能陷入无法逃离的劣局部极小；一种补救是先用预估计对坐标排序，再按幅度降序更新 [Ray & Szabó, JASA, 2022, §4.2]。"*
- 中文（我们的做法）：*"我们在实现中按 |μ̂| 降序更新坐标以规避该顺序依赖，并按四个强径位置场景（前/中/后/随机）核对其影响。"*（**待我们实测后再写**）
- 英文：*"Coordinate-wise variational inference is order-dependent because the objective is non-convex: updating first the coordinates that are small in the true posterior lets the algorithm misassign signal strength and traps it near a poor local minimum; prioritizing updates by a preliminary estimate mitigates this at negligible extra cost [Ray & Szabó, JASA, 2022]."*
