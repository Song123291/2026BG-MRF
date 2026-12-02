# LIT-E-004 · Yang, Yang, Song, Yang 2025（BIF-UAMP）· 深度精读与落地规划

> **文献**：J. Yang, M. Yang, Y. Song, N. Yang,
> "UAMP-Based Hierarchical Sparse Channel Estimation for Massive MIMO with Antenna-Delay Correlation",
> *IEEE Communications Letters*（**submitted / preprint 版**，5 页）。
> 河南工业大学（Song 组）· 澳大利亚国立大学（Nan Yang）
>
> **本地原文（2026-12-01 真实入库）**：`SHARED_LITERATURE/01_论文原文/LIT-E-004_yang2025_bif_uamp.pdf`
> SHA-256 `929cdd1f5c7e72b2b894ed521434fb6f4c76d56367a05f93bf555af3f087eb69`，999 942 字节，5 页
> 来源：`<USER>\Desktop\B-GM\CL_UAMP_Based_Hierarchical_Sparse_Channel_Estimation_for_Massive_MIMO__with_Antenna_Delay_Correlation.pdf`（真实拷贝）
>
> **⚠ 版本**：页眉为 `SUBMITTED TO IEEE COMMUNICATION LETTERS` ⇒ **引用必须注明是 submitted 预印本**；
> 该文自己的参考文献 [13] 把 Song CL 版写成 "Oct. 2023"（实为 **June 2023**）⇒ 文献自身的引用也有小错。
>
> **渲染核对图**：`07_抽取文本_辅助/渲染图_LIT-E-004/p0001…p0005.png`（+ `p0002_eq5_crop.png` 像素级裁剪）
> **既有笔记**：`02_逐篇精读笔记/04_yang2025_bif_uamp.md`（288 行）—— **本轮发现并更正 2 处公式抄录错误**（见 §0.2）。

---

## 0. 本轮的三条硬结论

### 0.1 ★ 原文自身有一处内部矛盾（不是我们的抄录错）

**式 (5)**（p.2，已用 `p0002_eq5_crop.png` 像素级裁剪核对）：

\[
p(\mathbf H|\mathbf S,\mathbf V)=\prod_d\prod_m\Big[\delta(s_{d,m})\delta(h_{d,m})+\delta(1-s_{d,m})\,\mathcal{CN}(h_{d,m};0,v_{d,m}^{-1})\Big]
\]

而**紧接其下的正文**写：

> "where \(s_{d,m}\in\{0,1\}\) represents the Markov state, indicating whether \(h_{d,m}\) is **valued (i.e., \(s_{d,m}=1\))** or non-valued (i.e., \(s_{d,m}=0\))"

⇒ **公式说 s=1 ⇒ h 恒为 0（非值）；正文说 s=1 ⇒ valued。两者相反。**
且式 (28)(29)(30)(37) 与式 (5) **自洽**（π← 始终乘在"有值"那一支上）⇒ **以公式为准：s=0 才是"有值"。**

**对本项目的直接影响**：我们的约定是 **t_d=1 = 激活**（E 侧 `00_dd_research_idea.md:151-155`），与 Yang 的 s 约定**完全相反** ⇒ 任何按 Yang 移植的实现必须**显式做一次状态翻转映射**，否则符号相反却看起来"能跑"。

### 0.2 ★ 既有笔记的两处公式抄录错误（已按渲染页更正）

| 位置 | 笔记原写 | 原文（p.4 渲染核对） | 性质 |
|---|---|---|---|
| 式 (31) | `B = π←/(π←+(1−π←))` | `B_{h_{d,m},s_{d,m}} = π←_{d,m}·temp_{d,m} / (π←_{d,m}·temp_{d,m} + (1−π←_{d,m}))` | **漏了 `temp_{d,m}` 因子**（`temp` 由式 (9) 定义） |
| 式 (33) | `μ̂ = q̂·θ/v_{d,m}` | `μ̂_{d,m} = ĥ_{d,m}·θ_{d,m} / v_{q_{d,m}}` | **分子/分母都错**：分子应是 UAMP 输出的似然均值 `ĥ`，分母是**似然方差** `v_{q_{d,m}}`（不是先验方差 `v_{d,m}`） |

两处已在 `02_逐篇精读笔记/04_yang2025_bif_uamp.md` 就地更正并加核对横幅。

### 0.3 ★★ 一条**跨项目**的重要更正：精度/方差口径**两项目本来就不同**

此前（见 LIT-E-002 X-22、LIT-E-003 X-22）把"本项目 = 方差口径"写成了全项目口径。本轮核实：

