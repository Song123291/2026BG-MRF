# LIT-E-019 · Shekaramiz & Moon 2023（Entropy 25(3):511）· 深度精读与落地规划

> **文献标识（引用即用）**：M. Shekaramiz, T. K. Moon,
> "**Compressive Sensing via Variational Bayesian Inference under Two Widely Used Priors:
> Modeling, Comparison and Discussion**",
> *Entropy*, vol. 25, no. 3, art. 511, 2023. **DOI: 10.3390/e25030511**（开放获取）。
>
> **本地原文**：`SHARED_LITERATURE/01_论文原文/LIT-E-019_shekaramiz2023_entropy_vb.pdf`
> （SHA-256 `d51ce8d824d6625914c37d989472f187269c8dab39b11b38f47bee0f7d16dcb7`，1 921 517 字节，**32 页**，MDPI 正式排版版）。
> **抽取文本**：`<TMP>\e019_layout.txt`；**渲染图**：`<TMP>\e019/e019_p1…p32.png`。
>
> **★ 注册名需精确化**：库里登记为「Shekaramiz & Moon 2023 Entropy VB sparse priors」，本轮深读确认
> **本篇不是"专讲 Beta 超参敏感性"的论文，而是"BGiG 与 GiG 两个先验的建模、问题与对比"**；
> Beta 超参敏感性是其中 **§3.2 的一节** ⇒ 引用时不要按"敏感性专文"定位。
>
> **本篇在项目里的位置**：**E 侧方案32（FULL_BGM 中心宽度执行计划）的文献依据之一**
> （`<PRIOR_ROOT>\04_experiments\plans\32_full_bgm_center_width_execution_plan.md` §2 文献证据表已引用本篇
> §3.2/§5.1、原文第 7/15 页、DOI 10.3390/e25030511）⇒ 本轮**逐条复核其双向边界**。
>
> **证据等级**：**文献声称**（本篇的模型/问题/对比）＋ **本项目事实**（我们的先验族、采样率与超参口径）。

---

## 0. 三条硬结论

### 0.1 ★★★ 本篇给了「**结构化先验**」一个**动机论证**：无结构的支撑先验在中等/低采样率下对支撑超参敏感 ⇒ 我们的行级门控正是一种结构性约束

§3 开头（PDF p4，逐字）：

> "In this paper, however, we intend to focus on the **ordinary SBL using VB inference modeling without promoting
> any structure on the supports other than sparsity itself**. We show that when the sampling ratio is
> moderate or low (with respect to the sparsity level), the reconstruction performance becomes **sensitive to
> selecting the support-related hyperparameters**."

⇒ ⇒ **本篇明确把"支撑上的结构"排除在范围外**，并证明**只靠稀疏性**的支撑模型在中等/低采样率下对支撑超参敏感
⇒ ⇒ ★ 我们的 BG+MRF 是**行级（跨系数）结构 + 在线学习** ⇒ ⇒ **我们恰在它明确划出的范围之外**
⇒ ⇒ ⇒ **⇒ 它因此为"结构化先验"提供了动机性论证（非首创性证明）**：*若无结构的支撑模型对支撑超参敏感，
则结构性的支撑约束就是必要的* ⇒ 与 LIT-E-016 的「脚注 17 把跨系数结构划在范围外」形成**同一命题的两面**
⇒ ⇒ **这直接支撑我们可发表定位里的"结构化方向未被占"那一条**（X-149、X-150）。
另：结论段的对比给出模型选择的条件：**中等采样率下 GiG（无支撑向量）更好；低/高采样率下 BGiG（带支撑向量）更好**（X-149 附条）。

### 0.2 ★★ 机制链清楚：**初始 Beta 超参 ⇒ digamma 差 c_n ⇒ 初始支撑概率 ⇒ 早期错误激活 ⇒ 非凸下难以纠正**（与 LIT-E-017 同族）

模型（PDF p4，逐字 + 式）：

