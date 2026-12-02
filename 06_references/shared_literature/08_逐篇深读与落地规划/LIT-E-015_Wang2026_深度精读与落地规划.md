# LIT-E-015 · Wang Xing 等 2026（IEEE TVT 75(10)）· 深度精读与落地规划

> **文献**：Wang Xing, Yiqing Zhou, Chong Zhang, Shuo Zhou, Haiwei Shi, Jinglin Shi,
> "Optimized Channel Estimation With an Inter-Doppler-Interference Aware Pilot Sequence for OFDM Based OTFS",
> *IEEE Transactions on Vehicular Technology*, vol. 75, no. 10, pp. 23965–23979, **October 2026**.
> **DOI**：**10.1109/TVT.2026.3705725**（PDF 首页 Digital Object Identifier 已逐字核对）
> 时间线：2026-01-18 投稿 / 2026-05-05 修回 / 2026-06-14 接收 / 2026-06-22 出版 / **2026-10-22 当前版本**
> 机构：中国科学院（ICT 101408，Beijing；State Key Lab of Processors）、中国科学院大学（100190）
>
> **本地原文（早已在库）**：`SHARED_LITERATURE/01_论文原文/LIT-E-015_wang2026_idia_pilot.pdf`
> SHA-256 `539921f191ac9bc9feac22dc7484b696472e02452212611e2ffab1975f064019`，2 310 830 字节，**15 页**
> **页码偏移实测：PDF 页 = 期刊页 − 23964**（PDF p.1 = 期刊 23965；PDF p.6 = 23970；PDF p.10 = 23974）
>
> **本轮阅读范围**：**15 页逐页渲染通读**（p.1–15），重点核对 §III 帧结构与 IDIA-CE（式 17–21、Fig. 2）、§IV 导频序列设计（OPSIT/DIRS）、表 III（LLR-PN）、Fig. 5（NMSE of CT vs OPSIT）
> 渲染图：`07_抽取文本_辅助/渲染图_LIT-E-015/p0001…p0015.png`
>
> **既有笔记**：`02_逐篇精读笔记/15_wang2026_idia_pilot.md`（2026-11-24，18.7 KB，含独立推导与小规模核查）—— **本轮复核其结论全部成立**，并补上 §0.3 的元数据登记要点

---

## 0. 三条硬结论

### 0.1 ★★ 本篇给出了 **CP 引入边界效应的第一个解析形式** —— 正是 E 侧 P0-4 遗留的那一条

E 侧 `08_decisions/OPEN_ISSUES.md` P0-4 的遗留行写的是：「**CP 引入的边界效应未测**」。
本篇把这条效应写成了闭式：式 (17) 的参考信号里出现