| | 先验口径 | 出处 | 后果 |
|---|---|---|---|
| **E 侧** | **方差**：`v_s, v_l` 直接是方差，Gamma 直接作用于方差 | `01_constraints/00_dd_research_idea.md:117-118`、`:140`、`:212`（硬约束） | 后验为 **GIG**、**无闭式**，走辅助目标 + MAP 正根（`11_baseline…md` §7、`uamp_bgm_bp_mf.m:751-754` 的 `map_variance`） |
| **D 侧** | **精度**：`p(X\|Γ)=∏∏ CN(x_nj;0,γ_nj^{-1})` | `项目迁移/_archive_old_programs/root/mrf_rowwise_hierarchical_paper_local.m:10`（Tang WCNC'25 式 (9)–(13)） | **闭式更新在 D 侧是可行的**（与 Song/Yang 同族），不适用 E 侧的 GIG 限制 |

⇒ **X-22 必须按项目分列**：论文里若同时写两个项目的对照，必须声明"同一文献口径在两项目下后果不同"。这是本轮最可执行的一条。

---

## 1. 论文做了什么

**三层贝叶斯推断框架 BIF-UAMP**（Bayesian inference framework based on UAMP），作用在 **massive MIMO 的天线–时延域**：

| 层 | 内容 | 关键式 |
|---|---|---|
| 第一层 | **UAMP 线性层**：先对测量矩阵做 **SVD 酉变换** \(\Phi=U\Lambda V\) ⇒ \(R=U^H Y\)、\(A=U^H\Phi=\Lambda V\)，解决病态；再跑标准 AMP（含 Onsager 项） | 式 (1)(2)，Algorithm 1 行 4–13 |
| 第二层 | **稀疏结构层**：**一阶马尔可夫链**，沿**天线索引 m** 刻画每条时延 tap 内的相邻元素成簇 | 式 (6)、(10)–(21) |
| 第三层 | **数值特征层**：**BG 模型**（单高斯），`v_{d,m}^{-1}` 控稀疏度；Gamma-on-precision | 式 (5)(7)、(28)–(40) |

证据等级与结论：**NMSE 逼近 CRB**，复杂度 `O(T·M·D·(K+1))`（矩阵乘为主，**无矩阵求逆**，仅一次 SVD）。

**与前一篇 LIT-E-003 的关系（谱系）**：本文的 HMP 消息规则明确引用 **Song 等的 TWC 前作 [11]（arXiv:2212.13407）式 (5)–(8)**；MC 转移与 Beta 超参更新（式 25–27）**与 Song CL 版的式 (9)(11)(32) 同构**。⇒ **Song CL 2023（B-TSGM）与 Yang 2025（BIF-UAMP）是同一作者组的两篇姊妹篇**（Y. Song 均为作者），差别在：域（ADD vs 天线–时延）、MC 链方向（角域 bin vs 天线）、高斯分量数（两状态 vs 单高斯）、有无列开关（有 t_l vs 无）、线性层（LMMSE/STCS vs UAMP）。

---

## 2. 逐节深读（式号照抄 submitted 版）

### 2.1 系统模型（式 1，p.1–2）

- 上行：BS **ULA M 天线**，K 个单天线用户；OFDM，N 个子载波，其中 K(K<N) 个用于导频。
- `Y = ΦH + N`，`Φ ≜ XF`：`X = diag(x) ∈ C^{K×K}`（导频符号），`F ∈ C^{K×D}` 为 DFT 矩阵，`f_{k,d} = e^{-j(2π/N)ρ_k(d-1)}`，**D = 独立复 CIR 个数 = ⌊τ_max/T_s⌋**。
- **`H = [h_1,…,h_M] ∈ C^{D×M}`**：行 = **时延 tap** d，列 = **天线** m。
- 噪声 `n_m ~ CN(0, σ^{-1} I_K)` ⇒ **精度参数化**。
- 关键：`h_m` 的非零元个数 ≤ D ⇒ 天线–时延域稀疏。

### 2.2 第一层：SVD 酉变换 + UAMP（式 2–4；Algorithm 1 行 4–13）

- `Φ = UΛV` ⇒ `R = U^H Y`（式 2），`A ≜ U^H Φ = ΛV`，`N̄ ≜ U^H N`。
- **动机（原文）**：酉变换解决 `Φ` 病态导致的收敛退化与精度损失。
- `Z ≜ AH`（K×M），`z_m = Ah_m`；`p(R|H) = Π_m p(r_m|z_m)p(z_m|h_m)`（式 3）；`p(z_m|h_m) = Π_k δ(z_{k,m} − Σ_d a_{k,d}h_{d,m})`（式 4）。
- Algorithm 1 Part I（行 5–13）标准 UAMP：`v_{p_m}=v_{h_m}λ`；`p̂_m = Ah_m − v_{p_m}g_m`；`v_{z_m}=v_{p_m}/(1+σv_{p_m})`；`ẑ_m=(σv_{p_m}r_m+p̂_m)/(1+σv_{p_m})`；`τ_{g_m}=1/(v_{p_m}(σ²+1))`；`g_m=τ_{g_m}(r_m−p̂_m)`；`1/v_{q_m}=(1/D)λ^Hτ_{g_m}`；`q̂_m=ĥ_m+v_{q_m}(A^Hg_m)`。