```
x_s = (s ∘ x)                                                        (4)
s_n ~ Bernoulli(γ_n),  γ_n ~ Beta(α₀, β₀),  ∀n                         (5)   ← α₀,β₀ = 支撑相关超参
x ~ N(0, τ⁻¹ I_N),  τ ~ Gamma(a₀, b₀)                                 (6)   ← τ 是**精度**
e ~ N(0, ε⁻¹ I_M),  ε ~ Gamma(θ₀, θ₁)                                 (7)   ← ε 是噪声**精度**
q(s_n|−) ~ Bernoulli(1/(1 + c_n κ_n)),  s̃_n = 1/(1 + c_n κ_n)        (8)
c_n := e^{ψ(β_{1,n}) − ψ(α_{1,n})},  κ_n := e^{½ ε̄((‖a_n‖²(x̃_n²+σ_τ²) − 2 x̃_n a_n^T ȳ^{−n}))}   (9)
```

其中 ψ 为 digamma 函数。§3.2 结尾（p10）逐字：

> "These results suggest that the algorithm and its update rules are **sensitive to the selection of hyperparameters
> on the Gamma prior on the support vector s**. The main issue can be seen in (9), where the selection of the
> hyperparameters **α₀ and β₀ resulted in a large or small value in c_n due to the digamma function**."

⇒ ⇒ **机制链**：初始 (α₀,β₀) ⇒ (13) 的初始 (α_{1,n},β_{1,n}) ⇒ **digamma 差 c_n** ⇒ **初始支撑概率 s̃_n**
⇒ ⇒ 早期把信号强度错误分配给本应为零的格子 ⇒ 之后难以纠正
⇒ ⇒ ★ 与 LIT-E-017（Ray & Szabó）的机制**同族**：那里是"先更新小坐标 ⇒ 错误分配信号强度 ⇒ 陷入劣局部极小"，
这里是"初始支撑概率错 ⇒ 早期错误激活 ⇒ 难以纠正" ⇒ ⇒ **两篇合起来给出一条统一的"早期错误难以纠正"机制链**
⇒ ⇒ **⇒ 这与我们 TIV-013 登记的"阶段顺序 + 线搜索步长网格"属同一族自由度** ⇒ ⇒ 可在论文里统一表述（X-150、H-83）。

### 0.3 ★★ **最佳支撑超参随采样率漂移 ⇒ 没有通用设置**（方案32 的处置有了文献支撑，并被量化）

§5.1（PDF p15，逐字）：

> "we perform a **grid search on the hyperparameters (α₀, β₀) to see whether we can find some common pattern in
> selecting these parameters for all sampling ratios**. The grid search runs the algorithm for different values of
> α₀ and β₀ with the **search range of [0.1, 2] with the resolution of 0.1**. For each (α₀, β₀) within this range,
> we ran **200 random trials** and then averaged the results."

采样率范围 **[0.05, 1]、步长 0.05**；并另做**随机 Sobol 搜索**。
**Fig. 13（本轮读图核对）**：最佳 (α₀, β₀) 随 M/N **单调漂移**（网格搜索下 α₀ 约 0.15 → 1.33、β₀ 约 0.13 → 0.96；
Sobol 下 α₀ 约 0.30 → 1.65、β₀ 约 0.47 → 1.30）⇒ ⇒ **不存在对所有采样率都适用的同一设置**
⇒ ⇒ ★ **且两条曲线基本平行 ⇒ α₀ 与 β₀ 一��动 ⇒ 再次说明不是单变量实验**（X-151、N-116）。

⇒ ⇒ **⇒ 对方案32「本轮只记录 Beta 贡献、不调 Beta」的处置：本文献支持它**，并补上一条可写口径：
*若将来要调支撑型超参，必须按采样率单独标定，不能取全局值*（X-151、H-84）。

---

## 1. 本篇做了什么（一段话）