\[
R_{\tilde k_i}[k]=\frac{1}{N}\tilde h_i\sum_{k'=0}^{N-1}p_{k'}e^{j2\pi\tilde k_i l_p/(MN)}
\sum_{n=0}^{N-1}e^{-j2\pi n(k-k')/(MN)-\frac{(M+M_{cp})\tilde k_i}{M}}
\]

其中 **`(M+M_{cp})\tilde k_i/M = c\cdot a`（`c=(M+M_{cp})/M`）** ⇒ **CP 不是只以一个相位因子出现，而是把泄漏核的采样间隔从 `1/(NT)` 改成 `1/(NT·c)`**，于是**整数多普勒也会产生跨 bin 泄漏** ⇒ 这就是 **Inter-Doppler Interference (IDI)**。

⇒ **三篇串联**（本轮完成的融合）：
- **LIT-E-006**（Raviteja 2019 EP，帧末单 CP/无 CP）：泄漏核 `α(q,κ)=D_N(−q−κ)`；
- **LIT-E-012**（刘飞 2021）：**该泄漏核进入 Fisher 信息矩阵** ⇒ CRLB 随之变化；
- **本篇**：**有 CP 时泄漏中心/间隔被 `c` 改写** ⇒ IDI 的精确机理。

⇒ ★ 这条链把我们此前分散在三篇里的东西合成了一条**可写进论文的 off-grid/CP 论证线**（X-80）。

### 0.2 ★ 导频**序列**与导频**布局**是两个正交问题，本篇补上"序列"这一侧

- **布局**：导频占 `l = l_p` 一整行（k=0..N−1），保护带 `l_p−(M_g−1)/2 ≤ l ≤ l_p+(M_g−1)/2`（含导频行），`M_g ≥ 2 l_max + 1`；零保护格数 `(M_g−1)N`，导频格数 `N`，DD 总占用 `M_g·N`；**导频总能量 `E_p = N·A_p²`**。
- **序列**：本篇提出 **OPSIT**（optimal pilot sequence identification threshold，用 AWGN 与接收导频序列之间的 **APAF 差异最大化**来确定阈值）与 **DIRS**（IDI-resistant pilot sequence，**提高自相关与互相关的对数似然比**）。
- 对照 **LIT-E-001 的 X-01（Ouchikh μ_avg）**：那是"选**互相关小**的序列"；本篇 DIRS 是"选**抗 IDI** 的序列" ⇒ **目标不同，不可混为一谈**（N-56）。

### 0.3 ★ 元数据登记要点：首页作者串**混用两种姓名顺序**

首页作者串原样为 `Wang Xing, Yiqing Zhou, Chong Zhang, Shuo Zhou, Haiwei Shi, and Jinglin Shi`，
而脚注邮箱依次为 `xingwang@ / zhouyiqing@ / zhangchong@ / zhoushuo20s@ / 1319234750@qq.com / shijinglin@`。
⇒ **"Wang Xing"（邮箱 xingwang）与 "Jinglin Shi"（邮箱 shijinglin）实为"名在前"**，而 "Yiqing Zhou / Chong Zhang / Shuo Zhou" 是"姓在前" ⇒ **同一行里两种顺序混用**。
⇒ 书目登记：**保留原样作者串 + 记录冲突**，**不得**据桌面文件名或机构库拆分断定姓氏（X-86、N-57）。

---

## 1. 论文做了什么（一段话）

针对 **OFDM-based OTFS 的 full-CP 帧结构 + 分数多普勒**共同造成的 **Inter-Doppler Interference (IDI)**（符号功率沿多普勒维泄漏），本文做三件事：
1. **IDIA-CE（IDI-aware channel estimation）**：**时延 tap 用预设阈值检测**，**多普勒 tap 用似然量估计** —— 先用（18）`λ(k̃_i)=Σ_k y_r[k,l_p+l̂_i] R^*_{k̃_i}[k]` 在候选多普勒 tap 上取模最大，再用（21）`ĥ_i=(1/N)Σ_k y_r[k,l_p+l̂_i]/R_{k̃_i}[k]` 估路径增益；多普勒 tap 搜索用**渐进细化**（整数步 → 0.1 → 10⁻²…）压缩遍历空间。
2. **OPSIT**：用 **APAF（average probability accumulation function）差异**在 AWGN 与接收导频序列之间最大化，确定最优识别阈值（**替代固定的 3σ 阈值**）。
3. **DIRS**：调整导频相位，使**自相关的对数似然比相对于互相关更高**，从而对 IDI 免疫。

**结论（摘要）**：配 IDIA-CE + MMSE 均衡器 + 导频 SNR 30 dB 时，OPSIT 达到与常规 **3σ 阈值**相同的 BER，但所需数据 SNR 低约 **1 dB**；DIRS 相对 **M-sequence / Zadoff-Chu** 序列导频再降所需数据 SNR 约 **3 dB / 2 dB**；最高速度 **500 km/h** 下达到与基准相同的 NMSE，而所需导频 SNR 至少低 **6 dB / 4 dB**。

---

## 2. 逐节深读（本轮渲染核对）

### 2.1 身份与定位（PDF p.1 = 期刊 23965）

- **TVT 75(10), Oct. 2026, 23965–**；DOI `10.1109/TVT.2026.3705725` ✓；Corresponding author: **Yiqing Zhou**。
- **问题陈述（摘要 + §I）**：OTFS 用 DD 域调制；"**full-CP disrupts the continuity of the OTFS frame**… this causes a **symbol power leakage along the Doppler dimension**" ⇒ 与 reduced-CP OTFS 对比，"reduced-CP 可以获得更高频谱效率且**不引入额外 IDI**，但在 OFDM-based 架构内难以达到理论最优性能"。
- ★ **模型边界**：本文是 **OFDM-based OTFS + full-CP**（**每个 OFDM 时隙都插 CP**，时隙起点 `n(T+T_cp)`，发射矩形脉冲覆盖 `[−T_cp,T]`，接收矩形脉冲覆盖 `[0,T]`，`T=1/Δf`，`T_cp ≥ τ_max`）；**不考虑分数时延**（p.23966 已明示局限）。
  ⇒ ★ **我们的模型不同源**：E 侧是"每 OFDM 符号去 CP"（`otfs_operator.m:27-31`），D 侧波形链是"整帧单 CP"⇒ **本文数字不可与我们的数字对标**（N-54）。
- 信道：有限 P 条路径，`h(τ,ν)=Σ_i h_i δ(τ−τ_i)δ(ν−ν_i)`，`τ_i=l_i/(MΔf)`，`ν_i=(K_i+κ_i)/(NT)`；仿真用 **Rayleigh 路径增益 + Jakes 角度**生成各路径多普勒（**每条路径独立一个 Doppler**）⇒ 我们的 NTN-TDL 是**多条随机正弦叠加 + 固定 LOS** ⇒ 不可等同（N-58）。

### 2.2 §III 帧结构与 IDIA-CE（式 17–21、Fig. 2；期刊 23969–23971）

- **(17)** 参考信号 `R_{k̃_i}[k]`（见 §0.1，**`c·k̃_i` 项即 IDI 根源**）；
- **(18)** `λ(k̃_i) = Σ_{k=0}^{N−1} y_r[k, l_p+l̂_i] R^*_{k̃_i}[k]`；
- **(19)** `k̂_i = max_{k̃_i∈[−R_max,R_max]} |λ(k̃_i)|`　⚠ **原文写 max，应为 argmax**（笔误，N-55）；
- **(20)** 分数步细化：`k̂_i = max_{k̃_i∈{k̂_i−0.5,…,k̂_i+0.4}} |λ(k̃_i)|`（同样 max/argmax 笔误）；
- **(21)** `ĥ_i = (1/N)Σ_{k=0}^{N−1} y_r[k, l_p+l̂_i]/R_{k̃_i}[k]`；
- **渐进细化遍历空间**：整数步 `2R_max+1`；分数步（δ=0.1）`2R_max+1+lg(δ_m^{−10})` ⇒ **= (2R_max − 10·lg δ_m + 1)**；
- **Fig. 2**：穷举搜索 vs 渐进细化（图内标注 "Actual Doppler Tap Value = 0.645"）；
- 路径增益估计受 **IPI（多径间干扰）**与噪声影响；原文指出 IPI 在 OTFS 中可被有效抑制。

### 2.3 §IV 导频序列设计与 §V 结果（期刊 23972–23978）

- **OPSIT**：APAF（AWGN 与接收导频序列之间的平均概率累积函数**差异**）最大化 ⇒ 自适应阈值，**优于固定 3σ 阈值**。
- **DIRS**：调整导频相位，提高**自相关 vs 互相关**的对数似然比 ⇒ 抗 IDI。
- **表 III（LLR-PN 平均值）**：500 kmph / 1000 kmph —— **MS 1.1330 / 0.9423；ZCS 1.7483 / 1.5939；DIRS 1.9182 / 1.7371**
  ⇒ **DIRS 最高**；且**速度越高三者都下降**（多普勒范围变宽 ⇒ IDI 增强）。
- **Fig. 5**：**NMSE of CT vs OPSIT**（500/1000 kmph，SNR_p 15→30 dB）⇒ **OPSIT 全程优于 CT**，低 SNR_p 差距最大；解释：SNR_p 小 ⇒ CT 更受阈值影响；且"接收导频总能量在不同最大速度下保持有效恒定"。
- **IDIA-CE 的 NMSE**（信道矩阵）= `‖H−Ĥ‖²/‖H‖²`；**多普勒 tap 估计精度**用 `NMSE_ν=Σ_i(|k̂_i−k_i|²|k_i|²)` 衡量。
- **解释**：ZCS 的互相关优于 MS ⇒ ZCS 对 AWGN 更鲁棒；DIRS 靠调整导频相位，在高 SNR_p 下 APAF 差异更大 ⇒ 估计更准。

---

## 3. 与两项目的逐项对照

| 本篇 | D 侧 | E 侧 | 判定 |
|---|---|---|---|
| **CP 使泄漏中心/间隔按 `c=(M+M_cp)/M` 偏移 ⇒ IDI** | 波形链 `wf_add_cp.m:2`「one cyclic prefix per serialised frame」+ `wf_config.m:60` `cp_samples=40`（整帧 8192 样本）⇒ 帧末单 CP，**不是 full-CP** | `otfs_operator.m:27-31,42-51`：物理链整帧单 CP，但**符号内延迟轴线性**；估计器跑 `cp_samples=0` | ★ **本文是 full-CP（每 OFDM 时隙一个 CP）** ⇒ 模型**不同源**；但 `c` 的形式**首次把"CP 边界效应"写成闭式** ⇒ 是我们 P0-4 遗留项的**解析依据**（X-80） |
| **导频总能量 `E_p = N·A_p²`**（整行导频） | `C.P_tx_ref`（发射功率**标量**）、`E_p=1`（`BGMRF_TDLC_OTFS_INTEGER_CP_PAPER_20261101/EXECUTION_PLAN_ZH.md`） | `ep_pilot_mask.m` 的 `pilot_cells` 口径 | ★ **口径必须并排登记**：单格幅度 vs 整行总能量 ⇒ X-81 |
| **OPSIT（自适应阈值）vs 固定 3σ 阈值** | 阈值法无实现 | `baseline.m` 无阈值臂 | ★ 我们的阈值对照臂（X-38）应以 **3σ（常规）** 与 **OPSIT（更强）** 两档给出（X-82） |
| **DIRS（抗 IDI 序列）** | 无 | 无 | ★ 与 Ouchikh 的 μ_avg **目标不同**（N-56） |
| **渐进细化遍历（分数多普勒"搜索"）** | `og_split.m` 是"分裂"不是"搜索" | 口径 (A) 是"泄漏烘焙" | ★ **第三种 off-grid 路线：搜索**（代价可量化：`(2R_max − 10 lg δ_m + 1)`）⇒ 与过采样、泄漏烘焙并列（X-84） |
| **每路径独立 Doppler（Rayleigh/Jakes）** | `case_builder_v1.m:47-61`：9 簇 × 8 子径、簇内共享中心多普勒 k0 | 口径 (A)：分数泄漏烘焙进 H | ⚠ **不可等同**（N-58） |
| **作者名顺序** | — | — | ★ 书目登记按 §0.3（X-86、N-57） |

---

## 4. 启发 / 冲突 / 融合

### 4.1 启发（H）

| ID | 内容 | 用处 |
|---|---|---|
| **H-49** | **CP 边界效应的闭式**：`c=(M+M_cp)/M` 改写泄漏核采样间隔 ⇒ IDI | **P0-4 遗留项的解析依据**；off-grid 章的理论线闭环 |
| **H-50** | **导频总能量口径** `E_p=N·A_p²` | 我们能量记账口径的对照 |
| **H-51** | **阈值可优化（OPSIT）⇒ "3σ 只是近优"** | 阈值对照臂要分两档；也提醒我们不要把 3σ 说成最优 |
| **H-52** | **DIRS 的设计目标**（自相关 vs 互相关对数似然比） | 导频序列设计的第二条轴（与 μ_avg 并列） |
| **H-53** | **分数多普勒的"搜索"路线**与代价公式 | off-grid 第三条路线的量化对照 |

### 4.2 冲突（C）

| ID | 冲突内容 | 处置 |
|---|---|---|
| **C-35** | **CP 模型不同源**（full-CP 每时隙 vs 我们整帧单 CP / 符号内线性） | 数字不可对标（N-54）；只取机理与形式 |
| **C-36** | **序列设计目标不同**（IDI 鲁棒 vs 互相关最小） | 论文里分开写（N-56） |
| **C-37** | **原文式 (19)(20) 的 max/argmax 笔误**；p23968 "M_cp 仅通过相位影响 IDI" 与式 (7)(9) 的 `c·a` 不一致；附录 A 的相干方差问题 | 登记为**原文缺陷**（X-85、N-55） |

### 4.3 融合（F）

| ID | 内容 |
|---|---|
| **F-26** | **分数多普勒/CP 的完整证据链（三篇合并）**：泄漏核定义（LIT-E-006）→ **CP 改写泄漏间隔 `c`（本篇）** → **泄漏核进入 FIM ⇒ CRLB（LIT-E-012）** ⇒ 我们的口径 (A) 与整帧单 CP 两种选择各处在链条上的位置被讲清 |
| **F-27** | **导频设计四要素真正闭合**：① 序列正交性（Ouchikh μ_avg）② **IDI 鲁棒序列（DIRS，本篇）** ③ 布局几何（Raviteja EP + 刘飞 §4.2.1 + 本篇布局式）④ **能量/阈值记账（表 III `E_p=N·A_p²`、OPSIT 阈值、Dirichlet/μ_avg 口径）** |
| **F-28** | **阈值这条线的三篇一致**：Ouchikh（3σ 需 SNR_p≥30 dB）＋ Raviteja 2019（3σ_p）＋ 刘飞 2021（3σ_p、σ_p=(10^{SNRp/10})^{−0.5}）＋ **本篇（常规 3σ 阈值作为对比基线，OPSIT 更优）** ⇒ **"3σ"是文献共识基线，"优化阈值"是本篇的增量** |

---

## 5. 落地规划（X-80 … X-87）

| 落点ID | 结论（可写进论文） | 来源 | D 侧落点 | E 侧落点 | 证据等级 | 可否进论文 |
|---|---|---|---|---|---|---|
| **X-80** | **★ CP 边界效应的闭式**：`c=(M+M_cp)/M` 把泄漏核采样间隔从 `1/(NT)` 改为 `1/(NT·c)` ⇒ 即使整数多普勒也产生跨 bin 泄漏（IDI） | 本篇 式 (17) | 波形链 CP 口径（`wf_config.m:60` 整帧单 CP）的泄漏影响可据此量化 | **P0-4 遗留行「CP 引入的边界效应未测」的解析依据** ⇒ `OPEN_ISSUES.md` 加注 | 文献声称 | 是（**必写**） |
| **X-81** | **导频总能量口径**：整行导频 `E_p = N·A_p²`（不是单格幅度）；布局占用 `M_g·N`、零保护格 `(M_g−1)N` | 本篇 §III | 与 `C.P_tx_ref`/`E_p=1` 并排登记 | `ep_pilot_mask.m` 的 `pilot_cells` 口径并排登记 | 文献声称 + 本项目事实 | 是 |
| **X-82** | **阈值对照要分两档**：常规 **3σ**（文献共识基线）与 **OPSIT**（APAF 差异最大化得到的自适应阈值）；原文实测 OPSIT 在同等导频 SNR 下所需数据 SNR 低约 1 dB | 本篇 §IV/§V | 阈值臂设计（X-38）增 OPSIT 档（**登记，不实现**） | 同左 | 文献声称 | 是（对照表） |
| **X-83** | **导频序列有两条设计轴**：互相关最小（Ouchikh μ_avg）与 **IDI 鲁棒**（DIRS，提高自相关/互相关对数似然比） | 本篇 §IV | 相关工作章并列两条轴 | 同左 | 文献声称 | 是 |
| **X-84** | **off-grid 第三条路线＝搜索**：渐进细化遍历空间 `(2R_max − 10·lg δ_m + 1)` ⇒ 分数多普勒"搜索"的代价可量化，与过采样、泄漏烘焙并列 | 本篇 §III | 与 `og_split.m`（分裂路线）并列 | 与口径 (A)（烘焙路线）并列 | 文献声称 | 是 |
| **X-85** | **原文三处缺陷须在引用时避开**：式 (19)(20) 的 `max` 应为 `argmax`；p23968 "M_cp 仅通过相位影响 IDI" 与式 (7)(9) 的 `c·a` 泄漏中心不一致；附录 A 的相干方差（同路径所有导频贡献共享同一随机增益 h） | 本篇渲染核对 + 既有笔记独立核查 | 引用其公式/结论时避开这三处 | 同左 | 文献声称（缺陷为实测） | 是（防误引） |
| **X-86** | **书目登记：保留首页作者串原样并记录姓名顺序冲突**（"Wang Xing" 与 "Jinglin Shi" 为名在前，其余为姓在前） | 本篇 PDF 首页 + 脚注邮箱 | `references.bib` `wang2026idia` 条目核对 | 同左 | 文献声称 | 是（登记项） |
| **X-87** | **"full-CP ≠ 我们的 CP"** 是本篇与本项目模型差异的根源；引用其任何数字前必须声明模型不同源 | 本篇 §I/§II + 本项目 CP 口径 | 论文观测层声明 | 论文观测层声明 | 文献声称 + 本项目事实 | 是（**必写**） |

### 不得声称（随文献增长）

| ID | 内容 | 来源 |
|---|---|---|
| **N-54** | 不得把本文 full-CP OTFS 的 NMSE/BER/开销数字与我们"每符号 CP"或"整帧单 CP"模型的数字对标 | C-35、X-87 |
| **N-55** | 不得照抄式 (19)(20) 的 `max`（应为 **argmax**） | X-85 |
| **N-56** | 不得把 OPSIT/DIRS 与 Ouchikh 的 μ_avg 混为一谈（阈值优化/IDI 鲁棒 vs 互相关最小） | C-36、X-83 |
| **N-57** | 不得据桌面文件名或机构库拆分认定作者姓氏（首页已混用两种姓名顺序） | §0.3、X-86 |
| **N-58** | 不得把本文"每路径独立 Rayleigh/Jakes 多普勒"当成我们的 NTN-TDL 行级支撑学习（我们是多正弦叠加 + 固定 LOS） | §2.1 |
| **N-59** | 不得把"3σ 阈值"说成最优阈值（原文证明 OPSIT 优于它） | X-82 |

---

## 6. 待用户裁决（三项）

1. **X-80**：是否把"`c=(M+M_cp)/M` 改写泄漏核采样间隔"登记为 E 侧 **P0-4 遗留项（CP 边界效应未测）**的解析依据（改 OPEN_ISSUES 表述，不改代码）？
2. **X-81**：导频能量口径（单格幅度 vs 整行总能量 `E_p=N·A_p²`）是否立为**统一登记项**，把 D 侧 `C.P_tx_ref`/`E_p=1` 与 E 侧 `pilot_cells` 与之并列？
3. **X-82/X-83**：OPSIT（自适应阈值）与 DIRS（IDI 鲁棒序列）是否登记为观测层的**更强对照/备选**（只登记、不实现）？

---

## 7. BibTeX 与引用措辞

```bibtex
@article{wang2026idia,
  author  = {Wang Xing and Yiqing Zhou and Chong Zhang and Shuo Zhou and
             Haiwei Shi and Jinglin Shi},
  title   = {Optimized Channel Estimation With an Inter-Doppler-Interference
             Aware Pilot Sequence for {OFDM} Based {OTFS}},
  journal = {IEEE Transactions on Vehicular Technology},
  volume  = {75}, number = {10}, pages = {23965--23979}, month = oct, year = {2026},
  doi     = {10.1109/TVT.2026.3705725},
  note    = {作者串按首页原样保留；首页混用两种姓名顺序，见 LIT-E-015 §0.3}
}
```

**正文措辞**

- 中文（CP 机理）：*"在 full-CP 的 OFDM-based OTFS 中，循环前缀会把泄漏核的采样间隔从 \(1/(NT)\) 改为 \(1/(NTc)\)，其中 \(c=(M+M_{cp})/M\)，因此即便路径多普勒为整数也会出现跨 bin 的多普勒间干扰 [Wang et al., IEEE TVT 2026, DOI 10.1109/TVT.2026.3705725, 式 (17)]。"*
- 中文（序列）：*"该文进一步提出 IDI 鲁棒导频序列 DIRS，通过提高自相关相对互相关的对数似然比抑制上述干扰，并给出基于平均概率累积函数差异的最优识别阈值 OPSIT，优于常规 \(3\sigma\) 阈值。"*
- 英文：*"In full-CP OFDM-based OTFS, the cyclic prefix rescales the sampling interval of the Doppler leakage kernel from \(1/(NT)\) to \(1/(NTc)\), \(c=(M+M_{cp})/M\), so that even integer Doppler shifts leak across bins and produce inter-Doppler interference [9, Eq. (17)]."*
