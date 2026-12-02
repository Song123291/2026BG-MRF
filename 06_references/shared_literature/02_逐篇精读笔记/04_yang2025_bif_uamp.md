# 04 · Yang, Yang, Song, Yang — 三层 BIF-UAMP

> **UAMP-Based Hierarchical Sparse Channel Estimation for Massive MIMO with Antenna-Delay Correlation**
> *IEEE Communications Letters*（submitted / preprint）
> 河南工业大学 / 澳大利亚国立大学
> 原文提取：`03_literature/raw_text/yang2025_bif_uamp.txt`（**IEEE 双栏 + 公式密集，栏间交错、公式字符化严重**；
> 算法伪代码行与公式编号部分不可读，本笔记中标注「需回原 PDF 核对」）

---

> ⚠ **2026-12-01 逐页渲染核对后的更正（见 `08_逐篇深读与落地规划/LIT-E-004_Yang2025_深度精读与落地规划.md`）**
> 1. **式 (31) 原漏因子**：原文为 `B = π←·temp_{d,m} / (π←·temp_{d,m} + (1−π←))`，其中 `temp_{d,m}` 由式 (9) 定义；原抄录漏了 `temp`。**已更正。**
> 2. **式 (33) 原抄错**：原文为 `μ̂_{d,m} = ĥ_{d,m}·θ_{d,m} / v_{q_{d,m}}`（分子是 UAMP 输出的似然均值，分母是**似然方差** `v_{q_{d,m}}`）；原抄录写成 `q̂·θ/v_{d,m}`。**已更正。**
> 3. 补充：式 (34) `m^{MF}_{f_H→v}(v) ∝ Ga(v; B+1, B(|μ̂|²+θ))`（精度口径的闭式更新来源）、式 (25)–(27) 的 Beta 超参更新形式。
> 4. **★ 原文自身的内部矛盾（不是本笔记的错）**：式 (5) 为 `δ(s_{d,m})δ(h_{d,m}) + δ(1−s_{d,m})CN(h;0,v_{d,m}^{−1})`，即 **s=1 ⇒ h 恒为 0（非值）**；但式 (5) 下方正文写 "valued (i.e., s_{d,m}=1) or non-valued (i.e., s_{d,m}=0)"，**与公式相反**。式 (28)(29)(30)(37) 与式 (5) 自洽 ⇒ **以公式为准**（s=0 为"有值"）。已像素级裁剪核对（`07_抽取文本_辅助/渲染图_LIT-E-004/p0002_eq5_crop.png`）。
> 5. **版本提示**：库内 PDF 页眉为 `SUBMITTED TO IEEE COMMUNICATION LETTERS`（5 页预印本），**引用须注明是 submitted 版**；该文自己的参考文献 [13] 把 Song CL 版写成 "Oct. 2023"（实为 June 2023）。


## 1. 一句话概括

**UAMP** 解决观测矩阵病态问题（酉变换 + SVD），
**一阶马尔可夫链**刻画天线-时延域相邻元素的簇稀疏，
**Bernoulli-Gaussian** 刻画数值特征；
三层组成一个贝叶斯推断框架 BIF-UAMP，
用 **CRB** 验证达到理论界。

---

## 2. 系统模型

- 上行，BS：ULA \(M\) 天线，\(K\) 个单天线用户，OFDM，\(N\) 个子载波，
  其中 \(K<N\) 个子载波用于导频；
- 测量矩阵：

\[
\mathbf Y=\boldsymbol\Phi\mathbf H+\mathbf N
\tag{1}
\]

\[
\boldsymbol\Phi\overset{\text{def}}{=}\mathbf X\mathbf F,\qquad
\mathbf X=\mathrm{diag}(\mathbf x)\in\mathbb C^{K\times K},\quad
\mathbf F\in\mathbb C^{K\times D},\quad
F_{k,d}=e^{-j2\pi p_k(d-1)/N}
\]

- \(\mathbf H=[\mathbf h_1,\dots,\mathbf h_M]\in\mathbb C^{D\times M}\)，
  \(\mathbf h_m\) 是第 \(m\) 根天线的 CIR，\(D=\lfloor\tau_{\max}/T_s\rfloor\)；
