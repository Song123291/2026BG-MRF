# LIT-E-001 · Ouchikh et al. 2022 深度精读与落地规划

> **文献标识（引用即用）**
> Rabah Ouchikh, Abdeldjalil Aissa-El-Bey, Thierry Chonavel, Mustapha Djeddou.
> "Sparse channel estimation algorithms for OTFS system."
> *IET Communications*, vol. 16, no. 11, pp. 2158–2170, 2022. **DOI: 10.1049/cmu2.12469**（CC-BY 开放获取）
> BibTeX key：`ouchikh2022otfs`（见 `06_文献元数据/references.bib`）
> 原文 PDF：`01_论文原文/LIT-E-001_ouchikh2022_otfs_sparse_ce.pdf`（SHA-256 `c0f86f84b4c54ecd3519e9b6f48cf72a603bbeb76722d7a9258ca0bf5df0eb4b`，2026-11-30 真实入库）
> 抽取文本：`07_抽取文本_辅助/ouchikh_otfs.txt`、`07_抽取文本_辅助/ouchikh_otfs_layout.txt`
> 深读日期：2026-11-30　　状态：已逐节深读（正文 + 附录 A VB-EM + 表 2/3 + 结论）

---

## 1. 这篇文献到底做了什么（逐节深读）

### 1.1 问题定位
OTFS 在 DD 域做信道估计，作者把**未知信道拆成两个耦合未知量**：
- 稀疏支撑向量 `b`（哪些 DD 格点有路径：时延 tap × 多普勒 tap）；
- 通道增益向量 `g`（这些格点上的复幅度）。

全文围绕"如何交替地恢复支撑与增益"展开，给出 **5 个算法**，其中 **SoBaP（Soft Bayesian Pursuit）** 是最优解。

### 1.2 信道与观测模型（式 (7)–(15)）
- 式 (7)：`h(τ,ν) = Σ_i h_i δ(τ−τ_i) δ(ν−ν_i)`，P 为路径数。
- 式 (8)：tap 位置 `{τ_i, ν_i} = {τ_i/(M f_c), ν_i/(N T)}` ⇒ **时延与多普勒都取整数格**；作者明确"时延分辨率 1/(M f_c) 足够小，可取整数时延移位"。
- 式 (12)：端到端 DD 域输入输出
  `y[k,l] = Σ_κ Σ_λ b_{κ,λ} h_{κ,λ} e^{jθ_{κ,λ}} x[[k−κ]_N,[l−λ]_M] + v[k,l]`
  - `v[k,l]`：**加性循环白噪声**，方差 σ²；
  - `θ_{κ,λ}`：**矩形波形不完美双正交导致的已知相移项**（式 (13) 给出闭式），是论文专门为矩形脉冲引入的修正量。
- 式 (15)：导频子块写成矩阵形式 `y_p = (X_p ⊙ Φ_p) h + v = A h + v`，其中 `Φ_p` 是逐元素相位对角阵，`A` 是**观测矩阵**（后面导频非相干性准则正是对 A 计算）。

> ★ **对本项目的直接交叉验证**：论文式 (8) 与其"多普勒移位可正可负、**时延移位不能为负**"的物理约束 ⇒ DD 域导频保护区**只需布置在导频的时延一侧（单边）**，多普勒侧对称。
> E 项目 `02_research/observation_design/03_guard_and_overhead.md` 实算得到的"时延支撑单边从 0 起、多普勒支撑 ±4 近似对称"与该文献结论一致 ⇒ 这是**外部独立验证**，可直接写入论文的观测层设计论证。

### 1.3 五个算法（§3）

| 算法 | 机制 | 复杂度 | 定位 |
|---|---|---|---|
| **GOMP** | 广义 OMP 改造，导频观测用 A | `Θ(N_g L²)`，`N_g = min(P, √(LN))` | 基线（本文提出改造） |
| **I2S** | 两阶段：先 ℓ₁ 最优化求支撑，再 ℓ₂ 求增益；CVX 内点法 | `Θ(N_t L³)` | 凸优化路线 |
| **RI2S** | I2S 第一阶段换成**重加权 ℓ₁**（重加权因子由 Gavish–Donoho 4/3 阈值引理导出的 `w_k^(i+1) = 1/(|b_k^(i)|+ε)`） | `Θ(N_t L³)` | I2S 改进版 |
| **MCMC** | Gibbs 采样器交替抽 `b` 与 `g` | `Θ(N_m L²)` | 贝叶斯精确但慢 |
| **SoBaP** | **均值场变分 + VB-EM** | `Θ(N_s L²)` | **最优（NMSE 与 BER 全面最好）** |

### 1.4 SoBaP 的概率模型与更新（附录 A，最关键）
- 式 (20)：h 的**两状态零均值高斯混合**
  `p(h) = Π_k [ p_k N(h_k; 0, 1/σ₁²) + (1−p_k) N(h_k; 0, 1/σ₀²) ]`，且 `σ₁² ≫ σ₀²`，`p_k = p(b_k=1)`。
  ⇒ **元素级**两分量混合，σ₁/σ₀ 是**方差比**口径。