### 2.3 第二层：一阶 MC + 转移概率的 Beta 超参（式 6、10–27）

- **式 (6)** `p(S) = Π_d [ p(s_{d,1}) Π_{m=2}^M p(s_{d,m}|s_{d,m−1}) ]` —— **每个时延 tap d 一条链，链沿天线 m**。
- 初值 `p(s_{d,1}) = (p_d^{10})^{s_{d,1}}(1−p_d^{10})^{1−s_{d,1}}`；
  `p(s_{d,m}|s_{d,m−1}) = (1−p_d^{10})^{1−s_{d,m}}(p_d^{10})^{s_{d,m}}`（s_{d,m−1}=0）或 `(p_d^{01})^{1−s_{d,m}}(1−p_d^{01})^{s_{d,m}}`（s_{d,m−1}=1），
  其中 `p_d^{01} ≜ Pr(s_{d,m}=0|s_{d,m−1}=1)`、`p_d^{10} ≜ Pr(s_{d,m}=1|s_{d,m−1}=0)`。
  ⇒ **与 Song CL 版式 (9)(10) 结构完全同构**（仅链方向/索引不同）。
- 转移概率先验：`p(p_d^{01})=Be(p_d^{01};c_d,ζ_d)`、`p(p_d^{10})=Be(p_d^{10};e_d,f_d)`。
- **Beta 超参更新（式 25–27，本轮补录）**：
  `ê_d = B_{s_{d,1}} + e_d + Σ_{m=2}^M B^{10}_{d,m}/ρ_{d,m}`；
  `f̂_d = 1 − B_{s_{d,1}} + f_d + Σ_{m=2}^M B^{00}_{d,m}/ρ_{d,m}`；
  `ĉ_d = c_d + Σ_{m=2}^M B^{01}_{d,m}/ρ_{d,m}`；`ζ̂_d = ζ_d + Σ_{m=2}^M B^{11}_{d,m}/ρ_{d,m}`，
  其中 `ρ_{d,m} = B^{00}_{d,m}+B^{01}_{d,m}+B^{10}_{d,m}+B^{11}_{d,m}`（式 21）。
  ⇒ **与 Song CL 版式 (32) 的"软计数"同构**（我们 `γ_d` 的 Beta 软计数即此形式）。

### 2.4 第三层：BG 数值特征 + 精度口径闭式（式 5、7、28–40）

- **式 (5)** BG（见 §0.1 的状态语义问题）；**式 (7)** `p(v_{d,m}) = Ga(v_{d,m}; ε_{d,m}, η_{d,m})` —— **v 是精度**（方差 = `v^{-1}`）。
- **式 (28)(29)**：`n^{BP}_{s→f_H}(s) = π←δ(1−s)+(1−π←)δ(s)`，`π← = ζ↑ζ↓/(ζ↑ζ↓+(1−ζ↑)(1−ζ↓))`。
- **式 (30)** 合并信念 `b(h_{d,m},s_{d,m}) = (1−B)δ(s)δ(h) + B·δ(1−s)CN(h; μ̂, θ̂)`；**式 (31)** `B = π←·temp/(π←·temp+(1−π←))`；**式 (32)** `θ̂ = (v_{d,m}^{-1} + ê/η̂)^{-1}`（**精度相加**）。
- **式 (33)** `μ̂_{d,m} = ĥ_{d,m}θ_{d,m}/v_{q_{d,m}}`。
- **式 (34)**（本轮补录）`m^{MF}_{f_H→v}(v_{d,m}) ∝ Ga(v_{d,m}; B_{h,s}+1, B_{h,s}(|μ̂|²+θ̂))` ⇒ **精度口径的闭式更新来源**。
- **式 (35)(36)** `ê_{d,m}=ε_{d,m}+B_{h,s}`；`η̂_{d,m}=η_{d,m}+B_{h,s}(|μ̂_{d,m}|²+θ_{d,m})`。
- **式 (37)** `m^{BP}_{f_H→h}(h) = (1−π←)δ(h) + π←(e^{φ(ê)/ê̂})CN(h;0,ê̂/η̂)`。
- **式 (38)** `b(h_{d,m}) = (1−B_{h_{d,m}})δ(h) + B_{h_{d,m}}CN(h; μ̂_{d,m}, θ_{d,m})`。
- **式 (39)(40)** `ĥ_{d,m} = B_{h_{d,m}}μ̂_{d,m}`；**`v_{h_{d,m}} = B_{h_{d,m}}(|μ̂|²+θ̂) − |ĥ_{d,m}|²`**（后验方差，不是二阶矩本身——常见实现错误点）。

