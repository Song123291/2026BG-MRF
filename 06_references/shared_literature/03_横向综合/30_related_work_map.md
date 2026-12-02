# 30 · 相关工作地图（后续扩展检索用）

> 用途：从四篇文献的引用链里，挑出**与本项目直接相关、值得进一步获取全文**的条目。
> 按"对本项目的作用"分组，不按年份。
>
> ⚠️ 本机**无外网**（`curl` / WebFetch 均失败），
> 这些条目需要由用户在有网环境下获取；本库只记录**它们解决什么问题、为什么相关**。

---

## 0. 已获取状态（2026-11-23 更新）

本库现有**十二篇**已获取材料（十一篇外部文献 + 一份项目自有工作稿），
笔记见 `03_literature/notes/`，来源登记见 `03_literature/papers/SOURCES.md`。

| 编号 | 文献 | 笔记 |
|---|---|---|
| P-01 | Ouchikh et al., IET Comms 2022 | `notes/01_...md` |
| P-02 | Srivastava et al.（RG-BL preprint） | `notes/02_...md` |
| P-03 | Song et al., IEEE CL 2023 | `notes/03_...md` |
| P-04 | Yang et al.（BIF-UAMP preprint 2025） | `notes/04_...md` |
| P-05 | **Raviteja, Phan, Hong, IEEE TVT 68(5) 2019（Embedded Pilot）** | `notes/06_...md` |
| P-06 | **Ding, Lei, Zhao, Zhao, IEEE MILCOM 2023（Turbo-VBI off-grid）** | `notes/07_...md` |
| P-07 | **Raviteja, Phan, Hong, Viterbo, IEEE TWC 17(10) 2018（Interference Cancellation）** | `notes/08_...md` |
| P-08 | **Raviteja, Hong, Viterbo, Biglieri, IEEE TVT 68(1) 2019（脉冲成型）** | `notes/09_...md` |
| P-09 | **Yin et al., IEEE ICC 2008（粒子滤波路径跟踪）** | `notes/10_...md` |
| **P-10** | **Gehlot, Srivastava, Yadav, Hanzo, arXiv:2603.26902v1（GMM-SBL）** | `notes/11_...md` |
| **P-11** | **刘飞，郑州大学博士学位论文 2021（HMP 完整版 + CRLB 原始出处）** | `notes/12_...md` |
| **P-12** | ⚠ **项目自有工作稿（UAMP+B-GM+BP–MF 最终公式版，非外部文献）** | `notes/13_...md` |

**本轮从「待获取」转为「已获取」的条目**：§3 的 Raviteja EP（TVT 2019）与
Raviteja 脉冲成型（TVT 2019，**出版年是 2019 而非 2018**）。
另有五篇本不在本地图中、由本机扫描发现的材料同时纳入：Turbo-VBI off-grid、
OTFS 干扰消除与迭代检测、粒子滤波路径跟踪、GMM-SBL 预印本、刘飞学位论文
（外加项目自有工作稿一份）。

---

## 1. 第一优先：直接对应本项目的核心机制

| 文献 | 解决什么 | 为什么对本项目重要 |
|---|---|---|
| **Zhang, Wang, Yuan, Chen, "2D structured turbo compressed sensing for CE in OTFS," ICCS 2018** | 用 **Markov 随机场 + Bernoulli-Gaussian** 建模 DD 域信道支撑，做 2D 结构化 turbo CS | **项目 B-GM 先验的"前身"**。Ouchikh §1 明确点出它。本项目禁用 MRF，但**它是"为什么要做结构化"的原始论证**，写作时需要引 |
| **Schniter, "A message-passing receiver for BICM-OFDM over unknown clustered-sparse channels," JSTSP 2011** | AMP + Bernoulli-Gaussian / 两个状态高斯混合（TSGM）的消息规则雏形 | **Song 的 TSGM 的直接来源**。想理解"两状态高斯混合为什么这样设计"必须读 |
| **Song, Zhang, Lu, Saggese, Wang, "Hybrid message passing algorithm for downlink FDD massive MIMO-OFDM channel estimation," IEEE TWC 2024, 23(5):4596–4609（arXiv:2212.13407）** | HMP 规则的完整版（Song 2023 的前作，有更完整的推导） | **★ 本项目 BP–MF 的模板出处**。IEEE Comm. Lett. 版是浓缩版，**TWC 版应有完整消息推导**。项目 `02_research/theory_audits/09_dd_uamp_bgm_derivation_audit.md` 已提到读过 `first.txt`，但浓缩版的公式被提取器打散，**建议补读 TWC 版** |
| **Yuan, Wei, Li, Sun, Eldar, "Approximate message passing with unitary transformation for robust bilinear recovery," IEEE TSP 2021** | UAMP 的理论与状态演化 | **UAMP 的权威来源**。Yang 2025 只是应用。想知道 UAMP 的适用条件（**A 必须满足的 i.i.d. 条件**）必须读——这正是 P0-3 的理论依据 |
| **Pedersen, Manchon, Shutin, Fleury, "Application of Bayesian hierarchical prior modeling to sparse channel estimation," ICC 2012** | 层次化先验（BGM + Bernoulli + Gamma 超参）的原始形式 | **"层次化"三个字的出处**。项目叫"层次化参数学习"，这是它的谱系起点 |