- 式 (21)：`p(g) = Π_k N(g_k; 0, σ_{g_k}²)`，其中 `σ_{g_k}²` 随支撑状态在两个方差间切换。
- 式 (22)：支撑先验是**独立 Bernoulli**：`p(b) = Π_k Ber(b_k; p_k)`。
- 变分目标（式 (30)–(31)）：均值场约束 `q(θ) = Π_k q(θ_k)`，逐因子最小化 KL 散度。
- **均值场近似**：`p(θ_i|y_p) ≈ ∫ p(θ_i|y_p, θ_{−i}) q(θ_{−i}) dθ_{−i}`，即用 q 替换其余因子的边缘。
- **支撑更新（式 (28) 与附录 A.2）**：`q(b_k)` 由 VB-EM 得到混合形式的近似闭式，随后用**阈值判决** `b_k = 1 若 q(b_k=1) > δ`，`δ = 0.5`（与 MCMC 同一门限）。
  关键工程点：支撑后验依赖 `A_k^T A_k` 与当前 σ 状态 ⇒ **支撑与增益互相耦合**，这是均值场能工作的原因。
- **噪声方差必须自适应估计**（附录 A.8）：把 `σ²` 作为新变量引入 `Θ = [b, g, σ²]`，**每次迭代重新估计**；作者明确"a good estimator of σ² is crucial for the convergence of the algorithm"。
- 附录 A.8 还给出 `σ₁², σ₀²` 的自适应更新（由 `q(b_k)` 与 `g_k` 的二阶矩反推）。

### 1.5 导频设计：平均互相非相干性（§4.1、式 (32)、Table 2）
- 导频覆盖条件：`M_p ≥ λ_τ`（时延）与 `2N_p + 1 ≥ κ_ν`（多普勒），本文取 `M_p = 16, N_p = 4`。
- 导频序列按 **A 矩阵的平均互相非相干性** `μ_avg` 选取（式 (32)），**Table 2 实测值**：

  | 导频序列 | μ_avg |
  |---|---|
  | Gaussian | 0.082 |
  | Hadamard | 0.059 |
  | CAZAC | 0.047 |
  | **PSO（本文优化所得）** | **0.024（最优）** |

  > ⚠ **抽取陷阱**：pdftotext 双栏排版会把 Table 2 的数值上移一行，直接读会把 0.082 误配给表头行。已用正文交叉验证（原文明确 PSO 对应最优 μ_avg）确认上表对应关系。**写论文引用此表必须按上表，不能照抄抽取文本行序。**

- 作者的导频选择逻辑：先按 `μ_avg` 选序列，**再用 PSO 在导频位置集合上优化**，把 `μ_avg` 从 0.047（CAZAC）压到 **0.024**。

### 1.6 仿真与定量结论（§4、Table 3、Fig. 3–7）
- 参数：fc = 4 GHz，Δf = 15 kHz，帧长 (N, M) = (128, 512)，QPSK，B = 7.68 MHz；SNR = SNR_d = SNR_p；各方案 OTFS 帧总功率相同。
- 迭代数（Fig. 3）：I2S/RI2S 约 **10 次**且与维度 L 无关；MCMC 与 SoBaP 随 L 增长，**SoBaP 增长缓慢**。
- 复杂度总结（§4.3.1）：GOMP `Θ(L²)`；其余四个 `Θ(L³)`。
- 性能（Fig. 5/6/7，定量）：SoBaP 相对两种 SOTA **BER = 10⁻³ 处约 8 dB 增益**、**NMSE = −15 dB 处约 6 dB 增益**；GOMP 与两种 SOTA 相当；其余本文算法均优于 SOTA。
- 结论章原话：算法"computationally slightly more expensive but perform significantly better in terms of NMSE and BER"，且在高速移动与低时延场景仍然适用（on-grid 前提）。

---

## 2. 这篇文献对两个项目的价值（启发 / 冲突 / 可融合）

> 标注约定：**【文献声称】**= 原文主张、本项目未实测；**【本项目实测】**= 有本工程数据；**【冻结】**= 已冻结结论；**【待裁】**= 尚未裁决。

### 2.1 启发点（可直接落地）

