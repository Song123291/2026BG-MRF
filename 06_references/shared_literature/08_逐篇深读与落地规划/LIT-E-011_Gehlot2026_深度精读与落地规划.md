# LIT-E-011 · Gehlot, Srivastava, Yadav, Hanzo 2026（GMM-SBL + BCRLB）· 深度精读与落地规划

> **文献**：S. Gehlot, S. Srivastava, S. K. Yadav, L. Hanzo,
> "Gaussian Mixture Model Based Bayesian Learning for Sparse Channel Estimation in
> Orthogonal Time Frequency Space Modulated Systems",
> **arXiv:2603.26902v1 [eess.SP], 2026-03-27**（**预印本，14 页；本轮未见期刊版**）
>
> **本地原文（2026-12-01 真实入库）**：`SHARED_LITERATURE/01_论文原文/LIT-E-011_gehlot2026_gmm_sbl.pdf`
> SHA-256 `614889d2399c8e2947b637f4dc4743678bf120ee409a56b04e5a71aa86606ca7`，406 915 字节，**14 页**
> 来源：`https://arxiv.org/pdf/2603.26902`（**本轮从 arXiv 重新取回**；此前库内只有抽取文本 `07_抽取文本_辅助/arxiv2603_26902.txt`，**没有 PDF**）
> ⇒ **与 SOURCES.md P-10 登记的 WPS 缓存副本 `2603.26902v1.pdf` 逐字节相同**（同 SHA、同 406 915 字节、同 14 页）⇒ 原件仍存续，且与 arXiv 当前版本一致，**不构成新版本**
>
> **本轮阅读范围**：逐页渲染核对 p.1（摘要/贡献）、p.3（Fig.1 框图 + §II）、p.5–6（Theorem 1/2 + Algorithm 1）、p.7（**§IV 基准：Oracle-MMSE 与 BCRLB** + Table II/III）、p.8（Fig.2 与 §V 结果）
> 渲染图：`07_抽取文本_辅助/渲染图_LIT-E-011/p0001…p0014.png`
>
> **既有笔记**：`02_逐篇精读笔记/11_gehlot2026_gmm_sbl.md` —— **本轮发现其 BCRLB 一处实质公式错误，已更正（见 §0.2）**

---

## 0. 三条硬结论

### 0.1 本篇是 **LIT-E-002（Srivastava 2022 RG-BL）的直系后继**，同一课题组（IIT Jodhpur + Southampton）

| | Srivastava 2022（LIT-E-002） | **Gehlot 2026（本篇）** |
|---|---|---|
| 导频域 | **TF 域**（免 DD 护区） | **TD 域（时域，插在帧之间）**（免 DD 护区） |
| 免护区机制 | 字典中显式含脉冲矩阵 | 「**时域导频不需要精确的 DD 格点位置**」⇒ DD 网格可全部用于数据 |
| 先验 | 两状态高斯混合 + 列开关 + MC | **K 分量复高斯混合**（均值可非零 ⇒ 可表达 LOS）+ 逐格方差 |
| 基准 | 无 | **Oracle-MMSE + BCRLB** |

⇒ **"免 DD 护区"路线现在有两个可引的独立实例**（TF 域 / TD 域），且本文补上了**评估基准**（BCRLB）—— 这正是总台账 **X-14**（TF/TD 观测链，两项目都缺）与 **X-31 / OI-016c**（CRB/BCRLB 基准）这两条长期空缺的**双重补齐**。

### 0.2 ★ 既有笔记的 BCRLB 一处**实质公式错误**（已更正）

| 位置 | 笔记原写 | **原文（p.7 渲染核对）** |
|---|---|---|
| §4.1 单高斯先验的 `J_prior` | `J_prior = −I`（且先验写作 `CN(0,Σ)`） | **`J_prior = Γ^{-1}`**，先验为 **`p(h) = CN(0, Γ)`**（原文用 **Γ**，不是 Σ） |
| §4.1 式 (34) | `MSE(ĥ) ≥ (J_data+J_prior)^{-1}`（**无 trace**） | **`MSE(ĥ) ≥ tr([J_data+J_prior]^{-1})`** |

⇒ 符号（Σ→Γ）与数值（−I→Γ^{-1}）**都错**，且**方向相反**（−I 与 Γ^{-1} 量纲不同）。照抄会得到错误的 BCRLB。已就地更正。
⇒ **另有一处**：笔记的式 (34) **漏了 `tr`**（原文 `tr([J]^{-1})`）⇒ 量纲不同，同样已更正。

### 0.3 ★ P0-4（DD 域噪声白性）获得**第三处独立表述**

