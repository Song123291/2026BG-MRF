# 03 · Song, Zhang, Saggese, Lu, Wang, Zhu — B-TSGM 先验 + HMP 规则

> **Hybrid Message Passing Channel Estimation Algorithm for Massive MIMO-OFDM Systems**
> *IEEE Communications Letters*, vol. 27, no. 6, pp. 1584–1588, June 2023
> DOI: 10.1109/LCOMM.2023.3268819
> 郑州大学 / 南阳理工学院 / Aalborg 大学
> 原文提取：`03_literature/raw_text/song2023_hmp_b_tsgm.txt`（**IEEE 双栏 + 公式密集，栏间交错、公式字符化严重**；
> 凡本笔记引用其公式处均标注「公式需回原 PDF 核对」）

---

> ⚠ **2026-12-01 逐页渲染核对后的更正（见 `08_逐篇深读与落地规划/LIT-E-003_Song2023_深度精读与落地规划.md` §0.3）**
> 1. **式 (9) 原抄错**：指数原挂在 \(s_{l,n-1}\) 上、且两分支的 \(p\) 符号互换；原文为
>    \(p(s_{l,n}|s_{l,n-1})=(1-p_l^{10})^{1-s_{l,n}}(p_l^{10})^{s_{l,n}}\)（\(s_{l,n-1}=0\)）与
>    \((p_l^{01})^{1-s_{l,n}}(1-p_l^{01})^{s_{l,n}}\)（\(s_{l,n-1}=1\)）。**已更正。**
> 2. **式 (35) 原漏了权重 \(1/\beta_{l,n}\)**（\(\beta\) 是信念归一化常数）；原文四项更新均带该因子。**已更正。**
> 3. 式 (10) 初值补正为 \(p_l^{10}\)（原写 \(p_l^1\)）。
> 4. **本篇与 `LIT-D-002` 是同一篇**（同一 PDF 字节，SHA `b476ea74…`，2 361 055 字节，5 页）。
> 5. **式号口径**：`IEEE CL 2023`（本篇）的先验在 **式 (6)–(12)**、联合 PDF (14)、消息 (15)–(38)；
>    `arXiv:2212.13407 / IEEE TWC 2024`（前作）的先验在 **(14)–(18)**。**两篇不可混用式号。**
> 6. 本笔记引用的 `01_constraints/00_dd_research_idea.md` 与 `02_research/algorithms/11_baseline_a_uamp_bgm_bp_mf.md` 是 **E 侧路径**，D 盘不存在（见 `项目迁移/results/STRUCTURE_GAIN_MECHANISM_20261021/R0/REVIEW_20261021/references/` 旁的 `FILE_MOVEMENT_MAP.md`）。


## 1. 一句话概括

massive MIMO-OFDM 的 ADD 域信道有**三种取值**——**零 / 非零 / 近零**；
已有的 BG 与 TSGM 模型各自只能刻画其中一部分。
本文提出 **B-TSGM（Binary Two-State Gaussian Mixture）** 同时刻画三者，
并用 **HMP（Hybrid Message Passing）规则** 实现 STCS 框架下的 Module B。

---

## 2. ★ 本项目主模型的直接出处

### 2.1 系统与 ADD 域观测

- BS：ULA，\(N\) 天线；下行，\(P\) 个导频子载波；SCM 信道；
- \(y_p^f=\mathbf X_p h_p^f+\omega_p^f\)，\(y_p^f\in\mathbb C^{M\times1}\)；
- 频域→ADD 域：\(\mathbf H_d=\mathbf F^H\mathbf H^f\mathbf B^*\)，
  \(\mathbf F\in\mathbb C^{N\times N}\) 为**虚拟角域 DFT**，
  \(\mathbf B\in\mathbb C^{P\times P}=[\mathbf F_{\bar P}^0]\) 为**部分 DFT 时延矩阵**；