| # | 启发 | 来源（可引） | 对两项目的意义 |
|---|---|---|---|
| H1 | **导频序列用 A 矩阵的平均互相非相干性 μ_avg 选型**，并用 PSO 优化位置集合 | Ouchikh et al. 2022, §4.1 + Table 2（DOI 10.1049/cmu2.12469） | E 项目 EP 布局目前**只按开销选**，没有正交性判据 ⇒ 直接补一个可计算指标；D 项目 NTN 导频设计同样可用 |
| H2 | **噪声方差 σ² 每轮自适应估计**，作者断言"σ² 估计器对收敛至关重要" | 同上，附录 A.8 | 两项目都出现过学习门每轮都被接受/不收敛的漂移问题 ⇒ σ² 自适应是低成本、可直接对照的机制 |
| H3 | **支撑与增益互相耦合的均值场更新**（支撑后验依赖 `A_k^T A_k` 与当前 σ 状态） | 同上，式 (28) 与附录 A.2 | E 项目 BP–MF 是"行级证据累加 → 边缘化"，**没有支撑-增益耦合** ⇒ 可做的算法变体 |
| H4 | **行级 vs 元素级先验可做配对对照实验** | 同上，式 (20)/(22) 为元素级 | 与 E 项目冻结的行级 t_d 形成**最核心可证伪实验**：同一观测、同一评分、同一预算下比较元素级 SoBaP 与行级 BP–MF |
| H5 | **白噪声 + 矩形波形已知相移 θ_{κ,λ}** 的显式建模 | 同上，式 (12)/(13) | 与 E 项目既有 ID 观测层口径相关：Ouchikh 把矩形波形不双正交作为**已知相移补偿项**，而非当作干扰 ⇒ "已知相移可否解析补偿"的先例 |
| H6 | **重加权 ℓ₁（RI2S）+ Gavish–Donoho 4/3 阈值引理**给出可移植的支撑更新 | 同上，§3.3；Gavish & Donoho 2014, DOI 10.1109/TIT.2014.2359492 | 若要加凸/贪心对照臂，RI2S 比 GOMP 更强且有理论支撑 |
| H7 | 复杂度口径 `Θ(L²)`/`Θ(L³)` 可直接写进论文 related work | 同上，§3.5 + §4.3.1 | 论文比较各臂复杂度时可用同一口径 |

### 2.2 冲突点 / 风险

| # | 冲突 | 来源 | 处置 |
|---|---|---|---|
| C1 | **元素级 Bernoulli 支撑**与两项目冻结的**行级 t_d** 直接冲突；E 项目 `01_constraints/00_dd_research_idea.md` §3.2 明文禁止把行级支撑换成元素级 | Ouchikh 式 (22) vs E 项目基线 | 作为**对照臂**而非主线；主线不动 |
| C2 | **噪声白性结论与 LIT-E-002（Srivastava）有色协方差相反** | Ouchikh 式 (12) 白圆噪声 vs Srivastava 有色 | ⚠ **2026-11-30 更新：E 侧 P0-4 已对既定波形闭合**（`08_decisions/DECISIONS.md` D-022 L251；`tools/check_noise_covariance.m` 实测 Dirac 白性分数 0.984/0.987/0.988 ≈ 1.0，rect L=32 出现 1.617 相关、gauss L=32 1.583）⇒ **Ouchikh 的"白噪声 + 已知相移补偿"与 E 侧实测结论互证**（Dirac 下白、非 Dirac 有色），C2 由"冲突待裁"降为"**已闭合且互相支持**"；但 Ouchikh 只覆盖 on-grid + 其自身波形设定，**换波形必须重做白化**仍成立 || C3 | **完全 on-grid**，不处理分数多普勒/分数时延（式 (8) 与 §1.1 明确） | 同上 | 该文结论在"泄漏进 H"口径下**不适用**，只能作 on-grid 基线 |
| C4 | 论文把"时延分辨率足够小 ⇒ 可取整数"当作**前提假设** | 同上，§1.1 | D 项目整数格代理的局限（OI-008/OI-012）不能靠该文背书 |
| C5 | 5 个算法里 3 个依赖 CVX 内点法（`Θ(L³)`），在本项目观测维度下**不可行** | 同上，§3.2/§4.3.1 | 只作小规模最优解参照 |
| C6 | 论文用 **PSO 优化 μ_avg**，是启发式搜索、无最优性保证 | 同上，§4.1 | 引用其数值时必须说明是启发式结果 |

### 2.3 可融合点（与库内其他文献合并后的结论）

| 融合主题 | 融合结论 | 涉及文献 |
|---|---|---|
| **先验层级谱系** | Ouchikh（元素级两分量混合 + 独立 Bernoulli）→ Srivastava（行/组稀疏 + 有色噪声）→ Song（B-TSGM 行级门控 + 精度口径）→ Yang（UAMP 分层超参）→ **本项目（行级 t_d + 方差口径 Gamma）** | LIT-E-001/002/003/004 |
| **均值场 + 学习超参 = 现在的标准配置** | Ouchikh 的 VB-EM（σ² 每轮自适应）+ Yang 的分层超参 UAMP + Song 的 Gamma 更新 ⇒ 可合成"**UAMP 消息传递 + 均值场支撑 + 方差口径自适应超参**"的完整框架，正是本项目主线的最近邻 | LIT-E-001/003/004 |
| **导频设计闭环** | Ouchikh 给 μ_avg 选型 → Wang 2026 给全多普勒轴序列 → Raviteja 2019 给护区几何 ⇒ 三者构成"**序列正交性 + 布局几何 + 能量记账**"三要素 | LIT-E-001/006/014/015 |
| **噪声白性判据** | Ouchikh（白 + 相移补偿）＋ Raviteja 2019 TVT（一般波形协方差对角、矩形退化 iid）＋ Srivastava（有色）⇒ 融合结论应是"**白性由波形/接收窗决定，不是算法选择**"，需本项目实测确认 | LIT-E-001/002/009 |
| **离网格处理** | Ouchikh 明确不做 ⇒ 其性能数字**不能**用作 off-grid 场景参照；off-grid 只能引用 LIT-E-007（sinc 两轴积核）与 LIT-E-014（Dirichlet 核 Σ\|α\|²=1） | LIT-E-001/007/014 |