本文也写：矩形脉冲 ⇒ `G_rx G_rx^H = I` ⇒ DD 域噪声**标量白**。
⇒ 至此 **notes/02（Srivastava）、notes/09（Raviteja PSW）、notes/11（本篇）三处独立表述**指向同一结论（既有笔记已如此归纳，本轮核对成立）。
⇒ 但**口径限定仍按 LIT-E-009 的修正执行**：判据是"**接收端匹配相关为恒等**"，且本篇同样属"**整帧单 CP + 矩形（每子载波对角）窗**"模型 ⇒ **对 D 侧波形链直接适用，对 E 侧物理链不同源**。

---

## 1. 论文做了什么（一段话）

把 OTFS 的 DD 域 CSI 估计做成一个 **GMM（复高斯混合）先验 + SBL** 的贝叶斯推断问题：**逐 DD 格的复增益由 K 分量复高斯混合建模**（分量均值可非零 ⇒ 能表达 LOS 分量；传统 OTFS 的"单复高斯路径增益"是 K=1 的特例），先验的稀疏性由 **Theorem 1 的稀疏性界** `p(h) ≤ C·∏_r|h_r|^{-2}` 保证，用**统一 EM** 联合更新混合权重与各分量方差（Algorithm 1）；**导频改用 TD（时域）域插在帧之间**，因此**完全不需要 DD 域护区**（贡献 3：「enables flexible pilot placement **without requiring precise DD grid locations**… facilitating **full utilisation of the DD grid for data transmission**」）；并推导 **Oracle-MMSE** 与 **BCRLB** 两个性能基准（贡献 4）。

---

## 2. 逐节深读

### 2.1 §I 贡献与 §II 系统（p.1、p.3）

- **贡献 1–4**（p.3 渲染核对）：GMM 先验 + 稀疏性保证 + 统一 EM；混合建模放宽 SBL 的零均值复高斯限制；**TD 域导频 ⇒ 免精确 DD 格点、DD 网格全用于数据、显著降低导频开销**；**推导 Oracle-MMSE 与 GMM 先验的 BCRLB**，并在混合权重/簇均值/簇数/导频开销/训练样本数变化下验证鲁棒性。
- **Fig. 1（CP-aided OTFS 收发机）**：DD → ISFFT → TF → **Heisenberg 变换** → 时域 `s` → **「Vectorisation, Pilot Insertion & CP addition」**（**导频在时域插入**）→ 信道 → 去 CP → `r = r_p + r_p + r`（导频 + 数据 + 噪声）→ **Wigner 变换与匹配滤波** → SFFT → `Y_TF` → `vec(Y_DD)` → LMMSE 检测（用 `X_DD` 与 `Ĥ_DD`）→ `X̂_DD`。
- **§II-A（式 1–4）**：`X_TF(m,n) = (1/√(MN))Σ_ℓΣ_c X_DD(ℓ,c)e^{j2π(c/N − m/M)}`；`X_TF = F_M X_DD F_N^H`；`s(t) = Σ_m Σ_n X_TF(m,n)g_tx(t−nT)e^{j2πmΔf(t−nT)}`；`S = G_tx F_M^H X_TF = G_tx X_DD F_N^H`；**`g_tx(t)` 是时长 T 的矩形脉冲，在帧内重复 N 次**；采样率 M/T ⇒ MN 个离散样本。
- **分数多普勒建模**：时延取整数 tap（`τ_i = l_i/(M f_c)`），多普勒允许分数（`ν_i = c_i/(NT)`，`c_i = k_i + ε_i`，`|ε_i| < 1/2`）；**多普勒网格过采样**（沿用 Srivastava 路线，`G' ≥ N'`）。

### 2.2 §III GMM-SBL 模型、定理与算法（p.5–6）

- **式 (6)**：`p(h_i) = Σ_k π_k CN(h_i; μ_k, σ_k²)`，`Σ_k π_k = 1` —— **均值 μ_k 一般不为零 ⇒ 可表达 LOS 分量**。
- **式 (26)**：DD 域层次先验 `p(h) = Σ_k π_k CN(h; μ_k, Σ_k)`，`Σ_k = diag(σ_k²)`。
- **★ Theorem 1（稀疏性界）**：设隐变量 z∈{1..K}、`Pr(z=k)=π_k`，层次先验 `p(h)=Σ_k π_k CN(0,Σ_k)`，则存在 C>0 使
  \[
  p(\mathbf h)\ \le C\cdot\prod_{r=1}^{MN}|h_r|^{-2}
  \]
  证明在附录 A（对每个分量存在 C_k 使 `CN(0,Σ_k) ≤ C_k∏_r|h_r|^{-2}`，混合后仍成立）；取 `ψ(h)=∏_r|h_r|^{-2}` ⇒ **evidence 最大化促进稀疏解的鲁棒恢复**。
  ⇒ ★ **这是"稀疏性来自先验形状"的正式定理**，可直接作为我们相关工作章的引用。
  ⚠ 但**我们的先验是行级 Bernoulli（不是逐格高斯混合）** ⇒ 该界**不能直接套到我们的模型上**（N-41）。
