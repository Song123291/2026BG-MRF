# 13 · 项目自有工作稿：《LEO-OTFS 嵌入式导频信道估计——二维矩阵 UAMP+B-GM+BP–MF 最终公式版》

> ⚠⚠ **这不是外部文献，而是本项目自己的工作稿**（`.docx`，2026-11-17 修改）。
> 收录它的理由不是"借鉴"，而是**登记它与项目基线文档之间的实质差异**，
> 使差异成为**可追踪的记录**而不是散落在桌面上的隐患。
> 本库把它放在 `notes/` 下、给正式编号，只是为了统一管理；
> **它不进入 `references.bib` 的文献统计口径之外，也不代表任何外部主张。**

> 原文提取：`03_literature/raw_text/uamp_bgm_bp_mf_docx.txt`
> （提取方式：解包 `word/document.xml` 后按 `<w:p>` 切段、**保留 OMML 公式文本**，
> 82 行 5641 字节；纯文本提取器会丢掉全部公式，不能用）

---

## 1. 一句话概括

一份**公式级**规格说明：把本项目的三层因子图
（**Part I = EP-UAMP 观测层**、**Part II = B-GM 局部先验层**、**Part III = 共享超参数层**，
共 F1–F9 九个因子）逐条写成可实施的公式，
并给出迭代顺序与**适用边界声明**。

---

## 2. ★ 与项目基线文档的对照（**本篇的核心价值**）

| 项 | 项目基线 | 本工作稿 | 判定 |
|---|---|---|---|
| **支撑变量粒度** | **行级** `t_d`（每时延行一个）<br>`01_constraints/00_dd_research_idea.md` §3.2 | **元素级** `t_{l,k}`（**每个 DD 位置**一个） | ⚠ **不一致** |
| **激活概率** | **每行独立** \(\gamma_d\sim\text{Beta}(a_{\gamma,d},b_{\gamma,d})\) | **单个全局标量** \(\gamma\sim\text{Beta}(a_{\gamma0},b_{\gamma0})\) | ⚠ **不一致**（且基线文档**明文禁止**合并为全局） |
| **混合标签** | **已边缘化**；§12 禁止"任何元素级离散混合状态" | **显式** `s_{l,k}`，F4 是它的因子 | ⚠ **不一致** |
| Gamma 先验作用对象 | **方差** ⇒ GIG | **方差**（"绝非精度"）⇒ GIG | ✅ 一致 |
| Markov 链因子 | 禁止 | **没有**（"与文献[2]不同，本模型没有 Markov 链因子"） | ✅ 一致 |
| 三态（零 / 大 / 小） | 边缘三态 \(q_d, w_s, w_l\) | 显式三态 `(t, s)` + 软责任 \(r^{0},r^{L},r^{S}\) | ✅ 精神一致（实现路径不同） |
| UAMP 观测层 | §8 有 SVD/酉变换 | **酉变换由 EP 测量算子的奇异向量确定** | ✅ 一致（且更具体） |
| 噪声参数化 | 方差 | **统一用噪声方差 \(\sigma_w^2\)**（"文献[1]使用噪声精度；这里统一改用噪声方差"） | ✅ 一致 |

> ⚠ **前三条是实质差异，且第一条与第二条正是基线文档明文禁止的方向**：
> - `01_constraints/00_dd_research_idea.md` §3.2：「**不得将所有 \(\gamma_d\) 未经说明地合并为一个全局激活概率，
>   也不得将行级支撑偷偷替换为独立元素级支撑**」；
> - `02_research/algorithms/11_baseline_a_uamp_bgm_bp_mf.md` §12：「禁止引入任何元素级离散混合状态、
>   马尔可夫转移关系或额外支撑变量」。
>
> **⇒ 必须在下列两者之间裁决其一**（本工作稿与基线文档，哪个是"最终"）：
> (A) 本工作稿是**早期/替代**表述，应废弃；
> (B) 基线文档的行级模型需要修订。
> **这是一个模型级歧义，按 `user-autonomous-style` 的约定应当由用户拍板，我不代为决定。**
> 见 §7 的处理建议。

---

## 3. Part I：EP-UAMP 观测层（F1、F2）

### 3.1 观测与酉变换

\[
\mathbf Y=\mathbf A_{EP}\mathbf H+\mathbf W,\qquad \mathbf W_{a,b}\sim\mathcal{CN}(0,\sigma_w^2)
\]