## 2. 第二优先：与本项目的对照实验直接相关

| 文献 | 用途 |
|---|---|
| **Kuai, Chen, Yuan, Liu, "Structured turbo compressed sensing for downlink massive MIMO-OFDM channel estimation," IEEE TWC 2019, 18(8):3813–3826** | **STCS 的完整版**。Song 2023 的直接基线 STCS-DS。`02_research/algorithms/11_baseline_a_uamp_bgm_bp_mf.md` 的 BP–MF 架构与之最接近，**值得作为结构对照读** |
| **Lin, Wu, Jiang, Kuang, Yan, Hanzo, "Estimation of massive MIMO-OFDM channels by exploiting their sparse structure," IEEE TWC 2018 (17(6):3959-3973)** | **AMP-NNSPL-DD**（Song 2023 的另一个基线）。其"最近邻稀疏模式学习"是**支撑相关性的数据驱动版本**——本项目的 MRF 变体的可能参考 |
| **Chen, Yuan, "Massive MIMO-OFDM channel estimation via structured turbo compressed sensing," IEEE ICC 2018** | STCS 框架的另一篇 |
| **Fang, Shen, Li, Wang, "Pattern-coupled sparse Bayesian learning for recovery of block-sparse signals," IEEE TSP 2015 (63(2):360-372)** | **PC-SBL**，Yang 2025 的基线。**模式耦合稀疏贝叶斯学习**——这是"块稀疏"的一种贝叶斯处理，与本项目的行级支撑直接可比 |
| **Chen, et al., "Hierarchical-block sparse Bayesian learning for spatial non-stationary massive MIMO channel estimation," IEEE WCL 2022 (11(5):888-892)** | **HB-VBI**，Yang 2025 的最强基线。同样是"层次化 + 块稀疏" |
| **Tang, et al., "Spatially non-stationary XL-MIMO channel estimation: A three-layer generalized approximate message passing method," IEEE TSP 2025 (73:356-371)** | **三层的更一般版本**。Yang 2025 的直接前身，层次划分可能更完整 |

## 3. 第三优先：OTFS 域估计的具体路线（若走 P0-1 的其他分支需要）

| 文献 | 用途 |
|---|---|
| **Wei, Yuan, Li, Ng, "Off-grid channel estimation with sparse Bayesian learning for OTFS systems," IEEE TWC 2022 (arXiv:2101.05629)** | **真 off-grid SBL**。若最终选择"分数多普勒进 H"（P0-1 分支 a），这是必读 |
| **Raviteja, Phan, Hong, "Embedded pilot-aided channel estimation for OTFS in delay-Doppler channels," IEEE TVT 2019 (68(5):4906-4917)** | ✅ **已获取（P-05）**。**EP 基线**。本项目的 `ep_frame`/`ep_pilot_mask` 是它的工作基础，但**具体护区/导频布局不同**，值得对照 → 见 `notes/06_raviteja2019_ep_otfs.md` |
| **Wang, Guo, Wang, Yuan, Fei, "Pilot design and optimization for OTFS modulation," IEEE WCL 2021 (10(8):1742-1746)** | **\(\mu_{\mathrm{avg}}\) 的原始出处** + PSO 导频优化。P1-1 的直接参考 |
| **Shen, Dai, Fan, Heath, "Channel estimation for OTFS massive MIMO," IEEE TSP 2019 (67(16):4204-4217)** | **3D-SOMP**：DD-角域三维稀疏 + 3D 匹配追踪。若将来加角域维度，这是必读 |
| **Rasheed, Surabhi, Chockalingam, "Sparse delay-Doppler channel estimation in rapidly time-varying channels for multiuser OTFS on the uplink," IEEE VTC-Spring 2020** | 多用户上行 + 稀疏估计 |
| **Zhao, Gao, Guo, "Sparse Bayesian learning of delay-Doppler channel for OTFS system," IEEE CL 2020 (24(12):2766-2769)** | **1D/2D off-grid SBL 的简化版**，是 Wei et al. 的前作 |
| **Srivastava, Singh, Jagannatham, Hanzo, "Bayesian learning aided sparse channel estimation for OTFS modulated systems," IEEE TVT 2021 (70(8):8343-8348)** | `final_paper` 的 SISO 前作，**更简洁**，适合先读懂 RG-BL 的核心再读 MIMO 版 |
| **Hadani, Monk, "OTFS: A new generation of modulation addressing the challenges of 5G, massive MIMO, and full-duplex," arXiv:1802.02623** | OTFS 原理 |
| **Raviteja, Phan, Hong, Viterbo, "Practical pulse-shaping waveforms for reduced-cyclic-prefix OTFS," IEEE TVT 2019 (68(1):957-961)** | ✅ **已获取（P-08，出版年更正为 2019）**。**DPS 脉冲 / CP=1 符号**——P2-6 的边界效应出处 → 见 `notes/09_raviteja2019_pulse_shaping.md` |

