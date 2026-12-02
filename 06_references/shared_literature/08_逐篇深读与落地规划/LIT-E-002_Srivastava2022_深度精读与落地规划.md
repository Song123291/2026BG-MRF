# LIT-E-002 · Srivastava et al. 2022（IEEE TCOM）· 深度精读与落地规划

> **文献**：S. Srivastava, R. K. Singh, A. K. Jagannatham, L. Hanzo,
> "Bayesian Learning Aided Simultaneous Row and Group Sparse Channel Estimation in
> Orthogonal Time Frequency Space Modulated MIMO Systems",
> *IEEE Transactions on Communications*, vol. 70, no. 1, pp. 635–648, Jan. 2022.
> **DOI**：**10.1109/TCOMM.2021.3123354**（Crossref API 核对，2026-12-01）
>
> **本地原文**：`SHARED_LITERATURE/01_论文原文/LIT-E-002_srivastava2022_otfs_rg_bl.pdf`
> SHA-256 `b68e1425b1bf5e127fd2f86b68dcfe3ef012e2d08ba94d57e66ceae97e36eff1`，753278 字节，15 页
> 来源：`<USER>\Desktop\B-GM\final_paper.pdf`（真实拷贝，非链接）
>
> **抽取文本（仅作检索入口）**：`07_抽取文本_辅助/srivastava_otfs_layout.txt`（pdftotext -layout）
> `07_抽取文本_辅助/srivastava_otfs.txt`（pdftotext 默认）
> **渲染核对图**：`07_抽取文本_辅助/渲染图_LIT-E-002/`（p0003/p0006/p0008/p0009/p0010/p0011/p0013 + Table I 裁剪图）
>
> **深读方式**：原文优先 —— 公式与数值一律回**渲染页**核对，不用抽取文本的符号与行序（抽取文本把希腊字母全部吞掉，且表格错位，见 §4 与 N-07）。
>
> **证据等级约定**：**文献声称** = 原文写法；**本项目实测** = 本项目已测得；**待验证** = 需要新实验；**待裁** = 需要用户裁决。

---

## 0. 版本核对（先做，因为它影响所有页码/式号引用）

| 项 | 内容 |
|---|---|
| 本地 PDF 的性质 | **IIT Kanpur 技术报告版**（原文 §V 末自述："Due to lack of space, the detailed derivations of the computational complexities of our various schemes have been relegated to our technical report [33]"），参考文献 [33] 即该报告，URL `http://www.iitk.ac.in/mwn/documents/MWNLab_TR_BL_MIMO_OTFS.pdf` |
| 发表版 | IEEE TCOM 70(1):635–648, Jan. 2022，DOI 10.1109/TCOMM.2021.3123354 |
| 伴生论文（表 I 的 [26]） | Srivastava et al., "Bayesian Learning Aided Sparse Channel Estimation for OTFS", IEEE TVT 70(8):8343–8348, Aug. 2021, DOI **10.1109/TVT.2021.3096432** |
| 对我们的影响 | ① 引用页码/式号时**必须注明版本**（技术报告版 vs TCOM 版页码不一定一致）；② 复杂度推导在技术报告里，TCOM 版可能已删 ⇒ 写复杂度时按"原文 §IV-B 给出的阶"引，不引推导细节 |

> ⚠ 本篇是本轮第二篇。深读前我已核到 LIT-E-001 的两条落地项有偏差（见 §7 末尾的"对 LIT-E-001 的更正"）。

---

## 1. 一句话概括与定位

**在 TF 域发导频、在 DD 域估 CSI，从而完全不需要 DD 域保护区**；利用 OTFS MIMO 的 DD 域 CSI **同时行稀疏 + 组稀疏**结构（路径的时延/多普勒移位对所有 TA/RA 组合相同，只有增益不同），提出 **RG-OMP**（贪心）与 **RG-BL**（贝叶斯学习 + EM，Algorithm 2）；并用**多普勒网格过采样**处理分数多普勒、用**任意 Tx/Rx 脉冲成形**（脉冲矩阵进入字典）。

对本项目而言，这篇的价值不在"又一个算法"，而在三处：
1. **超参计数论证**（§2.2）——可直接用来论证"结构先验为什么必要"；
2. **有色噪声的后验写法**（§2.4）——与 E 侧已裁决的白性结论互证/互补；
3. **过采样并非银弹的一手证据**（§2.6）——与我们"分数多普勒泄漏烘焙进 H"的主线口径直接相关。

---

## 2. 逐节深读

### 2.1 系统模型与两个网格（式 1、18、24）

- 帧长 `T_f = N·T`，带宽 `B = M·Δf`，`T·Δf = 1`；TF 网格 `Λ_TF = {(mΔf, nT)}`；DD 网格 `Λ_DD = {(lΔτ, kΔν)}`，`Δτ = 1/B`、`Δν = 1/T_f`（原文 §II / p.3）。
- **物理信道（式 18）**：
  \[
  h_{r,t}(\tau,\nu)=\sum_{i=1}^{L_p} h_{i,r,t}\,\delta(\tau-\tau_i)\delta(\nu-\nu_i)
  \]
  关键：**τ_i、ν_i 对所有 TA/RA 组合相同**，只有增益 `h_{i,r,t}` 不同。**这是行稀疏 + 组稀疏的唯一物理来源**，全文的"RG"两字都挂在这句话上。