- **酉变换 \(\mathbf U\) 由 EP 测量算子的奇异向量确定**（沿用 `notes/04` Yang 的思路）：

\[
\mathbf R=\mathbf U^H\mathbf Y,\qquad \mathbf A=\mathbf U^H\mathbf A_{EP},\qquad \mathbf Z=\mathbf A^H\mathbf H
\]

⇒ \(\mathbf R=\mathbf Z+\mathbf W\)，**噪声方差不变**。
- \(\mathbf A(\cdot)\) 仍作用于二维矩阵；\(\mathbf A^H(\cdot)\) 是伴随算子，**不表示矩阵求逆**。

### 3.2 F1、F2 的因子形式

\[
\text{F1:}\quad f_1(R_{a,b},z_{a,b})=\mathcal{CN}(R_{a,b};z_{a,b},\sigma_w^2)
\]

\[
\text{F2:}\quad f_2(z_{a,b},\mathbf H)=\delta\big(z_{a,b}-\mathbf A^H h_{a,b}\big)
\]

### 3.3 二维矩阵 UAMP（标量方差近似，对照 `notes/04` Algorithm 1 第 5–12 行）

记 \(\mathbf A^H h_{a,b}=\langle l_k,h_{a,b}\rangle\)，**行能量** \(\lambda_{a,b}=\|h_{a,b}\|^2\)；
\(\mathbf H\) 为当前信道均值，\(v_H\) 为当前后验平均方差。

\[
V_{P,a,b}=v_H\lambda_{a,b},\qquad
P_{a,b}=\mathbf A^H a_{a,b}-V_{P,a,b}\,\mathbf G_{a,b}^{\text{old}}
\]

\[
V_{Z,a,b}=\frac{\sigma_w^2 V_{P,a,b}}{V_{P,a,b}+\sigma_w^2},\qquad
Z_{a,b}=\frac{V_{P,a,b}R_{a,b}+\sigma_w^2 P_{a,b}}{V_{P,a,b}+\sigma_w^2}
\]

\[
T_{G,a,b}=\frac{1}{V_{P,a,b}+\sigma_w^2},\qquad
\mathbf G_{a,b}=T_{G,a,b}R_{a,b}-P_{a,b}
\]

\[
v_Q=\frac{1}{MN}\sum_{a,b}\lambda_{a,b}T_{G,a,b}-1,\qquad
\mathbf Q=\mathbf H+v_Q\mathbf A^H\mathbf G
\]

- 上述 \(V_Z,Z\) 对应 `notes/04` 的**中间更新**；对复高斯似然，\(\mathbf G\) 可化简为加权残差；
- **文献[1]用噪声精度 \(\sigma\)，这里统一改用噪声方差 \(\sigma_w^2\)**；
- \(\lambda_{a,b}\) **须由实际 EP 算子及酉变换计算，不能直接使用 Massive-MIMO 的测量矩阵**。

### 3.4 送入先验层的高斯外信息

\[
q_{l,k}=Q_{l,k},\qquad m_h\{l,k\}=\mathcal{CN}(h;q_{l,k},v_Q)
\]

---

## 4. Part II：B-GM 局部先验层（F3–F5）

### 4.1 原始条件先验（★ 即 P0-2 的 C-1 三分量）

**每个 DD 位置 \((l,k)\)** 设支撑状态 \(t_{l,k}\in\{0,1\}\) 与分量状态 \(s_{l,k}\in\{0,1\}\)；
\(\gamma\) 控制非零概率，\(\rho\) 控制**非零状态下大高斯的比例**。

\[
p(h\mid t,\rho,v_L,v_S)=\delta_t\,\delta(h)+\delta_{1-t}\big[\rho\,\mathcal{CN}(h;0,v_L)+(1-\rho)\,\mathcal{CN}(h;0,v_S)\big]
\]

- \(\delta_t\)：\(t=0\) 的状态指示；\(\delta(h)\)：**信道系数严格为零**；
- **本工作稿已经包含"零原子"** ⇒ 与 `project_analysis/05` 实测的
  "行内 96.5 % 精确零"是对得上的（基线文档的 `p(H|t_d=1,ρ,v_s,v_l)` 双高斯**没有**零原子，
  这是 P0-2 的核心问题）。

### 4.2 F3 / F4 / F5

\[
\text{F3:}\quad f_3(t\mid\gamma)=\gamma^{t}(1-\gamma)^{1-t}
\]