- **★ Theorem 2（EM 更新）与 Algorithm 1（21 行，p.7 渲染核对）**：
  - `A_k^{(t)} = σ² I_{N_p} + Ω Γ_k^{(t)} Ω^H`
  - `u_{i,k}^{(t)} = (A_k^{(t)})^{-1} r_{p,i}`；`μ_{i,k}^{(t)} = Γ_k^{(t)} Ω^H u_{i,k}^{(t)}`；`Σ_k^{(t)} = Γ_k^{(t)} − Γ_k^{(t)}Ω^H(A_k^{(t)})^{-1}ΩΓ_k^{(t)}`
  - 责任度（对数域）`ℓ_{i,k}^{(t)} = −(r_{p,i}^H(A_k^{(t)})^{-1}r_{p,i} + log det A_k^{(t)} + N_p log π_k)`
  - `π_{i,k}^{(t)} = π̄_{i,k}^{(t)}/Σ_j π̄_{i,j}^{(t)}`；`π_k^{(t)} = π̄_{i,k}^{(t)}/Σ_i π̄_{i,k}^{(t)}`；`N_k^{(t)} = Σ_i π_{i,k}^{(t)}`
  - `Γ_k^{(t+1)} = diag((1/N_k^{(t)})Σ_i π_{i,k}^{(t)} e_{i,k}^{(t)})`，`e_{i,k}^{(t)} = |μ_{i,k}^{(t)}|² + diag(Σ_k^{(t)})`；`ρ_k^{(t+1)} = N_k^{(t)}/L`
  - 输出 `ĥ_i = Σ_k π_{i,k}^{(T)} μ_{i,k}^{(T)}`
  ⇒ ★★ **责任度是"快照级"（i=1..L）而不是"逐系数级"** ⇒ 混合权重按训练快照更新，**不施加逐 DD 格的硬聚类** ⇒ 论文自称"preserves the explicit hyperparameter based sparsity control of SBL while introducing mixture modeling"。
  ⇒ ★ **超参个数**：本篇是 **MN 个**（逐格方差）⇒ **超参计数比本项目的 M+3 多一个量级** ⇒ 这正好构成 **LIT-E-002 X-09 超参计数论证的"反面对照"**：结构先验的价值正在于把超参从 MN 压到 M+3（E 侧）/ 每路径 2 个（D 侧行级式）。

### 2.3 ★ §IV 性能基准（p.7，渲染核对）—— 本篇对我们的核心价值

**Oracle-MMSE（genie 估计器）**：假设**完美已知 DD 域支撑集 H**，令 `Ω_O = Ω(:, H)`，则
\[
\hat{\mathbf H}_{\text{O-MMSE}} = (\Omega_O^H R_v^{-1}\Omega_O + I)^{-1}\,\Omega_O^H R_v^{-1}\mathbf r_p
\]
"simulated Oracle 通过在真实支撑上做 MMSE 并对蒙特卡洛试验平均归一化平方误差来实现该解析界。"

**BCRLB**：给定 L 个快照，贝叶斯信息分解为 `J = J_data + J_prior`，其中
\[
\mathcal J_{\rm data} = L\,\Omega^H R_v^{-1}\Omega,\qquad
\mathcal J_{\rm prior} = -\mathbb E_{\mathbf h}\big[2\mathbf h^T\nabla_{\mathbf h}\log p(\mathbf h)\big]
\]
且
\[
\mathrm{MSE}(\hat{\mathbf h})\ \ge\ \mathrm{tr}\big([\mathcal J_{\rm data}+\mathcal J_{\rm prior}]^{-1}\big) \tag{34}
\]
- **一般 K 分量复高斯混合先验：`J_prior` 无闭式**（引 [33]）⇒ **只能蒙特卡洛数值估计**；
- **单高斯先验 `p(h)=CN(0,Γ)` 时：`J_prior = Γ^{-1}`** ⇒ **有闭式**（原文 p.7 逐字核对；⚠ 笔记原写 `−I`，已更正）；
- "when L is large, the data term dominates, and the BCRLB coincides with the Oracle reference; otherwise the Monte-Carlo-evaluated `J_prior` captures the effect of the GMM prior on the fundamental MSE limit."