### 2.5 复杂度与仿真（p.4–5）

- **复杂度**：`O(T·M·D·(K+1))`，T 为迭代数；"dominated by matrix-vector products"；与 HB-VBI、SBL、PC-SBL 同阶。
- **仿真**：3GPP TR 38.901 SCM + **birth–death 过程**；M=256 天线，fc=6 GHz，N=256 子载波，K=24 导频；MC=100。
- **基准**：**SBL、PC-SBL [7]、HB-VBI [9]**，外加 **CRB**。
- **Fig. 2(a)** SNR=15 dB 收敛：SBL/PC-SBL 收敛更快但 NMSE 高；BIF-UAMP 收敛速度与 HB-VBI 相当而 NMSE 最低。
- **Fig. 2(b)** NMSE vs SNR（0→30 dB）：BIF-UAMP 全程最低，**逼近 CRB**。
- **Fig. 2(c)** NMSE vs K（16→64，SNR=15 dB）：K 增大三者都改善，**BIF-UAMP 始终最优**。
- **结论**：三层框架优于现有方案，"approaches the theoretical Cramér–Rao bound"。

---

## 3. 与本项目的逐项对照

| 论文（Yang 2025，天线–时延域） | 本项目 | 判定 |
|---|---|---|
| 观测 `Y ∈ C^{K×M}`（K 导频 × M 天线） | 观测 `Y ∈ C^{K×N}`（K 导频 × N 多普勒） | **同一代数形状**（K 导频 × 列数） |
| 未知 `H ∈ C^{D×M}`（行=时延 tap，列=天线） | 未知 `H ∈ C^{M×N}`（行=时延行，列=多普勒列） | **同一代数形状**；"列"物理含义不同（天线 vs 多普勒） |
| MC 链沿**天线轴 m** | E 侧**无天线维**、**无簇概念**；`19_uamp_bgm_bp_mf_formal_record.md:456` 明确"原文的天线列索引映射为本项目 Doppler 列 n，**不迁移其 Markov 先验**" | **不可直接移植**（且 E 侧 `11_baseline…md:463-464` 明令禁止引入 Markov） |
| 一阶 MC（二阶耦合缺失） | 本项目用 **Ising 二阶耦合**（`ALGORITHM_BASELINE.md:588`：E_ν 多普勒轴 + E_τ 时延轴） | **结构不同**：本项目不是一阶链 |
| BG **单高斯**（值/非值），精度口径 | 行级 `t_d` + **两高斯**（v_s 小 / v_l 大）+ 全局 `ρ`；**E 侧方差口径**、**D 侧精度口径** | 本项目先验**更强**（多一层行级开关 + 多一个分量） |
| 无行/列开关 | 行级 `t_d`（每个时延行一个 Bernoulli） | 本项目**多一个层级** |
| 合并信念 `(1−B)δ(h)+B·CN(h;μ̂,θ̂)` | E 侧已实现"行级三分量版"（`uamp_bgm_experiment_report.md:341`） | **已对位** |
| SVD 酉变换 `Φ=UΛV ⇒ R=U^H Y, A=ΛV` | E 侧已实现 `svd(A,'econ')`、`Phi0=Lam*W'`、`R=U'*Y`（`uamp_bgm_bp_mf.m:254-256`）；D 侧 `A` 是**压缩 DFT 抽样**、**不做 SVD** | E 侧已迁移；D 侧存在"物化 vs 不物化"冲突（E 侧 P0-3 同源） |
| 复杂度 `O(T·M·D·(K+1))` | E 侧完整矩阵线性层每轮 `O(N·K²M)`；迭代预算 `Imax=120` | 口径不同，不能直接比数字 |
| 基准 SBL / **PC-SBL** / **HB-VBI** / CRB | **D 侧六臂里正好有 PC-SBL 与 HB-VBI 两臂**（`EXP-20261120-NTN-SIX-ARM/card.md:70-79`） | ★ **可对位**：论文的对照基线就是我们的对照臂 |

---

### 3.5 ★★ D 侧已有承接：**本篇是 D 侧生产 UAMP 模块的算法出处**

