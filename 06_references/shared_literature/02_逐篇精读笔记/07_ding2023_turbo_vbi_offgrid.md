# 07 · Ding, Lei, Zhao, Zhao, *IEEE MILCOM* 2023, pp. 629–634

> **Turbo-VBI Based Off-Grid Channel Estimation for OTFS Systems with 2D-Clustered Sparsity**
> Yuejin Ding, Ming Lei, Ming-Min Zhao, Min-Jian Zhao（浙江大学 信息科学与电子工程学院 / IPCAN）
> DOI: 10.1109/MILCOM58377.2023.10356350
> 原文提取：`03_literature/raw_text/turbo_vbi_offgrid_otfs.txt`（pdftotext -layout，IEEE 双栏；**公式下标希腊字母被提取器丢失**，引用需回原 PDF 核对）

---

## 1. 一句话概括

把 DD 域信道的两个真实特性——**off-grid（分数时延/多普勒）** 与 **2D 簇稀疏**——
放进同一个**三层层次化结构先验（3LHS）**，用 **Turbo 框架**把
**VBI 估计器（Module A）** 与 **MRF 消息传递（Module B）** 耦合迭代，
off-grid 偏移量用 EM + Armijo 梯度渐进更新。

> **本篇与本项目的关系**：P0-1（分数多普勒口径）**分支 (a)（泄漏进 H）**的最完整数学对照，
> 以及 P2-2（Doppler 维过采样）的定量依据。

---

## 2. DD 域模型与"泄漏"的精确形式

### 2.1 信道（式 1）

\[
h(\tau,\nu)=\sum_{i=1}^{P} h_i\,\delta(\tau-\tau_i)\delta(\nu-\nu_i)
\]

- \(P\) **未知**但很小（\(P\ll NM\)）；
- \(\nu_i\in(-\nu_{\max},\nu_{\max})\)，\(\tau_i\in(0,\tau_{\max}]\)；
- \(\nu_{\max},\tau_{\max}\) 视为**已知的长期观测常数**。

### 2.2 ★ 理想脉冲的采样函数 = 泄漏核（式 4–6）

\[
w(\kappa,\lambda)=w(\kappa)\,\tilde w(\lambda),\qquad
w(\kappa)=e^{-j(N-1)\pi\kappa\sin(\pi\kappa)/N}\cdot\frac{1-j(N-1)\pi\kappa\sin(\pi\kappa)/N}{N\sin(\pi\kappa/N)}
\]

\[
\tilde w(\lambda)=e^{-j(M-1)\pi\lambda\sin(\pi\lambda)/M}\cdot\frac{1-j(M-1)\pi\lambda\sin(\pi\lambda)/M}{M\sin(\pi\lambda/M)}
\]

- **关键**：当 \(\kappa_i,\lambda_i\) **非整数**时，\(w(\kappa),\tilde w(\lambda)\) 在
  \(\kappa-\kappa=\kappa_i\)、\(\lambda-\lambda=\lambda_i\) 处**取非零值**，
  于是式 (3) 中的信道 \(h_w\) **被扩散开**：

\[
h_w[\kappa-\kappa',\lambda-\lambda']=\sum_{i=1}^{P}\tilde h_i\,
w(\kappa-\kappa'-\kappa_i,\lambda-\lambda'-\lambda_i)
\]

> ★ **这就是"分数多普勒泄漏进 H"的精确形式**：H 的每一行不再是稀疏的尖峰，
> 而是一个 **sinc 型拖尾**（两轴之积）。
> 本项目 `01_constraints/00_dd_research_idea.md` §2.1 声明的"分数 Doppler 引起的二维扩散响应包含在 H 中"，
> 其数学外形就是这里的两轴 sinc 积。
> **本项目可以用这个公式直接预测行内形状**，而不是笼统地说"连续拖尾"（见 P1-15）。

### 2.3 虚拟网格与线性近似（式 10–12）

把 on-grid 部分 \(k_{\rm on}\in\{k_r\},\ l_{\rm on}\in\{l_r\}\) 与 off-grid 部分
\(\delta\kappa_{\rm off},\delta\lambda_{\rm off}\in[-0.5,0.5]\) 分离：