用变分贝叶斯（VB）求解压缩感知逆问题，对比两种常用稀疏先验：
**BGiG**（Bernoulli–Gaussian–inverse-Gamma：显式二元支撑向量 s + 高斯板 + 精度上的 Gamma）与
**GiG**（Gaussian–inverse-Gamma：无线支撑向量，精度上的 Gamma）。
逐条给出 VB 更新规则与**算法伪码**（Algorithm 1/2），指出各自的**问题**：
§3.2「Issues with SBL(BGiG)」—— 支撑超参敏感；§4.2「Issues with SBL(GiG)」—— 解**非稀疏化**
（低采样率下会错误激活大量分量却仍很好地拟合测量）。
§5 给出对策与对比：**对 BGiG 要做超参的预处理（网格/Sobol 搜索），对 GiG 可做后处理**；
结论给出按采样率分段的模型选择建议，并把真实场景下的严格对比列为未来工作。

---

## 2. 与两项目的逐项对照

| 本篇 | D 侧 | E 侧 | 判定 |
|---|---|---|---|
| §3 明确排除"支撑上的结构"；证明无结构支撑模型对支撑超参敏感 | 我们是**行级支撑 + 空间耦合**（BGiG 型的"带支撑"族） | 同左 | ★★ **结构化先验的动机论证**（X-149） |
| 式 (9) 的 digamma 机制 | 我们的超参学习是 BP/M 步（η/β/κ），非 digamma 形式 | 同左 | ★ 机制可引、**公式不可照搬**（X-150） |
| Fig. 13：最佳 (α₀,β₀) 随 M/N 漂移 | 我们的 ρ/γ 用 Beta(1,1) 初始化（方案32 冻结） | 同左 | ★ **"无通用值"有文献支撑**（X-151） |
| 式 (5)(6)(7) 的参数化 | 我们的 Gamma 作用在**方差**上； theirs 在**精度**上 | 同左 | ★ **口径差，数值不可搬**（N-117） |
| 结论：中等采样率 GiG 更好、低/高采样率 BGiG 更好 | 我们的行级门控属"带支撑"族 | 同左 | ★ 模型选择的条件参照（前提不同，N-119） |
| Algorithm 1 的停止准则：相对似然变化 \|L^t−L^{t−1}\|/\|L^{t−1}\| < T₀ | 我们的残差门/学习门 | 同左 | ★ 第三种判据口径（X-151 附条） |

---

## 3. 启发 / 冲突 / 融合

| ID | 内容 |
|---|---|
| **H-82** | **结构化先验的动机论证**：无结构的支撑先验在中等/低采样率下对支撑超参敏感 ⇒ 结构约束是必要的 ⇒ 支撑"结构化方向未被占"的文献依据 |
| **H-83** | **统一的"早期错误难以纠正"机制链**（LIT-E-017 + LIT-E-019）：初始超参/初始化 ⇒ 早期支撑或强度分配错误 ⇒ 非凸目标下难以纠正 ⇒ 我们的"漂移/停滞"属同一族 |
| **H-84** | **支撑型超参没有全局值**（随采样率漂移）⇒ 任何"调一次超参全线通用"的做法都要被质疑 |
| **C-37** | 本篇是**互补而非竞争**：它明确排除支撑结构，我们做结构化 ⇒ 两篇合起来才是"无结构 vs 有结构"的完整谱系 |
| **C-38** | **★ 归属口诀（此处曾被误读为"原文自相矛盾"，现更正）**：p7 §3.2 的 `a₀=b₀`（**罗马体，τ 的 Gamma 超参**）≠ p4 式 (5) 的 `α₀,β₀`（**希腊体，支撑的 Beta 超参**）⇒ 字形相近，勿混；**原文并无内部不一致**，归属以式 (5)(6)(7)+Table 2 为准（X-152、N-116） |
| **F-45** | **"学先验/学超参"这一族的四个互补锚点**：Vila & Schniter 2013（EM 学分布 + 闭式 M 步）· Ray & Szabó 2022（顺序依赖与修法）· Luo 2021（UAMP-SBL + 塌缩阈值）· Shekaramiz & Moon 2023（**支撑超参敏感 + 无通用设置**）⇒ 相关工作章可写成"**学什么先验、怎么更新、按什么序更新、超参该定在哪一档**"四问 |