---

## 3. 落地规划（写论文可直接引用/参考）

> 落点编号规则：`F-01…`（库内）｜`D-xx`（D 项目文件）｜`E-xx`（E 项目文件）｜`X-xx`（双项目共同）。
> 每条给出：**依据文献（可引）→ 做什么 → 落到哪个文件 → 证据等级 → 可否直接进论文**。

### 3.1 立刻可做（不改模型，只补判据/对照）

| ID | 依据 | 动作 | 落点 | 证据等级 | 进论文 |
|---|---|---|---|---|---|
| **X-01** | Ouchikh Table 2 + 式 (32)（DOI 10.1049/cmu2.12469） | 新增"**导频序列正交性指标 μ_avg**"计算脚本，对现有 EP/导频候选算 μ_avg，纳入布局选型表 | `08_tools/` 新脚本 + E 项目 `src/+ntn/+obs/` 布局选型流程 | 文献声称（指标定义）+ 本项目实测（数值） | 是（方法节"导频设计判据"） |
| **X-02** | Ouchikh §1.1 + 式 (8)/(12)（DOI 10.1049/cmu2.12469） | 在两项目观测层文档中补写"**时延单边、多普勒双侧**护区几何的外部文献依据"，与本项目实算结果并列 | D `02_channels/` 观测层文档；E `02_research/observation_design/03_guard_and_overhead.md` | 文献声称 + 本项目实测 | 是（观测层设计论证） |
| **X-03** | Ouchikh 式 (32) 与 PSO 优化段（DOI 10.1049/cmu2.12469） | 记录"**启发式 μ_avg 优化**"作为可选增强，与解析判据并列，措辞不写"最优" | 规划文件 + 论文 related work 段 | 文献声称 | 是（须注明启发式） |
| **X-04** | Ouchikh 附录 A.8（DOI 10.1049/cmu2.12469） | 把"**噪声方差逐轮自适应估计**"登记为候选机制，与现有学习门形成对照项（不改冻结主线） | D `00_research/OPEN_ISSUES.md` 新条目；E `08_decisions/OPEN_ISSUES.md` 对应条目 | 文献声称 | 是（相关工作 + 未来工作） |

> ⚠ **D 侧冲突修正（2026-11-30 核对 `ALGORITHM_BASELINE.md` 后）**：
> D 侧六臂把噪声方差 `tau` 定义为**已知、不得学习、不得重抽**（`ALGORITHM_BASELINE.md` H1 第 455 行、io_definitions 第 469 行、initialization 第 477 行），并由 `tau = ‖A·h‖²/P · 10^(−SNR_eq/10)` 显式给定。
> ⇒ X-04 在 **D 侧不是"加一个学习项"**，而是"**改变冻结的观测模型假设**"，代价与风险远高于 E 侧。
> ⇒ 处置：D 侧只登记为**开放问题**（不改 `tau` 语义、不进主线），写作时放在"未来工作/局限"，**不得**写成已实现能力。E 侧若其 `tau` 也是已知量，同样处理。

### 3.2 需要实验验证（最核心可证伪实验）

| ID | 依据 | 动作 | 落点 | 证据等级 | 进论文 |
|---|---|---|---|---|---|
| **X-05** | Ouchikh 式 (20)/(22)/(28)（DOI 10.1049/cmu2.12469） vs 两项目行级 t_d | **元素级 vs 行级配对对照臂**：同观测、同评分、同预算下比较 SoBaP 式元素级后验 与 行级 BP–MF；唯一变量 = 先验支撑粒度 | 新实验轮（两项目各自登记，共享观测/评分口径） | 待验证（核心贡献实验） | 是（主要实验章节） |
| **X-06** | Ouchikh 式 (28) 的支撑-增益耦合（DOI 10.1049/cmu2.12469） | 试做"**均值场耦合**"变体：让行级证据进入增益后验（当前是边缘化），看是否消除已记录的漂移 | D `01_algorithms/` 实验分支；E `src/+ntn/+obs/` | 待验证 | 是（若有效） |

