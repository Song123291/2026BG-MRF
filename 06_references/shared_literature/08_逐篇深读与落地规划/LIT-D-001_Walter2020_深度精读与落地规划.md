# LIT-D-001 · Walter et al. 2020（IEEE TVT）· 深度精读与落地规划

> **⚠ 身份精确化（本轮 Crossref + PDF 首页双证）**：库内 `LIT-D-001_walter2020_geometry_doppler.pdf`
> 的实际身份是
> **M. Walter, D. Shutin, M. Schmidhammer, D. W. Matolak, A. Zajic,
> "Geometric Analysis of the Doppler Frequency for General Non-Stationary 3D Mobile-to-Mobile
> Channels Based on Prolate Spheroidal Coordinates",**
> ***IEEE Transactions on Vehicular Technology*, vol. 69, no. 10, pp. 10419–10434, Oct. 2020,
> DOI 10.1109/TVT.2020.3011408**（Crossref 核对，2026-12-01）。
>
> **★ 版本口径（本轮实测）**：库中这份 PDF 是 **DLR eLibrary 的开放获取预印本（28 页，页眉只有页码、无 IEEE 页眉页脚）**
> （SHA-256 `0fb5d34a2313abf2fea4e0bcceb5f6ea86f8da3d57d79d97771f101d739e57b4`，12 470 994 字节）。
> 正式 IEEE 版为 16 页排版 ⇒ **引用时以 TVT 记录为准，但式号/页码必须注明"以本库这份预印本为准"**
> （本篇内的"PDF 页"= 预印本页眉上的印刷页码，两者一致）。
>
> **本轮阅读范围**：首页/摘要/引言逐字 + **式 (1)(2)(3)(4)(5)(6)(8)(9)(26)(45)(47)(48)(49)(50)(51)(57)(59)(60)**
> 与 Fig. 1/2/4/5/6、结论段（§VI）逐页核对（共 28 页，抽取文本 `<TMP>\d001_layout.txt`，
> 渲染图 `<TMP>\d001/d001_p1…p28.png`）。
> ⚠ 本篇 pdftotext **丢全部希腊字母**（`f_d(t,ξ,η,ϑ)` 抽成 `fd (t, , , )`）⇒ **公式一律回渲染页读**。
>
> **证据等级**：**文献声称**（本篇的模型与 pdf）＋ **本项目事实**（我们联合 DD 轮的冻结实现与冻结结果）。
> **本篇是一篇"我们已经在用、但从未逐页读过"的文献** ⇒ 本篇的价值主要在**口径核对与审计**，不是新增算法。

---

## 0. 三条硬结论

### 0.1 ★★★ 本篇给出的是**一般时变、三维、单次散射**的 M2M 模型，(τ,ν) 联合 pdf 有解析式 ⇒ 我们可以拿它**验证**我们的几何 DD 生成器

§VI 结论原文（本轮逐字）：

> "In this paper, we derived a general, time-variant, three-dimensional, single-bounce scattering model
> for mobile-to-mobile channels. It is based on **prolate spheroidal coordinates**, the theory of
> **algebraic curves**, and **differential forms**. … we could determine the functional relationship
> between the spatial variables and the delay and Doppler frequency variables, which is the prerequisite
> to derive the **delay-dependent** and the **joint delay Doppler probability density functions**."

⇒ 本篇的"三根支柱"：**扁长椭球（prolate spheroidal）坐标**（延迟天然是坐标 ξ）→ **代数曲线**（消掉 η→f_d 的多值歧义）→ **微分形式**（用弧长/等效面积做归一化）。

**⇒ 对我们的直接价值**：本篇给出的不是"又一个经验信道"，而是**可用来检验我们几何 DD 生成器的解析基准**，
有三条可算的、可对照的量（下表）：