---

## 4. 落地规划（X-149 … X-152）

| 落点ID | 结论（可写进论文） | 来源 | D 侧落点 | E 侧落点 | 证据等级 | 可否进论文 |
|---|---|---|---|---|---|---|
| **X-149** | **★ 结构化先验的动机论证（本篇对我们最有用的一条）**：该文明确**只研究"除稀疏性外不对支撑施加任何结构"的普通 SBL**，并证明当采样率相对稀疏度为**中等或偏低**时，重建性能**对支撑相关超参敏感**；其结论段的模型选择条件为"**中等采样率下无线支撑的 GiG 更好，低/高采样率下带支撑的 BGiG 更好**" ⇒ ⇒ **⇒ 我们采用行级（跨系数）结构 + 在线学习，恰在该文明确划出的范围之外 ⇒ 该文因此为"结构化先验"提供动机性论证（非首创性证明）** | 本篇 §3 开头（p4）、§6 结论（p18）、§4.2（p13） | 论文**相关工作章/引言**："无结构的支撑先验对超参敏感（引本篇）⇒ 因此需要结构化约束" | E 侧相关工作章同步 | 文献声称 | 是（**定位论证**） |
| **X-150** | **★ 机制链（可引，且与 LIT-E-017 同族）**：初始支撑超参 ⇒ 式 (13) 的初始 (α_{1,n},β_{1,n}) ⇒ **digamma 差 c_n = e^{ψ(β_{1,n})−ψ(α_{1,n})}**（式 9）⇒ **初始支撑概率 s̃_n** ⇒ 早期把信号强度错误分配给本应为零的格子 ⇒ 非凸目标下难以纠正 ⇒ ⇒ 与 Ray & Szabó 的"先更新小坐标 ⇒ 陷在劣局部极小"构成同一族机制 ⇒ ⇒ **我们的"漂移/停滞"诊断可归入这条链** | 本篇式 (8)(9)(13) 与 §3.2 结尾（p10） | 论文**方法/诊断章**（机制归类）+ 与 TIV-013 合并表述 | E 侧方案31/32 的诊断叙述 | 文献声称 + 本项目事实（归类） | 是（**须写明"机制同族、公式不同"**） |
| **X-151** | **★ 支撑型超参没有全局值（方案32 处置的文献支撑）+ 第三种停止判据口径**：网格搜索（(α₀,β₀) ∈ [0.1,2]²、步长 0.1、每点 200 次随机试验、采样率 ∈ [0.05,1] 步长 0.05）显示**最佳 (α₀,β₀) 随 M/N 单调漂移**（α₀ 约 0.15→1.33、β₀ 约 0.13→0.96）⇒ **不存在对所有采样率通用的同一设置**；另其 Algorithm 1 的停止准则是**相对似然变化** \|L^t−L^{t−1}\|/\|L^{t−1}\| < T₀ ⇒ 与 LIT-E-017 的**二元熵变化 Δ_H**、我们的**残差门/学习门**构成三种口径 | 本篇 §5.1（p15）+ Table 2 + Fig. 13（读图核对）+ Algorithm 1（p7） | 论文**超参设计章**："若调支撑型超参须按采样率单独标定"（**我们当前冻结 Beta(1,1)，不改**）；停止判据口径对照 | E 侧方案32 的"只记录 Beta 贡献"处置可引本条 | 文献声称 | 是（**口径 + 处置依据**） |
| **X-152** | **★ 引用须注明归属（此处曾被误读，现更正）**：p7 §3.2 正文用的是**罗马体** `a₀ = b₀ = 10⁻³`（**τ 的 Gamma 超参**），而 p4 式 (5) 的支撑超参是**希腊体** `α₀, β₀` ⇒ **字形相近导致误读；原文并无内部不一致** ⇒ ⇒ 引用超参归属时一律以式 (5)(6)(7)+Table 2 为准：`α₀,β₀` → Beta(支撑)、`a₀,b₀` → τ 的 Gamma、`θ₀,θ₁` → ε | 本篇 p4 式 (5)(6)(7) vs p7 §3.2 首段；p15 Table 2 | 共享库**笔记与引用处**加一句限定 | E 侧方案32 §2 表若引用本篇须按此更正 | 文献声称 | 是（**引用限定**） |

