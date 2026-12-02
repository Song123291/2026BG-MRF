# 02 · Srivastava, Singh, Jagannatham, Hanzo — OTFS MIMO 同时行/组稀疏 + RG-BL

> **Bayesian Learning Aided Simultaneous Row and Group Sparse Channel Estimation in
> Orthogonal Time Frequency Space Modulated MIMO systems**
> Suraj Srivastava, Rahul K. Singh, Aditya K. Jagannatham, Lajos Hanzo
> IIT Kanpur / University of Southampton
> 原文提取：`03_literature/raw_text/final_paper.txt`（pdftotext，正文与公式编号可读）

---

## 1. 一句话概括

**在 TF 域发导频、在 DD 域估 CSI**，从而完全不需要 DD 域保护区；
利用 OTFS MIMO DD 域 CSI 的**同时行稀疏 + 组稀疏**结构，
提出 RG-OMP（贪心）与 **RG-BL（贝叶斯学习 + EM）**；
用多普勒网格过采样处理分数多普勒。

---

## 2. 观测模型（★ 与本项目观测层直接可比）

### 2.1 OTFS 系统

- 帧长 \(T_f=NT\)，带宽 \(B=Mf_c\)，\(Tf_c=1\)；
- DD 网格：时延索引 \(\ell=0..M-1\)，多普勒索引 \(k=0..N-1\)；
- 发送端 ISFFT → Heisenberg 变换；接收端匹配滤波 → Wigner 变换 → SFFT。

### 2.2 DD 域信道（★ 行/组稀疏的物理来源）

\[
h_{r,t}(\tau,\nu)=\sum_{i=1}^{L_p} h_{i,r,t}\,\delta(\tau-\tau_i)\delta(\nu-\nu_i)
\tag{18}
\]

**关键**：
- \(h_{i,r,t}\) = 第 \(r\) 个 RA 与第 \(t\) 个 TA 之间第 \(i\) 条反射体的复信道系数；
- **\(\tau_i,\nu_i\) 对所有 TA/RA 组合相同**（时延/多普勒移位不随天线变化），
  只有增益 \(h_{i,r,t}\) 不同。
- **这正是"行稀疏 + 组稀疏"的全部物理来源**。

### 2.3 稀疏网格与分数多普勒

\[
h_{r,t}(\tau,\nu)=\sum_{i=0}^{M}\sum_{j=0}^{G} h_{i,r,t,j}\,\delta(\tau-\ell_i)\delta(\nu-\nu_j)
\tag{24}
\]

- 时延轴：\(M+1\) 个整数格点（宽带系统时延分辨率足够，不考虑分数时延）；
- **多普勒轴：\(G \gg N\) 个格点**（过采样），第 \(j\) 个格点对应
  \(\nu_j=\frac{j}{G}\frac{1}{NT}\)，分数多普勒 = \(\frac{jG}{N}-\mathrm{round}(\frac{jG}{N})\)；
- 字典矩阵列（第 \(i,j\) 格点）：

\[
\boldsymbol\Psi_{i,j}=I_{N_p}F_M^H\,\mathbf P_{rx}\,\boldsymbol\Lambda_{i,j}\,I_{N_p}\mathbf P_{tx}F_M^H
\tag{29}
\]

**★ 注意**：字典里**包含脉冲矩阵 \(\mathbf P_{rx},\mathbf P_{tx}\)**。
→ **脉冲/多普勒模糊函数进入的是字典，而不是未知信道 \(\mathbf h\)。**
这是本项目必须裁决的建模口径问题的直接参照（见 `03_literature/project_mapping/20_actionable_for_project.md` P0-1）。

### 2.4 观测方程

\[
\mathbf Y_{TF,P}=\boldsymbol\Psi\,\mathbf h+\mathbf V
\tag{33}
\]

\[
\boldsymbol\Psi\in\mathbb C^{MN_p\times (M+1)(G+1)N_t},\qquad
\mathbf h=[\mathbf h_1^T,\dots,\mathbf h_{N_r}^T]^T
\]

---

## 3. ★ 同时行稀疏 + 组稀疏（本文最核心的结构发现）

把 DD 网格点排成矩阵 \(\mathbf H\)：行 = DD 格点，列 = (TA, RA) 组合。

| 稀疏性 | 定义 | 物理来源 |
|---|---|---|
| **行稀疏** | 某 DD 格点对应的整行要么全零、要么全非零 | 该格点的路径在所有 RA 上同时存在 |
| **组稀疏** | 同一 DD 格点在所有 TA 上要么全有、要么全无 | 该格点的路径在所有 TA 上同时存在（\(\tau_i,\nu_i\) 与 TA 无关） |