- 噪声 \(\mathbf n_m\sim\mathcal{CN}(0,\sigma^{-1}\mathbf I_K)\)；
- **信道在天线-时延域稀疏**：\(\mathbf h_m\) 的非零元个数 ≤ \(D\)。

> **★ 与本项目的结构对照**
>
> | | Yang et al. | 本项目 |
> |---|---|---|
> | 观测 | \(\mathbf Y\in\mathbb C^{K\times M}\)（K 导频 × M 天线） | \(\mathbf Y\in\mathbb C^{K\times N}\)（K 导频 × N 多普勒） |
> | 未知 | \(\mathbf H\in\mathbb C^{D\times M}\)（时延 × 天线） | \(\mathbf H\in\mathbb C^{M\times N}\)（时延 × 多普勒） |
> | 稀疏维度 | **天线-时延** | **时延-多普勒** |
> | "列"含义 | 1 根天线 | 1 个多普勒列（即 1 个多普勒频点的一整列时延） |
>
> **→ 本项目的 K×N 观测 / M×N 未知，与论文的 K×M 观测 / D×M 未知是同一个代数形状**，
> 差别只在"列"的物理含义（多普勒 vs 天线）。
> **这意味着 Yang 的 UAMP 实现可以逐行对照迁移到本项目。**

---

## 3. ★ 第一层：UAMP 的 SVD 酉变换（本项目 `02_research/algorithms/11_baseline_a_uamp_bgm_bp_mf.md` §8 的出处）

\[
\boldsymbol\Phi=\mathbf U\boldsymbol\Lambda\mathbf V
\;\Longrightarrow\;
\mathbf R=\mathbf A\mathbf H+\mathbf N
\tag{2}
\]

\[
\mathbf R\overset{\text{def}}{=}\mathbf U^H\mathbf Y,\qquad
\mathbf A\overset{\text{def}}{=}\mathbf U^H\boldsymbol\Phi=\boldsymbol\Lambda\mathbf V
\]

**动机（论文原话）**：\(\boldsymbol\Phi\) 的病态会造成收敛退化与精度损失；
SVD 酉变换稳定估计过程、提升鲁棒性。

> **★ 与本项目对照**：`02_research/algorithms/11_baseline_a_uamp_bgm_bp_mf.md` §8 写的是
> \(\mathbf A=\mathbf U\mathbf\Lambda\mathbf V^H\)，\(\mathbf R=\mathbf U^H\mathbf Y\)，
> \(\tilde{\mathbf A}=\mathbf U^H\mathbf A\)。**与论文一致**（\(\mathbf V\) 与 \(\mathbf V^H\) 只是记号差异）。
>
> **注意**：论文写的 \(\mathbf A=\boldsymbol\Lambda\mathbf V\) **没有 \(\mathbf V^H\)**，
> 而本项目写 \(\mathbf V^H\)。两者差一个酉矩阵：
> - \(\mathbf A=\boldsymbol\Lambda\mathbf V\)：左奇异向量已消去，**行正交**（\(\mathbf A\mathbf A^H=\boldsymbol\Lambda\boldsymbol\Lambda^H\) 对角）；
> - \(\mathbf A=\boldsymbol\Lambda\mathbf V^H\)：**列正交**（\(\mathbf A^H\mathbf A=\mathbf V\boldsymbol\Lambda^H\boldsymbol\Lambda\mathbf V^H\)）。
>
> **★ 这不是笔误，是实现选择，必须核对**：
> 论文的 Algorithm 1 输入写的是 "R and A, where R = U^H Y, A = U^H Φ = ΛV"，
> 而本项目 §8 写 "Ã = U^H A"。**两处需要统一**，
> 因为它决定了 UAMP 迭代里 \(\mathbf A^H g\) 与 \(\mathbf A\mathbf A^H\) 的取法。
> → 见 `03_literature/project_mapping/20_actionable_for_project.md` P0-3。

### 3.1 UAMP 模块的迭代（Algorithm 1 Part I，行 5–16；★ 需回原 PDF 核对）