> ⚠ **D 侧前置缺口修正（2026-11-30 核对实现与基线后）**：
> - D 侧**已有元素级无耦合臂**（独立 BG，`01_algorithms/bgmrf_package/modified_mrf/tud_bp.m:26` 逐节点 `rho = sigmoid(logLR+h0+msum)`，loopy BP over 边表 `E`）与**元素级有耦合臂**（BG+MRF，`modified_mrf/v3_mrf_bp.m:44-52,107-127` 输出节点边际与成对边缘）⇒ **D 侧能做"元素级族内消融"**。
> - 但 D 侧**没有行级性能臂**：行级只有公式映射/等价性测试（`项目迁移/docs/Fig2_V545_mrf_rowwise_report.md`，第 3 行自述"**未跑性能仿真**"，且不在任何 ACTIVE 基线内）。
>   ⇒ **X-05 在 D 侧不能直接执行**，必须先补一个行级臂，否则"元素级 vs 行级"对照缺一侧。
> - D 侧 MRF = **loopy BP + M 步学习**（`modified_mrf/mcl_mstep.m`、`fa_config.m`），**不是**均值场 VB-EM 显式 Bernoulli 标签后验（与 `OPEN_ISSUES.md` TIV-003 一致：D 侧没有显式支撑后验）。
>   ⇒ **X-06 在 D 侧是结构性改动**，不是超参调整；且它与 TIV-003（"进入 MRF 的消息绝不携带独立 BG 活动率"）直接冲突，**必须先在 TIV-003 下裁决**。
> - D 侧**没有** GOMP/OMP/阈值法对照臂（全树无实现）⇒ **X-08 在 D 侧需从零实现**，成本高于 E 侧。
| **X-07** | Ouchikh 式 (13) 相移项（DOI 10.1049/cmu2.12469） | 测算"矩形波形已知相移能否解析补偿"，给出**补偿 vs 不补偿**的 NMSE 差 | E 观测层（CP/脉冲成型口径）+ D 整数格代理 | 待验证 | 是（若成立） |
| **X-08** | Ouchikh §3.3 + Gavish–Donoho 4/3（Gavish & Donoho 2014, DOI 10.1109/TIT.2014.2359492） | 加一条 RI2S 式重加权支撑更新作为**凸/贪心对照臂**（小规模最优参照） | 新对照臂实现（复用 E 已有 l1 工具链） | 待验证 | 是（对照表） |

### 3.3 明确不做（写入"不得声称"清单）

| ID | 内容 | 依据 |
|---|---|---|
| **N-01** | 不得把 Ouchikh 的 on-grid 性能数字当作**分数多普勒/off-grid** 性能参照 | Ouchikh §1.1/式 (8)（DOI 10.1049/cmu2.12469） |
| **N-02** | 不得声称"本文导频序列选择是最优的" | 同上 §4.1（PSO 为启发式） |
| **N-03** | 不得把 Ouchikh 的白噪声假设当作两项目的既定口径 | 同上 式 (12) vs Srivastava 有色噪声 |
| **N-04** | 不得直接引用其 Table 2 行序（抽取错位） | 本文件 §1.5 交叉验证记录 |

---

## 4. 待用户裁决项

1. **X-05 是否立为新的实验轮**（元素级 vs 行级）——需要两项目分别排期与冻结口径。
2. **X-07 相移补偿**是否与 E 项目既有的 ID 观测层工作合并为同一轮，避免重复。
3. **X-02 的护区单边结论**是否直接写入两项目论文的观测层小节（属可对外引用的外部验证）。

---

## 5. D 项目侧的具体落点（2026-11-30 只读核对后写入）

> D 侧现状要点（均来自实读，非推测）：`00_research/ALGORITHM_BASELINE.md`、`OPEN_ISSUES.md`、`VERIFICATION_LEDGER.md`、`01_algorithms/bgmrf_package/`、`02_channels/channel_index.csv`、`07_documents/开题报告/`。

### 5.1 与本篇直接相关的既有事实

| 事实 | 出处 | 对本篇的意义 |
|---|---|---|
| 噪声方差 `tau` **已知、不得学习、不得重抽** | `ALGORITHM_BASELINE.md` H1(455)、io_def(469)、init(477) | ⇒ X-04 在 D 侧是**改观测模型假设**，非加学习项 |
| 先验粒度**只有元素级**：BG（`tud_solve.m`，独立 Bernoulli–Gaussian）与 BG+MRF（`mcl_arm.m`）并列 | `ALGORITHM_BASELINE.md` 477–478 | ⇒ X-05 在 D 侧**缺行级一侧**，不能直接跑 |
| **无行级性能臂**；行级只有公式映射测试，自述"未跑性能仿真" | `项目迁移/docs/Fig2_V545_mrf_rowwise_report.md:3` | ⇒ 需先补行级臂 |
| MRF = loopy BP + M 步；**无显式支撑后验** | `TIV-003`（`OPEN_ISSUES.md:33`）；`modified_mrf/mcl_mstep.m` | ⇒ X-06 在 D 侧与 TIV-003 直接冲突，须先裁决 |
| 已有测量矩阵 **mutual coherence** 数值（EVA 0.4155 / ETU 0.2902），但**不是** Ouchikh 的 μ_avg | `项目迁移/docs/Fig2_PilotLimited_UAMP_BGMRF_v5_calval_report.md:16` | ⇒ X-01 是**新增指标**，不可混用既有 coherence |
| **无 GOMP/OMP/阈值法实现** | `01_algorithms/`、`项目迁移/` 全树无命中 | ⇒ X-08 在 D 侧从零实现 |
| **无 BCRLB**（全树 0 命中）；仅有经典无偏类 CRB 参考线 `τ_w·trace((ΦᴴΦ)⁻¹)/‖h‖²` | `项目迁移/docs/Fig2_V5600_eva_dev_report.md:9` | ⇒ 引用 Ouchikh/Gehlot 的 BCRLB 时不得说"本项目已有" |
| 整数格代理口径：4–13 被占格、与物理链相对误差 10–83%（均值 48%） | `OPEN_ISSUES.md` OI-008(198) | ⇒ N-01 在 D 侧尤其要守 |
| off-grid：名次 7 点中 4 点换序（差 ≤0.53 dB），代理地板高于各臂上报 NMSE | `VERIFICATION_LEDGER.md` CLM-NTN-012(570) | ⇒ 与 N-01 呼应，写论文时不可用 on-grid 文献给 off-grid 背书 |
| 开题报告最新 docx（`11.3开题报告_信道图与算法性能及参数修订版_20261104.docx`）30 条参考文献中 **Ouchikh 出现 0 次**；PPT 引的是**另一篇** Ouchikh 2023（Phys. Commun.，叠加导频） | docx 段落 280–310；`07_documents/开题答辩PPT/deck_text.txt:337` | ⇒ 本篇属**尚未被引用的新引用**，须注意与 PPT 那篇区分 |
| "BG+MRF 提升 OTFS 信道估计"**本身不可发表**；推荐定位是把结构先验净贡献从边际稀疏率剥出 | `07_documents/BG-MRF_结构先验生效条件与可发表定位_文献调研_20261126.md` §0(9–24) | ⇒ 本篇的所有落地项必须服务于该定位，否则不予采纳 |

