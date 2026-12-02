# 11 · Gehlot, Srivastava, Yadav, Hanzo, arXiv:2603.26902v1, 2026-03-27

> **Gaussian Mixture Model Based Bayesian Learning for Sparse Channel Estimation in Orthogonal Time Frequency Space Modulated Systems**
> Surbhi Gehlot, Suraj Srivastava, Sandeep Kumar Yadav（IIT Jodhpur）, Lajos Hanzo（Univ. of Southampton）
> arXiv:2603.26902v1 [eess.SP]，2026 年 3 月 27 日（**预印本，尚未见期刊版**）
> 原文提取：`03_literature/raw_text/arxiv2603_26902.txt`（pdftotext -layout，IEEE 双栏；**公式下标希腊字母被提取器丢失**，引用需回原 PDF 核对）

> **本篇与本项目的关系**：**`notes/02`（Srivastava RG-BL）的直系后继**，同一课题组（IIT Jodhpur + Southampton）。
> 它一次性提供了本库 `30_related_work_map.md` 里长期空缺的**两项**：
> **BCRLB 推导**（P2-3）与**免 DD 护区的 TD 域导频路线**（P2-1）。

---

> ⚠ **2026-12-01 逐页渲染核对后的更正**（原文 PDF 本轮从 arXiv 重新取回并校验一致，SHA `614889d2…`，14 页；见 `08_逐篇深读与落地规划/LIT-E-011_Gehlot2026_深度精读与落地规划.md`）
> 1. **★ §4.1 的 `J_prior` 抄错了**：原文（p.7 逐字核对）是「The prior term reduces to **J_prior = Γ^{-1}**」，且先验写作 **p(h) = CN(0, Γ)**（原文用 **Γ**，不是 Σ）。笔记原写 `J_prior = −I` ⇒ **符号与数值都错、方向还相反**（−I 与 Γ^{-1} 量纲不同）。已更正。
> 2. **★ 式 (34) 漏了 `tr`**：原文为 `MSE(ĥ) ≥ tr([J_data + J_prior]^{-1})`；笔记写成 `(J_data+J_prior)^{-1}`（无 trace）⇒ 量纲不同。已更正。
> 3. **口径提醒**：BCRLB 给的是 **MSE 域**，而项目的指标是**归一化 NMSE**（`‖Ĥ−H‖²_F/‖H‖²_F`）⇒ 报告时须写 `NMSE ≥ tr([J]^{-1})/E‖H‖²_F`。
> 4. **既有台账已登记"模板已就位"**：`04_项目启发与映射/20_actionable_for_project.md:658`（P2-3，2026-11-23 补）已引用本篇 §IV 与刘飞 2021 §4.4；其落点 `01_constraints/00_dd_research_idea.md` §8.3 **目前仍无 CRB 内容**。
> 5. **CRLB 的出处链**：刘飞 2021 郑州大学博士论文 §4.4（p.77–83，**最早的 CRLB 出处**，其第 4 章即 Song HMP 的完整中文推导）→ Song et al. CL 2023（LIT-E-003）→ 本篇。
> 6. **原文页眉**：arXiv:2603.26902v1 [eess.SP] 27 Mar 2026，**预印本，未见期刊版**。


## 1. 一句话概括

把 OTFS 的 DD 域 CSI 估计做成一个 **GMM（高斯混合）先验 + SBL** 的贝叶斯推断问题：
逐 DD 格的复增益由 **K 分量复高斯混合**建模，先验的稀疏性由 **Theorem 1 的稀疏性界**保证，
EM 联合更新混合权重与各分量方差；导频改用 **TD（时域）域**，**完全不需要 DD 域护区**；
并推导 **Oracle-MMSE** 与 **BCRLB** 两个基准。

---

## 2. 系统与观测模型

### 2.1 OTFS 框架（式 1–4）