| 本篇的量 | 我们的对应物 | 冻结轮的对照结果 | 相对差 |
|---|---|---|---|
| **式 (26)** 时延支撑下界 `ξ_sr = max(√((A²+B²+D²)/(A²+B²+C²)), 1)` | `src/jd_config.m:74` 照抄；`src/jd_geometry.m:91` `w_raw(xi <= xi_sr) = 0`（禁区置零） | ξ_sr = **1.727463**；数值 ξ_min = **1.727465**（checks GEO01/GEO02） | 1.1e−6 |
| **式 (26)** ⇒ `L_min = 2·l0·ξ_sr` | `src/jd_geometry.m:210` `G.L_min_theory_m = 2*l0*C.xi_sr` | 解析 172.746259 m vs 数值 **172.746545 m**（README:220） | 1.7e−6 |
| **式 (59)(60)** 多普勒两极点 `lim_{ξ→∞} f_{1,2} = ±‖v_t‖E+v_r‖E‖/c·f_c` | 我们实测占用多普勒格 | 理论 **[−5188.775, +3560.6] Hz** vs 实测格 **k=−22…+15 ⇒ [−5156.25, +3515.625] Hz** | 两端**都被夹住**（内侧 0.63% / 1.25%） |

⇒ ★ **这是本篇在我们项目里最值钱的一条**：我们此前**没有**用文献解析式独立校验过几何 DD 生成器的多普勒支撑；
现在有了，且**通过**（X-129）。

### 0.2 ★★ 三处**口径**必须写清，否则我们与文献的对照会系统性错位

| 口径 | 本篇 | 我们（联合 DD 轮） | 后果 |
|---|---|---|---|
| **多普勒符号** | 式 (3)：`f_d = +(f_c/c)·(…v_tz…v_rz…)` ⇒ **+** | `src/jd_geometry.m:86` `nu = -(C.fc_hz/c)*dLdt` ⇒ **−** | 整体镜像；**ν 轴的任何直接对照都要先镜像**（N-91） |
| **时延是"总散射时延"还是"超出 LOS"** | ξ ≡ **归一化总散射时延**（ξ = τ_sc/τ_LOS，p.3 明写），绝对下界 ξ_sr ⇒ τ_min,abs = ξ_sr·τ_LOS | `src/jd_geometry.m:83` `tau = (L - Lref)/c` ⇒ **超出 LOS 的增量** | 同一场景两个数：**576.219 ns（绝对）vs 242.655 ns（超出）**（N-92） |
| **散射体怎么分布** | 联合分支：散射体在**交线椭圆围成的面积上均匀**（式 (8) `p = 1/𝒴`，WSSUS）；时延依赖分支：在**交线弧长上均匀**（式 (6) `p = 1/L`） | `src/jd_geometry.m:59-66` **极坐标有限射线网格**（r≤30 km，φ 均匀） | 我们是**确定性实现**，不是本篇 pdf 的采样实现 ⇒ **不得把本篇 pdf 当作我们生成器的对照分布**（N-90） |

⇒ ⇒ **但我们的路径损耗权重与本篇同源**：`src/jd_geometry.m:89` `w_raw = 1./(dT2.*dR2)` ⇔ 经典双基地雷达方程
`P ∝ (d_t²d_r²)^{-1}` ⇔ 本篇式 (47) `w(ξ,η) = 1/(ξ²−η²)²`（两者只差常数 l⁴，因 d_t·d_r = (ξ²−η²)l²，p.3 式 (2)）⇒ **X-128**。

### 0.3 ★★ 本篇给出一条对我们**建模章**有用的事实：一般朝向下 (τ,ν) **不可分离**

p.11 原文：

> "Contours of constant w(ξ,η) are known from the radar literature as **Cassini ovals** …
> an important consequence of this is that the Cassini ovals generally **do not coincide with the
> intersection ellipses**, since their **product** of distances rather than the **sum** is constant.
> This implies that scatterers lying on intersection ellipses are in general **weighted differently** …"

以及本篇 p.11 关于因子化：