### 5.2 D 侧落地动作（按优先级）

| ID | 动作 | 落点 | 证据等级 | 进论文 |
|---|---|---|---|---|
| **D-01** | 把本篇登记进开题报告参考文献（与 PPT 的 Ouchikh 2023 区分） | `07_documents/开题报告/11.3开题报告_..._20261104.docx` 参考文献段（段落 280–310） | 文献声称 | 是 |
| **D-02** | 登记 D 侧缺口条目：导频布局准则缺失 / 噪声白性实测缺失 / BCRLB 缺失 / OMP-阈值类异族对照缺失；元素级 vs 行级未同族消融 | `00_research/OPEN_ISSUES.md`（状态汇总前插入 `OI-016…`、`TIV-008`） | 待验证 | 否（内部） |
| **D-03** | 给 `04_项目启发与映射/20_actionable_for_project.md` 每条补"**D 侧落点**"列（现只有 E 侧路径） | `SHARED_LITERATURE/04_项目启发与映射/20_actionable_for_project.md` §0.1/P1-1/P1-13/P2-3 | — | 否（内部） |
| **D-04** | 实现 **μ_avg 计算**（Ouchikh 式 (32)）作为新指标，与既有 mutual coherence 并列但**不混用** | `01_algorithms/` 或 `08_tools/` 新脚本 | 文献声称（定义）+ 本项目实测 | 是（方法节） |
| **D-05** | 若采纳 X-05，先补**行级性能臂**（行级 MRF 变体），再与 BG/BG+MRF 做同族消融 | 新 `ALG-…` 基线条目 + `01_algorithms/bgmrf_package/docs/ARM_TABLE.md`（包内唯一事实源） | 待验证 | 是（若成立） |
| **D-06** | X-06（均值场耦合）**先在 TIV-003 下裁决**，不通过则只进 related work | `00_research/OPEN_ISSUES.md` TIV-003 | 待裁 | 否 |

> D 侧同类交付物参照：`项目迁移/docs/论文精读_信道模型参数与算法借鉴_20261112.md`（含 `VERIFIED/REPORTED_ONLY/INFERRED` 证据分级 + "可借鉴项 × 病灶 × 本项目现状"表），本文件与其同形。

---

## 6. E 项目侧的具体落点（2026-11-30 只读核对后写入）

> E 侧现状要点（均来自实读，非推测）：`01_constraints/00_dd_research_idea.md`、`02_research/algorithms/11_baseline_a_uamp_bgm_bp_mf.md`、`02_research/observation_design/03_guard_and_overhead.md`、`src/+ntn/+obs/ep_pilot_mask.m`、`src/+ntn/+est/`、`08_decisions/DECISIONS.md`、`08_decisions/OPEN_ISSUES.md`。

### 6.1 与本篇直接相关的既有事实