\[
X_{TF}(m,n)=\frac{1}{MN}\sum_{\kappa=0}^{M-1}\sum_{c=0}^{N-1}X_{DD}(\kappa,c)e^{j2\pi(\kappa c/N-m/M)}
\qquad\Longleftrightarrow\qquad X_{TF}=\mathbf F_M X_{DD}\mathbf F_N^H
\]

- **矩形**发射脉冲 \(g_{tx}(t)\)，Heisenberg 变换后
  \(\mathbf S=\mathbf G_{tx}\mathbf F_M^H\mathbf X_{TF}=\mathbf G_{tx}\mathbf X_{DD}\mathbf F_N^H\)，
  列向量化得 \(\mathbf s=(\mathbf F_N^H\otimes\mathbf G_{tx})\mathbf x_{DD}\)；
- **每帧一个 CP**（CP-aided），与 `notes/09` 的"整帧只需一个 CP"一致。

### 2.2 ★ 分数多普勒的显式建模（式 5、19）

\[
h(\tau,\nu)=\sum_{i=1}^{L_p}h_i\delta(\tau-\tau_i)\delta(\nu-\nu_i)
\]

- **时延取整数 tap**：\(\tau_i=l_i/(Mf_c)\)（理由：\(1/(Mf_c)\) 远细于宽带时延展宽）；
- **多普勒允许分数**：\(\nu_i=c_i/(NT)\)，\(c_i=k_i+\epsilon_i\)，\(|\epsilon_i|<\tfrac12\)，\(k_i=\text{round}(c_i)\)；
- **多普勒网格过采样**（沿用 Srivastava `notes/02` 的路线）：多普勒网格大小取 \(G'\ge N'\)，

