# LIT-E-027 · Zeng et al. 2025（IEEE IoT-J）· 深度精读与落地规划（本批最后一篇）

> **文献标识（引用即用）**：H. Zeng, Z. Xie, X. Cai, P. Kang, Y. Fang, P. Chen,
> "**Joint Data-Aided Channel Estimation and Expectation Propagation Detection for
> Superimposed-Pilot-Based MIMO-OTFS Systems**",
> *IEEE Internet of Things Journal*, vol. 12, no. 24, pp. **54612–54623**, 15 Dec. 2025.
> **DOI: 10.1109/JIOT.2025.3621081**（Crossref 核对，2026-12-01）。
>
> **本地原文**：`SHARED_LITERATURE/01_论文原文/LIT-E-027_zeng2025_joint_data_aided_superimposed_pilot.pdf`
> （SHA-256 `b6994327…`，2 755 815 字节，**12 页**，IEEE 正式排印版，页眉 `VOL. 12, NO. 24, DECEMBER 15, 2025`）。
> **页码口径**：**PDF 页 = 印刷页 − 54611**（印刷 54612 = PDF p1 … 54623 = PDF p12）。
> **抽取文本**：`<TMP>\e027_layout.txt`；**渲染图**：`<TMP>\e027/e027_p1…p12.png`。
> ⚠ 本篇**没有批注版** ⇒ 阅读重点由原文自身与既读篇目的融合决定。
>
> **本篇在项目里的位置**：**叠加导频（SP）体制 + EP 检测 + data-aided CE** ⇒ 与我们的关系是
> **体制不同（SP 同格叠加 vs 保护区独立导频）+ 推断近似不同（EP vs BP）+ 稀疏结构层次不同（i.i.d. DD 稀疏 vs 空间耦合行级）**
> ⇒ ⇒ 但它对**我们的定位**提供了一个**最锋利的反例式对照（§0.2）**。
>
> **证据等级**：**文献声称**（本篇的模型/算法/数值）＋ **本项目事实**（我们的体制与先验）。

---

## 0. 三条硬结论

### 0.1 ★★★ 最锋利的一条：**「共享时延的路径造成时延歧义」——他们把它当歧义用数据辅助消解，我们把它建模成结构**

印刷 54613（PDF p2）贡献段逐字：

> "In the **coarse estimation stage**, a **DD-domain SP is used to estimate path delays, Doppler shifts, and other
> channel parameters**. Subsequently, **multiuser symbol detection is performed using the EP detector**. In the
> **refined estimation stage**, the **detected user symbols are leveraged to update the channel parameters**,
> effectively mitigating interuser and multipath interference. This process further **resolves ambiguities in delay
> estimation** and **corrects Doppler shift estimation errors for paths that share the same delay**."

⇒ ⇒ ★★★ **同一物理事实，两种处理**：
- **他们**：多径共享同一时延 ⇒ 每一路的时延估计**有歧义**（同一格点上的多普勒归属不明）⇒ ⇒ 用**检测到的符号**做 data-aided 精化来**消歧**；
- **我们**：同一时延 ⇒ 多个多普勒格构成一个"**行**"⇒ ⇒ 把这个结构**显式建模**为行级门控 + 空间耦合先验。
⇒ ⇒ **⇒ 这不是"谁更先进"，而是"同一事实被放在模型的哪一层"**：他们把它当**估计误差**，我们把它当**先验结构** ⇒ ⇒
**⇒ 这可以写成我们方法章最锋利的一句定位**（X-186）。

### 0.2 ★★ 体制不同：他们是「**每用户一个叠加导频（SP），与数据同格**」，我们是「**导频独立 + 两轴保护区**」⇒ ⇒ 加上他们的 DD 稀疏是 i.i.d. 贝叶斯稀疏 ⇒ ⇒ **空间维那一格仍空**

印刷 54613 逐字：

> "Inspired by the studies in [21] and [23], we introduce **superimposed pilots (SPs) for LDPC coded multiuser
> MIMO-OTFS systems** … which exhibit **2-D DD-domain channel sparsity** and enable high SE. To improve the accuracy
> of multiuser sparse CE with **only a single pilot per user**, we propose a joint CE, signal detection, and LDPC
> decoding scheme based on **expectation propagation (EP)** … and **interuser interference canceling CE (ICCE)**
> algorithms (**EP-ICCE**) … For the ICCE module, we adopt a **two-stage approach**, including an **initial coarse
> estimation stage and a refined estimation stage**."

