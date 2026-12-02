# LIT-E-024 · Zheng et al. 2026（IEEE TCOM）· 深度精读与落地规划

> **文献标识（引用即用）**：S. Zheng, S. Wu, H. Jia, Z. Ji, A. Xiao, L. Kuang,
> "**Attention-Enhanced OAMP: An Unrolled Channel Estimation Network for Massive
> MIMO-OTFS LEO Satellite Systems**",
> *IEEE Transactions on Communications*, vol. 74, pp. **154–169**, 2026.
> **DOI: 10.1109/TCOMM.2025.3618703**（Crossref 核对，2026-12-01）。
>
> **本地原文**：`SHARED_LITERATURE/01_论文原文/LIT-E-024_zheng2026_attention_oamp_unrolled_leo.pdf`
> （SHA-256 `114a1aee…`，2 445 842 字节，**16 页**，IEEE 正式排印版，页眉 `VOL. 74, 2026`）。
> **页码口径**：**PDF 页 = 印刷页 − 153**（印刷 154 = PDF p1 … 169 = PDF p16）。
> **抽取文本**：`<TMP>\e024_layout.txt`；**渲染图**：`<TMP>\e024/e024_p1…p16.png`。
> ⚠ 本篇**没有批注版** ⇒ 阅读重点由原文自身与既读篇目的融合决定。
>
> **本篇在项目里的位置**：**我们 BG+MRF 的直接邻居**（同样 BG 先验 + OAMP/MS 迭代 + DDA 维稀疏），
> 但**先验参数的"学法"根本不同**（他们＝离线/逐层训练的**网络参数**；我们＝**贝叶斯 EM/M 步在线更新**）。
>
> **证据等级**：**文献声称**（本篇的模型/网络/理论/数值）＋ **本项目事实**（我们的学习机制与 DDA 维取舍）。

---

## 0. 三条硬结论

### 0.1 ★★★ 他们也用 **BG 先验 + OAMP** ⇒ 但**先验参数的"学法"与我们根本不同** ⇒ 这是「学先验」这一族最需要写清的一列

印刷 155（PDF p2）贡献二逐字：

> "Based on the established model and **circular convolution property of pilot matrix**, we propose a **model-driven
> multi-measurement vector (MMV) OAMP based CE network**. Specifically, we exploit a *a priori* distribution to
> accurately characterize the structured sparsity. We further develop a **Bernoulli-Gaussian unrolled OAMP network
> (BG-OAMPNet)**, where a **minimum mean square error (MMSE) denoiser under BG priors with learnable parameters** is
> integrated in each layer, and these parameters are updated by a **layer-by-layer training strategy**."

⇒ ⇒ **结构上与我们高度相似**：BG（Bernoulli–Gaussian）先验 + OAMP/MS 型迭代 + DDA 维结构化稀疏 + 导频矩阵的循环卷积性质
⇒ ⇒ **差别只有一处、但很关键**：**他们的先验参数是"可学习参数"，用逐层训练（backprop）更新；我们的是后验超参，用 EM/M 步（贝叶斯准则）在线更新**
⇒ ⇒ ⇒ **⇒ F-49 对照表要补的正是「怎么学」这一列**（X-177、H-96、F-50）。

### 0.2 ★★ 我们算子/导频的出处**又添第三篇**，而整条线的结构比单篇更重要

- 本文贡献二开头：「**circular convolution property of pilot matrix**」⇒ ⇒ 与 LIT-E-022 的 `Z_{c,W}` 块循环拼接、
  LIT-E-026 的 Proposition 1（相位补偿周期卷积）**同族** ⇒ ⇒ **我们 DD 算子/导频的文献出处现在有三篇**（X-178）。