\[
h(\tau,\nu)=\sum_{\kappa=0}^{M'-1}\sum_{j=0}^{G'-1}h_{ij}\delta(\tau-\kappa_i)\delta(\nu-\nu_j),\quad
\kappa_i=\tfrac{Mf_c\tau_i}{1},\ \nu_j=\tfrac{G'NT\nu_j^{\rm phys}}{N}
\]

整数多普勒 tap \(k_j=\text{round}(\nu_jN/G')\)，分数部分 \(\nu_j=\nu_jN/G'-\text{round}(\nu_jN/G')\)。

> ★ **这是 P0-1 的"分支 (b) 过采样路线"的一个完整、可引用的实现**，
> 与 `notes/07`（Ding 的虚拟网格线性近似）是**同一族方法**的两种写法：
> `07` 把过采样网格与线性近似耦合进一个 EM，`11` 用**显式字典** \(\mathbf\Phi\) 处理。
> **本项目若走分支 (b)，`11` 是更接近本项目算子结构的参照。**

### 2.3 TD 域导频与字典（式 20–25）

- TD 导频向量 \(\mathbf s_p\in\mathbb C^{N_p\times1}\)，**插在 OTFS 帧之间**；
- 去 CP 后接收：\(\mathbf r_p=\mathbf H\mathbf s_p+\mathbf n_p\)；
- 字典：每个 DD 格点 \((i,j)\) 对应一个有效测量向量 \(\Lambda_{ij}\)（由 \(\mathbf\Pi_i\) 移位 + \(\mathbf D_j\) 多普勒对角阵构成），
  逐列堆叠成 \(\mathbf\Phi\in\mathbb C^{N_p\times MG'}\)；
- 稀疏向量 \(\mathbf h=[\mathbf h_{00},\mathbf h_{10},\dots,\mathbf h_{0N-1},\mathbf h_{01},\dots]^T\)；
- 观测模型（式 25）：\(\mathbf r_p=\mathbf\Phi\mathbf h+\mathbf n_p\)。

> ★ **这是 P2-1（TF 域导频备选）的具体形态**：
> 与 `notes/02` 的 TF 域导频相比，本文改为 **TD 域**，收发结构更简单（见 §4.2 的开销对比）。

### 2.4 DD 域噪声协方差（式 16–17）

\[
\mathbf v_{DD}=(\mathbf F_N^H\otimes\mathbf G_{rx})\,\mathbf w,\qquad
\mathbf R_{v,DD}=\sigma^2\mathbf I_{MN}\,(\mathbf G_{rx}\mathbf G_{rx}^H)
\]

> ★ **这是 P0-4 的第三方独立写法**，与 `notes/09` §2.3 完全一致：
> 协方差 = σ² × **接收窗矩阵的二次型**。
> 矩形脉冲 ⇒ \(\mathbf G_{rx}=\mathbf I\) ⇒ **标量白**。
> 至此 P0-4 有**三处独立表述**（`02`、`09`、`11`）指向同一结论。

---

## 3. ★ GMM-SBL 概率模型与更新式

### 3.1 信道统计：复高斯混合（式 6）

\[
p(h_i)=\sum_{k=1}^{K}\pi_k\,\mathcal{CN}\big(h_i;\,\mu_k,\ \sigma_k^2\big),\qquad \sum_k\pi_k=1,\ \pi_k\ge0
\]

- **均值 \(\mu_k\) 一般不为零** ⇒ 可表达 **LOS 分量**；
- 传统 OTFS 信道建模假定每路径增益服从**单一复高斯**（= \(K=1\) 的特例），本文用 GMM 放宽。

### 3.2 DD 域层次先验（式 26）

\[
p(\mathbf h)=\sum_{k=1}^{K}\pi_k\,\mathcal{CN}\big(\mathbf h;\,\boldsymbol\mu_k,\ \mathbf\Sigma_k\big),\qquad
\mathbf\Sigma_k=\mathrm{diag}(\sigma_k^2)
\]

### 3.3 ★ Theorem 1（稀疏性界）

设隐变量 \(z\in\{1,\dots,K\}\) 指示混合分量，\(\Pr(z=k)=\pi_k\)，层次先验
\(p(\mathbf h)=\sum_k\pi_k\,\mathcal{CN}(\mathbf 0,\boldsymbol\Sigma_k)\)，则存在常数 \(C>0\) 使

\[
p(\mathbf h)\ \le\ C\cdot\prod_{r=1}^{MN}|h_r|^{-2}
\]

- 附录 A 给出证明：对每个分量 \(\mathcal{CN}(\mathbf 0,\boldsymbol\Sigma_k)\) 存在常数 \(C_k\) 使
  \(\mathcal{CN}(\mathbf 0,\boldsymbol\Sigma_k)\le C_k\prod_r|h_r|^{-2}\)，混合后仍成立；
- 取 \(\psi(h)=\prod_r|h_r|^{-2}\) ⇒ **evidence 最大化会促进稀疏解的鲁棒恢复**。

> ★ **这是本项目可以引用的"稀疏性来自先验形状"的正式定理**。
> 本项目 `project_analysis/05` 的行级支撑是**实证**得到的（2–3 行 × 9 列），
> 而这篇给出的是**先验侧的稀疏性保证**——两者互补，
> 但**不能混用**（本项目的先验是行级 Bernoulli，不是这里的逐格高斯混合）。

### 3.4 EM 更新（Theorem 2，式 28–33；Algorithm 1）

**E 步**（逐快照 \(i\)、逐分量 \(k\)）：

\[
\mathbf A_k^{(t)}=\sigma^2\mathbf I_{N_p}+\boldsymbol\Sigma_k^{(t)}\mathbf\Phi^H\mathbf\Phi
\]

\[
\boldsymbol\mu_{i,k}^{(t)}=\boldsymbol\Sigma_k^{(t)}\mathbf\Phi^H\mathbf A_k^{(t)-1}\mathbf r_{p,i},\qquad
\boldsymbol\Sigma_k^{(t)}=\boldsymbol\Sigma_k^{(t)}-\boldsymbol\Sigma_k^{(t)}\mathbf\Phi^H\mathbf A_k^{(t)-1}\mathbf\Phi\boldsymbol\Sigma_k^{(t)}
\]

责任度（对数域）：

\[
\ell_{i,k}^{(t)}=-\Big(\mathbf r_{p,i}^H\mathbf A_k^{(t)-1}\mathbf r_{p,i}+\log\det\mathbf A_k^{(t)}+N_p\log(\pi_k)\Big)
\]

\[
\tilde\xi_{i,k}^{(t)}=\pi_k^{(t)}e^{\ell_{i,k}^{(t)}},\qquad
\xi_{i,k}^{(t)}=\frac{\tilde\xi_{i,k}^{(t)}}{\sum_{r=1}^{K}\tilde\xi_{i,r}^{(t)}}
\]

**M 步**（逐格点 \(r\) 更新方差）：

\[
\sigma_{k,r}^2{}^{(t+1)}=
\frac{\sum_{i=1}^{L}\xi_{i,k}^{(t)}\Big(|\mu_{i,k,r}^{(t)}|^2+\big[\boldsymbol\Sigma_k^{(t)}\big]_{rr}\Big)}
{\sum_{i=1}^{L}\xi_{i,k}^{(t)}}
\qquad\Longrightarrow\qquad
\boldsymbol\Sigma_k^{(t+1)}=\mathrm{diag}\!\left(\frac{\sum_i\xi_{i,k}^{(t)}\mathbf e_{i,k}^{(t)}}{N_k^{(t)}}\right)
\]

**混合权重**：

\[
\pi_k^{(t+1)}=\frac{1}{L}\sum_{i=1}^{L}\xi_{i,k}^{(t)}
\]

**条件均值估计（CME）**：\(\hat{\mathbf h}^{(i)}=\sum_{k=1}^{K}\xi_{i,k}^{(T)}\boldsymbol\mu_{i,k}^{(T)}\)。

> ★ **重要设计点**：责任度 \(\xi_{i,k}\) 是**快照级**的（不是逐格点的），
> 所以混合结构**不施加逐系数硬聚类**——这正是作者强调的
> "preserves the explicit hyperparameter based sparsity control of SBL while introducing mixture modeling"。

### 3.5 与本项目模型的关系（对照）

| | 本文 GMM-SBL | 本项目行级 BGM |
|---|---|---|
| 稀疏单元 | **逐 DD 格**（\(h_r\)） | **时延行**（\(t_d\)） |
| 稀疏性来源 | 先验形状（Theorem 1 的 \(\prod|h_r|^{-2}\) 界） | **行级 Bernoulli 门控** |
| 混合 | \(K\) 分量复高斯，**均值非零** | **2 分量零均值**高斯，权重 \(\rho\) |
| 混合权重粒度 | **全局** \(\pi_k\) | 全局 \(\rho\) |
| 标签 | **隐式**（EM 责任度，不做硬聚类） | **已边缘化** |
| 超参个数 | \(K\) 个 \(\pi_k\) + \(MN\) 个 \(\sigma_{k,r}^2\) | \(M\) 个 \(\gamma_d\) + 3 个全局 |

> ★ **关键差异**：本文的超参个数是 **\(MN\)**（逐格方差），本项目是 **\(M+3\)**。
> 这正是 P1-3「超参计数论证」的**反面对照**：
> 混合先验更灵活，但代价是**超参数量级回升**。
> → 本项目若要引入"非零均值"（LOS 分量）或更多分量，**必须重新核算超参计数**，
> 否则 P1-3 的卖点被推翻。**这是 P1-3 的一条重要边界条件。**

---

## 4. 性能基准与仿真

### 4.1 ★ Oracle-MMSE 与 BCRLB（式 34）

**Oracle-MMSE**（真值支撑上的 MMSE）：

\[
\hat{\mathbf h}_{\rm O\text{-}MMSE}=(\mathbf O^H\mathbf R_v^{-1}\mathbf O+\mathbf I)^{-1}\mathbf O^H\mathbf R_v^{-1}\mathbf r_p
\]

**BCRLB**：贝叶斯信息分解 \(\mathcal J=\mathcal J_{\rm data}+\mathcal J_{\rm prior}\)，其中

\[
\mathcal J_{\rm data}=L\,\mathbf H^H\mathbf R_v^{-1}\mathbf H,\qquad
\mathcal J_{\rm prior}=-\mathbb E_h\Big[2h^T\nabla_h\log p(h)\Big]
\]

\[
\mathrm{MSE}(\hat{\mathbf h})\ \ge\ \mathrm{tr}\big([\mathcal J_{\rm data}+\mathcal J_{\rm prior}]^{-1}\big)
\]

- **单高斯先验** \(p(\mathbf h)=\mathcal{CN}(\mathbf 0,\boldsymbol\Gamma)\) 时 \(\mathcal J_{\rm prior}=\boldsymbol\Gamma^{-1}\)，**有闭式**；
- **一般 \(K\) 分量复高斯混合先验：\(\mathcal J_{\rm prior}\) 无闭式** ⇒ 只能蒙特卡洛数值估计；
- \(L\) 大时数据项主导，BCRLB 与 Oracle 重合。

> ★★★ **这是 P2-3（CRB 基线）的直接模板**，而且给出了**项目必须自己处理的额外工作**：
> 本项目先验是**行级 Bernoulli + 双高斯混合**（边缘化），
> 严格意义上 \(\mathcal J_{\rm prior}\) **同样没有闭式**。
> 本文已经示范了怎么处理：**蒙特卡洛估计 \(\mathcal J_{\rm prior}\)**。
> → 本项目的 CRB 报告口径应照此设计。

### 4.2 ★ 导频开销的三方对比（§V-F）

| 方案 | 开销 | 依赖 | 复杂度 |
|---|---|---|---|
| **TD 域（本文）** | \(\eta_{\rm TD}=\dfrac{N_p}{MN+N_p}\approx\mathbf{0.0725}\)（\(N_p=80,\ MN=1024\)） | **不依赖** \((N',M')\) | 只发 \(N_p\) 个原始导频符号，**无 DD 护区**，收发结构最简 |
| DD 域（无护区，引 [14]） | \(\eta_{\rm DD}\approx\dfrac{MN}{(4N'+1)M}\) | **依赖** \((N',M')\) | 色散信道下开销上升 |
| TF 域（引 [8]，即 `notes/02`） | \(\eta_{\rm TF}=\dfrac{N_pN}{N+N_p}\) | 不依赖 | 需 \(MN_p\) 个导频符号 + 额外线性变换与结构化矩阵运算 |

> ★★★ **P2-1 第一次有了可比的定量三方对照**。
> 结论对本项目**直接相关**：
> - 本项目当前 EP 布局的开销实测 4.69 %–15.63 %（见 `20_actionable_for_project.md` P2-1），
>   **落在 TD 域（7.25 %）的量级内**；
> - **TD 域路线值得作为观测层的正式备选轴登记**——它不需要 DD 护区，
>   而本项目的护区是"时延单边 + 多普勒对称"的非平凡设计；
> - 但 TD 域需要**改动观测层定义**（导频在时域、字典 \(\mathbf\Phi\) 重建），**本轮范围外**。

### 4.3 仿真设置（Table II）

| 参数 | 值 |
|---|---|
| 载频 / 子载波间隔 | 4 GHz / 15 kHz |
| 帧尺寸 | \(M=32,\ N=32\)（另测 \(M=64\)） |
| 最大时延展宽 \(M'\) / 多普勒展宽 \(N'\) | 16 / 10 |
| **多普勒网格 \(G'\)** | **20**（⇒ 相对展宽 **2× 过采样**） |
| CP 样点 \(P\) | 16 |
| 导频数 \(N_p\) | 80（另测 120/140/160/180） |
| 路径数 \(L_p\) | 5 |
| 训练快照 \(L\) | 10 |
| 调制 / 脉冲 | QPSK / 矩形 |

**信道剖面（Table III）**：5 条路径，时延 2.08 / 4.164 / 6.246 / 8.328 / 10.42 μs，
多普勒 0 / 470 / 940 / 1410 / 1880 Hz，速度 0 / 126.9 / 253.8 / 380.7 / 507.6 km/h。
**第 1 条多普勒为 0 ⇒ LOS 分量**（这正是 GMM 需要非零均值的物理原因）。

### 4.4 主要结论

1. **GMM-SBL 在全 SNR 区间 NMSE 最优**，高 SNR 时**逼近 Oracle-MMSE 与 BCRLB**；SER 同样最优；
2. **导频长度**：\(N_p\) 从 80 增到 140，NMSE 改善 **>6 dB**；
3. **快照数**：0 dB 时 \(L=1\to10\)，NMSE 从 \(6.39\times10^{-1}\) 降到 \(7.13\times10^{-2}\)；
4. **分数多普勒**：\(G'>N'\) 时保持稳定；\(N_p\) 120/160/180 递增可进一步改善；
5. **时延分辨率**：\(M\) 从 32 增到 64（固定 \(M'\)）性能变化很小；
   适度增加 \(M'\) 可恢复性能，且**不增加计算量**（因为 \(M'\ll M\)）；
6. **★ 混合阶数选择**（§V-D）：
   - \(K_{\rm true}=2,\ K_{\rm model}=2\) 相对单高斯 SBL：**0 dB 时 NMSE 降约 13 %，5 dB 时降约 18 %**；
   - \(K_{\rm true}=4,\ K_{\rm model}=4\)：**0 dB 时降超 35 %**；
   - \(K_{\rm true}=1\) 时 \(K_{\rm model}=1\) 最优（高阶模型只是轻微波动）；
   - \(K_{\rm model}=4\) **过参数化**导致轻微退化；
   - **结论：固定 \(K=2\) 是稳健且计算高效的折中**；
7. **混合构型（Table IV）**：A 分离良好 / B 聚类 / C 权重不均 / D 含离群点——
   C（同均值不同方差）最差，D 对噪声最敏感；
8. **复杂度（Table V）**：每轮随 \((M',N')\) 与 \(K\) **线性**，
   三次项来自 \(N_p\times N_p\) 协方差求逆（\(N_p^3\)）；
   主要负担取决于 \(N_p\) 与稀疏 DD 网格 \((M',N')\)，**与整帧 \((M,N)\) 无关**。

---

## 5. 对本项目的可用结论

| 编号 | 结论 | 落点 |
|---|---|---|
| **P2-3 模板** | ★★★ **BCRLB 的完整推导**（\(\mathcal J=\mathcal J_{\rm data}+\mathcal J_{\rm prior}\)）+ **Oracle-MMSE**；且明确指出**一般混合先验的 \(\mathcal J_{\rm prior}\) 无闭式**，需蒙特卡洛 | `01_constraints/00_dd_research_idea.md` §8.3；`02_research/algorithms/11_baseline_a_uamp_bgm_bp_mf.md` §13；论文评估口径 |
| **P2-1 定量** | ★★★ **导频开销三方对照**：TD 域 0.0725（不依赖 \((N',M')\)）/ DD 域无护区（依赖）/ TF 域（需 \(MN_p\) 符号 + 额外变换） | `02_research/observation_design/03_guard_and_overhead.md` 增补"备选观测层"节 |
| **P1-3 边界** | ★★ **超参计数论点的边界条件**：GMM-SBL 用 **\(MN\) 个逐格方差**换灵活性，混合阶数 \(K=2\) 已足够 ⇒ **本项目若引入更多分量/非零均值，必须重新核算超参计数**，否则 P1-3 卖点被推翻 | `02_research/algorithms/11_baseline_a_uamp_bgm_bp_mf.md` §2/§7；论文 motivation |
| **P0-2 补** | ★ **K=2 是稳健折中**的独立实证（本文 §V-D：\(K_{\rm true}=2\) 相对单高斯降 13 %–18 %）—— 与本项目 C-1 **三分量**（零 + 大 + 小）的选择同向，但**本项目的零原子是额外的一维**，不是混合分量 | `project_mapping/20_actionable_for_project.md` P0-2 |
| **P0-4 佐证** | 噪声协方差 \(\mathbf R_{v,DD}=\sigma^2\mathbf I(\mathbf G_{rx}\mathbf G_{rx}^H)\) 是 P0-4 的**第三处独立表述** | `08_decisions/OPEN_ISSUES.md` P0-4 |
| **P1-26** | ★ **LOS 分量需要非零均值**：本文信道含 Doppler=0 的 LOS 路径，GMM 因此允许 \(\mu_k\ne0\)。本项目 NTN-TDL 剖面含 LOS 行（`project_analysis/05` 提到 TDL-D 第 0 行动态范围 38.4 dB）⇒ **本项目的两高斯零均值混合无法表达 LOS**，这是一个**已存在的模型缺口** | `project_mapping/20_actionable_for_project.md` P0-2；`01_constraints/00_dd_research_idea.md` §7 模型变体表 |
| **P1-27** | **"稀疏性界来自先验形状"的形式化**（Theorem 1）可作为论文中"行级先验为何能恢复稀疏"的**理论支撑**之一（但需注意它是逐格高斯混合下的结论，**不能直接搬到行级 Bernoulli**） | 论文 §3 理论；`02_research/theory/` |
| **P2-10** | **多普勒网格过采样倍率的可比数字**：本文 \(G'=20\) 覆盖 \(N'=10\) ⇒ **2× 过采样**；`notes/07` 给出"倍率 1→3 收敛" | `02_research/algorithms/11_baseline_a_uamp_bgm_bp_mf.md` §14 Baseline-B 过采样轴 |

### 明确不采纳

| 不采纳 | 原因 |
|---|---|
| **逐格点超参（\(MN\) 个 \(\sigma_{k,r}^2\)）** | 与 P1-3 的超参计数卖点正面冲突（\(MN\) vs \(M+3\)）。只作对照。 |
| **GMM 的非零均值分量作为主模型** | 与项目的"零均值双高斯 + 行级门控"硬约束冲突；作为 **P1-26 的模型缺口记录**与 C 类候选。 |
| **TD 域导频作为本轮主线** | 需改动观测层定义（字典 \(\mathbf\Phi\) 整体重建），超出本轮范围；登记为正式备选轴（P2-1）。 |
| **EM 取代 BP–MF** | 本项目的 BP–MF 有自己的行级证据累加与阻尼调度；本文 EM 面向逐格 GMM，粒度不同。 |

---

## 6. 引用与可追溯

- 原文：`03_literature/raw_text/arxiv2603_26902.txt`（1086 行）
- BibTeX：`bibliography/references.bib` → `gehlot2026gmmsbl`（本轮新增）
- **外部路径说明**：该 PDF 原在 `<USER>\Desktop\`，现已被移入
  `<USER>\WPS Cloud Files\.757644119\cachedata\9A816D882A474C2B905CDAF2E666D9B1\2603.26902v1.pdf`
  （**桌面副本已不存在**，见 `papers/SOURCES.md`）。
- 本库相关条目：
  - `notes/02`（Srivastava RG-BL）—— **同一课题组的直系前作**；本文的 TD 域导频、
    多普勒网格过采样、TF/DD 开销对比都直接续接它；
  - `notes/06`（Raviteja EP）—— 本文**明确批评**其阈值法"SNR sensitive and requires careful tuning"，
    印证本库"阈值法只作对照基线"的判断；
  - `notes/09`（Raviteja 脉冲成型）—— 噪声协方差与 CP 结论一致；
  - `notes/07`（Ding Turbo-VBI）—— 分数多普勒过采样的另一实现（虚拟网格 + 线性近似 vs 本文的显式字典）。