二者合起来即：**一个 DD 格点要么在所有 TA-RA 链路上都是一条真实路径，要么在所有链路上都不存在。**

> **★ 与本项目对照（重要区分）**
>
> | | Srivastava | 本项目 |
> |---|---|---|
> | 二值指示量的粒度 | **单个 (时延,多普勒) 格点** | **单个时延行**（覆盖该行的全部多普勒列） |
> | 行内结构由谁建模 | 每格点一个 Gamma 超参 \(\Gamma_i\) | 行内两个全局高斯方差 \(v_s,v_l\) + 全局 \(\rho\) |
> | 行内是否允许精确零 | 不允许（每格点一个非零 Gamma） | **不允许**（激活行内无 \(\delta\) 原子） |
>
> **两者不是同一个命题。** 本项目的 \(t_d\) 说的是
> "这个时延格有没有被路径占据"，而 Srivastava 的行稀疏说的是
> "这个 (时延,多普勒) 格点在该 TA-RA 链路上有没有路径"。
> 本项目的行内稀疏性因此是**更粗的**（coarser）假设，
> 把"行内哪些多普勒格点被占据"的问题整体交给了两高斯混合。
>
> 这不是缺点，但**必须在论文里说清楚**，否则容易被误读为"已知的行稀疏结论"。

---

## 4. RG-BL 算法

### 4.1 先验

对每个 DD 格点一个超参：

\[
f(\mathbf H;\boldsymbol\Gamma)=
\prod_{r=1}^{N_r}\prod_{t=1}^{N_t}\prod_{i=0}^{G-1}
\Gamma_i^{-1}\exp\!\Big(-\frac{|h_{r,t}(i)|^2}{\Gamma_i}\Big)
\tag{37}
\]

即 \(\boldsymbol\Gamma=\mathrm{diag}(\Gamma_0,\dots,\Gamma_{G-1})\)，
\(\mathbf R_h=(\mathbf I_{N_t}\otimes\boldsymbol\Gamma)\otimes\mathbf I_{N_r}\)。

### 4.2 MMSE 与超参个数（★ 本项目应直接借用这个论证）

\[
\hat{\mathbf M}=\mathbf H\mathbf R_v^{-1}\mathbf Y_{TF,P},\qquad
\boldsymbol\Sigma=\mathbf H\mathbf R_v^{-1}
\Big(\mathbf I_{N_tN_r}-\mathbf R_v^{-1}(\mathbf I_{N_t}\otimes\boldsymbol\Gamma)\mathbf H\Big)^{-1}
\tag{38}
\]

**★ 论证**：估计 \([G N_t\times N_r]\) 元素的 \(\mathbf H\) 只需要 **\(G\) 个超参**，
而这正是借助 RG 稀疏结构才成立的。超参越少 → 超参估计越准 → 欠定情况下性能越好。

> **★ 这就是本项目"行级支撑 + 每行独立 \(\gamma_d\) + 3 个全局超参"的理论卖点**：
> 元素级 BG 需要 \(M\times N\) 个超参；项目的模型只用
> \(M\) 个（\(\gamma_d\)）+ 3 个（\(\rho,v_s,v_l\)）= \(M+3\) 个。
> `01_constraints/00_dd_research_idea.md` §2.3 第 3 问只写了"如何学习"，**没有写出这个超参计数的论证**，
> 建议补进论文 motivation。

### 4.3 EM 更新（★ 可直接对照本项目的 \(\gamma_d\) 软计数）

**E 步**：

\[
\hat{\mathbf M}^{(j)}=\boldsymbol\Gamma^{(j-1)}\mathbf H^H\mathbf R_v^{-1}\mathbf Y_{TF,P}
\tag{A2}
\]

\[
\boldsymbol\Sigma^{(j)}=\mathbf H\mathbf R_v^{-1}
\Big(\mathbf I_{N_tN_r}-\mathbf R_v^{-1}(\mathbf I_{N_t}\otimes\boldsymbol\Gamma^{(j-1)})\mathbf H\Big)^{-1}
\]

**M 步（Theorem 1）**：

\[
\Gamma_i^{(j)}
=\frac{1}{N_rN_t}\sum_{r=1}^{N_r}\sum_{t=1}^{N_t}
\Big[\big|\hat M^{(j)}_{(t-1)N_t+i,\,r-1}\big|^2
+\Sigma^{(j)}_{(t-1)N_t+i,\,(t-1)N_t+i}\Big]
+\frac{1}{N_t}\sum_{t=1}^{N_t}\Sigma^{(j)}_{(t-1)N_t+i,\,(t-1)N_t+i}
\tag{40}
\]