- 本文相关工作逐字点出了整条线：Raviteja [6]「integrated pilots and data within a single OTFS symbol, and adopted a
  **threshold-based method** for CE」· Shen [7]「**3D simultaneous OMP** algorithm via exploiting sparsity in the DDA domain」·
  Shen [1]「**SBL and covariance-free** method for joint CE and device activity detection in grant-free random access with OTFS」·
  Wei [8]「**2D off-grid sparse Bayesian learning** … hyper-parameters are updated by calculating the conditional posterior」·
  Liu [10]「**EM-VB** scheme to estimate uplink channel parameters」。
  ⇒ ⇒ ★★ **⇒ 这五篇 + 本文构成一条清晰的「EP / DDA 域 OTFS 信道估计」演进线**（X-179、F-50）
  ⇒ ⇒ **⇒ 而这条线的每一篇都做的是：角度/多普勒维结构、导频布局、或"用训练/EM 学分布"，没有一篇做 DD 域的空间耦合先验**
  ⇒ ⇒ ⇒ **⇒ 我们所在的那一格（DD 域空间耦合 + 贝叶斯超参在线学习）在这条线上是空的** ⇒ ⇒ ⇒ **⇒ 这是比任何单篇都强的结构性定位证据**（X-179、TIV-019）。

### 0.3 ★ 他们的理论工具与 E-016 互补：**fixed-point ⇒ 线性收敛率**（不是标量 SE）

印刷 156（PDF p3）逐字：「we demonstrate that **SA-OAMPNet exhibits a linear convergence rate**」；理论走 **fixed-point theory**
⇒ ⇒ 与 LIT-E-016（Vila & Schniter，标量 state evolution）**形成「理论工具的一对**（X-180）
⇒ ⇒ **注意**：他们的收敛率是**对训练后网络**的收敛，不是对"学出来的先验是否正确"的保证 ⇒ ⇒ **与我们同样面临"学到的参数对不对"的问题**
（我们另有 LIT-E-016 的三条件、LIT-E-017 的顺序依赖、LIT-E-018 的塌缩阈值三条护栏）。

---

## 1. 本篇做了什么（一段话）

面向 **LEO 卫星 + OTFS + 大规模 MIMO（HAD）** 的下行信道估计：
① 给出**高机动信道模型**（LoS + NLoS 两条径，NLoS 为 Rician），并**推导 HAD-MIMO 在 DD 域的输入–输出关系**（式 1；DD 域信道按天线分块对角）；
② 把 **4D（时延/多普勒/方位/俯仰）CE** 化为利用 **DDA 维结构化稀疏**的信号恢复问题；
③ 提出 **BG-OAMPNet**：以 **BG 先验的 MMSE 去噪器**为每一层的模块，先验参数**可学习**、**逐层训练**；
④ 提出 **SA-OAMPNet**：在展开的 OAMP 网络里加**自注意力**（每层两条并行注意力图自适应探索稀疏）与**side information**（层间信息传递，**不引入额外参数**）；
⑤ 用 **fixed-point 理论**证明 SA-OAMPNet **线性收敛**；数值验证收敛率与 CE 性能。

---

## 2. 与两项目的逐项对照

| 本篇 | D 侧 | E 侧 | 判定 |
|---|---|---|---|
| **BG-OAMPNet**：BG 先验 + OAMP + 可学习先验参数 + 逐层训练 | 我们 **BG 臂**：BG 先验 + BP/EM + **贝叶斯后验更新超参** | 同左 | ★★★ **结构邻居，但学习机制不同**（X-177、H-96、N-145） |
| 「circular convolution property of pilot matrix」 | 我们的 DD 算子与块循环嵌入式导频 | 同左 | ★ **出处的第三篇印证**（X-178） |
| DDA 维 4D CE（时延/多普勒/方位/俯仰） | 我们只有 **DD 二维** | 同左 | ★ **我们取其二维子集**（X-179） |
| fixed-point ⇒ **线性收敛率** | 我们的收敛判据（残差门/学习门/概率门） | 同左 | ★ 理论工具互补；**它不保证"学到的先验正确"**（X-180） |
| side information 层间传递（不引入额外参数） | 我们用上一轮/上一帧信息加速 | 同左 | ★ 同族思路（X-180 附条、N-148） |
| 需要**训练数据**的网络 | 我们**无训练数据**、在线贝叶斯 | 同左 | ★ **不可直接比数**（N-146） |

---

## 3. 启发 / 冲突 / 融合