⇒ ⇒ 三处差异（X-187）：
| 维度 | 本篇 | 我们 |
|---|---|---|
| **导频体制** | **每用户一个 SP，与数据同格叠加**（要靠 ICCE 消用户间干扰） | **导频独立 + 两轴保护区**（换来可分性，代价是占空与护区开销） |
| **DD 稀疏的层次** | **2-D DD 域稀疏（i.i.d. 贝叶斯稀疏）** | **行级（跨系数）结构 + 空间耦合** |
| **推断近似** | **EP**（EP-ICCE） | **近似 BP + 高斯投影** |

⇒ ⇒ **他们也有 DD 二维稀疏，但没有空间耦合** ⇒ ⇒ 与 E-022/E-024/E-025/E-026 一致：**DD 域空间维耦合仍是空位**。

### 0.3 ★★ 我们的 DD 算子与 ISFFT 口径**又得两篇印证**，且「精确 BP 不可行 ⇒ 用 EP」**再添一篇**

- **式 (1)**：`X_i^TF[n,m] = (1/√(MN)) Σ_{l,k} X_i^DD[k,l]·e^{j2π((nk−ml)/(√N√M))}` ⇒ **ISFFT：DD↔TF 由二维 DFT**
- **式 (3)(4)**：`S_i = G_tx·F_M^H·X_i^DD·F_N^H`、`s_i = (F_N^H ⊗ G_tx)·vec(X_i^DD)` ⇒ **vec + Kronecker + DFT 的写法**
⇒ ⇒ 与 LIT-E-026 式 (7)(8)、LIT-E-023 式 (3) 同族 ⇒ ⇒ **我们算子（平移 + 源格相位、不可二维 DFT 对角化）现在有五、六篇独立出处**
⇒ ⇒ 且**再次提醒**：**数据帧是 DFT 变换来的、观测算子不是**（N-138 的正面化，X-188）。
- ⇒ ⇒ **"精确 BP 难以实现 ⇒ 改用 EP"** 现有**三篇独立文献**（E-026、E-023、E-027）⇒ ⇒ **我们走 BP 路线必须写一句辩护 + 给出误差诊断**（X-189，与 X-185 并列强化）。

---

## 1. 本篇做了什么（一段话）

面向 **LDPC 编码的多用户 MIMO-OTFS**：用**叠加导频（SP）**在**每用户只有一个导频**的条件下提升多用户稀疏信道估计精度；
提出 **EP-ICCE**（期望传播 + 用户间干扰消除式 CE）联合 CE/检测/LDPC 解码方案：ICCE 分**粗估**（用 DD 域 SP 估时延/多普勒等参数）
与**精估**（用 EP 检测器输出的用户符号更新信道参数，消除用户间与多径干扰、**消解共享时延路径的时延歧义**、纠正多普勒估计误差），
并建立 CE 与检测之间的**迭代反馈**，使信道矩阵随检测数据逐次精化。

---

## 2. 与两项目的逐项对照

| 本篇 | D 侧 | E 侧 | 判定 |
|---|---|---|---|
| 共享时延路径 ⇒ 时延**歧义**，用 data-aided 符号消解 | 同一事实 ⇒ 建模为**行级结构 + 空间耦合** | 同左 | ★★★ **定位差异最锋利的一条**（X-186） |
| 每用户一个 **SP（与数据同格）** | 我们**导频独立 + 两轴保护区** | 同左 | ★ **体制不同**（X-187） |
| **2-D DD 域稀疏**（i.i.d. 贝叶斯） | 我们的**跨系数行级 + 耦合** | 同左 | ★ **空间维仍空**（X-187） |
| **EP-ICCE** | 我们 **BP + 高斯近似** | 同左 | ★ **第三篇以"精确 BP 不可行"为由用 EP** ⇒ 辩护更必要（X-189） |
| ICCE 两阶段（粗估→检测→精估） | 我们的 BG 臂（粗估→学超参→迭代精化） | 同左 | ★ **结构同型**（X-188 附条） |
| 式 (1)(3)(4) ISFFT + vec/Kronecker | 我们的 DD 算子口径 | 同左 | ★ **算子出处的第五、六篇印证**（X-188） |