\[
\tilde{\mathbf A}_T^{H}(\delta\kappa_{\rm off},\delta\lambda_{\rm off})
=\mathbf A_T^{H}+\mathbf A_{T,\kappa}^{H}\mathrm{diag}(\delta\kappa_{\rm off})
+\mathbf A_{T,\lambda}^{H}\mathrm{diag}(\delta\lambda_{\rm off})
\]

- 虚拟网格分辨率 \(\kappa_r=2\nu_{\max}/N\)，\(\lambda_r=2\tau_{\max}/M\)，
  虚拟网格数 \(K_r=\lceil2\kappa_{\max}\rceil+1\)，\(L_r=\lceil\ell_{\max}\rceil+1\)；
- 线性近似的两个基函数（式 12）：

\[
\partial_\kappa w(\kappa)=e^{-j2\pi n/NT}\cdot\frac{1}{N}\sum_{n=0}^{N-1}j2\pi n\,e^{-j2\pi n\kappa/NT},\qquad
\partial_\lambda\tilde w(\lambda)=-\frac1M\sum_{n=0}^{M-1}j2\pi n\,e^{-j2\pi n\lambda/(Mf_c)}
\]

> ★ 这套虚拟网格 + 线性近似是 **Wei et al. off-grid SBL**（`references.bib` → `wei2022offgrid`）的方案，
> 本文照搬并与 3LHS 结合。

---

## 3. ★ 3LHS 三层层次化结构先验（式 14–20）

### 3.1 联合 PDF

\[
p(h,\gamma,s,\delta,y_T)=p(s)\,p(\gamma|s)\,p(h|\gamma)\,p(\delta)\,p(y_T|h,\gamma)
\]

### 3.2 三个变量层

| 层 | 变量 | 分布 |
|---|---|---|
| 支撑层 | \(s\in\{0,1\}^{K_rL_r}\) | Module A：\(p_A(s)=\prod_i\zeta_i^{s_i}(1-\zeta_i)^{1-s_i}\)；Module B：\(p_B(s)\propto\prod\exp\big(\sum Q(s_{kl})-Q(\bar s_{kl})\big)G_{kl}\)（**MRF**） |
| 超参层 | \(\gamma_n\) | \(p(\gamma|s)=\prod_n\Gamma(\gamma_n;a_n,b_n)^{s_n}\Gamma(\gamma_n;\bar a_n,\bar b_n)^{1-s_n}\)（Gamma 先验，形状/率参数） |
| 幅度层 | \(h_n\) | \(p(h|\gamma)=\prod_n\mathcal{CN}(h_n;0,\gamma_n^{-1})\)（**精度参数化**） |
| 观测层 | \(y_T\) | \(p(y_T|h,\gamma)=\mathcal{CN}(y;\tilde{\mathbf A}_T^H h,\sigma^{-1})\) |

- Module A 中 \(a_n/b_n = E(\gamma_n)\)（支撑时）与 \(\bar a_n/\bar b_n\)（非支撑时）成对给定，
  使 \(h_n\) 在支撑时"接近零"（式 17 中 \(\gamma_n^{-1}\)）；
- MRF 参数典型取值 \(\alpha=\beta=0.4\)，\(Q(x)=2x-1\)。

### 3.3 ★ 与本项目的层级对照

| | 本文 3LHS | 本项目 |
|---|---|---|
| 支撑 | \(s\)：**格点级**（\(K_r\times L_r\)） | \(t_d\)：**时延行级** |
| 超参 | \(\gamma_n\)：**格点级** Gamma | \(\gamma_d\)：**行级** Beta |
| 幅度 | \(h_n\)：单一高斯（精度） | \(H_{d,n}\)：**双高斯边缘混合**（方差） |
| 混合权重 | 由支撑标签隐含 | 显式全局 \(\rho\) |

> ★ **这张表精确界定了 P1-5 的边界**：
> 本项目与本文的差别**不是"有没有层次化"，而是层次化的粒度**。
> 论文里必须说"本文是格点级 3LHS，本项目是行级"，
> 否则会被读成"把已知模型换个名字"。

---

## 4. Turbo-VBI 算法

### 4.1 Module A：稀疏 VBI（AO + EM）

**q(h)**（式 24–26）：