⇒ ★★★ **对我们最关键的三点**：
1. **这是 OI-016c / X-31 的直接模板**；
2. **我们的先验（行级 Bernoulli + 双高斯混合，且已边缘化）严格说 `J_prior` 同样无闭式** ⇒ **必须照本文做法做蒙特卡洛估计**；
3. ⚠ **量纲**：BCRLB 给的是 **MSE 域**（`tr`），而我们的指标是**归一化 NMSE**（`‖Ĥ−H‖²_F/‖H‖²_F`）⇒ 报告时必须写成 **`NMSE ≥ tr([J]^{-1}) / E‖H‖²_F`**（N-42）。

### 2.4 §V 仿真结果（p.7–9，渲染核对）

**Table II（仿真参数）**：fc=4 GHz、Δf=15 kHz、**M=32、N=32**（另测 M=64）、M_τ=16、N_ν=10、**多普勒网格 G_ν=20（相对展宽 2× 过采样）**、CP 样点 P=16、**导频数 N_p=80**（另测 120/140/160/180）、主反射体 L_p=5、**训练快照 L=10**、QPSK、矩形脉冲；EM 迭代 100；LASSO 稀疏正则 10⁻³；FOCUSS 用 ℓ_p(p=0.8)+噪声方差正则+停止容差 10⁻⁶+最多 500 次迭代；OMP 残差停止阈值 10⁻²。

**Table III（DD 剖面）**：5 条路径，时延 2.08 / 4.164 / 6.246 / 8.328 / 10.42 μs，多普勒 0 / 470 / 940 / 1410 / 1880 Hz，速度 0 / 126.9 / 253.8 / 380.7 / 507.6 km/h ⇒ **第 1 条路径多普勒为 0 ⇒ 存在 LOS 分量**（这正是 GMM 需要非零均值 μ_k 的物理原因）。

**Fig. 2(a) NMSE vs SNR（−10…20 dB）**：对照 FOCUSS、OMP、SBL、LASSO、GMM-SBL、**EP [5]**（Raviteja 2019 嵌入式导频）、OMP+DsCNN [37]，并画出 **BCRLB（虚线）与 Oracle (MMSE)（点线）两条参考线** ⇒ ★ **"把理论下界与算法画在同一张图上"就是我们要补的评估范式**。
**Fig. 2(b) SER vs SNR**：GMM-SBL 与 Oracle(MMSE) 几乎重合；SBL 在高 SNR 退化。
**文字要点**：EP 方案"relies on **DD domain impulse pilots, guard regions, and threshold based detection**"；GMM-SBL 用 **TD 导频 ⇒ 避免阈值调参**，自适应利用**成簇的 DD 稀疏性**；DL 方法（OMP+去噪器）低 SNR 有竞争力但训练开销大、高 SNR 饱和（"the denoiser is primarily trained for noise suppression rather than for modelling the underlying sparse channel structure"）。

**§C 参数敏感性（★可引用的量化数字）**：
- 导频数 `N_p` 从 80 增到 140 ⇒ **NMSE 改善 > 6 dB**；
- **快照数**：0 dB 时 NMSE 从 `L=1` 的 **6.39×10⁻¹** 降到 `L=10` 的 **7.13×10⁻²**。

**§V-F 导频开销三方对照**（笔记已整理，本轮按正文核对）：TD 域 `η_TD = N_p/(MN+N_p) ≈ 0.0725`（N_p=80, MN=1024，**不依赖 (N',M')**）；DD 域无护区 `η_DD ≈ MN/((4N'+1)M)`（**依赖 (N',M')**）；TF 域 `η_TF = N_p N/(N+N_p)`（需 `MN_p` 个导频符号）。

---

## 3. 与两项目的逐项对照