- **稀疏网格（式 24）**：
  \[
  h_{r,t}(\tau,\nu)=\sum_{i=0}^{M_\tau}\sum_{j=0}^{G_\nu} h^{j}_{i,r,t}\,\delta(\tau-\tau_i)\delta(\nu-\nu_j)
  \]
  - **时延轴**：只取整数时延格点，`τ_i = i/(MΔf)`，`G_τ = M_τ`（原文明确 "since one does not have to consider fractional-delays"）。
  - **多普勒轴**：过采样。原文（p.6 渲染核对）：
    `the j-th Doppler-grid point, 0 ≤ j ≤ G_ν, corresponds to a Doppler-shift of ν_j = (j·N_ν)/(G_ν·N·T) Hz`；
    `the integer-Doppler tap corresponding to ν_j is round(j·N_ν/G_ν)`；
    `the fractional-Doppler is given by (j·N_ν/G_ν) − round(j·N_ν/G_ν)`。
    ⇒ 即 **G_ν 个格点铺满 N_ν 个多普勒 bin，过采样比 = G_ν/N_ν**。表 II：N_ν=8、G_ν=8（整数情形，比=1）；图 7 用 G_ν=16/32/40（比 = 2/4/5）。

### 2.2 稀疏结构：同时行稀疏 + 组稀疏（式 33/34/35，Fig. 3）

把 DD 网格点排成 `H̃ ∈ C^{G N_t × N_r}`（`G = [(M_τ+1)(G_ν+1)]` 为总格点数；行 = (格点, TA) 组合，列 = RA）：

| 稀疏性 | 定义（原文 §III / p.7–8 渲染核对） | 物理来源 |
|---|---|---|
| **组稀疏** | 固定格点 i 与 RA r，跨全部 N_t 个 TA 的那"组"元素 `{[(t−1)G]+i}_{t=1}^{N_t}` **要么全零、要么全非零** | 式 (24)：τ_i、ν_i 不随 TA 变 ⇒ 路径存在与否对所有 TA 一致 |
| **行稀疏** | 固定格点 i 与 TA t，`H̃` 的该行跨全部 N_r 个 RA **要么全零、要么全非零** | 同上：不随 RA 变 |

**★ 超参计数论证（本文最该被我们借走的一条）**（p.8 原文）：

> "for estimating the [G N_t × N_r]-element matrix H̃, the proposed RG-BL technique employs **only G hyperparameters**, which is rendered possible via exploiting its special RG-sparse structure."

配套地，先验（式 36/37）把**同一个** `γ_i` 共享给该格点的所有 (r,t)：

\[
f(h_{r,t};\boldsymbol\Gamma)=\prod_{i=0}^{G-1}\frac{1}{\pi\gamma_i}\exp\!\Big(-\frac{|h_{r,t}(i)|^2}{\gamma_i}\Big) \tag{36}
\]
\[
f(\widetilde H;\boldsymbol\Gamma)=\prod_{r=1}^{N_r}\prod_{t=1}^{N_t}\prod_{i=0}^{G-1}\frac{1}{\pi\gamma_i}\exp\!\Big(-\frac{|h_{r,t}(i)|^2}{\gamma_i}\Big) \tag{37}
\]
`R_h = (I_{N_t} ⊗ Γ)`，**γ_i 是方差**（不是精度）——式 (36) 的 `1/(πγ_i)` 与 `exp(−|h|²/γ_i)` 决定了它是方差口径。

> **对本项目的直接意义**：我们的行级先验用 **M+3 个超参**（M 个行活动率 + 行内两分量方差 + 外场耦合）去估 **M×N** 的未知矩阵 —— 与论文明写出来的"G 个超参估 G·N_t×N_r"是**同一族论证**。这可以直接写进论文方法章，作为"结构先验 ⇒ 超参少 ⇒ 欠定下更稳"的定量依据。**但注意口径差别**：我们的超参是**时延行级**，论文的 γ_i 是**单个 (时延,多普勒) 格点级**（见 §7-C08 / N-05）。

### 2.3 观测模型与字典（式 25–32）

- 导频放在 **TF 网格**上：`X_{TF,P,t} ∈ C^{M×N_p}`（N_p = 沿时间轴的导频符号数）；时域导频 `S_{P,t} = P_tx F_M^H X_{TF,P,t}`。
- 接收端去 CP 后 `r_{P,r} = Σ_t H̄_{r,t} s_{P,t} + w_{P,r}`（式 25），其中 `H̄_{r,t} = Σ_i Σ_j h^j_{i,r,t} (Π̄)^i Δ̄_{i,j}`（式 26），`Π̄` 是 `MN_p × MN_p` 置换矩阵，`Δ̄_{i,j}` 是对角相位阵（式 27 附近）。
- 解调 `Y_{TF,P,r} = F_M P_rx R_{P,r}`（式 27），最终（式 31/32）：
  \[
  \widetilde Y_{TF,P}=\widetilde\Omega\,\widetilde h_r+v_r,\qquad
  \widetilde\Omega\in\mathbb C^{MN_p\times[(M_\tau+1)(G_\nu+1)]N_t}
  \]
  字典列（式 29）：
  \[
  \omega^j_{i,t}=(I_{N_p}\otimes F_M P_{rx})(\bar\Pi)^i\bar\Delta_{i,j}(I_{N_p}\otimes P_{tx}F_M^H)\,x_{TF,P,t}
  \]