\[
\text{F4:}\quad f_4(s\mid t,\rho)=
\begin{cases}
1, & t=0,\ s=0\\
\rho^{s}(1-\rho)^{1-s}, & t=1\\
0, & t=0,\ s=1
\end{cases}
\]

\[
\text{F5:}\quad f_5(h\mid t,s,v_L,v_S)=
\begin{cases}
\delta(h), & t=0\\
\mathcal{CN}(h;0,v_L), & t=1,\ s=1\\
\mathcal{CN}(h;0,v_S), & t=1,\ s=0
\end{cases}
\]

---

## 5. Part III：共享超参数层（F6–F9）

\[
\text{F6:}\ \gamma\sim\mathrm{Beta}(a_{\gamma0},b_{\gamma0}),\qquad
\text{F7:}\ \rho\sim\mathrm{Beta}(1,1)
\]

\[
\text{F8:}\ v_L\sim\mathrm{Ga}(a_{L0},b_{L0}),\qquad
\text{F9:}\ v_S\sim\mathrm{Ga}(a_{S0},b_{S0})
\]

> ★★ 工作稿**明文声明**：「\(\mathrm{Ga}\) 采用形状–率参数化，
> 且 **Gamma 先验直接施加在方差 \(v_L,v_S\) 上，绝非精度 \(1/v_L,1/v_S\)**；
> 因此后验学习采用 **GIG** 分布。**与文献[2]不同，本模型没有 Markov 链因子。**」
>
> ⇒ 与项目硬约束**完全一致**，且比基线文档写得更硬。

---

## 6. BP–MF 三态后验与二维信道估计

### 6.1 Digamma 与两个 Beta 后验

\[
b(\gamma)=\mathrm{Beta}(a_\gamma,b_\gamma),\qquad b(\rho)=\mathrm{Beta}(a_\rho,b_\rho),\qquad
\psi(x)=\frac{d}{dx}\ln\Gamma(x)
\]

\[
G_1=\psi(a_\gamma)-\psi(a_\gamma+b_\gamma)=\mathbb E[\ln\gamma],\qquad
G_0=\psi(b_\gamma)-\psi(a_\gamma+b_\gamma)=\mathbb E[\ln(1-\gamma)]
\]

\[
P_L=\psi(a_\rho)-\psi(a_\rho+b_\rho)=\mathbb E[\ln\rho],\qquad
P_S=\psi(b_\rho)-\psi(a_\rho+b_\rho)=\mathbb E[\ln(1-\rho)]
\]

### 6.2 方差后验向 F5 传递的 MF 统计量

\[
\eta_j=\mathbb E[b_{v_j}^{-1}],\qquad d_j=\mathbb E[b_{\ln v_j}],\qquad
v_j=\eta_j^{-1},\qquad C_j=e^{-d_j/\eta_j}\qquad (j\in\{L,S\})
\]

> ⚠ 工作稿**特别强调**：「\(\eta_j\) 是**方差倒数**的期望，
> **不代表我们给 \(v_j\) 设置了 Gamma 精度先验**」——这正是"Gamma-on-variance ⇒ GIG"的量纲要点。

### 6.3 三态未归一化权重与责任概率

\[
w^{0}_{l,k}=e^{G_0}\mathcal{CN}(q_{l,k};0,v_Q)
\]

\[
w^{L}_{l,k}=e^{G_1+P_LC_L}\mathcal{CN}(q_{l,k};0,v_Q+v_L),\qquad
w^{S}_{l,k}=e^{G_1+P_SC_S}\mathcal{CN}(q_{l,k};0,v_Q+v_S)
\]

\[
r^{j}_{l,k}=\frac{w^{j}_{l,k}}{w^{0}_{l,k}+w^{L}_{l,k}+w^{S}_{l,k}}\ (j\in\{0,L,S\}),\qquad
\pi_{l,k}=r^{L}_{l,k}+r^{S}_{l,k}
\]

### 6.4 大、小高斯条件后验

\[
V_j=v_Q^{-1}+\eta_j^{-1},\qquad \mu_{l,k}^{j}=V_j\frac{q_{l,k}}{v_Q}\quad (j\in\{L,S\})
\]

### 6.5 信道后验均值、方差与反馈矩阵

\[
h_{l,k}=r^{L}_{l,k}\mu_{l,k}^{L}+r^{S}_{l,k}\mu_{l,k}^{S}
\]

\[
V_{H_{l,k}}=r^{L}_{l,k}\big[(\mu_{l,k}^{L})^2+V_L\big]+r^{S}_{l,k}\big[(\mu_{l,k}^{S})^2+V_S\big]-(h_{l,k})^2
\]