| 本篇 | D 侧 | E 侧 | 判定 |
|---|---|---|---|
| **Oracle-MMSE**（已知真实支撑 → MMSE） | D 侧**已有已知支撑 oracle CRB**（`CRB_DESIGN_AND_FORMULAS.md:41` `C_oracle = tau(A_S^H A_S)^{-1}`、`:45` `B_oracle = tau·tr((A_S^H A_S)^{-1})`）与 `v6_known_support.m:5-7`（"**it is NOT a Bayesian bound**"） | E 侧 `baseline.m:33-40` `case 'oracle_ls'`（真值行支持 + 最小二乘） | ★★ **重大口径问题**：E 侧实测 **V3/V4 的 NMSE 优于"已知真值行支撑 + 最小二乘"的 oracle，12 个 (剖面,SNR) 格全部如此**（`uamp_bgm_experiment_report.md:646-652`；TDL-A @ 0 dB：−15.19 dB vs oracle −10.07 dB，**领先 5.1 dB**）⇒ **LS 在已知支撑下并非最小 MSE 估计器，"超过 oracle"不是超过下界，而是参照选错了** ⇒ **必须换成带 `R_v^{-1}` 加权的 Oracle-MMSE** |
| **CRB 的现状（★本轮实地核实后更正）** | **D 侧其实有大量 CRB 实现**：经典确定性 CRB（`项目迁移/_archive_old_programs/root/crb_ctrl_local.m:5-16`、`fig2_v564_crb_audit.m:29-45`，含"**它不是贝叶斯界**"的明示条款）、FIM 版 `bgc_crb.m:7-12`、已知支撑 oracle CRB `eqc_crb_reference.m`、`ic_crb*.m`/`sr_crb.m`、公式总文档 `BGMRF_BG_GEM_NATIVE_CRB_20261023/audit/CRB_DESIGN_AND_FORMULAS.md:1-125`；参考线 `τ_w·trace((ΦᴴΦ)⁻¹)/‖h‖²`（`Fig2_V5600_eva_dev_report.md:9`） ⇒ **D 侧缺的是 BCRLB，不是 CRB** | **E 侧 `src`/`tools`/`tests`/`V2` 检索 `crb|CRB` 零命中**，`02_research`/`01_constraints`/`08_decisions` 也零命中 ⇒ **真空白**；§13 八项指标无 CRB 行 | ★ **OI-016c 的准确表述是"D 侧有确定性 CRB、缺 BCRLB；E 侧两者皆无"** ⇒ X-60 只补 BCRLB 那一半 |
| **符号口径（算 BCRLB 时最易错处）** | 噪声 `tau_w = sigma_w²/L`（**L=64 快照平均**，`CRB_DESIGN_AND_FORMULAS.md:16-17`；"复数 MSE 合计实虚部后**没有**额外的 1/2 因子"）；观测矩阵 `Phi`(审计)/`A`(实现)；真值 `h`/`h_true`（确定性复向量，归一化用 `‖h_k‖²`） | `σ_w²`＝**白化后每观测**噪声方差；`τ_{d,n}`＝**伪观测等效**噪声方差（`11_baseline…md:276-279`）——**两个不同量** | ★ 换算前必须先确认**是否已做 L 次快照平均**；`J_data = L Ω^H R_v^{-1} Ω` 里的 L 与之对应 |
| **超参个数** | 行级式（每路径 2 个：Tang WCNC'25 式 9–13） | **M+3**（M 个 γ_d + v_s,v_l,ρ） | ★ 本篇 **MN 个** ⇒ **X-09 超参计数论证的"反面对照"** |
| **免护区路线** | 无 | 无 | ★ **TD 域导频**（本文）与 **TF 域导频**（Srivastava）构成两个可引实例 ⇒ **X-14 从"一条文献"升级为"一个路线族"** |
| **快照/训练样本数作为实验变量** | `case_builder_v1.m:6,71`（`snrp_db` 每导频 SNR）；64 pilot repeats | 13 变体 × 4 剖面 × 3 SNR × 3 种子（`uamp_bgm_experiment_report.md:15-16`） | ★ 本文给出 **>6 dB（N_p 80→140）** 与 **6.39e-1→7.13e-2（L=1→10）** ⇒ 我们的"训练样本数/快照数"应作为**显式实验变量**（X-66） |
| **LOS 分量** | NTN 场景确有 LOS 分量（CDL-B 的 LOS 射线） | 同左 | ★ **GMM 的非零均值 μ_k 有物理对应** ⇒ 我们"两方差分量（v_s/v_l）"的模型**没有零均值/非零零点的区分** ⇒ 可作为"我们的模型为何需要两个分量"的独立物理论据（X-67） |
| **稀疏性界** | 行级 Bernoulli 先验 | 行级 Bernoulli 先验 | ⚠ **不可直接套用**（先验族不同，N-41）；只能作"稀疏先验理论范式"的引用（X-64） |
| **噪声白性** | D 侧波形链与本篇同型（矩形 OFDM 波形、整帧单 CP） | 物理链不同源（延迟轴因果 FIR、符号内线性） | ★ **P0-4 第三处独立表述**（X-68） |

---

## 4. 启发 / 冲突 / 融合

### 4.1 启发（H）