- **★ 脉冲成形矩阵 `P_rx`、`P_tx` 进入字典**（原文明确）。也就是说：**脉冲/多普勒模糊函数进的是字典，不是未知信道 h**。这是本项目必须显式声明的建模口径差异（§7-C10）。
- **噪声协方差（式 28 下方）**：
  \[
  R_v=\sigma^2\big[I_{N_p}\otimes (F_M P_{rx}P_{rx}^H F_M^H)\big]
  \]
  ⇒ **除非 P_rx 是酉的（Dirac 脉冲），观测噪声在 TF 域是有色的**，论文没有做白化假设，而是把 `R_v` 原样带进后验（见 §2.4）。

### 2.4 RG-OMP（Algorithm 1）与 RG-BL（式 36–41、Theorem 1、Algorithm 2、附录 A）

**Algorithm 1（RG-OMP）关键三步**（p.8 渲染核对）：
1. `Ψ = Ω̃ R_{i−1}`（用残差投影字典），`φ = diag(ΨΨ^H)`；
2. **`j = argmax_{k} Σ_{t=1}^{N_t} φ[(t−1)G + k]`** —— 按"组"（同一格点在所有 TA 上的列）**累加相干能量**再选；这是 RG 的核心动作，与普通 OMP"每次选一列"不同；
3. 把选中的组展开成 `N_t` 列一起最小二乘，`R_i = Ỹ − Ω̃^T Ĥ^i`。

原文对 RG-OMP 的自评：继承了 OMP 的"误差传播 + 对停止阈值与字典敏感"缺点（p.8 右栏）。

**RG-BL：后验与 EM**：
\[
\mathcal M=\widetilde\Sigma\,\widetilde\Omega^H R_v^{-1}\widetilde Y_{TF,P},\qquad
\widetilde\Sigma=\big[\widetilde\Omega^H R_v^{-1}\widetilde\Omega+(I_{N_t}\otimes\Gamma^{-1})\big]^{-1} \tag{38}
\]
- 注意 **`R_v^{-1}` 显式出现在后验均值与协方差里** ⇒ 论文对有色噪声是"照算"的。
- 超参更新（Theorem 1，式 40）：
\[
\widehat\gamma^{(j)}_i=\frac{1}{N_rN_t}\sum_{r=1}^{N_r}\sum_{t=1}^{N_t}\big|\mathcal M^{(j)}[(t-1)N_t+i,\;r-1]\big|^2
+\frac{1}{N_t}\sum_{t=1}^{N_t}\widetilde\Sigma^{(j)}[(t-1)N_t+i,\;(t-1)N_t+i]
\]
  ⇒ **"后验均方 + 后验方差"两项相加，再对 (r,t) 取平均**；每格点独立更新。
- 附录 A（式 44）：`E[|h_{r,t}(i)|²] = M^{(j)}[(t−1)N_t+i, r−1] + S̃^{(j)}[(t−1)N_t+i, (t−1)N_t+i]` —— 与上式互证。
- Algorithm 2 的停止条件是 `‖Γ̂^{(j)} − Γ̂^{(j−1)}‖²_F ≥ ε` 且 `j < N_max`（超参的收敛，不是残差）；初始化 `γ̂^{(0)}_i = 1`、`Γ̂^{(0)} = I_G`。
- 论文明确指出：证据函数对 Γ **非凹**，故用 EM 逐轮最大化，保证收敛到局部最优。

> **★ 与本项目 M-step 的对照（重要）**：我们项目的行级超参更新是 `κ = mean(C_post)`（见记忆 `bgmrf-em-mstep.md`），**不是**论文这种"均方 + 方差"两项式；而且我们更新的是**行级**耦合超参 κ，论文更新的是**每格点方差** γ_i。两者不是同一个量，**不可混写**。

### 2.5 复杂度（原文 §IV-B，p.9 渲染核对）

| 方法 | 阶 | 来源 |
|---|---|---|
| RG-BL | **O(G³ N_t³)**（源于对 `[G N_t × G N_t]` 矩阵求逆） | 原文 |
| RG-OMP | 最坏 **O(M³ N_p³)**（每轮一次中间最小二乘） | 原文 |
| EP（嵌入式导频） | **O(N M_τ N_t)**（无矩阵乘/逆） | 原文 |

⇒ G = (M_τ+1)(G_ν+1) 随**多普勒过采样线性增长**，所以分数多普勒场景下论文方案的超参数、矩阵规模、复杂度同步膨胀。

### 2.6 仿真结果（Table II–VI、Fig. 4–8）

**系统参数（Table II / IV，渲染核对）**