| ID | 内容 |
|---|---|
| **H-96** | **「学先验」的第三种学法**：网络训练（本文）· 贝叶斯 EM/M 步（E-016、我们）· 顺序/阈值类分析（E-017、E-018）⇒ ⇒ **「怎么学」应成为我们相关工作的一列** |
| **H-97** | **DDA 域结构这条线已被系统走完**（Raviteja 2019 → Shen 2019 → Fan 2025 → Shen 2025 → Zheng 2026）⇒ ⇒ **我们的空位是"DD 域空间耦合 + 贝叶斯超参"**，这比逐篇对比更有说服力 |
| **C-44** | 本文是**学习式**路线（需训练集、可离线训练、推理用展开网络）；我们是**无训练数据的在线贝叶斯**路线 ⇒ ⇒ 属**互补**，且各自有对方的短板（我们要泛化性，他们要训练数据） |
| **F-50** | **「EP / DDA 域 OTFS 信道估计」演进线（五篇）**：Raviteja 2019（EP+阈值）· Shen 2019（3D-SOMP + 块循环导频）· Fan 2025（DDA 域跟踪）· Shen 2025（MRF-BGM-AMP）· Zheng 2026（展开式 OAMP + 注意力）⇒ ⇒ 相关工作章可写成"**这条线的推进轴：从导频布局 → DDA 结构 → 跟踪 → 学习型推断**"，我们位于其**未覆盖的交叉点** |

---

## 4. 落地规划（X-177 … X-180）

| 落点ID | 结论（可写进论文） | 来源 | D 侧落点 | E 侧落点 | 证据等级 | 可否进论文 |
|---|---|---|---|---|---|---|
| **X-177** | **★ 我们的直接邻居，但「学法」不同（定位的关键一列）**：已有工作提出 **BG-OAMPNet**——把 **BG 先验的 MMSE 去噪器**嵌入展开的 OAMP 每一层，先验参数为**可学习参数**并由**逐层训练**更新；我们同样用 **BG 先验 + MS 型迭代**，但先验超参由**贝叶斯后验（EM/M 步）在线更新** ⇒ ⇒ **结构同源、参数学习机制相反** ⇒ ⇒ 相关工作必须写清这一列，否则会被读成同一件事 | 本篇印刷 155（贡献二） | 论文**相关工作章**（"学先验"对照表的"怎么学"列）+ 方法章先验更新小节 | E 侧相关工作 | 文献声称 + 本项目事实 | 是（**必写**） |
| **X-178** | **★ 我们的 DD 算子/导频的第三篇独立印证**：本篇明确以导频矩阵的「**circular convolution property**」为建模基础（贡献二），与 LIT-E-022 的 `Z_{c,W}` 块循环拼接、LIT-E-026 的 Proposition 1（相位补偿周期卷积）同族 ⇒ ⇒ **我们的 DD 观测层（平移 + 源格相位 + 块循环嵌入式导频）已有三篇独立出处** | 本篇印刷 155 + LIT-E-022 印刷 4210 + LIT-E-026 印刷 93 | 论文**观测层/方法章**（引出处而非自述） | E 侧观测层 | 文献声称 + 本项目事实 | 是 |
| **X-179** | **★ 结构性的定位证据（比单篇对比更强）**：**EP / DDA 域 OTFS 信道估计**已形成清晰演进线——Raviteja 2019（EP + 阈值）→ Shen 2019（3D-SOMP + 块循环导频）→ Fan 2025（DDA 域跟踪）→ Shen 2025（MRF-BGM-AMP）→ Zheng 2026（展开式 OAMP + 注意力）；**其中每一篇做的是导频布局 / DDA 维结构 / 跟踪 / 学习型推断，没有一篇做 DD 域的空间耦合先验** ⇒ ⇒ **我们所在的那一格是空的** | 本篇印刷 155 相关工作 + 本批四篇 | 论文**引言/相关工作**：先画这条线，再点出我们的交叉点 | E 侧相关工作 | 文献声称 | 是（**定位主证据**） |
| **X-180** | **★ 理论工具互补 + 两条提醒**：他们用 **fixed-point 理论**证 **SA-OAMPNet 线性收敛**，与 LIT-E-016 的**标量 state evolution** 形成一对；但其收敛率是**对训练后的网络**而言，**并不保证"学到的先验参数正确"** ⇒ ⇒ 我们同样面临该问题，而我们有三条护栏（E-016 的三条件、E-017 的顺序依赖、E-018 的塌缩阈值）；另其 **side information 层间传递（不引入额外参数）**与我们"用上一轮/上一帧信息加速"同族 | 本篇印刷 156 + LIT-E-016 | 论文**方法/局限章** | E 侧方法章 | 文献声称 + 本项目事实 | 是 |