## 4. 方法学参考（不涉及 OTFS，但算法细节在这里）

| 文献 | 用途 |
|---|---|
| **Drémeau, Herzet, Daudet, "Boltzmann machine and mean-field approximation for structured sparse decompositions," IEEE TSP 2012 (60(7):3425-3438)** | **SoBaP 的理论来源**。均值场 + 层次化稀疏分解，Ouchikh 的附录 A.2 全部来自这里 |
| **Beal, "Variational algorithms for approximate Bayesian inference," PhD thesis, UCL 2003** | SoBaP 的算法骨架 |
| **Kay, "Fundamentals of Statistical Signal Processing," Prentice Hall 1993** | EM / 变分 / MAP 的标准参考（Ouchikh 的 [32]） |
| **Minka, "A family of algorithms for approximate Bayesian inference," Microsoft TR 2001** | 变分推断家族 |
| **Candes, Wakin, Boyd, "Enhancing sparsity by reweighted l1 minimization," JFA 2008** | RI2S 的加权策略出处 |
| **Gavish, Donoho, "The optimal hard threshold for singular values is \(4/\sqrt3\)," IEEE TIT 2010** | Ouchikh 的硬阈值判定 |
| **Wang, Kwon, Shim, "Generalized orthogonal matching pursuit," IEEE TSP 2012 (60(12):6202-6216)** | GOMP 原始文献 |
| **Tropp, "User-friendly tail bounds," SIAM J. Matrix Anal. Appl. 2011** | 稀疏恢复的失配界（Ouchikh 引 [23] 的另一个可能来源，条目本身在 Ouchikh 参考文献 [23] 是 Gavish） |

## 5. 3GPP / 信道模型

| 文献 | 用途 |
|---|---|
| **3GPP TR 38.901** | NTN-TDL-A/B/C/D 的定义。**本机无网，无法在线核对**；MATLAB 5G Toolbox 自带实现是唯一的本地交叉验证来源（见 `06_results/reports/validation_report.md` 与 `ntn.profiles.get_profile`） |
| **Salo, et al., "MATLAB Implementation of the 3GPP Spatial Channel Model," TR 25.996, 2005** | Song 2023 与 Yang 2025 都用 SCM 生成信道，本项目的 `gen_integer_dd_channel` 用的是 5G Toolbox 的 NR 剖面 |

---

## 6. 建议的下一轮取文顺序

1. **Song et al. TWC 2023（HMP 完整版）** —— 补全被提取器打散的 HMP 推导；
   ⚠ **2026-11-23 部分落地**：刘飞博士学位论文（`notes/12`）第 4 章即 HMP 的完整中文版
   （p.57–89，含导频/护区设计、BP-VMP、CRLB），**TWC 版可降为"补充核对"**；
2. **Yuan et al. TSP 2021（UAMP 理论）** —— 解决 P0-3 的"适用条件"问题；
3. **Schniter JSTSP 2011（BG/TSGM 出处）** —— 支撑 P0-2 的"三分量"论证；
4. **Kuai et al. TWC 2019（STCS 完整版）** —— 结构对照与复杂度对照；
5. **Wei et al. TWC 2022（off-grid SBL）** —— 仅当 P0-1 选择分支 (a) 时才需要。
   ⚠ **2026-11-23 降级**：其虚拟网格 + 线性近似方案已被 `notes/07`（Turbo-VBI）
   完整复现并引用，**该文不再是分支 (a) 的必读**，可降为"补充核对"。

> **2026-11-23 补充**：本轮取得的材料全部集中在**观测层与系统层**，
> 与上述五篇（**模型层与推断层**）恰好互补。
> → **下一轮取文应优先补模型层**（上列 2–4），观测层已不缺。
