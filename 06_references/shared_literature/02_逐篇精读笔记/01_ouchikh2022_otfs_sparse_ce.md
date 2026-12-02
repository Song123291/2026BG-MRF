# 01 · Ouchikh et al., *IET Communications* 16:2158–2170, 2022

> **Sparse channel estimation algorithms for OTFS system**
> Rabah Ouchikh, Abdeldjalil Aissa-El-Bey, Thierry Chonavel, Mustapha Djeddou
> Laboratoire Télécommunications, École Militaire Polytechnique / IMT Atlantique, Lab-STICC
> DOI: 10.1049/cmu2.12469 · 开放获取（CC-BY）
> 原文提取：`03_literature/raw_text/ouchikh_otfs.txt`（pdftotext，公式编号可读）

---

## 1. 一句话概括

把 OTFS 的 DD 域信道估计**完整地表述为一个稀疏恢复问题**（信道向量 = 稀疏支撑向量 ⊙ 增益向量），
围绕它给出 5 个算法并做复杂度/性能对比；其中基于**均值场变分 + VB-EM** 的
**SoBaP（Soft Bayesian Pursuit）** 是全文最优解。

---

## 2. 系统与观测模型（与本项目观测层直接相关）

### 2.1 DD 域信道模型

\[
h(\tau,\nu)=\sum_{i=1}^{P} h_i\,\delta(\tau-\tau_i)\,\delta(\nu-\nu_i)
\tag{7}
\]

- \(P\) = 路径数；\(h_i\) = 复增益；\(\tau_i,\nu_i\) = 时延/多普勒移位。
- 时延/多普勒 tap：
  \[
  \{\tau_i,\nu_i\}=\{\tau_i \tfrac{1}{M f_c},\ \nu_i \tfrac{1}{NT}\}
  \tag{8}
  \]
- **时延取整数格、多普勒取整数格**（\(|\nu_i|\le \nu_{\max}\)），**不处理分数多普勒**。
- 分数时延也不考虑："对于典型宽带系统时延分辨率 1/(M f_c) 足够小，可取整数时延移位"。

> **与本项目的交叉验证**：论文明确指出**多普勒移位可正可负，但时延移位不能为负**，
> 因此 DD 域导频的保护区**只需布置在导频左侧**（时延方向单边）。
> 本项目 `02_research/observation_design/03_guard_and_overhead.md` 实算得到「时延支撑单边从 0 起、多普勒支撑 −4…+4 左右对称」，
> **与论文的物理结论一致**。这是本项目观测层设计的一次外部交叉验证。

### 2.2 端到端输入输出关系

OTFS 调制（ISFFT + Heisenberg 变换）→ 时变信道 → 匹配滤波 → Wigner 变换 → SFFT：

\[
y[k,l]=\sum_{\kappa=-\kappa_{\max}}^{l}\sum_{\lambda=0}^{k}
b_{\kappa,\lambda}\,h_{\kappa,\lambda}\,e^{j\theta_{\kappa,\lambda}}\,
x[[k-\kappa]_N,[l-\lambda]_M]+v[k,l]
\tag{12}
\]

其中：

- \(b_{\kappa,\lambda}\in\{0,1\}\) 是路径指示（on-grid 时为 1）；
- \(v[k,l]\) 为**加性循环白噪声**，方差 \(\sigma^2\)；
- \(\theta_{\kappa,\lambda}\) 是**矩形波形不完美双正交导致的已知相移**：