这不是"远亲文献"，而是**已经在生产代码里写着出处**：

| 事实 | 出处 |
|---|---|
| 生产 UAMP 似然模块的算法出处**直接写着本篇题名** | `01_algorithms/bgmrf_package/current_program_r2/common/uamp_likelihood_paper_local.m:19-21`「% is the UAMP paper (Algorithm 1 Part I, "UAMP-Based Hierarchical Sparse Channel Estimation for Massive MIMO with Antenna Delay Correlation")」；同句副本 `modified_mrf/tud_uamp_linear.m:19-20`、`fun6_anisotropic_bgmrf_uamp_v1.m:798-799` |
| SVD 酉变换已实现 | `uamp_bgmrf_eq13_bg_ctrl567_local.m:143-146`：`[U,Lambda_,~]=svd(Phi); R=U'*Y; A=U'*Phi; lambda=real(diag(Lambda_*Lambda_'))`；`:141-142` 注释 `Phi = U*Lambda*V^H; A = U^H*Phi = Lambda*V^H` |
| UAMP 迭代骨架已实现 | `uamp_likelihood_paper_local.m:96-121`：`vp=v h*lambda`；`p_hat=A*h_hat-vp.*g`；`vz=vp./(1+sigma*vp)`；`z_hat=(sigma*vp.*R+p_hat)./(1+sigma*vp)`；`g=tau_g.*(R-p_hat)`；`vq_inv=(1/Q)*real(lambda'*tau_g)`；`q_hat=h_hat+vq*(A'*g)` |

**★ 两处与论文不一致、需核对（不是笔误判定，是待核项）**：

1. **τ_g 公式不同**。论文（Algorithm 1 行 9）：`τ_{g_m} = 1/(v_{p_m}(σ²+1))`；D 侧 `uamp_likelihood_paper_local.m:113`：`tau_g = 1./(vp + sigma_inv)`。在 D 侧记号（`sigma = 1/tau_w`，即 `sigma_inv = tau_w`）下两者**不等价**。⇒ 登记为待核（X-34），**不得据此断言 D 侧实现有误**（D 侧可能另有 σ 的定义）。
2. **SVD 记号**：论文 `Φ=UΛV ⇒ A=U^HΦ=ΛV`；D 侧代码 `A=U'*Phi`，在 `Φ=UΛV^H` 记号下得 `A=ΛV^H`。⇒ **这是记号差异而非错误**（V 与 V^H 取法不同），但**全项目未统一**：E 侧已统一（`08_dd_uamp_bgm_full_derivation.md:639-641`「本文的 `W` 即其 `V^H`」），**D 侧尚未登记** ⇒ X-33。

### 3.6 ★ D 侧的其余承接面

| 项 | 事实 | 出处 |
|---|---|---|
| **耦合阶数** | D 侧是 **二阶 Ising**（`p(s) ∝ exp[−ηΣ_i s_i + Σ_{e∈E_ν}κ_ν s_i s_j + Σ_{e∈E_τ}κ_τ s_i s_j]`），邻接图只有多普勒轴与时延轴两条边 | `ALGORITHM_BASELINE.md:588`；`nt6_grid.m:13-14`；`mcl_step.m:191` |
| **可学习量** | M 步每轮只更新 **3 个标量**（η、β_ν、β_τ）+ v；`learn_field/learn_coupling/learn_noise` **全为 false**，`learn_v=true` | `v3_mrf_mstep.m:91`；`fa_config.m:161-162`；`fa_config.m:136-141`（盒约束 η∈[−3,3]、β∈[0,0.6]） |
| **簇结构** | 生产信道**有簇**（EVA 9 条路径 × 每簇 8 条子径，簇内共享中心多普勒 k0 与簇功率），但 MRF 的 Bernoulli 是**逐元素**（Q=16）、**无簇级开关** | `case_builder_v1.m:47-61`；`ALGORITHM_BASELINE.md:599` |
| **★ Yang 的两个基准 = 我们的两个臂（成本侧证据）** | 实测单案例成本：BG **0.0564 s**、E-SBL 0.330 s、GMD-GAMP-SBL 0.779 s、**PC-SBL 3.168 s**、**HB-VBI 3.680 s**、BG+MRF 23.028 s（≈ BG 的 **408 倍**） | `ALGORITHM_BASELINE.md:528-531`（该轮 `results/cost_by_snr.csv`） |
| **复杂度评估状态** | `ALGORITHM_BASELINE.md:131-133`「### complexity **未评估**（本登记不提供复杂度估计；未评估即写未评估，不得编造）」 | 同上 |
| **无 NNSPL 实现**；异族对照只有 OMP/COSAMP/AMP/DSAMP/TURBOCS | `stcs_baselines.m:10-15`、`:38-52` |