\[
q(h)=\mathcal{CN}(h;\mu,\Sigma),\qquad
\Sigma=\big[\mathrm{diag}(\gamma)^{-1}+\tilde{\mathbf A}_T^H\mathrm{diag}(\gamma)\tilde{\mathbf A}_T\big]^{-1},\quad
\mu=\tilde{\mathbf A}_T^H\mathrm{diag}(\gamma)\,y_T
\]

**q(γ)**（式 27–29，Gamma 共轭更新）：

\[
q(\gamma)=\prod_n\Gamma(\gamma_n;\tilde a_n,\tilde b_n),\qquad
\tilde a_n=\gamma_n a+(1-\gamma_n)\bar a+1,\quad
\tilde b_n=\frac{|\bar\mu_n|^2}{\gamma_n}+\gamma_n+\gamma_n b+(1-\gamma_n)\bar b
\]

**q(s)**（式 30–32，含 digamma \(\Psi\)）：

\[
q(s)=\prod_n\rho_n^{s_n}(1-\rho_n)^{1-s_n},\qquad
\rho_n=\frac{1}{\mathcal C}\sum_{j}\Big[\gamma_n^{b}e^{(a-1)\ln\gamma_n-b\gamma_n}+\cdots\Big]
\]

**q(δ)**（式 33–35）：\(\tilde c=c+K_L\)，\(\tilde d=d+\mathrm{tr}(\tilde{\mathbf A}_T^H\tilde{\mathbf A}_T\Sigma)+\|y_T-\tilde{\mathbf A}_T\mu\|^2\)。

### 4.2 ★ off-grid 参数的 M 步更新（式 36–37）

\[
\delta\kappa^{H}_{k,i}\big|_{\rm off}=\delta\kappa^{(t)}_{k,i}
+\eta^{(t)}\,\frac{\partial}{\partial\delta\kappa_{k,i}}\ln q(\delta)\Big|_{\delta\kappa=\delta\kappa^{(t)}}
\]