| ID | 内容 | 用处 |
|---|---|---|
| **H-35** | **BCRLB 的完整报告口径**：`J = J_data + J_prior`；`J_data = L Ω^H R_v^{-1} Ω`；`J_prior = −E_h[2h^T∇_h log p(h)]`；`MSE ≥ tr([J]^{-1})`；混合先验 `J_prior` 无闭式 ⇒ 蒙特卡洛 | **X-31/OI-016c 的直接模板** |
| **H-36** | **Oracle-MMSE 的定义式**（真支撑 + MMSE） | 我们已有 `oracle_ls`，可升级为规范的 Oracle-MMSE 参照行 |
| **H-37** | **"下界与算法同图"的评估范式**（Fig. 2a 同时画 BCRLB 与 Oracle） | 我们评估章的直接范式 |
| **H-38** | **快照级责任度 + 逐格方差** 的混合建模方式 | 与我们"行级责任权重"的粒度问题相关：我们逐格算责任，它按快照算 |
| **H-39** | **超参个数对比**：MN（本篇）vs M+3（我们） | **X-09 的"反面对照"**：结构先验的收益可量化 |
| **H-40** | **训练快照数 L 与导频数 N_p 的量化收益**（>6 dB；6.39e-1→7.13e-2） | 我们实验设计的变量选取依据 |
| **H-41** | **Theorem 1 的稀疏性界** `p(h) ≤ C∏|h_r|^{-2}` | "稀疏性来自先验形状"的正式定理（**仅作范式引用**） |
| **H-42** | **免护区的机制陈述**：时域导频"不需要精确 DD 格点位置" ⇒ DD 网格全用于数据 | 我们护区设计的启发：**若导频不在 DD 网格上，护区就不必按 DD 格点切** |

### 4.2 冲突（C）

| ID | 冲突内容 | 处置 |
|---|---|---|
| **C-31** | **先验族不同**：本篇是逐格 K 分量复高斯混合；我们是行级 Bernoulli + 两高斯（边缘化） | Theorem 1 的界**不可套用**（N-41）；但**超参计数与 BCRLB 口径可套用** |
| **C-32** | **BCRLB 是 MSE 域、我们是归一化 NMSE** | 报告时必须除以 `E‖H‖²_F`（N-42） |
| **C-33** | 既有笔记 `J_prior = −I` | 已更正为 `Γ^{-1}`（§0.2） |

### 4.3 融合（F）

| ID | 内容 |
|---|---|
| **F-19** | **"免 DD 护区"路线族成立**：Srivastava 2022（TF 域导频）＋ Gehlot 2026（TD 域导频）＋ 三方开销定量对照（TD 0.0725 / DD 依赖 (N',M') / TF 需 MN_p 个符号）⇒ 我们论文的相关工作章可把"DD 域嵌入式导频"与"域外导频"并列为两条路线，并说明我们的选择与代价 |
| **F-20** | **评估范式三件套齐了**：Oracle-MMSE（genie）+ BCRLB（贝叶斯界）+ 算法同图 ⇒ **X-31 / OI-016c 可结案为"已给出模板与口径，待实现"** |
| **F-21** | **先验层级谱系再补一环**：元素级两分量（Ouchikh）→ **格点级共享方差（Song CL）** → **逐格 K 分量复高斯混合 + 稀疏性界（Gehlot）** → **格点级共享方差 + 行/组稀疏（Srivastava）** → 行级门控 + 方差口径（我们）⇒ 我们仍是"超参最少、结构最强"的一支（MN → M+3） |
| **F-22** | **噪声白性四篇互证**（Ouchikh / Srivastava / Raviteja PSW / Gehlot） |

---

## 5. 落地规划（X-60 … X-70）