\[
\theta_{\kappa,\lambda}=
\begin{cases}
e^{j\frac{2\pi}{MN}\kappa(\lambda-\lambda')} & \lambda-\lambda' < M\\
e^{j\frac{2\pi}{MN}\kappa M - j\frac{2\pi}{MN}\kappa\kappa} & \text{otherwise}
\end{cases}
\tag{13}
\]

> **重要提示**：式 (12) 把噪声写成白噪声，但式 (13) 的存在说明矩形波形下
> **双正交性本身是有误差的**，噪声与信道之间实际上还有残余互作用。
> 这与 Srivastava 显式给出有色噪声协方差的做法形成对比，
> 见 `03_literature/synthesis/00_overview.md` §4 第 2 条。

### 2.3 导频图案与稀疏恢复问题

采用 Wang et al. 的 DD 域 EP 图案（护区比例比 Raviteja 的少）：

- 导频数 \(L_p=(2N_p+1)M_p\)；
- 护区数 \(L_g=(2(\kappa_{\max}+N_p)+1)(\ell_{\max}+M_p)-L_p\)；
- 数据数 \(L_d=MN-L_p-L_g\)。

导频位置按 §2.2 式 (14) 定义，**单边护区**（延迟方向无负 tap）。

稀疏恢复问题：

\[
\mathbf y_p = (\mathbf X^p\,\mathbf\Lambda^p)\mathbf h+\mathbf v
=\mathbf A\mathbf h+\mathbf v
\tag{15}
\]

其中 \(\mathbf h\in\mathbb C^L\) 只含 \(P\) 个非零元，
\(L=(2\kappa_{\max}+1)(\ell_{\max}+1)\)，
\(\mathbf h=\mathbf b\odot\mathbf g\)，\(\mathbf b\in\{0,1\}^L\) 为支撑，\(\mathbf g\) 为增益。

---

## 3. 概率模型（★ 与本项目主模型同构）

论文 §3.4.1 给出**显式标签版**的两状态高斯混合：

\[
p(h_k)=\sum_{k=1}^{L}p(h_k)
=\sum_{k=1}^{L}\Big[p_k\,\mathcal{CN}(h_k;0,\sigma_1^2)
+(1-p_k)\,\mathcal{CN}(h_k;0,\sigma_0^2)\Big],\quad \sigma_1^2\le\sigma_0^2
\tag{21}
\]

- \(p_k=p(b_k=1)\)：第 \(k\) 个格点非零的概率；
- **支撑变量**：\(b_k\) 独立 Bernoulli，\(p(\mathbf b)=\prod_k p(b_k)\)，\(b_k\sim\mathrm{Ber}(p_k)\)；
- **条件分布**：
  \[
  h_k\mid b_k\sim\mathcal{CN}\big(h_k;\,0,\,(\sigma_1^2)^{b_k}(\sigma_0^2)^{1-b_k}\big)
  \]
  ——即 \(b_k=1\) 取小方差、\(b_k=0\) 取大方差。
- **退化情形（★ 值得注意）**：若 \(\sigma_1^2\ge\sigma_0^2\)，解退化为最小二乘解。

> **与本项目的对照**：本项目 `01_constraints/00_dd_research_idea.md` §3.3 的边缘两高斯混合
> \[
> p(H_{d,n}\mid t_d=1,\rho,v_s,v_l)=\rho\mathcal{CN}(H_{d,n};0,v_s)+(1-\rho)\mathcal{CN}(H_{d,n};0,v_l)
> \]
> 与本文 (21) 的**数值结构完全一致**，差别只在两点：
> 1. **粒度**：论文是元素级（每个 DD 格点一个 \(b_k\)），项目是**行级**（每个时延行一个 \(t_d\)）；
> 2. **标签**：论文显式引入 \(b_k\)，项目**把标签边缘化掉了**，只保留数值责任权重。
>
> 论文的「\(\sigma_1^2\ge\sigma_0^2\) 退化为 LS」正好对应本项目
> `01_constraints/00_dd_research_idea.md` §8.2 单元检查清单里的 **\(v_s=v_l\) 边界**。

---

## 4. 五个算法

| 算法 | 类别 | 核心 | 复杂度 |
|---|---|---|---|
| **GOMP** | 贪心 | 广义 OMP，多索引/迭代 | `O(N_g L²)` |
| **I2S** | ℓ1 | 两阶段交替：支撑（凸松弛）+ 增益（MMSE） | `O(N_t L³)` |
| **RI2S** | ℓ1 | 重加权 ℓ1（阶段1 加权，阶段2 同 I2S） | `O(N_t L³)` |
| **MCMC** | 贝叶斯 | Gibbs 采样，边缘化 MAP | `O(N_m L²)` |
| **SoBaP** | 贝叶斯 | **均值场变分 + VB-EM** | `O(N_s L²)` |

### 4.1 I2S / RI2S 的两阶段结构（§3.2–3.3）

原问题：
\[
\min_{\mathbf b,\mathbf g}\|\mathbf y_p-\mathbf A(\mathbf b\odot\mathbf g)\|_2^2,\quad
\mathbf b\in\{0,1\}^L
\tag{17}
\]

松弛为带上下界的 ℓ1 问题：
\[
\min_{\mathbf b,\mathbf g}\|\mathbf y_p-\mathbf A(\mathbf b\odot\mathbf g)\|_2^2,\quad
\|\mathbf b\|_1\le\tau,\quad 0\le\mathbf b\le 1
\tag{18}
\]

- 阶段 1（给 g 求 b）：解凸问题，CVX 内点法；
- 阶段 2（给 b 求 g）：
  \[
  \mathbf g=\mathbf A\mathbf H_b\big(\mathbf A\mathbf H_b\mathbf A\mathbf H_b+\lambda\mathbf I\big)^{-1}\mathbf y_p
  \]
  （\(\mathbf H_b=\mathrm{diag}(\mathbf b)\)，\(\lambda=\sigma^2/\|g\|^2\)）
- 初始化 \(\mathbf g^{(0)}=\max_P(\mathbf g^{LS})\)，即取 LS 解最大的 P 个分量。

RI2S 只改阶段 1：用重加权 ℓ1 约束 \(\sum_k w_k|b_k|\le\tau\)，
权重更新 \(w_k^{(i+1)}=1/|b_k^{(i)}|\)，\(\epsilon\) 为稳定性下限，
自适应取值 \(\epsilon=\max\{|b^{(i-1)}_{(P+1)}|,10^{-3}\}\)。

### 4.2 ★ SoBaP 的 VB-EM 更新（附录 A.2/A.3）——最值得抄的部分

均值场分解：\(q(\mathbf g,\mathbf b)=\prod_k q(g_k,b_k)\)，且 \(q(g_k,b_k)=q(g_k\mid b_k)q(b_k)\)。

**E 步**：

\[
q(g_k\mid b_k)=\mathcal{CN}\big(m(b_k),\,\sigma^2(b_k)\big)
\tag{A.3}
\]

\[
\sigma^2(b_k)=\frac{g_k^2}{\sigma^2+b_k g_k^2 \mathbf A_k^T\mathbf A_k}
\tag{A.5}
\]

\[
m(b_k)=\frac{b_k\,g_k^2\,\mathbf A_k^T\mathbf r_k}
{\sigma^2+b_k g_k^2\mathbf A_k^T\mathbf A_k}
\tag{A.6}
\]

\[
q(b_k)\propto \exp\!\Big(-\frac{m(b_k)^2}{2\sigma^2}\Big)\,p(b_k)
\tag{A.7}
\]

其中 \(\mathbf r_k=\mathbf y_p-\sum_{l\ne k}q(b_l=1)m(b_l=1)\mathbf A_l\)（残差扣除腔效应）。

**噪声方差自适应更新**（附录 A.3，式 A.8）：

\[
\hat\sigma^2=\frac{1}{L}\sum_k\Big[
\|\mathbf y_p-\mathbf A(b_k g_k)\|_2^2
\Big]_{q(g_k,b_k)}
\]

展开为可算形式：
\[
\hat\sigma^2=\frac{1}{L}\Big[
\mathbf y_p^T\mathbf y_p
-2\sum_k q(b_k=1)m(b_k=1)\mathbf y_p^T\mathbf A_k
+\sum_{k,l}q(b_k=1)q(b_l=1)m(b_k=1)m(b_l=1)\mathbf A_k^T\mathbf A_l
+\sum_k q(b_k=1)\big(\sigma^2(b_k)+m(b_k=1)^2\big)\mathbf A_k^T\mathbf A_k
\Big]
\]

**支撑判定**：\(b_k=1\) 若 \(q(b_k=1)>\theta\)，论文取 \(\theta=0.5\)。

> **对本项目的用法**：本项目的 `02_research/algorithms/11_baseline_a_uamp_bgm_bp_mf.md` §9.1–§9.4 用
> 「行级证据累加 → \(q_d\) → 元素级责任 \(w^{(s)}_{d,n}\) → 后验矩」
> 的结构，与 SoBaP 的「元素级残差腔 → \(q(b_k)\) → 高斯后验」是同构的，
> **只是把粒度从元素换成了行**。SoBaP 的式 (A.7) 给出了一种
> **不依赖外部混合权重 \(\rho\)** 的 \(q(b_k)\) 构造方式——
> 见 `03_literature/project_mapping/20_actionable_for_project.md` 的 P1-3。

### 4.3 MCMC / Gibbs 采样

Gibbs 采样器（附录 A.1）：

- 检测步：\(d_k=p(b_k=1\mid \mathbf y_p, b_{-k}^{(i)})\)，抽 \(b_k^{(i)}\sim\mathbb I[d_k>u]\)；
- 估计步：\(g_k^{(i)}\sim \mathcal{CN}(g_k^{(i)}; m_k^{(i)}, \sigma^{(i)2}/b_k)\)；
- 烧断 \(K_0\) 次后，用后验均值与阈值 0.5 决定支撑。

---

## 5. ★ 导频序列设计：平均互相非相干性（本项目完全没有覆盖的一块）

### 5.1 准则

\[
\mu_{\mathrm{avg}}=
\sqrt{\frac{2}{L(L-1)}\sum_{i<j}\frac{|\mathbf a_i^H\mathbf a_j|}{\|\mathbf a_i\|\,\|\mathbf a_j\|}}
\tag{32}
\]

\(\mathbf a_i\) 为感知矩阵 \(\mathbf A\) 的第 \(i\) 列。
物理含义：**列相关性越高，稀疏恢复性能越差**，故应最小化 \(\mu_{\mathrm{avg}}\)。

### 5.2 四种候选序列的实测值（Table 2）

| 导频序列 | \(\mu_{\mathrm{avg}}\) |
|---|---|
| **PSO（粒子群优化）** | **0.024** |
| CAZAC（恒幅零自相关） | 0.047 |
| Hadamard | 0.059 |
| Gaussian | 0.082 |

### 5.3 阈值基线的两个数字（对 EP 基线很重要）

- 阈值法要求 **SNR_p ≥ 30 dB** 才能可靠工作；
- 当 SNR_p = SNR_d < 20 dB 时，阈值法**一般检测不到全部 P 条路径**。

> **对本项目的用法**：本项目 `ntn.obs.ep_pilot_mask` 决定导频位置，
> 但**没有任何准则说明这个布局是不是好的**。
> \(\mu_{\mathrm{avg}}\) 是一个现成的、可计算的、可以直接扫参的诊断量。
> 见 `03_literature/project_mapping/20_actionable_for_project.md` 的 P1-1。

---

## 6. 仿真设置与结论

| 参数 | 值 |
|---|---|
| 载频 | 4 GHz |
| 子载波间隔 | 15 kHz |
| OTFS 帧尺寸 (N, M) | (128, 512) 与 (512, 128) |
| 调制 | QPSK |
| 带宽 | 7.68 MHz |
| 信道模型 | 3GPP EVA（Extended Vehicular A） |
| 最大时延 tap \(\ell_{\max}\) | 10 |
| 最大多普勒 tap \(\kappa_{\max}\) | 4（120 km/h） |
| \(M_p, N_p\) | 16, 4 |
| 相干时间 | 2.25 ms ≫ 符号时长 0.13 ms |

**性能结论**：

- GOMP 与两个 SOTA（阈值法、OMP）**性能相当**，复杂度最低；
- 所有提出的算法中 **SoBaP 最好**；
- SoBaP 相对两个 SOTA：BER = 1e-3 处优 ≈ **8 dB**；NMSE = −15 dB 处优 ≈ **6 dB**；
- 低时延场景（N=16, M=128，帧长 1.1 ms）下所有方法都退化，但 SOTA 与 GOMP 退化更明显，SoBaP 仍最优；
- 迭代次数：I2S/RI2S 约 10 次且与 L 无关；MCMC/SoBaP 随 L 增长（SoBaP 增长慢）。

**复杂度总览**：GOMP `O(L²)`；其余全部 `O(L³)`。

---

## 7. 对本项目的可用结论（摘要，详见 `03_literature/project_mapping/20_actionable_for_project.md`）

| 编号 | 结论 | 落点 |
|---|---|---|
| P0-1 | DD 域噪声白性存疑（式 12 vs 式 13 vs Srivastava 的有色协方差） | `06_results/audits/06_observation_audit.md`、`02_research/algorithms/11_baseline_a_uamp_bgm_bp_mf.md` §4.1 |
| P1-1 | 引入 \(\mu_{\mathrm{avg}}\) 非相干性诊断，扫描 EP 导频布局 | `src/+ntn/+obs/ep_pilot_mask.m` + 新增 diag |
| P1-2 | 引入 SoBaP 式「残差腔 + 无外部权重」的支撑后验构造，作为 \(q_d\) 的对照 | `02_research/algorithms/11_baseline_a_uamp_bgm_bp_mf.md` §9.2 |
| P1-3 | \(v_s=v_l\) 时退化为 LS —— 直接固化为单元测试 | `01_constraints/00_dd_research_idea.md` §8.2 |
| P2-1 | Ouchikh 的 ±κ 支撑（±4）与项目 NTN-TDL 的 ±4 完全一致，数值可直接对照 | `02_research/observation_design/03_guard_and_overhead.md` |

---

## 8. 引用与可追溯

- 原文：`03_literature/raw_text/ouchikh_otfs.txt`（全文 948 行，公式编号可读）
- 参考文献中最相关的：
  - [12] Srivastava et al., "Bayesian learning aided sparse channel estimation for OTFS modulated systems," IEEE TVT, 2021 — **本库收录的 Srivastava 论文的前作（SISO 版）**
  - [5] Zhang, Wang, Yuan, Chen, "2D structured turbo compressed sensing for CE in OTFS," ICCS 2018 — **STCS 框架**
  - [25] Drémeau, Herzet, Daudet, "Boltzmann machine and mean-field approximation for structured sparse decompositions," IEEE TSP 2012 — **SoBaP 的理论来源**
  - [13] Wei, Yuan, Li, Ng, "Off-grid channel estimation with SBL for OTFS," IEEE TWC 2022 — **真 off-grid 路线**