| 事实 | 出处 | 对本篇的意义 |
|---|---|---|
| **P1-1 已在册且未裁决**："引入导频矩阵的**平均互相非相干性**诊断（Ouchikh Table 2），作为 EP 布局的第二准则"，落点 `02_research/observation_design/03_guard_and_overhead.md` | `08_decisions/OPEN_ISSUES.md` L83（⏳ 仍开放） | ⇒ **X-01 在 E 侧是既有待办的字面落点**，本篇提供数值与定义，不是新开题 |
| 已有 `tools/run_pilot_block_sweep.m` 含 `mu_pilot` 量，但那是**导频自相关归一化峰值**（一维量），**不是** μ_avg 那种列间互相非相干性 | `tools/run_pilot_block_sweep.m` L1–20 header | ⇒ X-01 是**新增指标**，不可与 `mu_pilot` 或 D 侧 mutual coherence 混用 |
| `src/+ntn/+obs/ep_pilot_mask.m` **只有掩码 + 护区 + 格数计数**，无任何质量指标（无 SNR、无非相干性、无模糊函数指标） | `ep_pilot_mask.m` L1–98 | ⇒ X-01 的代码落点明确 |
| **开销口径不一致**：`ep_pilot_mask.m` L98 `overhead = pilot_cells/(M*N)`（不含护区）vs `guard_region_plan.m` L153 `(pilots+guard)/total`（含护区）vs `03_guard_and_overhead.md` L49（含护区） | 三处 | ⇒ 引用任何"开销%"必须先声明口径 |
| 硬约束：**行级支撑不得替换为元素级**；`00` §3.3 L187 当前主模型不含显式元素级离散混合标签；§7 L433 变体表已有"元素级混合标签模型"一行但**无推导无实现** | `01_constraints/00_dd_research_idea.md` §3.2 L157 / §3.3 L187 / §7 L431–439 | ⇒ X-05/X-06 在 E 侧必须走 §7 的**独立模型变体 + 独立对照实验**流程（§7 L441–449 列 7 项），不得混入主线 |
| §13 建议比较的基线只有 4 个**同族**基线（行级 t_d 消融 / Oracle / 岭回归 / 全行），**无任何跨方法基线**；§8.3 评估指标表**无 CRLB/BCRLB 项** | `11_baseline_a_uamp_bgm_bp_mf.md` §13 L483–488 / §8.3 L488–496 | ⇒ X-08 与 BCRLB 缺口在 E 侧同样成立 |
| **OMP/GOMP/CoSaMP/LASSO/I2S/RI2S/MCMC/Gibbs 全部仅存在于文献笔记层，无代码**；阈值法被定为"保留为对照基线（P1-13）"但未实现 | `20_actionable_for_project.md` L675–695、P1-13 | ⇒ X-08 在 E 侧同样是"待实现" |
| **无 CRLB/BCRLB 代码与指标项**；仅文献笔记有公式（Gehlot §4.1、刘飞 §4.4） | 全库 grep | ⇒ 同 D 侧 |
| **P0-4 对既定波形已闭合**（Dirac 严格白 0.984/0.987/0.988；rect L=32 与 gauss L=32 有色 1.617/1.583） | `DECISIONS.md` D-022 L251；`tools/check_noise_covariance.m` | ⇒ **与 Ouchikh 的白噪声 + 相移补偿互证**（见 C2 更新） |
| **端到端"时域白 → DD 域白"实测缺失**；`06_results/audits/06_observation_audit.md` §5.2 第 5 条自陈"真实噪声在时域白，经解调后在 DD 域并非严格白"；`11_baseline…md` §4.1 第 7 项验证清单至今未闭合 | `06_observation_audit.md` L254–255；`11_baseline…md` L74 | ⇒ X-04 在 E 侧的正确落点不是"加学习项"，而是**补端到端白性校验**（噪声已在 DD 域加 ⇒ 近似未验证） |
| 护区几何：**时延支撑单边（从 0 起）**，直接决定保护区形状；口径 (A) 下多普勒保护区须覆盖**整个多普勒轴** | `03_guard_and_overhead.md` L30、L7–12、L40–45 | ⇒ X-02 在 E 侧**部分成立**：时延单边与 Ouchikh 一致；多普勒侧因口径 (A) 而**比论文更宽**，不可写成"与论文一致" |
| 口径 (A) 下 `column_full`/`lattice` 不可行，唯一可行 `block`，开销 17.5%–50.4%；EP 布局本轮未决定、保持参数化 | `03_guard_and_overhead.md` §4.1/§4.2/§6 L116–138 | ⇒ Ouchikh 的导频判据只能作为 `block` 布局的**第二准则**，不能用于复活 `column_full` |
| `cp_samples>0` 时 `ep_matrix_model.m` 显式报错（(D18) 被破坏）；而已定"CP=1 符号" | `DECISIONS.md` D-021 L228；`03_guard_and_overhead.md` L118 | ⇒ X-07（相移补偿）若要做，必须先解决 CP 与矩阵接口的冲突 |

### 6.2 E 侧落地动作（按优先级）

| ID | 动作 | 落点 | 证据等级 | 进论文 |
|---|---|---|---|---|
| **E-01** | 实现 μ_avg（非相干性）诊断，作为 EP 布局第二准则；**与既有 `mu_pilot`（自相关峰值）严格区分** | `src/+ntn/+obs/ep_pilot_mask.m` L96–98 的 `info` 增加 `mu_avg`；新增 `src/+ntn/+diag/check_pilot_incoherence.m` | 文献声称（定义）+ 本项目实测 | 是（方法节"导频设计判据"） |
| **E-02** | 在 P1-1 下补齐：把 μ_avg 实测值填入 §6 对照表（L129–138），并在 L125「EP 布局本轮未决定」处追加指针 | `02_research/observation_design/03_guard_and_overhead.md` §6 | 本项目实测 | 是 |
| **E-03** | 统一开销口径（`ep_pilot_mask.m` L98 vs `guard_region_plan.m` L153），或新增独立字段避免破坏既有调用方 | `src/+ntn/+obs/ep_pilot_mask.m` L98 | 本项目实测 | 否（内部一致性） |
| **E-04** | 给 §13 基线清单补**跨方法基线分档**（阈值法（需 SNR_p ≥ 30 dB）/ OMP / GOMP / SoBaP），逐条标注"已实现 / 仅文档 / 待实现"；§8.3 补 CRLB/BCRLB 基准行 | `02_research/algorithms/11_baseline_a_uamp_bgm_bp_mf.md` §13 L483–488、§8.3 L488–496（镜像 `00_dd_research_idea.md`） | — | 是（对照表 + 局限） |
| **E-05** | 元素级（SoBaP 式）支撑后验作为**独立模型变体**：补变体定义与推导骨架，新增 `src/+ntn/+est/baseline_sparse_elementwise.m`（同 `baseline.m` 接口风格） | `01_constraints/00_dd_research_idea.md` §7 L431–439；`11_baseline…md` §9.2 后增 §9.5 | 待验证 | 是（若成为卖点） |
| **E-06** | 补"时域白 → DD 域白"端到端实测（含 CP>0 情形），闭合 `11_baseline…md` §4.1 第 7 项与 `06_observation_audit.md` §5.2 第 5 条 | `tools/check_noise_covariance.m` 新增项；`08_decisions/OPEN_ISSUES.md` P0-4 L75「CP 边界效应未测」 | 待验证 | 是（观测层严谨性） |