## 4. 启发 / 冲突 / 融合

### 4.1 启发（H）

| ID | 内容 | 用处 |
|---|---|---|
| **H-15** | **SVD 酉变换把病态测量矩阵变成良态线性层**（`Φ=UΛV ⇒ R=U^H Y, A=ΛV`） | E 侧已实现；**D 侧未实现** ⇒ 可作为 D 侧"观测算子不物化"议题的候选解（E 侧 P0-3 同源） |
| **H-16** | **三层框架范式**：线性测量层 / 稀疏结构层 / 数值特征层，逐层迭代交换外信息 | 与 E 侧"UAMP 模块 / 行级 BP / MF 超参"**一一对应** ⇒ 论文方法章的三层叙事可直接引用 |
| **H-17** | **式 (40) 的后验方差写法** `v = B(|μ̂|²+θ̂) − |ĥ|²` | 常见实现错误点（写成二阶矩）⇒ 可作为我们实现自检项 |
| **H-18** | **转移概率的 Beta 超参软计数**（式 25–27） | 与我们 `γ_d` 的 Beta 软计数同构 ⇒ 我们的写法有文献先例 |
| **H-19** | **"逼近 CRB"作为评估范式**：把 CRB 与各对照臂放在同一张表 | E 侧 §13 八项指标里**没有 CRB 行** ⇒ 建议补（与 LIT-E-002 的 X-08 合并） |
| **H-20** | **少导频工况下结构化先验优势最大**（Fig. 2(c)：K=16→64） | 与 LIT-E-003 的 X-18（少观测时平均法更强）**方向一致** ⇒ 我们的对照必须覆盖少观测工况 |
| **H-21** | **birth–death 过程生成簇可见性变化的 CIR** | E 侧 NTN-TDL 时延支撑是固定的 ⇒ 该机制对我们**不适用**，但可作为"我们的场景更简单"的一句说明 |

### 4.2 冲突（C）

| ID | 冲突内容 | 处置 |
|---|---|---|
| **C-18** | **MC 链方向**：论文沿天线轴，本项目无天线维 | 不可移植；E 侧已明文不迁移（`19_…:456`），D 侧 arm E 是自觉改编（链映到多普勒） |
| **C-19** | **耦合阶数**：论文一阶 MC，本项目二阶 Ising | 不可直接比较；若要对照需另立模型变体（E 侧 §7） |
| **C-20** | **方差/精度口径**：论文精度；E 侧方差（硬约束）；**D 侧精度** | **按项目分列**（§0.3）——此前把它写成全项目口径是错的，本轮更正 |
| **C-21** | **状态语义**：论文 s=0 为"有值"（公式），正文说 s=1（矛盾）；我们 t_d=1 为激活 | 任何移植必须显式做翻转映射（N-18） |
| **C-22** | **SVD 与"算子不物化"冲突** | E 侧 P0-3 **未裁决**（`OPEN_ISSUES.md:46-53`）；本篇给出第二个候选解（酉变换），但只在小算子可行时成立（E 侧本轮以"物化 K×M 小算子，K ≤ 184"绕过） |

### 4.3 融合（F）

| ID | 内容 |
|---|---|
| **F-08** | **先验层级谱系闭合**：Schniter 2011（MP+BG 雏形）→ Chen&Yuan 2018 / Kuai 2019（STCS 列开关）→ Song TWC 2024（HMP 规则完整版）→ **Song CL 2023（B-TSGM：列开关 + 两状态 + MC）** 与 **Yang 2025（BIF-UAMP：UAMP + 单高斯 + 沿天线 MC）** 两篇姊妹篇 → **本项目（UAMP + 行级 t_d + 两高斯 + BP–MF，显式标签与 MC 均被边缘化）** ⇒ 本项目是这一族**最靠后、也最简化**的一支 |
| **F-09** | **"少观测"是结构化先验的优势区间**（Song Fig.3c 与 Yang Fig.2c 双向印证）⇒ 我们必须设"少观测"对照工况 |
| **F-10** | **精度口径⇒闭式、方差口径⇒GIG** 这一条现在有**三篇**同族文献背书（Song 35/36、Yang 34/35/36）⇒ 论文里把"我们为何选方差口径"讲成**主动的方法选择 + 其代价**，而不是缺陷 |

---

## 5. 落地规划（X-25 … X-32）