\[
\mathbf H=h_{l,k},\qquad v_H=\frac{1}{MN}\sum_{l,k}V_{H_{l,k}}
\]

> ★ **\(\mathbf H\) 始终是二维 DD 矩阵**，\(v_H\) 反馈至下一轮 UAMP，
> **不需要把 \(\mathbf H\) 作为主模型向量化**——这与项目"不物化/不向量化"的取向一致。

### 6.6 全局参数的 MF 更新（F6–F9）

**Beta 软计数**：

\[
a_\gamma=a_{\gamma0}+\sum_{l,k}\big(r^{L}_{l,k}+r^{S}_{l,k}\big),\qquad
b_\gamma=b_{\gamma0}+\sum_{l,k}r^{0}_{l,k}
\]

\[
a_\rho=1+\sum_{l,k}r^{L}_{l,k},\qquad b_\rho=1+\sum_{l,k}r^{S}_{l,k}
\]

- **\(\rho\) 的更新不包含零状态**（\(\rho\) 只在已激活位置上生效）；
- 工作稿要求：**每轮 Beta 更新必须从固定先验加本轮软计数计算**（不得累积上一轮）。

**GIG 后验**：对 \(j\in\{L,S\}\)，定义

\[
R_j=\sum_{l,k}r^{j}_{l,k},\qquad T_j=\sum_{l,k}r^{j}_{l,k}(\mu_{l,k}^{j})^2+V_j
\]

\[
b_{v_j}\propto v_j^{a_{j0}-R_j-1}\exp\!\Big(-\frac{b_{j0}}{v_j}-T_jv_j\Big)
\]

\[
b_{v_j}=\mathrm{GIG}(v_j;\lambda_j,\chi_j,\omega_j),\qquad
\lambda_j=a_{j0}-R_j,\quad \chi_j=2T_j,\quad \omega_j=2b_{j0}
\]

其中 \(\mathrm{GIG}(v;\lambda,\chi,\omega)\propto v^{\lambda-1}\exp(-\chi/v+\omega v/2)\)；
\(T_j=0\) 时按 **Gamma 极限**处理。

### 6.7 迭代顺序与数值要求

> UAMP 输出 \(q_{l,k},v_Q\) → BP–MF 三态责任概率 → 二维信道均值及方差 →
> Beta 更新 → GIG 更新 → 反馈 UAMP。

- **三态概率建议在对数域归一化**；
- 每轮 Beta 更新必须**从固定先验 + 本轮软计数**计算；
- \(\rho\) 更新**不包含零状态**。

### 6.8 ★ 适用边界声明（工作稿自述，值得逐字引用到论文里）

> 「文献[1]的 UAMP 来自 Massive-MIMO 模型，**移用于 LEO-OTFS 前仍须依据实际收发脉冲、
> EP 位置、保护区、边界相位和分数多普勒条件构造并核验 \(\mathbf A_{EP}\)**。
> **独立 Gamma 先验不自动保证 \(v_L>v_S\)。**
> 这里给出的是**可实施的公式框架，不代表已完成收敛性或 NMSE 验证**。」

> ★★★ **这段自述与本项目 `08_decisions/OPEN_ISSUES.md` 的 P0-1 / P0-2 / P0-3 完全对应**：
> - "须核验 \(\mathbf A_{EP}\)" = **P0-3**（算子不物化 vs UAMP 的 SVD）；
> - "分数多普勒条件" = **P0-1**；
> - "独立 Gamma 先验不自动保证 \(v_L>v_S\)" = **P0-2**（大/小高斯次序的退化情形）。
> ⇒ 这份工作稿实际上**已经把三个 P0 问题写在了纸面上**，是一份很有价值的自检清单。

---

## 7. 对本项目的可用结论