---

## 3. 启发 / 冲突 / 融合

| ID | 内容 |
|---|---|
| **H-100** | **「歧义 vs 结构」是结构先验最锋利的定位语言**：同一物理事实（多径共享时延 ⇒ 多普勒归属不明），在数据辅助路线里是**待消解的歧义**，在结构先验路线里是**被建模的先验结构** |
| **H-101** | **体制对照**：SP 同格叠加（换占空、需干扰消除）vs 独立导频 + 保护区（换护区开销、换来可分性）⇒ 两者的成本可以并列写 |
| **C-46** | 本篇是**单帧多用户 + LDPC + EP**；我们是**多帧 NTN + 空间耦合 + 在线贝叶斯超参** ⇒ 场景、体制、推断、先验四层都不同 ⇒ 属**互补**而非竞争 |
| **F-52** | **叠加导频（SP）体制这一族**：Raviteja 2019（单 EP + 保护区，E-006/E-014）· Liu et al.（稀疏散布 SP，E-027 的 [22]）· Zhou et al.（混合 SP 两阶段 CE，[23]）· Yuan et al.（data-aided SP 估计，[21]）· **本篇（EP-ICCE）** ⇒ ⇒ **我们的 EP 体制有五个可引锚点**；且 [25] 正是我们读过的 LIT-E-022（DD-angle 域 3D-OMP） |

---

## 4. 落地规划（X-186 … X-189）

| 落点ID | 结论（可写进论文） | 来源 | D 侧落点 | E 侧落点 | 证据等级 | 可否进论文 |
|---|---|---|---|---|---|---|
| **X-186** | **★ 最锋利的定位句：「歧义 vs 结构」**：多径共享同一时延 ⇒ 每一路的时延归属存在歧义；数据辅助路线把这种歧义视为**待消解的估计误差**（用检测符号迭代消解），而我们的行级先验把同一事实**显式建模为结构**（一个时延格上的多普勒集合构成一行，并对其施加空间耦合）⇒ ⇒ **这不是精度之争，而是"同一物理事实被放在模型的哪一层"** ⇒ ⇒ 我们方法章可据此给出定位句 | 本篇印刷 54613（贡献段"resolves ambiguities in delay estimation … for paths that share the same delay"） | 论文**引言/方法章（先验定义处）** | E 侧同左 | 文献声称 + 本项目事实 | 是（**必写**） |
| **X-187** | **★ 体制与稀疏层次的三点对照（可写成一表）**：① **导频体制**：他们**每用户一个 SP、与数据同格**（须用 ICCE 消用户间干扰），我们**导频独立 + 两轴保护区**（换来可分性、代价是护区开销）；② **DD 稀疏层次**：他们用 **2-D DD 域 i.i.d. 贝叶斯稀疏**，我们用**跨系数行级 + 空间耦合**；③ **推断近似**：他们 **EP**，我们**近似 BP + 高斯投影** ⇒ ⇒ **他们也有 DD 二维稀疏、但仍无空间耦合** ⇒ 空间维那一格继续空着 | 本篇印刷 54613 + LIT-E-022/026/023 | 论文**相关工作/方法对照** | E 侧同左 | 文献声称 + 本项目事实 | 是（**对照表**） |
| **X-188** | **★ 我们的 DD 算子与口径的第五、六篇印证 + 结构同型**：其式 (1) 为 **ISFFT**（DD↔TF 的二维 DFT），式 (3)(4) 用 `vec` + **Kronecker** + DFT 写出观测 ⇒ 与 LIT-E-026 式 (7)(8)、LIT-E-023 式 (3) 同族 ⇒ ⇒ **我们的算子（平移 + 源格相位、不可被二维 DFT 对角化）已有五、六篇独立出处**；另其 **ICCE 两阶段（粗估→检测→精估）**与我们的 BG 臂流程（粗估→学超参→迭代精化）**同型** | 本篇印刷 54613 式 (1)(3)(4) | 论文**观测层/方法章**（算子引出处；ICCE↔BP 因子间干扰消除的同型说明） | E 侧同左 | 文献声称 + 本项目事实 | 是 |
| **X-189** | **★ BP 路线的辩护需求再强化（第三篇）**：已有**三篇独立文献**（Shen 2025 JSAC、Cao 2026 ICCW、本篇）以"精确 BP 难以实现 / 高维后验不可解"为由改用 **EP**；另本篇的 **ICCE（逐因子用户间干扰消除）**与我们的 **BP 逐因子干扰消除**同型 ⇒ ⇒ **我们的辩护点更清楚**：我们做的正是"BP 因子图 + 高斯投影"，且我们有**近似误差诊断**与**顺序/步长护栏**，而 EP 路线的投影误差无同等诊断 ⇒ ⇒ 方法章须写这一段 | 本篇印刷 54613 + LIT-E-023 + LIT-E-026 | 论文**方法章（推断层）+ 局限/误差讨论** | E 侧方法章 | 文献声称 + 本项目事实 | 是（**必写**） |