**结构解读**（对本项目极其有用）：
- 第一项 = **后验二阶矩的加权平均**（|\(\hat M\)|² + 对角方差）；
- 第二项 = **额外的方差修正项**（与本项目 \(E_c=\sum q_d w^{(c)}(|\mu|^2+\xi)\) 同族，但多一项）；
- 系数 \(1/(N_rN_t)\) = **责任加权**，与本项目的 \(q_d w^{(c)}_{d,n}\) 同构。

> **★ 一个值得注意的差别**：Srivastava 的超参是**每个格点一个** \(\Gamma_i\)（\(G\) 个），
> 本项目的 \(\gamma_d\) 是**每行一个**（\(M\) 个），而且本项目的 \(\gamma_d\) 控制的是
> **零/非零**，Srivastava 的 \(\Gamma_i\) 控制的是**幅度**。
> 二者其实是**互补的两件事**：
> Srivastava = 每格点幅度先验；项目 = 每行零/非零先验 + 全局幅度混合。
> **→ 可以合并成一个模型**：行级 Bernoulli 门控 × 格点级 Gamma 幅度。
> 这是本项目目前没有的一块（见 `03_literature/project_mapping/20_actionable_for_project.md` P1-4）。

---

## 5. RG-OMP（Algorithm 1）

与常规 OMP 的差别：

| 步骤 | 常规 OMP | RG-OMP |
|---|---|---|
| 相关性度量 | 单列最大 | **按组索引** \(j=\arg\max_k \sum_t \|\Psi_{(t-1)\bar G+k}^H R_{i-1}\|\) |
| 选入支撑 | 1 列 | **\(N_t\) 列（整组）** |
| 结果 | 稀疏 | **行-组稀疏** |

代价：OMP 的**误差传播**与对字典/停止阈值的敏感性。

---

## 6. ★ TF 域导频：观察层的另一条路线

| 方案 | 导频位置 | DD 域保护区 | 开销 |
|---|---|---|---|
| 本文 | **TF 域**（\(N_p\) 个时域导频符号，全 TA 共用） | **不需要** | \(\eta=\frac{N_p}{N+N_p}\) |
| EP 基线 [16] | DD 域 | 每 TA 一个 DD 保护区 | \(\eta_{EP}=\frac{MN(N_t\bar M+\bar L+N_t)(2N+1)}{\cdots}\) |

实测（Table VI）：

| 系统 | \(N_t\) | 本文 \(\eta\) | EP \(\eta\) |
|---|---|---|---|
| System-I | 1 / 2 | 0.2 / 0.2 | 0.54 / 0.83 |
| System-II | 2 / 3 / 4 | 0.11 / 0.11 / 0.11 | 0.197 / 0.26 / 0.33 |

**优点**：
- 训练时长灵活（\(N_p\) 可调）；
- 开销**与 \(N_t\) 无关**（所有 TA 共用同一段导频时长）；
- 分数多普勒可处理（网格过采样）。

**代价（论文未强调，但很关键）**：
- 字典 \(\boldsymbol\Psi\) 规模 \(MN_p \times (M+1)(G+1)N_t\)，**列相关性高**；
- 这就是论文不用 AMP 而用 **BL** 的原因——**高条件数会让贪心/AMP 类方法失效**；
- 数值上对 BL 的 EM 收敛性依赖更强。

> **★ 与本项目的对照**：`02_research/observation_design/03_guard_and_overhead.md` 实测本项目 EP 布局
> `column_full` 在 \(N_p=4\) 时总开销 **4.69%**，\(N_p=16\) 时 **9.38%**。
> 论文的 TF 域方案在 System-I 相当于 **20%**——**数值上本项目的 EP 反而更低**。
> **但结构性优势不同**：论文的方案开销与天线数无关且完全无 DD 保护区；
> 本项目的 EP 开销随 \(N_p\) 线性增长但绝对值小。
> 结论：**不必因为这篇论文改用 TF 域导频**，但应把它作为
> "观察层备选设计"记录，并理解其适用条件（高条件数 → 必须用 BL 而非 AMP）。

---

## 7. 分数多普勒的处理（★ 对本项目最重要的一条对照）

论文的做法是**网格过采样**：多普勒格点数 \(G \gg N\)，
未知量是 \(h_{i,r,t,j}\)（on-grid 系数），分数多普勒由字典体现。

量化结果（Fig. 7）：

- 分数多普勒（\(|\kappa_i| \le 1/2\) 均匀分布）下性能**略有下降**；
- 加大 \(G\)（32 → 40）性能恢复；
- 与整数多普勒情形仍很接近。