| | System-I（Table II） | System-II（Table IV） |
|---|---|---|
| 载频 | 4 GHz | 28 GHz |
| 子载波间隔 | 15 kHz | 78.125 kHz |
| M / N | 32 / 32 | 128 / 128 |
| 导频数 N_p（时间轴） | 8 | 16 |
| CP 采样数 L | 16 | 32 |
| 主反射体 L_p | 5 | 5 |
| 最大时延扩展 M_τ / 最大多普勒扩展 N_ν | 16 / 8 | 32 / 16 |
| 多普勒网格 G_ν | 8 | 16 |
| 脉冲成形 | Rectangular | Rectangular |

**DD 剖面（Table III / V）**：System-I 时延 2.08…10.41 μs、多普勒 0/470/940/1410/1880 Hz、速度 0…507.6 km/h；System-II 时延 0.3…3.1 μs、多普勒 0/610/1220/2440/3660 Hz、速度 0…141 km/h。

**比较基线**：MMSE、MFOCUSS、EP（Raviteja 2019 [16]）、OMP（[34]）、FOCUSS（[35]）、BL（[31]）、以及提出的 RG-OMP / RG-BL。
**度量**：`NMSE = ‖H̃_DD − H_DD‖²_F / ‖H_DD‖²_F`；SNR = `10log10(1/σ²)`；BL 停止参数 `ε=10⁻⁶`、`N_max=50`；**公平性处理**：EP 方案的每个脉冲功率设为本文方案 `M·N_p` 个导频符号的总功率。

**可引用的定性结论（原文 §V）**：
1. SISO（Fig. 4）与 MIMO（Fig. 5）下 **RG-BL 优于 RG-OMP**，而 RG-BL/RG-OMP **优于** EP、MFOCUSS、MMSE、OMP、BL；论文归因于 RG-OMP/RG-BL 同时利用了行稀疏与组稀疏，而常规 BL/OMP 只用稀疏性。
2. `N_t > N_r` 的欠定场景（Fig. 5(b)，Nt=4）下 OMP/FOCUSS 明显退化而 **RG-BL 仍然最好**；论文归因于 RG-BL 只需 G 个超参、从 `MN_p × N_r` 个导频输出里估 `G N_t × N_r` 元素。
3. **开销对比（Table VI，本轮逐格渲染核对，见 §4）**：EP 的开销随 TA 数迅速变不可行（System-I 在 Nt=3、4 直接标 NA）；论文原话："the NMSE of the RG-BL technique with ρ = 0.2 is lower than that of the RG-OMP with ρ = 0.33" ⇒ **同等精度下 RG-BL 的开销显著更低**（这是可以直接引用的"公平开销"论据）。
4. **分数多普勒（Fig. 7）**：整数多普勒（G_ν=16）明显优于分数多普勒曲线（G_ν=32、40）；**把多普勒网格过采样到 4×/5× 也没有把分数多普勒的性能拉回整数多普勒水平**（读图估计差距约 5–7 dB，**属读图，不是论文给出的数值**）。
5. **脉冲成形（Fig. 8）**：矩形与 DPS 成形下 RG-BL 仍然最好，但两者之间的 NMSE 差距比矩形脉冲内部各算法之间的差距大得多。

### 2.7 结论章原文要点（§VI）

> "a novel simultaneous row- and group-sparse channel estimation model considering fractional Dopplers and arbitrary Tx-Rx pulse shapes for MIMO OTFS systems, wherein the **TF-domain pilots are transmitted to estimate the DD-domain CSI** … **completely eliminating the need for placing multiple DD-domain guards** between the pilot and data symbols corresponding to each TA within the same OTFS frame … flexible training duration … low-complexity linear detectors requiring **no prior knowledge of the number of dominant reflectors**."

---

## 3. 关键公式抄录（写论文时可直接取用，编号照抄技术报告版）

| 式号 | 内容 | 用途 |
|---|---|---|
| (18) | `h_{r,t}(τ,ν)=Σ_i h_{i,r,t} δ(τ−τ_i)δ(ν−ν_i)`，**τ_i,ν_i 与 TA/RA 无关** | 行/组稀疏的物理来源 |
| (24) | `h_{r,t}(τ,ν)=Σ_{i=0}^{M_τ}Σ_{j=0}^{G_ν} h^j_{i,r,t} δ(τ−τ_i)δ(ν−ν_j)` | 稀疏网格；时延整数、多普勒过采样 |
| (26) | `H̄_{r,t}=Σ_i Σ_j h^j_{i,r,t}(Π̄)^i Δ̄_{i,j}` | DD-CSI 的 TF 可观测算子形式 |
| (28) | `Y_{TF,P,r}=Σ_t Ω_t h_{r,t}+v_r` | 观测模型（字典形式） |
| (29) | `ω^j_{i,t}=(I_{N_p}⊗F_M P_rx)(Π̄)^i Δ̄_{i,j}(I_{N_p}⊗P_tx F_M^H)x_{TF,P,t}` | 字典列；**脉冲矩阵进字典** |
| (28 后) | `R_v=σ²[I_{N_p}⊗(F_M P_rx P_rx^H F_M^H)]` | **有色噪声协方差** |
| (36)(37) | `f(h;Γ)=Π_i (1/(πγ_i))exp(−|h(i)|²/γ_i)`；MIMO 版为 r,t,i 三重乘 | 先验；**γ_i 是方差**；组共享 |
| (38) | `M=Σ̃ Ω̃^H R_v^{-1} Ỹ`，`Σ̃=[Ω̃^H R_v^{-1}Ω̃+(I_{N_t}⊗Γ^{-1})]^{-1}` | MMSE 后验；**显式含 R_v** |
| (40) | `γ̂_i^{(j)}=(1/(N_rN_t))Σ_rΣ_t|M^{(j)}|² + (1/N_t)Σ_t Σ̃^{(j)}` | EM 的 M 步（均方+方差两项） |
| (41) | `Ĥ_{DD,r,t}=(F_N⊗P_rx)[Σ_i Σ_j ĥ^j_{i,r,t}(Π̄)^i Δ̄_{i,j}](F_N^H⊗P_tx)` | DD-CSI 重建 |
| (44) | `E[|h_{r,t}(i)|²]=M^{(j)}+Σ̃^{(j)}` | 附录 A，M 步依据 |