| 落点ID | 结论（可写进论文） | 来源 | D 侧落点 | E 侧落点 | 证据等级 | 可否进论文 |
|---|---|---|---|---|---|---|
| **X-60** | **BCRLB 报告口径模板**：`J = J_data + J_prior`；`J_data = L Ω^H R_v^{-1} Ω`；`J_prior = −E_h[2h^T∇_h log p(h)]`；`NMSE ≥ tr([J]^{-1})/E‖H‖²_F`；**我们的先验 `J_prior` 无闭式 ⇒ 必须蒙特卡洛估计**（照本文做法） | 本篇 §IV 式 (34) + p.7 逐字核对 | **D 侧：补的是 BCRLB 这一半**（已有确定性 CRB 与已知支撑 oracle CRB）⇒ `OPEN_ISSUES.md` **OI-016c** 表述改写为"**已有确定性 CRB；缺 BCRLB；本篇给出模板与口径，待实现**"；`ALGORITHM_BASELINE.md` 评估指标补 BCRLB 行 | **E 侧：两者皆无** ⇒ `11_baseline…md` §13 八项指标补 **CRB + BCRLB** 两行 | 文献声称 | 是 |
| **X-61** | **★ Oracle-MMSE 参照行（解决 E 侧"超过 oracle"的叙述风险）**：已知真实支撑集 H ⇒ `Ω_O=Ω(:,H)` ⇒ `Ĥ=(Ω_O^H R_v^{-1}Ω_O+I)^{-1}Ω_O^H R_v^{-1}r_p`；**LS 不是最小 MSE 估计器，"优于 LS-oracle"不等于"优于下界"** ⇒ E 侧 `baseline.m:33-40` 的 `'oracle_ls'` 必须升级为带 `R_v^{-1}` 加权的 Oracle-MMSE | 本篇 §IV + E 侧 `uamp_bgm_experiment_report.md:646-652` | D 侧已有 oracle CRB，可直接对照 Oracle-MMSE 口径 | `src/+ntn/+est/baseline.m` 的 `'oracle_ls'` 升级为 Oracle-MMSE（**属实现变更，需单独授权**） | 文献声称 + 本项目实测 | 是（**必写**） |
| **X-62** | **"下界 + Oracle + 算法同图"的评估范式** | 本篇 Fig. 2(a) | 论文评估章图式 | 同左 | 文献声称 | 是 |
| **X-63** | **免护区路线族**：TD 域导频（本文，η≈0.0725，**不依赖 (N',M')**）与 TF 域导频（Srivastava，η=N_p N/(N+N_p)，需 MN_p 个符号）⇒ 我们的 DD 域嵌入式导频是**第三条路**（依赖护区），论文应并列说明 | 本篇 §V-F + LIT-E-002 X-14 | 论文相关工作章 | `20_actionable_for_project.md` **P2-1**（TD 域路线登记为正式备选轴） | 文献声称 | 是 |
| **X-64** | **稀疏性界来自先验形状**：`p(h) ≤ C∏_r|h_r|^{-2}`（Theorem 1）⇒ 稀疏先验的**理论范式**（⚠ 我们的行级 Bernoulli 先验不适用该界） | 本篇 Theorem 1 + 附录 A | 论文相关工作章（作范式引用） | 同左 | 文献声称 | 是（**须注明不可套用**） |
| **X-65** | **混合建模但保留超参稀疏控制**：责任度按**训练快照**更新（不逐格硬聚类） | 本篇 Theorem 2 / Algorithm 1 | — | 与我们"逐格责任权重"的粒度差异可写进方法对比 | 文献声称 | 是 |
| **X-66** | **训练快照数 L 与导频数 N_p 是显式实验变量**：N_p 80→140 ⇒ **>6 dB**；0 dB 时 L=1→10 ⇒ NMSE **6.39×10⁻¹ → 7.13×10⁻²** | 本篇 §V-C | D 侧 `case_builder_v1.m:6,71` 的 64 pilot repeats 与 SNR_p 扫描设计 | `uamp_bgm_experiment_report.md` 的 13 变体设计 | 文献声称 | 是（实验设计依据） |
| **X-67** | **LOS 分量需要非零均值分量建模**：本文 DD 剖面第一条路径多普勒为 0（LOS）⇒ GMM 的 μ_k≠0 有物理对应 | 本篇 Table III | NTN/ CDL-B 的 LOS 分量是真实存在的 | 同左 | 文献声称 + 本项目事实 | 是（两分量模型的独立论据） |
| **X-68** | **噪声白性的第三处独立表述**（矩形 ⇒ `G_rx G_rx^H=I` ⇒ 标量白）⇒ P0-4 互证链再增一条；**口径限定仍按 LIT-E-009** | 本篇 §II | D 侧波形链与该表述同型 ⇒ 可直接受益 | E 侧物理链不同源（延迟轴 FIR） | 文献声称 | 是 |
| **X-69** | **超参个数的量级对比**：本篇 **MN** 个逐格方差 vs 我们 **M+3** ⇒ 结构先验把超参从 MN 压到 M+3 | 本篇 Algorithm 1 与本项目定义 | 论文方法章的"超参计数"论证 | 同左 | 文献声称 + 本项目事实 | 是（**X-09 的反面对照**） |
| **X-71** | **符号口径核对表（算 BCRLB 前必查）**：D 侧 `tau_w = sigma_w²/L`（L=64 快照平均，"无额外的 1/2 因子"）；E 侧 `σ_w²`（白化后每观测）与 `τ_{d,n}`（伪观测等效）是两个不同量；`J_data` 里的 L 必须与快照平均口径一致 | 本篇 §IV + D 侧 `CRB_DESIGN_AND_FORMULAS.md:16-17` + E 侧 `11_baseline…md:276-279` | `CRB_DESIGN_AND_FORMULAS.md` 增加 BCRLB 一节时的口径表 | 论文/报告的 BCRLB 一节 | 本项目事实 | 是 |
| **X-70** | **免护区的机制陈述**：域外导频"不需要精确 DD 格点位置"⇒ DD 网格可全部用于数据 | 本篇贡献 3 | 论文观测层讨论 | 同左 | 文献声称 | 是 |

### 不得声称（随文献增长）