> **★ 三种口径必须分清**（这直接决定本项目行内先验怎么设计）：
>
> | 口径 | 未知量 H 的行内长什么样 | 出处 |
> |---|---|---|
> | **(a) 泄漏烘焙进 H** | 连续拖尾，行内无精确零 | 一些 off-grid 文献；`01_constraints/00_dd_research_idea.md` §2.1 目前的声明 |
> | **(b) on-grid + 过采样网格** | 少数尖峰 + 大量精确零；泄漏在字典里 | **Srivastava**；**Ouchikh**（整数 tap，不处理分数） |
> | **(c) on-grid + 字典含模糊函数** | 同 (b)，但字典列 = 完整移位算子 | Srivastava 的 \(\boldsymbol\Psi_{i,j}\) 正是这种 |
>
> 本项目代码目前走的是 **(b)/(c)**（`H_true` = 整数 DD 矩阵，
> `dd_to_delay_time` 做多普勒合成），而 `01_constraints/00_dd_research_idea.md` §2.1 声明的是 **(a)**。
> **见 `03_literature/project_mapping/20_actionable_for_project.md` P0-1。**

---

## 8. 仿真设置

| 参数 | System-I | System-II |
|---|---|---|
| 载频 | 4 GHz | 28 GHz |
| 子载波间隔 | 15 kHz | 78.125 kHz |
| (M, N) | (32, 32) | (128, 128) |
| 导频数 \(N_p\) | 8 | 128 |
| CP | 16 | 16 |
| 主径数 \(L_p\) | 5 | 32 |
| 最大时延扩展 \(\bar M\) | 16 | 5 |
| 最大多普勒扩展 \(\bar N\) | 8 | 32 |
| 多普勒网格 \(G\) | 8 | 16 |
| 脉冲 | 矩形 | 矩形 |

速度剖面（System-I）：0 / 126.9 / 253.8 / 380.7 / 507.6 km/h（5 条路径）。

停止参数：\(\epsilon=10^{-6}\)，\(N_{\max}=50\)。

---

## 9. 主要结论

1. **RG-BL 全面优于** LS / MMSE / MFOCUSS / EP / RG-OMP / 常规 BL / 常规 OMP。
2. **★ 观测维度增加只改善结构化方法**（Fig. 5a）：
   - \(N_r\) 从 2 增到 4：RG-BL 明显改善；**BL / OMP / EP 完全不变**。
   - 原因：BL/OMP 不利用行稀疏，EP 无法利用 TA-RA 间的公共支撑。
   - **★ 这是本项目最有价值的可证伪实验设计**（见 `03_literature/project_mapping/20_actionable_for_project.md` P1-2）。
3. **★ 欠定场景优势最大**（Fig. 5b）：\(N_t=4,N_r=2\) 时
   \(G N_tN_r=1224\) 个待估量 vs \(MN_pN_r=512\) 个观测，RG-BL 仍最优。
   OMP / FOCUSS 明显退化。
4. **导频开销可调**（Fig. 6b）：RG-BL 在 \(\eta=0.2\) 时 NMSE 已低于 RG-OMP 的 \(\eta=0.33\)。
5. **DPS 脉冲**（Fig. 8）：边缘符号被压低，NMSE 退化、BER 退化更多。
   **★ 本项目决定用 Dirac 脉冲**（矩形脉冲的极限），属于"矩形"一类，
   应预期到与本文 Fig. 8 类似的边界效应。

---

## 10. 对本项目的可用结论（摘要，详见 `03_literature/project_mapping/20_actionable_for_project.md`）

| 编号 | 结论 | 落点 |
|---|---|---|
| P1-2 | 「观测维度↑ 只改善结构化方法」的可证伪实验 | `01_constraints/00_dd_research_idea.md` §8.3 实验设计 |
| P1-3 | 超参计数论证：\(M+3\) vs \(M\times N\) | `01_constraints/00_dd_research_idea.md` §2.3 |
| P1-4 | 合并 Srivastava 的格点级 Gamma 幅度 + 项目的行级门控 | 【C 类·模型变更】 |
| P1-5 | 把"行稀疏"与 Srivastava 的"行-组稀疏"区分表述 | `01_constraints/00_dd_research_idea.md` §2.2 / 论文写作 |
| P2-2 | TF 域导频作为观察层备选设计（开销与天线数无关） | `02_research/observation_design/03_guard_and_overhead.md` 备选章节 |
| P2-3 | Doppler 维过采样作为 Baseline-B 可选轴 | `02_research/algorithms/11_baseline_a_uamp_bgm_bp_mf.md` §14 实现顺序 |