---

## 4. 表格核对结果（渲染页逐格核对；抽取文本有错位）

**Table I（文献综述自评表，p.3 裁剪图核对）** —— 列序 `[22][20][15][16][21][23][26][27] | Proposed`：

| 行 | ✓ 的列 |
|---|---|
| MIMO | [20]、[16]、Proposed |
| DD-domain sparsity | [15]、[21]、[23]、[26]、[27]、Proposed |
| Simultaneous row-group Sparsity | **仅 Proposed** |
| Practical pulse shape | [15]、[16]、[21]、[26]、Proposed |
| Linear detector | [26]、Proposed |
| Flexible pilot overhead | [23]、[27]、Proposed |
| Fractional Dopplers | [27]、Proposed |
| Delay-Doppler-angular channel | **仅 Proposed** |
| **Requirement of DD-guards** | [22] **R**、[20] **R**、[15] **R**、[16] **R**、[21] NR、[23] NR、[26] NR、[27] NR、**Proposed NR** |

引用价值：**"DD 域护区"从 [22]/[20]/[15]/[16]（EP 路线必需）到本文（NR）的转折点** —— 这条可以作为我们论文里"护区代价"讨论的外部锚点。⚠ 但这是**作者自评表**，有自利性 ⇒ 见 N-06。

**Table VI（导频开销 (ρ, ρ_EP)，p.13 渲染核对）**：

| N_t | 1 | 2 | 3 | 4 |
|---|---|---|---|---|
| **System-I** | (0.2, 0.54) | (0.2, 0.83) | (0.2, NA) | (0.2, NA) |
| **System-II** | (0.11, 0.13) | (0.11, 0.197) | (0.11, 0.26) | (0.11, 0.33) |

（ρ = 本文方案导频符号占帧比，ρ_EP = EP 方案；NA = 不适用）
自洽性核对：System-I `ρ = N_p/(N+N_p) = 8/40 = 0.2` ✓；System-II `16/144 ≈ 0.11` ✓。

> 🪤 **抽取陷阱 N-07（已实测）**：pdftotext -layout 把 Table VI 拆成三行 —— "(0.2, NA) (0.2, NA)" 被塞进 System-II 行、"(0.11,0.26) (0.11,0.33)" 掉到第三行。**照抄抽取文本会把 NA 归到错误的天线数上。**

---

## 5. 启发点 / 冲突点 / 可融合点

### 5.1 启发（H）

| ID | 内容 | 对我们的用处 |
|---|---|---|
| **H-01** | 超参计数论证：估 `[G N_t × N_r]` 只需 **G** 个超参 | 论证"结构先验 ⇒ 超参少 ⇒ 欠定下更稳"；我们的对应量是 **M+3 个超参估 M×N** |
| **H-02** | `R_v = σ²[I⊗F_M P_rx P_rx^H F_M^H]` 显式进入后验（式 38） | **不做白化也能算**的数学路径；与 E 侧已裁决的"D-022 Dirac 白 / rect L=32 有色 1.617"互补 |
| **H-03** | Algorithm 1 第 4 步"按组累加相干能量选组" | 一个**不含贝叶斯框架**的组级对照臂，实现成本低 |
| **H-04** | 过采样比 = `G_ν/N_ν`，且 Fig. 7 显示 4×/5× 过采样**仍不能**把分数多普勒拉回整数水平 | **过采样不是银弹**的一手证据 ⇒ 支持我们"泄漏烘焙进 H"（口径 A）路线；也说明"过采样 + 更强估计器"仍有空间 |
| **H-05** | 复杂度阶已给出（RG-BL O(G³N_t³)、EP O(N M_τ N_t)） | 我们 BP–MF/UAMP 链的复杂度优势可直接对比 |
| **H-06** | 结论章：线性检测器"不需要知道主反射体个数" | 与我们"不预设路径数"的卖点同向，可作相关工作的引述 |
| **H-07** | §IV-A 给了 DD-角度联合模型 `H(τ,ν)=Σ H_i δ(...)`，`H_i=α_i a_r(θ_i) a_t(φ_i)^T` | 与 D 侧 LIT-D-001（Walter 2020 几何多普勒）/ 联合时延–角度轮接得上 |