> "the transformation … permits a **factorization** of the joint delay Doppler pdf into the product of the
> marginals … For a general orientation of the scattering plane such a factorization is only possible
> with simple factors for **ξ → ∞**."

⇒ ⇒ **两条可引的建模事实**：
① **等路径损耗轨迹是 Cassini 卵形，不是等时延椭圆** ⇒ **路径损耗把时延轴与多普勒轴耦合起来**；
② **一般朝向下联合 pdf 不可分离**（只有"散射平面正交于椭球主轴 ⇒ 交线为圆"的特例才可分解）。
⇒ 这为「**为什么 DD 域的非高斯/结构化先验不能靠"时延与多普勒分别建模再拼"**」提供了文献依据（X-128 附条）。

---

## 1. 本篇做了什么（一段话）

用**扁长椭球坐标系（PSC）**描述移动–移动（M2M）信道的三维几何：TX/RX 位于椭球族与双曲面族的**焦点**，
坐标 ξ 直接就是**归一化时延**（ξ = τ/τ_LOS，ξ=1 ⇔ LOS），η 与 ϑ 分别是双曲面与半平面参数（p.3 式 (1)）。
所有散射体被约束在**一个固定平面**（散射平面，`A x + B y + C z = l D`，式 (4)(5)）上——这既是物理动机
（V2V/A2A 场景中散射体常在地面），也让代数分析可行。由此得到：
**时延依赖多普勒 pdf**（固定 ξ ⇒ 散射体在交线椭圆弧长上均匀，式 (6)(7)）与
**联合时延–多普勒 pdf**（散射体在交线椭圆围成的面积上均匀，式 (8)(9)），
并用**代数曲线**消掉 η→f_d 的多值歧义（式 (10)–(12)），用**微分形式**做归一化（式 (45)(48)(51)）。
数值部分给出**时变无人机对无人机**场景（fc = 2.4 GHz、l₀ = 50 m ⇒ TX–RX = 100 m、
A₀=1, B₀=0.8, C₀=0.5, D₀=2、v_t0=[25,−35,20]ᵀ、v_r0=[−30,25,−15]ᵀ km/h、t₀/t₁/t₂ = 0/1/2 s），
联合 pdf 有**四个极点**（式 (31)），并与极限频率式 (60) 吻合。

---

## 2. 与两项目的逐项对照

| 本篇 | D 侧 | E 侧 | 判定 |
|---|---|---|---|
| 式 (26) 时延下界 `ξ > ξ_sr` | 联合 DD 轮已逐项落地（禁区置零 + L_min 解析式 + 冻结门 GEO01/GEO02） | 无对应几何 | ★ **D 侧实现与本篇逐位一致**，可作为「几何实现有文献背书」的引用（X-127） |
| 式 (47) 路径损耗 `1/(ξ²−η²)²` | `jd_geometry.m:89` `w_raw = 1/(d_T²d_R²)` | 无 | ★ **同源**（X-128） |
| 式 (59)(60) 多普勒极点 | 实测占用格被两端夹住 | 无 | ★ **生成器自洽**（X-129） |
| 式 (8) 面积均匀（WSSUS） | 我们是有限射线网格（确定性） | 无 | ★ **不同模型，不得混用**（N-90） |
| Cassini 卵形 / 不可分离 | 我们的 DD 信道同为耦合型 | E 侧行级先验（时延行 × 多普勒列） | ★ 相关工作章"为什么不用可分离建模"的可引依据（X-128） |
| 时变（t₀/t₁/t₂ 三个时刻） | 联合 DD 轮为**帧内冻结**（README:188 记 Δτ/Δτ_cell = 2.37e−5、Δν/Δν_bin = 4.92e−12） | 同 | ★ 本篇的"时变"是**秒级**；我们是**帧内近似冻结** ⇒ 两者时间尺度不同（N-95 附条） |

---

## 3. 启发 / 冲突 / 融合