### 不得声称

| ID | 内容 | 来源 |
|---|---|---|
| **N-116** | 不得把本篇 §3.2 / Fig. 13 当**单变量因果证据**（(α₀,β₀) 同步变化、Fig.13 两条曲线平行；且 c_n 只依赖 digamma 差 ⇒ 单独动均值或浓度都会改 c_n） | X-151、C-38 |
| **N-117** | 不得把本篇的数值搬到我们（A 为 iid 高斯、线性观测、**无支撑结构**；其 Gamma 作用在**精度**上、我们作用在**方差**上） | §2、C-31 |
| **N-118** | 不得据本篇宣称我们的 Beta(1,1) 初始化"必须改"（**我们未实测**；文献只给出"敏感 + 无通用设置"这层结论） | X-151 |
| **N-119** | 不得把本篇的 GiG/BGiG 优劣结论当作我们的模型选择依据（其前提是**无特定支撑模式**的信号；我们的行级支撑是**有结构**的 ⇒ 前提不同） | X-149 |
| **N-120** | 不得把本篇当作"支撑塌缩"的文献依据（**全文无 "collapse"**；它的问题是"非稀疏化"与"超参敏感"，不是塌缩） | §0、方案31 对照 |

---

## 5. 阅读边界（明示）

- 本轮**逐页渲染核对**了首页/摘要、**§3 与 §3.1（p4，含式 (4)–(10) 与 Algorithm 1）**、**§3.2（p7，含三案例设定与 Fig.2）**、
  §3.2 结尾（p10 的 digamma 结论）、**§4.2（p13）**、**§5 与 §5.1（p15，含 Table 2 与 Fig.13）**、**§6 结论（p18）**；
  **未逐式推导**：附录 A.1（BGiG 更新规则推导）与第 19–32 页的附录（补充推导与仿真）。
- **全文检索 "collapse" 命中 0 次** ⇒ 本篇不涉支撑塌缩（N-120 的依据）。
- 抽取文本**丢希腊字母与部分上下标** ⇒ 公式一律以渲染页为准；**Fig.13 的曲线读数是读图估计**（约值，已在正文标注"约"）。

---

## 6. BibTeX 与引用措辞

```bibtex
@article{shekaramiz2023vbpriors,
  author  = {Mohammad Shekaramiz and Todd K. Moon},
  title   = {Compressive Sensing via Variational Bayesian Inference under Two
             Widely Used Priors: Modeling, Comparison and Discussion},
  journal = {Entropy},
  volume  = {25}, number = {3}, pages = {511}, year = {2023},
  doi     = {10.3390/e25030511},
  note    = {深读规划: 08_逐篇深读与落地规划/LIT-E-019_ShekaramizMoon2023_深度精读与落地规划.md}
}
```

**正文措辞**

- 中文（动机）：*"在变分贝叶斯框架下，仅依赖稀疏性、不对支撑施加任何结构的压缩感知恢复方法已被证明在中等或偏低采样率下对支撑相关超参敏感 [Shekaramiz & Moon, Entropy, 2023]；这正是我们在支撑上引入行级结构的动机。"*
- 中文（超参口径）：*"支撑型超参的最优取值随采样率漂移，不存在对所有采样率通用的单一设置 [Shekaramiz & Moon, 2023, §5.1]；本文按冻结配置保持不变，并记录该敏感性来源。"*
- 英文：*"Bayesian compressed sensing without any structure on the support has been shown to be sensitive to the support-related hyperparameters at moderate-to-low sampling ratios [Shekaramiz & Moon, Entropy, 2023], which motivates our row-level structured prior. The optimal support hyperparameters drift with the sampling ratio, so no single setting is universal."*