### 5.2 冲突（C）

| ID | 冲突内容 | 处置 |
|---|---|---|
| **C-07** | **稀疏粒度不同**：论文的 γ_i 是**单个 (时延,多普勒) 格点**级且跨 (r,t) 共享；我们的 `t_d` 是**时延行**级，行内的多普勒分布交给两高斯混合 | ⚠ 不是同一命题，**不得声称同族**（N-05）。但超参计数论证同族（H-01） |
| **C-08** | **护区路线方向相反**：论文主张 TF 域发导频 ⇒ 完全免 DD 护区；本项目（D/E 两侧）都是 **DD 域嵌入式导频 + DD 域保护区** | 不可直接搬用；应作为"护区 vs 观测算子复杂度"的**权衡讨论**写进论文（X-14） |
| **C-09** | **噪声方差学习口径**：Ouchikh 2022 附录 A.8 要求 σ² 逐轮自适应；**本篇不学 σ²**（σ² 固定在 `R_v` 里，只学 γ_i） | ⇒ "噪声方差要不要学"**不是文献共识** ⇒ 对 X-04（Ouchikh 的 σ² 自适应）的定位要改成"一派主张"，不能写成通行做法 |
| **C-10** | **脉冲成形建模三方不一致**：论文把 `P_rx/P_tx` 放进**字典**并显式建模 `R_v`；E 侧把脉冲放在**观测算子**（`otfs_operator.m` 支持 dirac/rect/gauss）但 `ep_matrix_model.m:169` 硬编码 dirac；D 侧的 `A` 是压缩 DFT 抽样矩阵，**根本没有脉冲项** | 论文写作前必须显式声明本项目的口径，并说明与本篇的差别 |
| **C-11** | **过采样 vs 泄漏烘焙**：论文站在过采样侧；我们主线（E 侧口径 A / D 侧 og_split）站在"泄漏烘焙/真值分裂"侧 | 本篇实测（4×/5× 过采样仍落后）**对我们有利**，但必须写成"该文实测"而非"文献共识" |
| **C-12** | **护区几何**：Ouchikh 2022 说时延侧单边、多普勒侧对称；本篇完全不谈护区（它免护区） | 护区几何结论仍只挂 Ouchikh 一篇 ⇒ 相关工作里须写"据 [Ouchikh] 的几何分析" |

### 5.3 可融合（F）

| ID | 内容 |
|---|---|
| **F-01** | **噪声白性三方证据链**：Ouchikh（白噪声 + 已知相移补偿）＋ Srivastava（**有色但照算**，显式 R_v）＋ 本项目实测（E 侧 D-022：Dirac 白 0.984/0.987/0.988，rect L=32 有色 1.617）⇒ 结论升级为：**"白性是波形与接收窗决定的；不满足白性时，正确做法是把 R_v 放进后验，而不是硬白化。"** 这是可直接写进论文观测层的一节 |
| **F-02** | **先验层级谱系**（并入总台账）：元素级两分量混合（Ouchikh 式 20）→ **格点级共享方差 + 行/组稀疏（Srivastava 式 36/37）** → 行级门控 + 精度口径（Song Eq.32/35）→ UAMP 分层超参（Yang）→ 本项目行级 t_d + 方差口径 Gamma ⇒ 本项目位于谱系末端，**且是"行级"而非"格点级"** |
| **F-03** | **导频设计四要素**：序列正交性（Ouchikh μ_avg）＋ 布局几何（Raviteja 2019 护区）＋ **护区/开销记账（Srivastava Table VI 的 ρ vs ρ_EP）** ＋ 能量记账（Wang 2026） |
| **F-04** | **off-grid 证据链**：本篇提供了**第三类 off-grid 处理**（格点过采样）及其**代价**（复杂度随 G 线性膨胀、5× 过采样仍未追平整数多普勒）⇒ off-grid 章节不再只有 Ding sinc 与 Raviteja Dirichlet 核两例 |

---

## 6. 落地规划（X-09 … X-16）