| ID | 内容 |
|---|---|
| **H-70** | 本篇提供**可算的解析基准**（时延下界、多普勒两极点、路径损耗权重），我们的几何 DD 生成器**首次有了文献侧的独立校验** |
| **H-71** | **Cassini 卵形 + 不可分离性** ⇒ "时延与多普勒分别建模再拼接"在物理上一般不成立 ⇒ 为我们的**行级/二维耦合先验**提供文献侧的合理性（不是首创性证明） |
| **H-72** | 散射平面模型 ⇒ (τ,ν) 支撑是**有界且形状受限**的 ⇒ DD 域先验的稀疏性有物理动机（**注意**：仅对本几何成立） |
| **C-29** | 本篇是**信道模型 + 统计 pdf**，**不含任何估计/检测算法** ⇒ 不得把它当作 OTFS/DD 域方法的出处（N-95） |
| **C-30** | 我们与本篇有**三处口径不同**（符号、时延基准、散射体分布）⇒ 任何"我们复现了 Walter 2020"的说法都不成立（N-90/N-91/N-92） |
| **F-40** | **几何 DD 信道这一族现在有三个可引锚点**：**标准侧**（TR 38.811/38.901 给场景与物理出处）· **文献侧**（本篇给一般时变 3D M2M 散射几何与 (τ,ν) 联合 pdf）· **我们**（确定性实现 + 两端极点验证）⇒ 相关工作章可写成"**标准给场景、文献给几何、我们给可复算的实现**" |

---

## 4. 落地规划（X-126 … X-131）