### 不得声称

| ID | 内容 | 来源 |
|---|---|---|
| **N-145** | 不得把 **BG-OAMPNet** 说成"我们的先验学习"（**学习机制相反**：网络参数 vs 贝叶斯 EM/M 步） | X-177 |
| **N-146** | 不得把展开式网络与我们的迭代式算法**直接比数**（是否需要训练集、能否在线适应、目标量与场景都不同） | X-175 语境、§2 |
| **N-147** | 不得声称"DDA 维结构 / 导频布局"方向仍空白（E-022/E-024/E-025/E-026 已成线） | X-179、F-50 |
| **N-148** | 不得说"层间信息传递"是我们没有的东西（他们用 side information，我们用上一轮/上一帧信息，属同族思路） | X-180 |

---

## 5. 阅读边界（明示）

- 本轮**逐页渲染核对**了 PDF p1–p3（摘要、问题设定、贡献列表、§II 模型、理论口径与 fixed-point 声明），
  并用抽取文本通读全篇（16 页，§II–§V）；**未逐式推导**：网络各层的梯度公式、注意力图构造、附录证明。
- **未逐图读数**：Fig. 2–9 的 NMSE/收敛曲线未复核 ⇒ **本篇不含我们可引的具体数值**。
- 抽取文本**丢希腊字母与部分上下标** ⇒ 公式一律以渲染页为准。

---

## 6. BibTeX 与引用措辞

```bibtex
@article{zheng2026attentionoamp,
  author  = {Shuntian Zheng and Sheng Wu and Haoge Jia and Zhe Ji and
             Ailing Xiao and Linling Kuang},
  title   = {Attention-Enhanced {OAMP}: An Unrolled Channel Estimation Network
             for Massive {MIMO}-{OTFS} {LEO} Satellite Systems},
  journal = {IEEE Transactions on Communications},
  volume  = {74}, pages = {154--169}, year = {2026},
  doi     = {10.1109/TCOMM.2025.3618703},
  note    = {深读规划: 08_逐篇深读与落地规划/LIT-E-024_Zheng2026_深度精读与落地规划.md}
}
```

**正文措辞**

- 中文（学法差异）：*"已有工作把 Bernoulli–Gaussian 先验的 MMSE 去噪器嵌入展开的 OAMP 每一层，并以逐层训练更新可学习的先验参数 [Zheng et al., IEEE TCOM, 2026]；我们同样使用 BG 先验与迭代式推断，但先验超参由贝叶斯后验（EM/M 步）在运行中在线更新，无需训练数据。"*
- 中文（结构性定位）：*"EP 与 DDA 维结构这条线已形成清晰演进：嵌入式导频与阈值检测 → 三维结构化稀疏与块循环导频 → 角度–多普勒–时延域跟踪 → 角度维耦合的贝叶斯推断 → 展开式学习型推断 [Raviteja 2019; Shen 2019; Fan 2025; Shen 2025; Zheng 2026]；这些工作尚未处理 DD 域上的空间耦合先验。"*
- 英文：*"Prior work embeds an MMSE denoiser under Bernoulli-Gaussian priors in every layer of an unrolled OAMP network and updates the learnable prior parameters by layer-by-layer training [Zheng et al., IEEE TCOM, 2026]; we use the same BG prior and iterative inference but update the prior hyperparameters online from the Bayesian posterior (EM/M-step), without any training data."*