| 落点ID | 结论（可写进论文） | 来源 | D 侧落点 | E 侧落点 | 证据等级 | 可否进论文 |
|---|---|---|---|---|---|---|
| **X-09** | 结构先验的超参计数论证：估 `[G N_t × N_r]` 只需 G 个超参（本文）；我们估 M×N 只需 M+3 个 | Srivastava 2022, §III p.8 + 式 (36)(37) | `00_research/ALGORITHM_BASELINE.md` 方法章素材 + 论文方法章 | `02_research/algorithms/11_baseline_a_uamp_bgm_bp_mf.md` §7/§13 | 文献声称 + 本项目事实（超参个数可直接数） | 是 |
| **X-10** | 有色噪声的正确处理是**把 R_v 放进后验**（式 38），不是强行白化 | Srivastava 2022 式 (28 后) + 式 (38) | **不适用**：D 侧 `tau` 冻结为标量、A 为压缩 DFT 矩阵（`nt6_matrix.m:4-8`），无 R_v 结构 | `src/+ntn/+est/ep_matrix_model.m:169` 硬编码 `dirac`；若开非 Dirac 脉冲，后验改 `R_v` 形式 | 文献声称 + 本项目实测（互证 D-022） | 是 |
| **X-11** | RG-OMP 的"组选择"规则（按组内相干能量之和选组）是一个**低成本的组级对照臂**，不需要贝叶斯框架 | Srivastava 2022, Algorithm 1 第 3–5 步 | `04_experiments/active/STCS2D_REPRO_V2_20261112/src/stcs_baselines.m`（已有 OMP/CoSaMP）可扩"组选"版；⚠ 加臂 ⇒ `card.md:82` 状态退回 PLANNED | §13 基线清单补"RG-OMP（组选）"一档 | 待验证 | 是（对照表） |
| **X-12** | 多普勒过采样比 = G_ν/N_ν；**4×/5× 过采样仍未把分数多普勒性能拉回整数水平**（读图估计约 5–7 dB 差距，**非论文数值**）；字典规模与复杂度随 G 线性增长 | Srivastava 2022 §III（ν_j 定义）+ §IV-B 复杂度 + Fig. 7 | `00_research/runs/EXP-20261122-NTN-OFFGRID/` 的"地板"叙事（`CHANGELOG.md:1649`）可与本条合并写进 off-grid 章节 | `03_literature/04_项目启发与映射/20_actionable_for_project.md` **P2-2**（过采样轴）＋ `01_constraints/00_dd_research_idea.md` §2.1 口径 (a) 的论证 | 文献声称（读图部分为读图估计） | 是（须标注读图） |
| **X-13** | 导频开销记账有第四套口径：论文的 `(ρ, ρ_EP)`，其中 ρ_EP **含保护区**；与本项目三套口径必须统一并互相注明 | Srivastava 2022 Table VI + 原文"RG-BL ρ=0.2 优于 RG-OMP ρ=0.33" | `07_documents/嵌入式导频代码与公式_20261116.md` + `项目迁移/docs/论文精读_信道模型参数与算法借鉴_20261112.md:104`（口径 ρ=(N_p+2N_g)(M_p+2M_g)/(MN)） | `src/+ntn/+obs/guard_region_plan.m:153`（pilot+guard）vs `ep_pilot_mask.m:98`（仅 pilot）vs `tools/ep_ah_interface_check.m:321`（(2L+1)/M） | 文献声称 + 本项目事实 | 是 |
| **X-14** | **TF 域发导频 + DD 域估计 ⇒ 免 DD 护区**，但需要一条把 DD 路径直接算成 TF 观测字典列的链（式 26/29） | Srivastava 2022 §III | ⚠ **D 侧完全没有这条链**（`A` 是压缩 DFT 抽样，`nt6_matrix.m:14-16` 自述"research approximation, NOT an NR air interface"）⇒ 只能登记为"项目没有的内容" | ⚠ E 侧也没有（`ep_matrix_model.m:173-176` 的 `A` 只含导频剖面） | 文献声称 | 是（**仅作相关工作与未来工作**） |
| **X-15** | DD-角度联合信道模型（均匀线阵导向矢量） | Srivastava 2022 §IV-A | 与 `LIT-D-001`（Walter 2020 几何多普勒）/ 联合时延–角度轮接得上 | 可作 E 侧观察设计章的角度扩展引用 | 文献声称 | 是 |
| **X-16** | 复杂度对照：RG-BL O(G³N_t³)、EP O(N M_τ N_t)；本项目 BP–MF/UAMP 链不需 `[G N_t × G N_t]` 求逆 ⇒ 复杂度更低 | Srivastava 2022 §IV-B | 论文复杂度章 | 同左 | 文献声称 | 是 |

### 不得声称（随文献增长）

| ID | 内容 | 来源 |
|---|---|---|
| **N-05** | 不得声称本项目的行级 `t_d` 与 Srivastava 的 RG 稀疏是同一命题（粒度：时延行 vs DD 格点） | 本文 §III + `02_逐篇精读笔记/02_srivastava…md` §3 |
| **N-06** | 不得把 Table I 当作"文献间比较的权威结论"；引用须写"该文作者自评" | Table I 为作者自制综述表 |
| **N-07** | 不得照抄 Table VI 的行序（抽取把 NA 归错行） | §4 本轮实测 |
| **N-08** | 不得把 Fig. 4–8 的读图数字当作论文给出的精确数值 | 论文只给曲线，无数值表 |
| **N-09** | 不得说本文处理了分数**时延**（它只处理分数多普勒，时延强制整数格） | §III "does not have to consider fractional-delays" |
| **N-10** | 不得把"免护区"结论搬成本项目设计结论（本项目是 DD 域嵌入式导频） | C-08 |
| **N-11** | 引用页码/式号须注明是**技术报告版**；复杂度推导在该版（TCOM 版可能已删） | §0 |

---

## 7. 与 LIT-E-001 的融合与更正

### 7.1 融合（已写进总台账 §3）