- 记 \(\mathbf A=\mathbf X\mathbf F\)，则

\[
\mathbf Y_d=\mathbf A\mathbf H_d+\boldsymbol\Omega_d
\tag{4}
\]

> **★ 与本项目对照**：本项目 `02_research/algorithms/11_baseline_a_uamp_bgm_bp_mf.md` §4 的目标观测模型
> \(\mathbf Y=\mathbf A\mathbf H+\mathbf W\)，\(\mathbf H\in\mathbb C^{M\times N}\)，
> **形式完全一致**。差别是：
> - 论文的 \(\mathbf A=\mathbf X\mathbf F\) 是 **DFT 结构**（\(\mathbf F\) 是角域 DFT）；
> - 本项目的 \(\mathbf A\) 是 **OTFS 嵌入式导频算子**，**可能不是 DFT 结构**。
>
> **★ 这直接影响 Song 论文的复杂度结论能否迁移**：
> 论文声称"无需矩阵求逆，复杂度集中在矩阵乘，partial DFT 训练矩阵可用 FFT 初始化 \(O(N\log N)\)"。
> 若本项目的 \(\mathbf A\) **不是** partial DFT 结构，这条 FFT 加速就不成立，
> 复杂度回落到 \(O(T\cdot\text{cost}(\mathbf A\mathbf H))\)。
> → 见 `03_literature/project_mapping/20_actionable_for_project.md` P2-4。

### 2.2 B-TSGM 概率模型（★ 逐项对照）

论文的联合先验（式 6）：

\[
p(h_{l,n}\mid t_l,s_{l,n},\vartheta_l,v_l)
=
\delta(t_l)\delta(h_{l,n})
+\delta(1-t_l)\Big[
\delta(s_{l,n})\,\mathcal{CN}(h_{l,n};0,v_l^{-1})
+\delta(1-s_{l,n})\,\mathcal{CN}(h_{l,n};0,\vartheta_l^{-1})
\Big]
\tag{6}
\]

- \(t_l\in\{0,1\}\)：**列级二值状态**，指示该 ADD 列是零还是非零；
- \(s_{l,n}\in\{0,1\}\)：**MC 状态**，指示该元素是"非零"还是"近零"；
- \(\vartheta_l^{-1}\)、\(v_l^{-1}\)：非零与近零元素的**方差**（精度参数化）。

**支撑变量先验**：

\[
p(\mathbf t)=\prod_{l=1}^{P}p(t_l)
=\prod_{l=1}^{P}\gamma_l^{t_l}(1-\gamma_l)^{1-t_l}
\tag{7}
\]