提取出的可辨识部分（**这是标准的 AMP/UAMP 形式**）：

| 行 | 提取到的内容 | 含义 |
|---|---|---|
| 9 | \(\tau_m = 1/(v_m^p\sigma^{-1}+1)\) | 等效噪声方差 |
| 10 | \(g_m=\tau_m(r_m-\hat p_m)\) | 后验残差 |
| 11 | \(v_m^q \sim (1/D)\lambda^H\tau g\) | 后验方差传播 |
| 12–13 | \(\hat p_m=\cdots A\hat h\cdots\) | 先验均值回代 |
| 14 | \(\hat h_d=\hat p_d-\cdots\) | 线性估计 + 收缩 |

> **★ 建议**：本项目实现 UAMP 时，直接按 **AMP 的标准三步**
> （后验方差 → 残差 → 线性估计 → 去噪）写，不要照抄 PDF 的排版，
> 因为 PDF 的公式被提取器打散了。
> 同时把"取 \(\mathbf A=\boldsymbol\Lambda\mathbf V\) 还是 \(\boldsymbol\Lambda\mathbf V^H\)"
> 这一条明确写进 `02_research/algorithms/11_baseline_a_uamp_bgm_bp_mf.md` §8。

---

## 4. 第二层与第三层：稀疏结构 + 数值特征

### 4.1 BG + 一阶 MC 先验（★ 与本项目的关键对照）

\[
p(\mathbf H\mid\mathbf S,\mathbf V)
=\prod_{d=1}^{D}\prod_{m=1}^{M}
\Big[\delta(s_{d,m})\delta(h_{d,m})
+\delta(1-s_{d,m})\mathcal{CN}(h_{d,m};0,v_{d,m}^{-1})\Big]
\tag{5}
\]

\[
p(\mathbf S)=\prod_{d=1}^{D}p(s_{d,1})\prod_{m=2}^{M}p(s_{d,m}\mid s_{d,m-1})
\tag{6}
\]

- \(s_{d,m}\in\{0,1\}\)：**MC 状态**，沿**天线维度** \(m\) 的一阶转移
  （\(p^0_1\)：\(s=0\mid s=1\)；\(p^1_0\)：\(s=1\mid s=0\)）；
- 转移概率的先验是 **Beta**：
  \(p(p^0_1)=\mathrm{Be}(p^0_1;c_d,\varsigma_d)\)，\(p(p^1_0)=\mathrm{Be}(p^1_0;e_d,f_d)\)；
- \(p(\mathbf V)=\prod_{d,m}p(v_{d,m})\)，\(p(v_{d,m})=\mathrm{Ga}(v_{d,m};\epsilon_{d,m},\eta_{d,m})\)。

### 4.2 ★★ Gamma again：论文用精度，项目用方差

论文的 \(\mathbf V\) 是**精度**（\(\mathcal{CN}(h;0,v^{-1})\)），Gamma 作用在 \(v\) 上，
更新式（Eq. 35–36，★ 需回 PDF 核对）：

\[
\hat\epsilon_{d,m}=\epsilon_{d,m}+B_{h_{d,m},s_{d,m}}
\]

\[
\hat\eta_{d,m}=\eta_{d,m}+B_{h_{d,m},s_{d,m}}\big(|\hat\mu_{d,m}|^2+\theta_{d,m}\big)
\]

**→ 与 Song et al. 同样的问题**：Gamma-on-precision ⇒ 闭式更新存在。
**→ 本项目 Gamma-on-variance ⇒ GIG ⇒ 无闭式 ⇒ 走 `02_research/algorithms/11_baseline_a_uamp_bgm_bp_mf.md` §7 的辅助 MAP 路线。**
**两篇 B-TSGM/BG 文献都无法给本项目提供闭式方差更新。**

### 4.3 联合信念（★ 与本项目的后验结构直接可比）

论文的"合并信念"（HMP 规则 Eq. 8）：