### 不得声称

| ID | 内容 | 来源 |
|---|---|---|
| **N-154** | 不得把本篇的**叠加导频体制**说成我们的嵌入式导频（他们**同格叠加**、我们**独立 + 保护区**） | X-187 |
| **N-155** | 不得说"DD 域稀疏已被做过、所以我们的结构先验没位置"（他们做的是 **i.i.d. 贝叶斯稀疏**，**没有空间耦合**） | X-187 |
| **N-156** | 不得把本篇的 EP-ICCE 与我们的 BP 直接比数（体制、用户数、编码、近似族都不同） | X-187 |
| **N-157** | 不得因为有 ISFFT（式 1）就说我们的**观测算子**可被二维 DFT 对角化（**数据帧是 DFT 变换来的，算子不是**） | X-188 |
| **N-158** | 不得把本篇的"data-aided"与我们的"帧间复用"混称（他们**同帧内**用检测符号精化 CE，我们**跨帧**复用） | X-187 |

---

## 5. 阅读边界（明示）

- 本轮**逐页渲染核对**了 PDF p1（摘要与问题设定）与 p2（相关工作、贡献段、式 (1)–(4)），
  并用抽取文本通读全篇（12 页，§II–§V）；**未逐式推导**：ICCE 的 cavity 递推与附录证明。
- **未逐图读数**：Fig. 2–6 的 NMSE/BER/收敛曲线未复核 ⇒ **本篇不含我们可引的具体数值**。
- 抽取文本**丢希腊字母与部分上下标** ⇒ 公式一律以渲染页为准。

---

## 6. BibTeX 与引用措辞

```bibtex
@article{zeng2025jcesd,
  author  = {Hanxin Zeng and Zhaopeng Xie and Xiangming Cai and Peng Kang and
             Yi Fang and Pingping Chen},
  title   = {Joint Data-Aided Channel Estimation and Expectation Propagation
             Detection for Superimposed-Pilot-Based {MIMO}-{OTFS} Systems},
  journal = {IEEE Internet of Things Journal},
  volume  = {12}, number = {24}, pages = {54612--54623}, year = {2025}, month = dec,
  doi     = {10.1109/JIOT.2025.3621081},
  note    = {深读规划: 08_逐篇深读与落地规划/LIT-E-027_Zeng2025_深度精读与落地规划.md}
}
```

**正文措辞**

- 中文（定位）：*"当多条径共享同一时延时，逐径的时延归属存在歧义；数据辅助路线把这种歧义当作需要迭代消解的估计误差，而我们的行级先验把同一事实显式建模为结构——一个时延格上的多普勒集合构成一行，并对其施加空间耦合 [Zeng et al., IEEE IoT-J, 2025]。"*
- 中文（体制）：*"叠加导频把导频与数据放在同一格点，以占空换开销并需要额外的干扰消除；我们采用导频独立加两轴保护区，以护区开销换取观测的可分性 [Zeng et al., 2025]。"*
- 英文：*"When several paths share the same delay, the per-path delay attribution is ambiguous; data-aided schemes treat this ambiguity as an estimation error to be resolved iteratively, whereas our row-level prior models the same fact explicitly as structure [Zeng et al., IEEE IoT-J, 2025]."*