\[
p(\gamma_l)=\mathrm{Be}(\gamma_l;g_l,q_l)
\tag{7'}
\]

**MC 转移**：

\[
p(\mathbf s)=\prod_{l=1}^{P}p(s_{l,1})\prod_{n=2}^{N}p(s_{l,n}\mid s_{l,n-1})
\tag{8}
\]

\[
p(s_{l,n}\mid s_{l,n-1})=
\begin{cases}
(1-p_{l}^{10})^{1-s_{l,n}}(p_l^{10})^{s_{l,n}}, & s_{l,n-1}=0\\
(p_l^{01})^{1-s_{l,n}}(1-p_l^{01})^{s_{l,n}}, & s_{l,n-1}=1
\end{cases}
\tag{9}
\]

初值（式 10）\(p(s_{l,1})=(p_l^{10})^{s_{l,1}}(1-p_l^{10})^{1-s_{l,1}}\) ⇒ \(\Pr(s_{l,1}=1)=p_l^{10}\)。

**超参先验**：

\[
p(\vartheta_l)=\mathrm{Ga}(\vartheta_l;\epsilon_l,\eta_l),\qquad
p(v_l)=\mathrm{Ga}(v_l;\alpha_l,\beta_l)
\tag{12}
\]

> **★ 逐项对照本项目 `01_constraints/00_dd_research_idea.md` §3**
>
> | 论文 B-TSGM | 本项目主模型 | 是否一致 |
> |---|---|---|
> | \(t_l\sim\mathrm{Ber}(\gamma_l)\)，\(\gamma_l\sim\mathrm{Be}(g_l,q_l)\) | \(t_d\sim\mathrm{Ber}(\gamma_d)\)，\(\gamma_d\sim\mathrm{Be}(a_{\gamma,d},b_{\gamma,d})\) | **同构**（论文按列，本项目按时延行） |
> | \(\mathcal{CN}(0,\vartheta_l^{-1})\) + \(\mathcal{CN}(0,v_l^{-1})\) | \(\mathcal{CN}(0,v_s)\) + \(\mathcal{CN}(0,v_l)\) | **数值结构同构，参数化相反**（见 §2.3） |
> | 显式 MC 状态 \(s_{l,n}\) | **无 MC**（列为禁止项） | 差异 |
> | 无显式混合权重 | \(\rho\sim\mathrm{Be}(1,1)\)，全局共享 | **项目新增**（边缘化的必然产物） |

### 2.3 ★★ 最关键的一处冲突：Gamma 在精度上还是在方差上

论文式 (12)：\(p(\vartheta_l)=\mathrm{Ga}(\vartheta_l;\epsilon_l,\eta_l)\)，而
\(\vartheta_l^{-1}\)、\(v_l^{-1}\) 才是方差。
→ **论文的 Gamma 直接作用在精度上。**

论文的更新式（Eq. 35，★ 公式需回原 PDF 核对）：

\[
\hat\epsilon_l=\epsilon_l+\sum_{n=1}^{N}\frac{B_{l,n}}{\beta_{l,n}},\qquad
\hat\eta_l=\eta_l+\sum_{n=1}^{N}\frac{B_{l,n}}{\beta_{l,n}}\big(|\hat\mu^L_{l,n}|^2+\hat\varsigma^L_{l,n}\big)
\]

\[
\hat\alpha_l=\alpha_l+\sum_{n=1}^{N}\frac{C_{l,n}}{\beta_{l,n}},\qquad
\hat\beta_l=\beta_l+\sum_{n=1}^{N}\frac{C_{l,n}}{\beta_{l,n}}\big(|\hat\mu^S_{l,n}|^2+\hat\varsigma^S_{l,n}\big)
\]

**这两个闭式更新之所以成立，完全是因为 Gamma 在精度上**（精度是 Gamma 共轭的）。

> **★★ 本项目不能照抄**：`01_constraints/00_dd_research_idea.md` §3.5 是【项目硬约束】，
> "Gamma 先验直接作用于 \(v_s,v_l\)，**不得**将其改写为 \(1/v_s,1/v_l\) 的 Gamma 先验"。
>
> **一旦 Gamma 作用在方差上**：
> - 后验变成 **GIG（广义逆高斯）**，不是 Gamma；
> - **不存在闭式更新**；
> - 必须走 `02_research/algorithms/11_baseline_a_uamp_bgm_bp_mf.md` §7 的**辅助目标 + MAP 正根**路线：
>   \[
>   v_c^{\text{new}}=\frac{-(C_c-a_c+1)+\sqrt{(C_c-a_c+1)^2+4b_cE_c}}{2b_c}
>   \]
> - 且 \(\lambda_c=a_c-C_c\) 决定后验可积性（\(\lambda_c>0\) 可积，
>   \(\lambda_c>1\) 才有严格正的 MAP 内点）——**这条必须固化成数值诊断**。
>
> **→ 结论：论文 Eq. 35 的形式对本项目无效，`02_research/algorithms/11_baseline_a_uamp_bgm_bp_mf.md` §7 的处理是正确的。**
> 但要意识到：**项目为此付出的代价是失去闭式解，且引入了"辅助目标 ≠ 真实 MF 后验"的近似边界**，
> 这必须在论文里明确声明（`08_decisions/12_dd_idea_restructuring_report.md` 已经写明这一点）。

---

## 3. HMP 规则（★ 与本项目 BP–MF 的关系）

### 3.1 为什么需要 HMP

论文指出：变量间存在非线性函数关系（式 6–13），**单独或组合的 MP 规则都无法直接处理**；
HMP 规则把**所有因子节点归为一组 \(\mathcal A\)**（线性），
**所有边归为 \(\mathcal E\)**（非线性），从而可解。

### 3.2 三段式消息分解（★ 论文 Algorithm 1 的骨架）

| 段 | 消息 | 公式 |
|---|---|---|
| **Part 1 – Right part** | \(f\to h\) 的似然 | \(m^{BP}_{f\to h_{l,n}}=\mathcal{CN}(h_{l,n};\hat h^{pri}_{l,n},\hat v^{pri}_{l,n})\)（Eq. 15）；由 TSGM 求 \(\Rightarrow\pi_{l,n}\)（Eq. 17） |
| **Part 2 – MC part** | MC 向下/向上消息 | \(\lambda^\downarrow_{l,n}\)、\(\lambda^\Uparrow_{l,n}\)（Eq. 20 / 24）；并更新 \(p^0_1,p^1_0\) 的 Beta 信念（Eq. 25） |
| **Part 3 – Left part** | \(s\to f\)、\(f\to t\)、\(t\to f\) | \(\Leftarrow\pi_{l,n}\)（Eq. 27）、\(\Leftarrow\xi_{l,n}\)（Eq. 29）、\(m^{MF}(t_l)\)（Eq. 30）、\(b(t_l)\)（Eq. 31）、Beta 更新（Eq. 32） |

**Beta 软计数（★ 与本项目 §10.1 同构）**：

\[
\hat g_l=g_l+B_{t_l},\qquad \hat q_l=q_l+(1-B_{t_l})
\tag{32}
\]

其中 \(B_{t_l}\) 是列级激活概率的后验信念质量。

> **★ 与本项目 `02_research/algorithms/11_baseline_a_uamp_bgm_bp_mf.md` §10.1 完全对应**：
> \[
> q(\gamma_d)=\mathrm{Beta}\big(a_{\gamma,d}+q_d,\;b_{\gamma,d}+1-q_d\big)
> \]
> **项目是忠实的。** 但注意一个差别：
> 论文的 \(B_{t_l}\) 是**列级**（ADD 的一列 = 一个时延格的全部多普勒），
> 项目的 \(q_d\) 是**时延行级**。语义相同（该时延是否被路径占据），
> 只是论文的"列"是 ADD 矩阵的列，本项目的"行"是 DD 矩阵的行。

**均值场消息（MF）**（Eq. 30）：

\[
m^{MF}_{f t_l\to t_l}(t_l)
=\delta(1-t_l)\exp\{\langle\ln\gamma_l\rangle\}
+\delta(t_l)\exp\{\langle\ln(1-\gamma_l)\rangle\}
\]

用到了 Beta 的两个对数矩：
\(\langle\ln x\rangle=\psi(a)-\psi(a+b)\)，\(\langle\ln(1-x)\rangle=\psi(b)-\psi(a+b)\)。

> **★ 与本项目对照**：`02_research/algorithms/11_baseline_a_uamp_bgm_bp_mf.md` §9.2 的行级后验
> \[
> \log\frac{q_d}{1-q_d}=\psi(\alpha_d)-\psi(\beta_d)+\sum_n\log\frac{L^{(1)}_{d,n}}{L^{(0)}_{d,n}}
> \]
> **结构完全同构**：先验对数优势（Beta 的 digamma 差）+ 似然比累加。
> 差别只是论文用 \(m^{MF}\) 的形式显式表达、项目用 logit 形式。
> **→ 项目 §9.2 的写法可以视为论文 Eq. 30 的 logit 化，是等价且更数值稳健的表示。**

### 3.3 ★ 本项目如何"退化" HMP

本项目**不引入 MC**，因此 HMP 的三段退化为两段：

```
HMP (论文)                       本项目 (BP–MF)
─────────────────────────────    ──────────────────────────────
Part1 Right (似然 → h)      →   UAMP 伪观测 r[d,n], τ[d,n]
Part2 MC   (MC 消息)        →   【删除】
Part3 Left (s→f, f→t, t→f) →   行级证据累加 → q_d
                                 → γ_d Beta 软计数
                                 → 元素责任 w^(s), w^(l)
                                 → 后验均值/二阶矩
                                 → 方差 GIG/MAP 更新
                                 → ρ 的 Beta 软计数
```

**→ 这就是 `02_research/algorithms/11_baseline_a_uamp_bgm_bp_mf.md` §2 "BP–MF 混合固定点更新，不设置外层 EM" 的来源。**
论文的 HMP 也是**单层固定点迭代**（Algorithm 1 的 while 循环），**没有外层 EM**——
这一点与项目一致，项目可以直接引用 HMP 的迭代骨架作为合法性依据。

---

## 4. STCS 双模块框架

- **Module A**：结构化估计器（LMMSE + 附加信息），输出似然消息；
- **Module B**：概率模型 + MP，把 Module A 的外信息与概率模型结合，输出后验均值/方差；
- 两者迭代交换外信息直到收敛。

> **★ 对应本项目**：Module A = **UAMP 模块**（矩阵批处理），
> Module B = **BP–MF 先验模块**。接口就是
> UAMP 输出 \(r[d,n],\tau[d,n]\) → 先验模块输出后验矩 → 回灌 UAMP。
> 论文的 Module A 只处理单列，本项目的 UAMP 必须处理 **\(K\times N\) 矩阵**，
> 这是本项目相对论文的**工程增量**（已在 `02_research/algorithms/11_baseline_a_uamp_bgm_bp_mf.md` §8 明确）。

---

## 5. 复杂度（★ 有直接迁移价值）

| 算法 | 复杂度 | 备注 |
|---|---|---|
| **HMP-B-TSGM（本文）** | \(O(N\log N + T\cdot N P)\) | **无矩阵求逆**，只有矩阵乘 |
| STCS-DS（基线） | \(O(N\log N + T\cdot N P)\) | 相同 |
| AMP-NNSPL-DD（基线） | \(O(N\log N + T\cdot M N P)\) | **高一个 M 因子** |

其中：
- partial DFT 训练矩阵 \(\mathbf A\) 的初始化可用 FFT，\(O(N\log N)\) 时间与空间复杂度；
- \(T\) = 迭代次数。

> **★ 关键洞察**：HMP 之所以比 AMP 便宜，是因为 **HMP 不做矩阵求逆**，
> 而 AMP 的 `\mathbf A^T(\mathbf A\mathbf A^T)^{-1}` 需要 \(P\times P\) 求逆。
>
> **对本项目的含义**：
> - 本项目的 UAMP 模块做 SVD（\(O(K^2 M)\)）→ 得到 \(\tilde{\mathbf A}=\mathbf U^H\mathbf A\)；
> - 若 \(\mathbf A\) 是 partial DFT，\(\mathbf U^H\mathbf A\) 也是可 FFT 化的结构；
> - **建议在 `02_research/algorithms/11_baseline_a_uamp_bgm_bp_mf.md` §8 补一句复杂度核算**，明确 UAMP 的代价主要在哪
>   （SVD 一次 + 每轮矩阵乘），并与论文的 \(O(N\log N+TNP)\) 对齐。
> - 见 `03_literature/project_mapping/20_actionable_for_project.md` P2-4。

---

## 6. 仿真与结论

| 参数 | 值 |
|---|---|
| 信道 | 3GPP SCM（urban micro 等 3 个场景） |
| 训练矩阵 | **PDFT-RP**（partial DFT + 随机置换） |
| 先验初值 | \(\epsilon_l=\eta_l=1\)，\(\alpha_l=1,\beta_l=0.01\)，\(e=f=c=d=g=q=1\) |
| 信念初值 | 同先验；\(\lambda^{\Uparrow}_{l,n}=1/2\)，\(\Rightarrow\pi_{l,n}=1/2\) |
| 指标 | \(\mathrm{NMSE}=\|\hat{\mathbf H}_d-\mathbf H_d\|_2^2/\|\mathbf H_d\|_2^2\) |
| 统计 | 100 次蒙特卡洛平均 |

**结论**：

1. **收敛速度**：HMP 在所有场景最快（Fig. 3a）。
2. **NMSE vs SNR**（Fig. 3b）：
   - urban micro 场景 HMP 全区间最优——因为该场景**近零元素幅度约为其他场景的 3 倍**，
     即"精确刻画非零与近零之间的关系"带来的收益最大；
   - 高 SNR 时 HMP 与 AMP 几乎相同，HMP 略优。
3. **★ 训练序列数 vs 性能**（Fig. 3c）：
   **在 \(M<70\) 时 AMP 优于 HMP**，原因是 [7] 采用了**平均操作**；
   \(M\) 增大后 HMP 在所有场景最优。
4. **★ 论文自陈的失配**：使用 BG 概率模型时，**STCS 随 SNR 升高出现振荡**，
   原因是"实际信道与 BG 模型失配——BG 忽略了近零元素"。
   B-TSGM 修正了这一点。

> **★★ 结论 4 对本项目有双重意义**：
> - **正面**：论文用"BG 忽略近零元素"来论证 B-TSGM 的必要性，
>   而本项目的**边缘双高斯混合**正是介于 BG 与 B-TSGM 之间的东西
>   ——它**承认存在近零元素并给了它一个小方差分量**。
>   → **本项目的模型可以定位为"B-TSGM 的边缘化简化版"**，
>   这是一个清晰、可辩护的定位。
> - **反面**：论文的振荡现象提醒我们，**只要模型与真实信道的取值结构存在失配，
>   就可能出现迭代振荡**。项目的阻尼调度（`02_research/algorithms/11_baseline_a_uamp_bgm_bp_mf.md` §11）必须保留，
>   并且应把"振荡"列为必须监测的失效模式。
>
> **★ 结论 3 同样重要**：**训练序列很少时，平均型的 AMP 反而更强**。
> 本项目的观测数 \(K\) 较小时（例如 `column_full` 布局 \(N_p=4\)，\(K=4\cdot M=2048\)？
>   具体值需按布局核对），应专门做"少观测"工况的对照，
>   并把"结构化 MP vs 平均 LS"的比较列进基线。
> → 见 `03_literature/project_mapping/20_actionable_for_project.md` P1-6。

---

## 7. 对本项目的可用结论（摘要）

| 编号 | 结论 | 落点 |
|---|---|---|
| P0-2 | 行内先验与 NTN-TDL 真实结构的失配（无零原子） | 【C 类·模型变更】候选 |
| P1-6 | "少观测时平均法优于结构化 MP" 必须作为对照工况 | `01_constraints/00_dd_research_idea.md` §8.3 |
| P1-7 | 振荡是模型失配的信号，必须列入监测项 | `02_research/algorithms/11_baseline_a_uamp_bgm_bp_mf.md` §11 阻尼 |
| P2-4 | 复杂度核算：partial DFT → FFT 化；UAMP 的 SVD 代价 | `02_research/algorithms/11_baseline_a_uamp_bgm_bp_mf.md` §8 |
| — | 项目 §10.1 的 γ_d 更新、§9.2 的 logit 形式 = 论文的忠实实现 | 已在位，无需改动 |