\[
b(h_{d,m},s_{d,m})=
(1-B^{h_{d,m},s_{d,m}})\delta(s_{d,m})\delta(h_{d,m})
+B^{h_{d,m},s_{d,m}}\delta(1-s_{d,m})\,\mathcal{CN}(h_{d,m};\hat\mu_{d,m},\hat\theta_{d,m})
\tag{30}
\]

\[
B^{h_{d,m},s_{d,m}}=\frac{\Leftarrow\pi_{d,m}\,temp_{d,m}}{\Leftarrow\pi_{d,m}\,temp_{d,m}+(1-\Leftarrow\pi_{d,m})}
\tag{31}
\]

\[
\hat\theta_{d,m}=\Big(v_{d,m}^{-1}+\hat\epsilon_{d,m}/\hat\eta_{d,m}\Big)^{-1},
\qquad
\hat\mu_{d,m}=\hat h_{d,m}\hat\theta_{d,m}/v_{q_{d,m}}
\tag{32,33}
\]

**最终输出**：

\[
b(h_{d,m})=(1-B^{h_{d,m}})\delta(h_{d,m})+B^{h_{d,m}}\mathcal{CN}(h_{d,m};\hat\mu_{d,m},\hat\theta_{d,m})
\tag{38}
\]

\[
\hat h_{d,m}=B^{h_{d,m}}\hat\mu_{d,m},\qquad
v_{h_{d,m}}=B^{h_{d,m}}\big(|\hat\mu_{d,m}|^2+\hat\theta_{d,m}\big)-|\hat h_{d,m}|^2
\tag{39,40}
\]

> **★ 与本项目对照**（`02_research/algorithms/11_baseline_a_uamp_bgm_bp_mf.md` §9.4）：
>
> | | 论文 | 本项目 |
> |---|---|---|
> | 信念形式 | \((1-B)\delta(h)+B\,\mathcal{CN}(h;\mu,\theta)\) | \(q_d\big[w^{(s)}\mu^{(s)}+w^{(l)}\mu^{(l)}\big]\)，二阶矩同理 |
> | 零态质量 | 由 \(B\) 与 \(\Leftarrow\pi\) 决定 | 由 \(q_d\) 决定 |
> | 数值成分 | 1 个 | **2 个**（小/大方差）+ 数值责任 \(w^{(s)},w^{(l)}\) |
>
> **论文是"二分量"（δ + 1 个高斯），本项目是"三分量"（δ + 2 个高斯）。**
> 项目更复杂，但**多出来的那一维正是为了区分"近零"与"非零"**——
> 而 Song et al. 恰恰证明了这个区分是必要的。
> **→ 三分量结构在本项目里是有文献依据的，不是过度设计。**

### 4.4 MC 信念的更新（★ 值得借鉴的形式）

论文用 \(B_{00},B_{01},B_{10},B_{11}\) 四个联合状态质量来写 MC 信念（Eq. 21）：

\[
b(s_{d,m},s_{d,m-1})=\frac{1}{\rho_{d,m}}\Big[
B_{00}\delta(s)\delta(s)+B_{01}\delta(1-s)\delta(s)+B_{10}\delta(s)\delta(1-s)+B_{11}\delta(1-s)\delta(1-s)
\Big]
\]

> **本项目没有 MC，所以这条不迁移。**
> 但它展示了"**把二值状态的所有联合组合显式列出**"的写法——
> 本项目的行级 \(t_d\) 只有单个二值量，没有联合组合问题。**无需引入。**

---

## 5. 复杂度

\[
O\big(T\,M\,D\,(K+1)\big)
\]

- \(T\) = 迭代次数；
- 与 HB-VBI 的 \(O(MD(K+1))\)、SBL/PC-SBL 相同量级；
- **无矩阵求逆**（只有矩阵乘 + 一次 SVD）。