| 落点ID | 结论（可写进论文） | 来源 | D 侧落点 | E 侧落点 | 证据等级 | 可否进论文 |
|---|---|---|---|---|---|---|
| **X-25** | **本项目与两篇姊妹篇的关系**：B-TSGM（Song CL 2023）与 BIF-UAMP（Yang 2025）分别提供了"两状态+列开关"与"UAMP+单高斯+天线 MC"，本项目取其**消息组织方式**并**边缘化掉显式标签与 MC** | LIT-E-003 + LIT-E-004 | 论文相关工作章（三篇并列写） | `08_dd_uamp_bgm_full_derivation.md:26-28` 已写同一口径 ⇒ 论文直接沿用 | 文献声称 + 本项目事实 | 是 |
| **X-26** | **精度/方差口径按项目分列**：E 侧方差口径 ⇒ GIG/辅助 MAP；**D 侧精度口径 ⇒ 闭式可用**（Tang WCNC'25 式 (9)–(13) 的 `γ_nj^{-1}`） | 本篇式 (7)(34)(35)(36) vs 两项目先验定义 | `项目迁移/_archive_old_programs/root/mrf_rowwise_hierarchical_paper_local.m:10`（精度） | `01_constraints/00_dd_research_idea.md:117-118`、`:140`、`:212`（方差，硬约束） | 文献声称 + 本项目事实 | 是（**必须分列**） |
| **X-27** | **Yang 的两个基准就是我们的两个对照臂**（PC-SBL、HB-VBI）⇒ 论文可写"本文的 PC-SBL 与 HB-VBI 臂即 BIF-UAMP 所用的对照基线"，实现口径一致 ⇒ 我们的对照结果可直接与该文比较 | 本篇 §V 基准段 + D 侧 `EXP-20261120-NTN-SIX-ARM/card.md:70-79` | 同左（论文对照表脚注） | 若 E 侧要复现需自建 PC-SBL/HB-VBI（当前**无实现**） | 文献声称 + 本项目实测 | 是 |
| **X-28** | **SVD 酉变换可作为"观测算子不物化"议题的候选解**，但仅在小算子下成立 | 本篇 §III-A + E 侧 P0-3 | D 侧**已实现 SVD**（`01_algorithms/bgmrf_package/current_program_r2/algorithms/bgmrf/uamp_bgmrf_eq13_bg_ctrl567_local.m:143-146`）⇒ 候选解已是既成事实，只需裁决"是否统一形式" | `08_decisions/OPEN_ISSUES.md:46-53` **P0-3 未裁决** ⇒ 本篇为裁决提供第二方案 | 文献声称 + 本项目事实 | 是（供裁决） |
| **X-29** | **后验方差写法自检项**：`v = B(|μ̂|²+θ̂) − |ĥ|²`（不是二阶矩本身） | 本篇式 (39)(40) | 实现自检 | `uamp_bgm_bp_mf.m` 的 `v_h` 输出自检 | 文献声称 | 是（实现项） |
| **X-30** | **转移概率/活动率的 Beta 软计数形式**有文献先例（式 25–27、式 32） | 本篇式 (25)–(27) + LIT-E-003 式 (32) | — | `19_uamp_bgm_bp_mf_formal_record.md:617-620`（S5）已同构 | 文献声称 + 本项目事实 | 是 |
| **X-31** | **评估范式补 CRB 行**（本篇把 CRB 与各臂并表，"逼近 CRB"是卖点） | 本篇 §V | `ALGORITHM_BASELINE.md` 评估指标补 CRB/BCRLB 行（与 LIT-E-002 X-08 合并） | `11_baseline…md` §13 八项指标补 CRB 行 | 文献声称 | 是 |
| **X-32** | **移植状态约定前必须做显式翻转**：论文公式里 s=0 才是"有值"（正文说反），我们 t_d=1 是激活 | 本篇 §0.1 | — | 任何按论文实现的臂的约定映射 | 文献声称（原文有矛盾，以公式为准） | 是（实现项） |
| **X-33** | **SVD 记号未全项目统一**：论文 `Φ=UΛV ⇒ A=ΛV`；E 侧统一为 `W ≡ V^H`（`08_dd_uamp_bgm_full_derivation.md:639-641`）；**D 侧代码用 `A=U'*Phi`（得 ΛV^H）但未登记该约定** | 本篇 §III-A + 两项目代码 | D 侧在 `uamp_likelihood_paper_local.m` 头部或 `ALGORITHM_BASELINE.md` **登记记号约定**（与 `uamp_bgmrf_eq13_bg_ctrl567_local.m:141-142` 注释一致即可） | 已有（`:639-641`），建议回引到 `19_…:458` 已有的"不得再对原稿右因子重复取共轭" | 文献声称 + 本项目事实 | 是（登记项） |
| **X-34** | **D 侧 τ_g 与论文不一致，需核对**：论文 `τ_g=1/(v_p(σ²+1))`（Algorithm 1 行 9）；D 侧 `tau_g=1./(vp+sigma_inv)`（`uamp_likelihood_paper_local.m:113`，`:96` `sigma=1/tau_w`）⇒ 两者不等价 | 本篇 Algorithm 1 行 9 vs D 侧 `:96`、`:113` | D 侧核对：是另有 σ 定义还是笔误？**核对前不得声称 D 侧实现与论文一致** | — | 待核 | 是（核对项） |