| 落点ID | 结论（可写进论文） | 来源 | D 侧落点 | E 侧落点 | 证据等级 | 可否进论文 |
|---|---|---|---|---|---|---|
| **X-126** | **★ 身份与版本口径**：LIT-D-001 = Walter et al., "Geometric Analysis of the Doppler Frequency for General Non-Stationary 3D Mobile-to-Mobile Channels Based on Prolate Spheroidal Coordinates", **IEEE TVT 69(10):10419–10434, Oct 2020, DOI 10.1109/TVT.2020.3011408**；本库这份是 **DLR 预印本（28 页）**，正式版 16 页 ⇒ 引用须写 TVT 记录并注明"式号以所查预印本为准" | Crossref + PDF 首页逐字 | `LITERATURE_INDEX.csv` LIT-D-001 行 + `文献总目录_中文导航.md` 行 | 同左（共享库） | 文献声称 | 是（登记项） |
| **X-127** | **★ 时延支撑下界（文献背书我们的实现）**：各向异性散射平面下**散射时延满足 `ξ > ξ_sr`**，其中 `ξ_sr = max(√((A²+B²+D²)/(A²+B²+C²)), 1)`，且 `D²<C²` 时散射平面挡住 LOS ⇒ `ξ_sr=1`（镜面反射分量与 LOS 重合）；我们联合 DD 轮逐项实现（禁区置零、`L_min = 2·l0·ξ_sr`），解析 172.746259 m vs 数值 172.746545 m（相对差 1.7e−6） | 本篇式 (26) + p.6 文字 + `jd_config.m:74`、`jd_geometry.m:91,210`、checks GEO01/GEO02 | 论文**信道模型/物理出处章**：可写"我们的几何 DD 信道的最小时延由文献解析式给出并被逐位验证" | — | 文献声称 + 本项目事实 | 是 |
| **X-128** | **★ 路径损耗权重同源 + 不可分离性**：经典双基地雷达方程给出 `P ∝ (d_t²d_r²)^{-1}`，在 PSC 下即 `w(ξ,η) = 1/(ξ²−η²)²`；其**等值线是 Cassini 卵形**，一般**不与等时延椭圆重合** ⇒ 散射体在同一交线椭圆上被**不同加权** ⇒ 一般朝向下**联合 (τ,ν) pdf 不可分离**（仅"散射平面正交于椭球主轴 ⇒ 交线为圆"的特例可因子化） ⇒ 为"**时延与多普勒不能分别建模再拼接**"提供文献依据 | 本篇 p.11 式 (47) 及其 Cassini 卵形段 + 式 (48)–(51) | 论文**相关工作章**（"DD 域非高斯/结构化先验的物理动机"）+ 我们的 `w_raw = 1/(d_T²d_R²)` 与之一致可写 | E 侧行级先验的相关工作表述可引用同一段 | 文献声称 + 本项目事实 | 是 |
| **X-129** | **★ 多普勒两极点 = 我们生成器的独立校验**：速度在散射平面内的分量决定极限频率 `lim_{ξ→∞} f_{1,2}(t) = ±‖v_t‖E+v_r‖E‖/c·f_c`（与 Jakes 一致）；我们联合 DD 轮（fc=28 GHz、RX 沿局部 x 以 200 km/h）理论极点 **[−5188.775, +3560.6] Hz**，实测占用多普勒格 **k=−22…+15 ⇒ [−5156.25, +3515.625] Hz** ⇒ **两端均被夹住** ⇒ 生成器与文献几何自洽（此前无此校验） | 本篇式 (59)(60) + `jd_config.m:57,63-67` + README:73,178 | 论文**信道模型章**（物理自洽性校验）+ 可加一张"实测占用格 vs 解析极点"图 | — | 文献声称 + **本项目事实（冻结结果）** | 是（**新增可写点**） |
| **X-130** | **★ 我们的几何 DD 实现与本篇 pdf 的关系（自陈，不可含糊）**：本篇联合分支是**平面内均匀（WSSUS）**的散射体（式 8）⇒ 给出解析 pdf；我们用**极坐标有限射线网格**（r ≤ 30 km）+ **同一雷达权重**做确定性实现 ⇒ 本篇给的是**解析参照与几何约束**，不是我们生成器的采样分布 | 本篇式 (6)(8) + `jd_geometry.m:41-66,89` | 论文**信道生成章**须自陈这一点；审稿人若问"为何不用 Walter 的 pdf 采样"必须能答 | — | 文献声称 + 本项目事实 | 是（**必写**） |
| **X-131** | **★ DD 支撑有界 ⇒ 稀疏先验有物理动机（口径限定）**：在本几何下 (τ,ν) 联合 pdf 集中在一个**有界且形状受限**的区域（Fig. 5：四个极点、随延迟单调移动的支撑边界）⇒ DD 域先验的稀疏性/活动率假设有物理动机；⚠ **仅对本类几何成立**，不得推广到所有信道 | 本篇 Fig. 5 + 式 (31)(60) + p.14 结论段 | 论文**先验假设章**（只作动机，不作证明） | E 侧行级先验的合理性段可引同一动机 | 文献声称 | 是（可选，措辞受限） |

### 不得声称

| ID | 内容 | 来源 |
|---|---|---|
| **N-90** | 不得把本篇的**联合 pdf 当作我们联合 DD 生成器的对照分布**（散射体分布不同：本篇是平面内**均匀（WSSUS）**，我们是**有限射线网格**；只有路径损耗权重同源） | X-130、§2 |
| **N-91** | 不得直接比较多普勒符号（本篇式 (3) 用 **+**(f_c/c)dL/dt；我们用 **−**）⇒ 任何 ν 轴对照必须先镜像 | X-130 |
| **N-92** | 不得混用**归一化总散射时延 ξ** 与我们的**超出 LOS 的时延**（同一场景：绝对下界 **576.219 ns** vs 超出量 **242.655 ns**） | X-127、§2 |
| **N-93** | 不得把冻结轮 `checks.txt` 的 **DOP03** 当作"物理正确/无混叠"的强证据：它比较的两个量都源自 `fd`（散射体级上界在 r=30 km 处径向对齐时**恰等于**解析上界）⇒ 对物理模型**近乎恒真**，只能验"实现有没有把 ν 放大" | §4、checks DOP03、`jd_verify.m:44-46` |
| **N-94** | 不得混用两个 `max|ν|`：**README:147 的 5188.520 Hz**（来源未在仓库登记）与 **checks DOP03 的 5188.775 Hz**（散射体级 = 解析上界）；真正落在多普勒格上的是 **k=−22…+15 ⇒ −5156.25…+3515.625 Hz**（Δν = 234.375 Hz） | §4、README:147/178、checks DOP03 |
| **N-95** | 不得把本篇说成"给出了 OTFS/DD 域估计或检测算法"（它是**信道模型 + 统计 pdf**）；亦不得把它的"**时变**"与我们的"帧内冻结"混为一谈（本篇是秒级三时刻，我们帧内漂移 Δτ/Δτ_cell = 2.37e−5） | C-29、§2 |