| 主题 | 本篇带来的增量 |
|---|---|
| 先验层级谱系 | 新增一环：**格点级共享方差 + 行/组稀疏（Srivastava）**；并明确本项目位于"行级"而非"格点级"末端 |
| 噪声白性 | 由"Ouchikh 白噪声 vs Srivastava 有色"冲突 ⇒ 升级为 F-01 的**三方证据链**（含本项目实测） |
| 导频设计 | 新增第四要素：**护区/开销记账（Srivastava Table VI）** |
| off-grid 证据链 | 新增第三类处理（格点过采样）及其代价 ⇒ off-grid 章节不再只有两例 |

### 7.2 ★ 对 LIT-E-001 的更正（本轮实测发现，必须同步）

| 项 | LIT-E-001 原写 | 实测结论 | 处置 |
|---|---|---|---|
| **X-05 的 E 侧落点** | "E-05：走 §7 独立模型变体 + `baseline_sparse_elementwise.m`" | **该文件不存在**（全库检索：只有 `src/+ntn/+est/baseline.m`，模式只有 `'oracle_ls'/'ridge'/'zero'`）。命中的 2 处全是规划文本本身 ⇒ **是"计划中"而非"已有"** | ✅ 已改写为：`11_baseline_a_uamp_bgm_bp_mf.md:485` 的"不使用行级 `t_d` 的独立两高斯混合先验"条目 ＋ 已跑过的消融 `V5_no_row_gate`（`06_results/reports/uamp_bgm_experiment_report.md:390`，实现 `tools/run_uamp_bgm_experiment.m:83-85`）＋ **新建** `baseline_sparse_elementwise.m` 才是真正的元素级臂 |
| **X-04 的定位** | "噪声方差逐轮自适应对变分型估计器至关重要" | 本篇**不学 σ²** ⇒ "学 σ²"不是共识 | ✅ 改写为"一派主张（Ouchikh），另一派固定 σ²（Srivastava / D 侧冻结口径）" |
| **X-08 的对照臂清单** | 补 RI2S + G-D 4/3 | 补 **RG-OMP（组选）** 一档 | ✅ 已并入 X-11 |
| **D 侧行级先验的描述** | （LIT-E-001 未细述） | D 侧行级先验是 **Tang WCNC'25 式 (9)–(13) 分层行先验**（`项目迁移/_archive_old_programs/root/mrf_rowwise_hierarchical_paper_local.m:7-17`），γ_nj 是**精度**、Γ 是**行分组**两状态 Gamma 超参；**D 侧没有 `Bernoulli(γ_d)` 行级先验** | ✅ 写入 X-05/X-09 的口径说明 |

---

## 8. 待用户裁决（三项）

1. **X-11（RG-OMP 组选对照臂）**：是否立为新实验轮次？D 侧加臂会使 `EXP-20261120-NTN-SIX-ARM` 状态退回 `PLANNED`（`card.md:82`），需用户决定。
2. **X-14（TF 域观测链）**：是否立为第三条观测层路线（两项目目前都缺）？建议**只登记不实现**（进"项目没有的内容"清单 + 论文未来工作）。
3. **X-13（开销口径统一）**：以哪一套为准？候选：D 侧论文对照口径 `(N_p+2N_g)(M_p+2M_g)/(MN)`；E 侧网格占用 `(pilot+guard)/(M·N)`；论文的 `ρ=N_p/(N+N_p)` + `ρ_EP`。建议在论文中**三套并列并注明各自适用对象**。

---

## 9. BibTeX 与引用措辞

```bibtex
@article{srivastava2022rgbl,
  title   = {Bayesian Learning Aided Simultaneous Row and Group Sparse Channel
             Estimation in Orthogonal Time Frequency Space Modulated MIMO Systems},
  author  = {Srivastava, Suraj and Singh, Rahul Kumar and Jagannatham, Aditya K.
             and Hanzo, Lajos},
  journal = {IEEE Transactions on Communications},
  volume  = {70}, number = {1}, pages = {635--648}, month = jan, year = {2022},
  doi     = {10.1109/TCOMM.2021.3123354}
}
```

**正文措辞（可直接用）**

- 中文：*"Srivastava 等人基于 OTFS MIMO 的同时行–组稀疏结构，提出 RG-OMP 与 RG-BL 两种估计器；其中 RG-BL 以 G 个格点级方差超参估计 [G N_t × N_r] 的 DD 域 CSI，并在多普勒轴过采样处理分数多普勒 [Srivastava et al., IEEE TCOM 2022, DOI 10.1109/TCOMM.2021.3123354, 式 (36)(37)(40)]。"*
- 中文（护区对比）：*"该工作将导频置于 TF 域而在 DD 域估计 CSI，从而免去嵌入式导频所需的 DD 域保护区，并在相同精度下显著降低导频开销（该文 Table VI）"——须注明"该文口径"。*
- 英文：*"Srivastava et al. exploited the simultaneous row- and group-sparsity of the OTFS MIMO delay–Doppler CSI, where the delay and Doppler shifts of a path are common to all transmit–receive pairs, and estimated the CSI with only \(G\) grid-point-level variance hyperparameters via Bayesian learning [1, Eq. (36)–(40)]."*