### 不得声称（随文献增长）

| ID | 内容 | 来源 |
|---|---|---|
| **N-18** | 不得按 Yang 正文"s=1 = valued"实现；**以式 (5)(28)(29)(30)(37) 为准（s=0 为有值）**；与我们的 `t_d=1=激活` 相反 | §0.1 |
| **N-19** | 不得声称本文是已发表的 IEEE CL 论文（本地为 **submitted 预印本**，页眉可证） | §0 版本 |
| **N-20** | 不得把本文的天线–时延域结论直接当作 DD 域结论（链沿天线轴，本项目无天线维） | §3 |
| **N-21** | 不得把本文的 NMSE/CRB 数字当作我们方案的对照数值（域、阵列规模、导频数全不同；只能引用**方法与范式**） | §2.5 |
| **N-22** | 不得照抄既有笔记 `04_yang2025_bif_uamp.md` 的式 (31)（漏 `temp`）与式 (33)（分子/分母错）——两处已更正 | §0.2 |
| **N-23** | 不得把"精度口径 ⇒ 闭式"写成全项目事实（**仅 D 侧**成立，E 侧是方差口径） | §0.3 |
| **N-24** | 不得给 D 侧写解析复杂度：`ALGORITHM_BASELINE.md:131-133` 明写"**未评估**（未评估即写未评估，不得编造）"⇒ D 侧只能引用**实测成本**（`:528-531`） | §3.6 |

---

## 6. 待用户裁决（三项）

1. **X-26 的口径分列要不要写进论文的方法章**——建议写（两项目对照若同文出现，分列是必须的）。
2. **E 侧 `uamp_bgm_bp_mf.m:766-772` 的 ρ 更新与 `19_uamp_bgm_bp_mf_formal_record.md:946` 的推导冲突**（推导说"一般不能化为 Beta"，代码却实现 Beta 型更新）——这属 E 侧实现缺陷，已随消息转给 E 侧会话处置。
3. **E 侧 `02_research/README.md:39` 的状态行未刷新**（仍写"UAMP、BP–MF、参数学习…均未实现"，而 `DECISIONS.md` D-021 已实现）——请 E 侧自行刷新。
4. **X-34 的 τ_g 核对**：D 侧 `tau_g` 与本篇 Algorithm 1 行 9 不等价 ⇒ 由 D 侧自己核对（核对前论文里不得写"实现与论文一致"）。

---

## 7. BibTeX 与引用措辞

```bibtex
@article{yang2025bifuamp,
  author  = {Jing Yang and Menghan Yang and Yi Song and Nan Yang},
  title   = {{UAMP}-Based Hierarchical Sparse Channel Estimation for Massive
             {MIMO} with Antenna-Delay Correlation},
  journal = {IEEE Communications Letters},
  year    = {2025},
  note    = {submitted/preprint 版本（页眉 SUBMITTED TO IEEE COMMUNICATION LETTERS）；
             project 内 PDF: 01_论文原文/LIT-E-004_yang2025_bif_uamp.pdf}
}
```

**正文措辞**

- 中文：*"Yang 等人提出三层贝叶斯推断框架 BIF-UAMP：先用基于奇异值分解的酉变换把病态测量矩阵转为良态线性层并以 UAMP 求解，再以沿天线维度的一阶马尔可夫链刻画天线–时延域的簇稀疏，最后用 Bernoulli-Gaussian 模型刻画数值特征；其 NMSE 随导频数增加逼近 CRB，复杂度为 \(O(TMD(K+1))\) [Yang et al., IEEE CL, submitted 版本]。"*
- 中文（定位）：*"本项目沿用该框架的消息组织方式与三层分解，但把其显式马尔可夫链与显式混合标签边缘化，改为行级二值支撑 + 数值责任权重。"*
- 英文：*"Yang et al. proposed BIF-UAMP, a three-layer Bayesian inference framework that preconditions the ill-conditioned measurement matrix by a unitary SVD transformation and solves the linear layer with UAMP, models the antenna–delay cluster sparsity by a first-order Markov chain, and captures the numerical characteristics with a Bernoulli-Gaussian prior, approaching the CRB at a complexity of \(O(TMD(K+1))\) [4]."*