> E 侧 P0-4 遗留（`OPEN_ISSUES.md` L75）：**换 DPS/矩形/高斯脉冲（P2-6）必须重做白化或改用彩色噪声模型；CP 引入的边界效应未测** ⇒ E-06 与 X-04 合并执行，不再单开噪声学习实验。
> E 侧 P1-17（off-grid 虚拟网格 + 线性近似 + Armijo）**从未激活**（P0-1 已选口径 (A)）⇒ 与 N-01 一致，写作时不得把它写成"本项目已有 off-grid 估计器"。

---

## 7. 两项目合并后的最终动作清单（第一篇收口）

| 优先级 | ID | 动作 | 项目 | 依据（可引） | 进论文 |
|---|---|---|---|---|---|
| P0 | X-01 / E-01 / D-04 | **μ_avg 指标落地**（E 侧进 `ep_pilot_mask.info` + `check_pilot_incoherence.m`；D 侧新脚本），并与既有 coherence / `mu_pilot` 严格区分 | 双 | Ouchikh 2022 §4.1 + Table 2（DOI 10.1049/cmu2.12469） | 是 |
| P0 | X-02 | 护区单边几何的**外部验证**写入观测层文档（E 侧注明多普勒侧因口径 (A) 比论文更宽） | 双 | Ouchikh 2022 §1.1 + 式 (8) | 是 |
| P0 | E-06 | 端到端白性校验（含 CP>0），闭合 §4.1 第 7 项 | E | Ouchikh 2022 式 (12) 与 E 侧 D-022 互证 | 是 |
| P1 | X-05 / E-05 / D-05 | **元素级 vs 行级同族消融**（E 侧走 §7 独立模型变体；D 侧需先补行级性能臂） | 双 | Ouchikh 2022 式 (20)/(22)/(28) | 是（若成立） |
| P1 | X-08 / E-04 | 跨方法基线分档清单 + CRLB/BCRLB 基准缺口登记 | 双 | Ouchikh 2022 §3.3/§3.5；Gavish–Donoho 2014 DOI 10.1109/TIT.2014.2359492 | 是（对照表） |
| P2 | X-03 | μ_avg 启发式优化的边界写入 related work（注明 PSO 无最优性保证） | 双 | Ouchikh 2022 §4.1 | 是 |
| P2 | X-04 | 噪声方差自适应：**仅登记为开放问题**，不进主线（D 侧 `tau` 已冻结为已知） | 双 | Ouchikh 2022 附录 A.8 | 是（未来工作） |
| P2 | X-07 | 相移补偿：先解决 CP 与矩阵接口冲突，再做补偿/不补偿对照 | E（+D） | Ouchikh 2022 式 (12)/(13) | 若成立 |
| P2 | D-01 / D-02 / D-03 | D 侧：补开题报告引用、登记 OI-016/TIV-008、给行动清单补"D 侧落点"列 | D | 本篇 | 否（内部） |

---

## 8. 引用格式（可直接粘贴）

```bibtex
@article{ouchikh2022otfs,
  author  = {Rabah Ouchikh and Abdeldjalil Aissa-El-Bey and Thierry Chonavel and Mustapha Djeddou},
  title   = {Sparse channel estimation algorithms for {OTFS} system},
  journal = {IET Communications},
  volume  = {16},
  pages   = {2158--2170},
  year    = {2022},
  doi     = {10.1049/cmu2.12469},
  note    = {全文开放获取 (CC-BY)}
}
```

正文引用式样：
- "Ouchikh 等将 OTFS 的 DD 域信道估计完整表述为稀疏支撑与增益的联合恢复问题，并给出基于均值场变分与 VB-EM 的 SoBaP 算法 [Ouchikh et al., IET Commun. 2022, DOI: 10.1049/cmu2.12469]。"
- "导频序列按观测矩阵 A 的平均互相非相干性 μ_avg 选取，PSO 优化将其由 CAZAC 的 0.047 降至 0.024 [同上, Table 2]。"