---

## 5. 阅读边界（明示）

- 本轮**逐页渲染并核对**了首页/摘要/引言、式 (1)–(5)（p.3）、式 (6)–(12)（p.4）、式 (22)–(26)（p.6）、
  式 (45)–(51) 与 §III-A（p.11）、Fig. 4/5 与式 (59)(60)（p.13）、§VI 结论（p.14）；
  **未逐式推导**：式 (13)–(21)（弧长/面积的完整积分）、式 (27)–(44)、式 (52)–(58)（时变特征函数与镜面反射多普勒）。
  ⇒ 引用这些式的**具体数值**前需回原文对应页。
- **式 (57) 的镜面反射多普勒**（p.14：论文案例 ξ_sr=1.7275 ⇒ f_sr(t₀)=22.39 Hz）**我们尚未对照**：
  我们的配置同样存在 ξ=ξ_sr 的边界点，理论值可算 ⇒ 列为**待做的一次核对**（不是已实测项）。
- 本篇 pdftotext **丢全部希腊字母**，抽取文本只能当检索入口；一切公式以渲染页为准。

---

## 6. BibTeX 与引用措辞

```bibtex
@article{walter2020geometric,
  author  = {Michael Walter and Dmitriy Shutin and Martin Schmidhammer and
             David W. Matolak and Alenka Zajic},
  title   = {Geometric Analysis of the Doppler Frequency for General Non-Stationary
             3D Mobile-to-Mobile Channels Based on Prolate Spheroidal Coordinates},
  journal = {IEEE Transactions on Vehicular Technology},
  volume  = {69},
  number  = {10},
  pages   = {10419--10434},
  year    = {2020},
  doi     = {10.1109/TVT.2020.3011408},
  note    = {本库所查为 DLR eLibrary 预印本（28 页）；正式版 16 页，式号可能不同}
}
```

**正文措辞**

- 中文（模型出处）：*"移动–移动信道的时变三维散射几何可用扁长椭球坐标描述：延迟本身成为一个坐标 ξ=τ/τ_LOS，而多普勒频率作为代数曲线处理，从而给出联合时延–多普勒概率密度的解析表达式 [Walter et al., IEEE TVT, 2020, 式 (3)(8)(47)]。"*
- 中文（我们的对照）：*"我们采用同一散射几何（A=1, B=0.8, C=0.5, D=2, l₀=50 m）与同一双基地路径损耗权重，并按该文的解析式验证了时延下界 ξ>ξ_sr（相对差 1.7e−6）与多普勒支撑的两个极限频率（实测占用格被解析极点两端夹住）；但散射体的分布方式不同（本者为解析 pdf 的均匀采样，此处为确定性有限射线网格），故两者的联合 pdf 不作数值对照。"*
- 英文：*"We adopt the same scattering geometry and the same bistatic path-loss weight as [Walter et al., IEEE TVT, 2020], and verify against its closed-form bounds: the scattered delays satisfy ξ>ξ_sr (relative deviation 1.7e−6) and the Doppler support is bracketed by the analytic limiting frequencies. The scatterer distribution differs (deterministic finite ray grid vs. the area-uniform WSSUS sampling of the paper), so no numerical comparison of the joint PDFs is made."*