| ID | 内容 | 来源 |
|---|---|---|
| **N-40** | 不得照抄既有笔记的 `J_prior = −I`（原文是 **`Γ^{-1}`**，先验 `CN(0,Γ)`） | §0.2 |
| **N-41** | 不得把 Theorem 1 的稀疏性界套到我们的行级 Bernoulli 先验上（先验族不同） | C-31 |
| **N-42** | 不得把 BCRLB 的 MSE 域数值直接当 NMSE（须除以 `E‖H‖²_F`） | C-32 |
| **N-43** | 不得把本文的 NMSE/SER/BCRLB 数字当作我们方案的对照数值（域、网格、调制、导频方案全不同；只能引用**方法、口径与范式**） | §2.4 |
| **N-44** | 不得把"TD 域导频免护区"当作我们可直接照搬的方案（需改观测层定义并重建字典 Ω） | X-63 |
| **N-45** | 不得把本文当期刊版引用（**arXiv 预印本，未见期刊版**） | §0 |
| **N-46** | 不得说"本项目全树无 CRB"：**D 侧有大量确定性 CRB 与已知支撑 oracle CRB 实现**，缺的只是 **BCRLB**；E 侧才是两者皆无 | §3 CRB 现状行（实测） |
| **N-47** | 不得把 E 侧"估计器优于 oracle 最小二乘"（12/12 格）叙述为"优于理论下界"——LS 不是最小 MSE 估计器，须先换成 Oracle-MMSE | X-61、E 侧 `uamp_bgm_experiment_report.md:646-652` |

---

## 6. 待用户裁决（三项）

1. **X-60 / OI-016c 的结案口径**：建议把 D 侧 OI-016c 从"BCRLB 缺失"改写为"**已有报告口径与模板（照 Gehlot 2026 §IV），待实现**"，并把"实现 BCRLB 参照行"登记为一个**新实验项**（不是本轮执行）。
2. **X-61 的实现规格**：是否把 `baseline.m` 的 `'oracle_ls'` 升级为规范的 **Oracle-MMSE**（真支撑 + `R_v^{-1}` 加权）并纳入报告？
3. **X-63 的备选轴**：是否把 **TD 域导频**正式登记为观测层的**备选路线**（改观测层定义、重建字典 Ω，本轮不实现）？
4. **★ E 侧 oracle 参照的实现变更**：E 侧实测"估计器优于 LS-oracle"（12/12 格）这一叙述，需要把 `baseline.m` 的 `'oracle_ls'` 升级为 **Oracle-MMSE**（带 `R_v^{-1}` 加权）才成立 ⇒ 这是一次**实现变更**，请 E 侧按其授权流程处理；D 侧本轮不改。

---

## 7. BibTeX 与引用措辞

```bibtex
@article{gehlot2026gmmsbl,
  author  = {Surbhi Gehlot and Suraj Srivastava and Sandeep Kumar Yadav and Lajos Hanzo},
  title   = {Gaussian Mixture Model Based Bayesian Learning for Sparse Channel
             Estimation in Orthogonal Time Frequency Space Modulated Systems},
  journal = {arXiv preprint arXiv:2603.26902},
  year    = {2026},
  note    = {v1 [eess.SP], 27 Mar 2026；预印本，未见期刊版}
}
```

**正文措辞**

- 中文（BCRLB）：*"Gehlot 等人把 OTFS 的时延–多普勒域 CSI 估计表述为高斯混合先验下的稀疏贝叶斯学习问题，并推导了 Oracle-MMSE 与贝叶斯 Cramér–Rao 下界：给定 \(L\) 个训练快照，\(\mathcal J=\mathcal J_{\rm data}+\mathcal J_{\rm prior}\)，其中 \(\mathcal J_{\rm data}=L\Omega^H R_v^{-1}\Omega\)，混合先验的 \(\mathcal J_{\rm prior}=-\mathbb E_{\mathbf h}[2\mathbf h^T\nabla_{\mathbf h}\log p(\mathbf h)]\) 无闭式、需蒙特卡洛估计，界为 \(\mathrm{MSE}\ge\mathrm{tr}([\mathcal J]^{-1})\) [Gehlot et al., arXiv:2603.26902, Sec. IV]。"*
- 中文（免护区）：*"该工作进一步把导频移到时域发送，指出时域导频无需精确的时延–多普勒网格位置，从而可把整个 DD 网格用于数据、免去 DD 域护区 [同上, 贡献 3]。"*
- 英文：*"Gehlot et al. cast OTFS delay–Doppler CSI estimation as sparse Bayesian learning under a Gaussian-mixture prior, and derive both an Oracle-MMSE reference and the Bayesian Cramér–Rao lower bound, for which the mixture prior term admits no closed form and is evaluated by Monte-Carlo [8, Sec. IV]."*