- 步长 \(\eta^{(t)}\) 由 **Armijo 规则**确定；
- 梯度用**腔形式**：
  \(\partial_{\kappa,i}=2\Re\{\mathbf A_{T,\kappa}^{H}\mathbf A_{T,\kappa}^{H}\bar c_i+\bar c'_i\}\)，
  \(\bar y_{-i}=y_T-\sum_{j\ne i}\bar\mu_j\mathbf A_{T,j}^{H}\)。

### 4.3 Turbo 交换（式 38–42）

- **A → B 的外信息**：\(\Delta_{AB}(s_n)=q(s_n)-\Delta_{BA}(s_n)\)（**减去输入消息**，标准 turbo 外信息定义）；
- **B → A**：因子图上四方向（left/right/up/down）的 MRF 消息（式 39、42）。

### 4.4 算法骨架（Algorithm 1）

```
for k = 1..Iturbo:
    Module A: 迭代 Ivbi 次更新 q(h), q(γ), q(s), q(δ)
    计算外信息 Δ_AB(s)
    Module B: 因子图消息传递，算 p_B(s)
    用式(36) 更新 δκ_off, δλ_off
    用式(10) 更新感知矩阵 Ã_T
输出 h = Ã_T^H(δκ_off, δλ_off) μ
```

---

## 5. 仿真设置与结论

| 参数 | 值 |
|---|---|
| 帧尺寸 | \(M=N=32\) |
| 载频 / 子载波间隔 | 3 GHz / 15 kHz |
| 路径数 | \(P=5\)（**假设已知**） |
| 多普勒 / 时延 tap 上界 | \(\kappa_{\max}=3,\ \ell_{\max}=4\) |
| 虚拟分辨率 | \(\kappa_r=2\nu_{\max}/N,\ \lambda_r=2\tau_{\max}/M\) |
| 导频/数据能量比 | \(\|x_p\|^2/\|x_d\|^2=15\) dB |
| 信道 | 3GPP **ETU** |
| SNR | 0–30 dB，1000 帧 |

**结论**：

1. 高 SNR 区间，Turbo-VBI 相对 **OMP +7.1 dB、VBI +4.3 dB、off-grid SBL +3.3 dB、Turbo-CS(MRF) +2.3 dB**（NMSE）；
2. **虚拟分辨率扫描**（固定 \(\lambda_r/\tau_{\max}=3\)，\(\kappa_r/\nu_{\max}\) 从 1 → 3）：
   NMSE 持续下降，**\(\kappa_r/\nu_{\max}=3\) 之后收敛**；
3. 精度提升来自"off-grid 估计 + MRF 簇建模"的**叠加**，二者缺一不可。

> ★ **第 2 条是 P2-2（Doppler 维过采样）的定量依据**：
> 虚拟过采样倍率从 1 提到 3 就够，再高收益饱和。
> 本项目的 `otfs_operator` Gabor 环节若也按"倍率"参数化，这个结论可直接作为该参数的选型依据。

---

## 6. 对本项目的可用结论

| 编号 | 结论 | 落点 |
|---|---|---|
| **P1-15** | ★ **"泄漏进 H"的精确形状预言**：H 的行 = 两轴 sinc 积的拖尾，宽度由 \(\kappa_r,\lambda_r\) 决定 | 可直接与 `project_analysis/05` 的实测行内形状对照，**检验本项目 H 吸收泄漏的口径是否正确**；`02_research/algorithms/11_baseline_a_uamp_bgm_bp_mf.md` §3 |
| **P2-2 定量** | 虚拟过采样倍率 **1 → 3 即收敛** | `02_research/algorithms/11_baseline_a_uamp_bgm_bp_mf.md` §14 的 Baseline-B 过采样轴选型 |
| **P1-5 精确化** | **3LHS 与本项目的层级对照表**（格点级 vs 行级） | `02_research/algorithms/11_baseline_a_uamp_bgm_bp_mf.md`；论文 related work 的表述 |
| **P1-16** | **Turbo 外信息交换机制**（式 38：减输入消息）可作为本项目 MF 超参层的对照结构 | `02_research/algorithms/11_baseline_a_uamp_bgm_bp_mf.md` §7/§10：检查本项目的超参更新是否等价于一次外信息交换 |
| **P1-17** | **线性近似 + Armijo 梯度更新**是 off-grid 参数的可行算法形式 | 若 P0-1 选分支 (a)，这是可执行的实现路径 |

### 明确不采纳

| 不采纳 | 原因 |
|---|---|
| **MRF（式 20、39–42）** | `01_constraints/00_dd_research_idea.md` §3.6 与 `02_research/algorithms/11_baseline_a_uamp_bgm_bp_mf.md` §12 的**硬约束**：不引入 MRF / Markov 结构。`notes/01` 的行动清单"不要采纳"表中已有同类条目。 |
| **Gamma-on-precision（式 17）** | 本项目是 Gamma-on-variance ⇒ GIG ⇒ 无闭式。与 Song/Yang 同样的不采纳理由（见 `20_actionable_for_project.md` §4）。 |
| **格点级支撑 \(s\)** | 与本项目的行级 \(t_d\) 粒度不同（见 P1-5），采纳即等于放弃行级这一核心卖点。 |
| **显式 off-grid 参数作为主未知量** | 会把未知量从"每行 9 个尖峰"变成"每行 9 组 (格点, 连续偏移) 对"，超参数量级回升，与 P1-3 的超参计数论点冲突。 |

---

## 7. 引用与可追溯

- 原文：`03_literature/raw_text/turbo_vbi_offgrid_otfs.txt`（566 行）
- BibTeX：`bibliography/references.bib` → `ding2023turbovbi`（本轮新增）
- 本文引用的关键外部工作：
  - [2] Raviteja, Phan, Hong —— 即本库 `notes/06`（**本文沿用其 EP 排布方案**）；
  - [5] Wei et al., "Off-grid channel estimation with SBL for OTFS systems," IEEE TWC 2022 —— 虚拟网格 + 线性近似的出处（本库 `references.bib` → `wei2022offgrid`）；
  - [6] Zhang, Wang, Yuan, Chen, ICCS 2018 —— 2D 结构化 turbo CS（MRF），即本库 `references.bib` → `zhang2018turbo2d`；
  - [4] Wang, Lei, Zhao, Zhao, ISWCS 2022 —— 同一课题组的 VBI 前作（**未获取**）。