> **★ 与本项目的对照**：本项目的 UAMP 需要对 \(\mathbf A\in\mathbb C^{K\times M}\) 做 SVD，
> 成本 \(O(K^2M)\)，**每轮迭代之外的一次性成本**。
> 若 \(K\) 较大（如 `column_full` 布局 \(N_p=16\) ⇒ \(K=16M=8192\)，M=512），
> **SVD 的代价 \(O(K^2M)=O(8192^2\cdot512)\) 是不可接受的**（≈ 3.4e10 flops）。
>
> **★ 这是一个必须处理的工程问题**：
> - (i) `otfs_operator` 明确说算子**从不物化为稠密矩阵**，
>   所以 \(\mathbf A\) 的 SVD 无法直接算；
> - (ii) 若 \(\mathbf A\) 有结构（partial DFT 风格），可以用 **FFT-based SVD**
>   或 **Gram 矩阵的快速特征分解**；
> - (iii) 或者**放弃显式 SVD**，用带阻尼的 AMP + 结构化 \(\mathbf A\) 乘法代替。
>
> → 见 `03_literature/project_mapping/20_actionable_for_project.md` P0-3（与 §3 的 \(\mathbf V\) 记号问题合并处理）。

---

## 6. 仿真与结论

| 参数 | 值 |
|---|---|
| 天线数 \(M\) | 256 |
| 载频 | 6 GHz |
| 总子载波 \(N\) | 256 |
| 导频子载波 \(K\) | 24（扫描 16 → 64） |
| 信道生成 | **在 3GPP SCM 中植入 birth-death 过程** 生成 CIR |
| 指标 | \(\mathrm{NMSE}=\|\hat{\mathbf H}-\mathbf H\|_F^2/\|\mathbf H\|_F^2\) |
| 基线 | SBL、PC-SBL、HB-VBI、**CRB** |

**结论**：

1. **收敛速度**（Fig. 2a）：SBL / PC-SBL 收敛更快但精度更差；
   本算法收敛速度与 HB-VBI 相当，**NMSE 最低**。
2. **NMSE vs SNR**（Fig. 2b）：全 SNR 区间最优，**逼近 CRB**。
3. **NMSE vs 导频子载波数**（Fig. 2c）：\(K\) 从 16 增到 64，各方法都改善；
   **本算法在所有 \(K\) 下都最优**，且**在较小 \(K\) 下仍保持高精度**。

> **★ 结论 3 直接对应本项目的一个核心风险**：
> 本项目的导频数 \(K\) 由 EP 布局决定，可能不大；
> 论文说明"结构化方法在少导频下优势更大"（因为超参更少）。
> **→ 与 Srivastava 的"欠定下 RG-BL 仍最优"是同一个结论的两次独立验证。**
> 这条应当作为本项目论文的核心卖点之一：**在少导频/欠定工况下，
> 行级结构化先验相对元素级先验的优势最大**。
>
> **★ 论文的"birth-death 过程"值得注意**：它让散射体的出现/消失是随机的，
> 因此簇的可见性随时间变化——论文指出这正是"变分消息传递与层次块模型
> 在导频有限或簇可见性变化时收敛性无保证"的原因。
> 本项目 NTN-TDL 的时延支撑是**固定**的（每个剖面的占据行不变），
> **所以本项目的"簇可见性变化"问题不存在**，这是本算法可以借鉴的一个有利条件，
> 但也意味着**本项目的验证场景比论文更简单**，
> 建议补一个"支撑随帧变化"的场景做泛化检验。

---

## 7. 对本项目的可用结论（摘要）

| 编号 | 结论 | 落点 |
|---|---|---|
| P0-3 | UAMP 的 SVD 形式（\(\Lambda\mathbf V\) vs \(\Lambda\mathbf V^H\)）必须与"算子不物化"一起解决 | `02_research/algorithms/11_baseline_a_uamp_bgm_bp_mf.md` §8 |
| P1-8 | 三分量信念（δ + 2 高斯）的文献依据 | 论文写作 |
| P1-9 | 少导频工况是核心卖点，需专门设计实验 | `01_constraints/00_dd_research_idea.md` §8.3 |
| P2-5 | 增加 CRB 基线 | `01_constraints/00_dd_research_idea.md` §8.3 |
| P2-6 | 补"支撑随帧变化"的泛化场景 | 仿真规划 |
| — | 三层分解（线性/稀疏结构/数值特征）与本项目模块划分一致 | 已在位 |