| 编号 | 结论 | 落点 |
|---|---|---|
| **P1-35** | ⚠★★ **粒度与标签口径的分歧必须裁决**：工作稿是**元素级** `t_{l,k}` + **全局** \(\gamma\) + **显式** `s_{l,k}`；基线文档是**行级** `t_d` + **每行** \(\gamma_d\) + **边缘化**。基线文档**明文禁止**工作稿的前两条 | `08_decisions/OPEN_ISSUES.md`（**建议新增一条待裁决项**）；`01_constraints/00_dd_research_idea.md` §3.2；`02_research/algorithms/11_baseline_a_uamp_bgm_bp_mf.md` §12 |
| **P1-36** | ★★★ **一份"可实施公式框架"级别的自检清单**：工作稿的"适用边界"段把 P0-1/P0-2/P0-3 全部列出（核验 \(\mathbf A_{EP}\)、分数多普勒、\(v_L>v_S\) 次序） | 论文 §"适用范围与局限"小节可直接引用；`02_research/algorithms/11_baseline_a_uamp_bgm_bp_mf.md` §14 实现顺序 |
| **P1-37** | ★★ **三态的完整闭式更新**（§6.3–§6.6）：Digamma 加权的三态责任、GIG 的 \((\lambda,\chi,\omega)\) 映射、Beta 软计数"从固定先验 + 本轮软计数"规则、"三态概率对数域归一化"、"\(\rho\) 更新不含零状态" | `02_research/algorithms/11_baseline_a_uamp_bgm_bp_mf.md` §9–§10 的实现对照（注意粒度差异，见 P1-35） |
| **P1-38** | ★ **"独立 Gamma 先验不自动保证 \(v_L>v_S\)"** 是一个应当固化为**单元测试**的退化边界（与 `notes/01` 的 "\(\sigma_1^2\ge\sigma_0^2\) 退化为 LS" 同类） | `01_constraints/00_dd_research_idea.md` §8.2 单元检查清单 |
| **P1-39** | ★ **UAMP 的噪声参数化统一为方差**（"文献[1]用噪声精度；这里统一改用噪声方差"）——这是与 `notes/04`（Yang，precision）的**有意分歧**，须在论文中显式说明 | `02_research/algorithms/11_baseline_a_uamp_bgm_bp_mf.md` §8；论文对比段 |
| **P1-40** | ★ **二维矩阵 UAMP 的逐行公式**（§3.3）：行能量 \(\lambda_{a,b}=\|h_{a,b}\|^2\)、\(v_Q=\frac1{MN}\sum\lambda T_G-1\)、\(v_H=\frac1{MN}\sum V_{H_{l,k}}\) —— **不向量化**的矩阵式 UAMP，可直接对照 `notes/04` Algorithm 1 | `02_research/algorithms/11_baseline_a_uamp_bgm_bp_mf.md` §8 |

### 明确不采纳（作为基线文档的补充，而非替代）

| 不采纳 | 原因 |
|---|---|
| **元素级 `t_{l,k}` 与全局 \(\gamma\)** | 与 `01_constraints/00_dd_research_idea.md` §3.2 的明文约束冲突；除非用户裁决推翻该约束，否则不采纳。 |
| **显式 `s_{l,k}` 因子** | 与 `02_research/algorithms/11_baseline_a_uamp_bgm_bp_mf.md` §12 冲突（禁止元素级离散混合状态）。工作稿的**边缘化形式**（§6.3 的三态软责任）则是可接受的等价实现。 |
| **把工作稿当作"最终版"覆盖基线文档** | 二者粒度不同，不能直接覆盖；须先裁决 P1-35。 |

---

## 8. 引用与可追溯

- 原文提取：`03_literature/raw_text/uamp_bgm_bp_mf_docx.txt`（82 行 5641 字节，**含公式**）
- 外部路径：`<USER>\Desktop\UAMP_BGM_BP_MF_.docx`（2 001 315 B，2026-11-17 10:38）
  - 内含 1 个图片 `word/media/image1.png`（1.6 MB），即文中所称的
    "LEO-OTFS EP-UAMP-B-GM-BP/MF 因子图（保留原图）"——**图片内容未做视觉解析**，
    因子图的连线关系需打开原 docx 确认；
- **提取方法**：`unzip -p ... word/document.xml` → 按 `<w:p>` 切段 → 去标签
  （**保留 `m:t` 中的 OMML 公式文本**）。
  ⚠ 用普通"文档转纯文本"工具会**丢失全部公式**（`extractFileText` 只剩散文骨架），
  这一点在 `papers/SOURCES.md` 已登记。
- 工作稿自带的参考文献（仅两条，均已在本库）：
  - [1] J. Yang, M. Yang, Y. Song, N. Yang, "UAMP-Based Hierarchical Sparse Channel
    Estimation for Massive MIMO with Antenna-Delay Correlation" ⇒ `notes/04`
  - [2] Y. Song et al., "Hybrid Message Passing CE for Massive MIMO-OFDM",
    IEEE CL 27(6):1584–1588, 2023 ⇒ `notes/03`
