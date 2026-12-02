# 文献更新（2026-11-26）：帧内时延漂移 ⇄ 开题报告 30 条参考文献 ⇄ 现有 DSE 文献映射

> 目的：① 补齐 `docs/LITERATURE_MAP_ZH.md`（L1/L2 两篇）之后的**新文献**；② 查清哪些必须进
> 开题报告参考文献表（当前 30 条）；③ 划定**不能再主张的创新点**。
>
> **检索方法（可复现）**：`curl` + Crossref REST（`api.crossref.org/works?query.bibliographic=…`，`filter=from-pub-date:`）
> 与 arXiv API（`export.arxiv.org/api/query`，`abs:` 布尔式）。Semantic Scholar 本次 429 限流，未用。
> 检索日期 2026-11-26。**元数据已逐条按 DOI 回查 Crossref**（标题/刊名/年/卷/页核对一致）。

---

## 0. 一句话结论

1. **最接近本课题的竞争者已经发表**：`arXiv:2608.03293`（Cheng 等，*IEEE TWC* 已录用）——**CP-OTFS + LEO + DSE 缓解 +
   「先验辅助」迭代信道重建**。开题报告**当前 30 条参考文献里没有它**（只在 10-16 的旧文本转储里出现过一次）。
2. **「帧内时延漂移」不是空白**：块时变（BTV）、基展开（BEM）、多帧时空三条路线都已在 2024–2026 有成篇工作。
   ⇒ 本课题**不能**把「引入帧内时延漂移」本身当创新点。
3. 本课题**真正还站得住**的位置是三件事：把「忽略漂移的模型误差」**量化并给出补偿边界**；把**结构先验的净贡献**做严格配对分解；
   在**同一观测/评分/预算**下把「支撑邻接图先验」与「接收能量先验」（PAICR）在 DSE 条件下**对照**。
4. **本轮（DELAY-DRIFT）尚未具备签字条件**：`results/analytic_checks.csv` 中 **A2、A6a、A6b 三项 FAIL**
   （A6a 相对误差 **1.433**，容差 1e-12），详见 §5。

---

## 1. 新文献清单（分四层；★ = 开题报告当前未引）

### 层 A：直接竞争者 / 必须引用

| 文献 | 出处 | 与本课题的关系 |
|---|---|---|
| ★ **CHENG Y, LV T, CAO Y, et al. Prior-Aided Iterative Channel Reconstruction with Optimized Frame Structure for DSE Mitigation in CP-OTFS-Based LEO Satellite Systems** | arXiv:2608.03293（2026-08-04），*IEEE TWC* **已录用**（16 页 10 图） | **同一场景、同一物理问题、同一手段族**。要点（据摘要）：DSE 使 **DD 域信道稀疏性受损**、既有估计方法失效；推导 **DSE 感知的 DD 域星地信道表示**；设计新 OTFS 帧结构，使**接收信号能量分布本身充当先验**；提出 **PAICR**：用多普勒域接收能量观测**迭代提取并剥离主信道分量**，附收敛判据与 **CRLB**。 |

> **对本课题的三条硬影响**
> ① **创新点必须让位**：不能声称「引入 DSE」「DSE 感知估计」「帧结构设计」是本课题创新。
> ② **本课题与它的差异点要写清**：PAICR 的先验是**接收域能量**（无显式支撑图，路径数靠迭代剥离隐式给出）；
>    本课题的先验是**DD 域支撑邻接图上的 MRF 耦合**，且**在相同观测/评分/迭代预算**下与独立 BG **配对**比较。
>    **「DSE 存在时支撑邻接先验是否还有净增益」这个问题，据其摘要 PAICR 并未回答**（其先验是接收域能量，不是支撑邻接图）——这是本课题可以占的位置。
> ③ **代理口径要自辩**：PAICR 的动机是「DSE ⇒ DD 域稀疏性受损」。本课题的目标是**整数格路径增益地图**（`OI-008` 代理），
>    不是 DD 响应 ⇒ **不能直接引用 PAICR 的「稀疏性受损」来论证本课题代理失配**，也不能拿本课题的 NMSE 去对 PAICR 的 CRLB。

### 层 B：时变信道的标准建模路线（第三阶段的直接对标基线）

| 文献 | 出处（已回查） | 要点 |
|---|---|---|
| ★ **Block Time-Varying Channel Estimation for OTFS Systems in LEO Satellite Communications** | IEEE TAES, 2026；DOI `10.1109/TAES.2025.3627567` | **块时变**（BTV）类 OTFS 信道估计。与本轮「块多普勒 + 帧内时延漂移」的模型类最贴近。 |
| ★ **BEM Based Channel Estimation via Sparse Bayesian Learning for OTFS over Fast Time-Varying Channel** | VTC2024-Spring, pp. 01-05；DOI `10.1109/VTC2024-SPRING62846.2024.10683205` | **基展开（BEM）把时变时延/多普勒写成多项式基展开 + SBL**——这是「显式动态字典」最主流的做法，也是本课题第三阶段必须对标的基线。 |
| ★ **Channel Estimation for OTFS Systems Based on Basis Expansion Model With UPF** | IEEE WCL, 2025, 14(11): 3635-3639；DOI `10.1109/LWC.2025.3599846` | BEM + OTFS 信道估计的工程化版本（UPF）。 |
| ★ **EP-based Spatio-Temporal Channel Estimation for Multi-Frame LEO Satellite MIMO-OTFS Systems** | IEEE ICC Workshops, 2026；DOI `10.1109/ICCWORKSHOPS63917.2026.11586194` | **多帧 + 时空**估计 ⇒ 对应本项目《研究建议》§5 第二步的**跨帧轨迹边**路线。 |
| ★ **Channel Prediction in Rapidly Time-Varying OTFS Systems Using FAR Models** | IEEE WCL, 2026, 15: 715-719；DOI `10.1109/LWC.2025.3638452` | 快时变 OTFS 的**预测**（FAR）⇒ 与「跨帧状态」主张相邻。 |
| ★ **Robust Channel Estimation Based on Gated-ISTA-Net for RZP-OTFS Under Rapidly Time-Varying Channels** | IEEE TVT, 2026；DOI `10.1109/TVT.2026.3754204` | 学习类快时变 CE 对照（可选）。 |

> **对本课题的意义**：开题报告第三阶段写的是「建立考虑时延变化的**动态信道模型**」。**BEM / BTV 已经是现成的动态模型**，
> 所以本课题的增量不能是「有动态模型」，而是：
> **① 用几何/星历给 `τ̇` 加有界先验（运动学约束），而不是让 BEM 的基系数自由学习；**
> **② 在此约束下，用 DD 域支撑邻接先验（MRF）而不是逐径参数化估计。**

### 层 C：分数时延 × DSE × LEO 场景（第三阶段的场景层）

| 文献 | 出处 | 要点 |
|---|---|---|
| ★ **Fractional Delay and Doppler Estimation for OTFS Systems with Doppler Squint Effect** | IEEE WCNC 2025, pp. 1-6；DOI `10.1109/WCNC61545.2025.10978245` | **分数时延 + DSE 联合估计**——正是本轮问题 B/C 的场景。 |
| ★ **Correlation Information-Aided Channel Estimation with Fractional Doppler for OTFS-Enabled LEO Satellite Communications** | IEEE GLOBECOM 2025, pp. 2759-2764；DOI `10.1109/GLOBECOM59602.2025.11431936` | **结构相关性**做先验的 LEO 分数多普勒 CE ⇒ **与本课题 MRF 思路同族，是最该比较的一篇**。 |
| ★ **An Improved OTFS Modulation for Fractional Delay and Fractional Doppler Mitigation in LEO Satellite Systems** | IEEE WCL, 2026, 15: 5214-5218；DOI `10.1109/LWC.2026.3729991` | 从**波形侧**缓解分数时延/多普勒 ⇒ 对「本课题该不该改波形」构成压力。 |
| ★ **Robust Design for Multi-Antenna LEO Satellite Communications with Fractional Delay and Doppler Shifts: An RSMA-OTFS Approach** | IEEE TCOM, 2026；DOI `10.1109/TCOMM.2026.3752721` | 期刊版（arXiv:2512.14287）。交叉域 I/O 关系、实际传播效应对性能的影响。 |
| ★ **Channel Estimation for OTFS Based LEO Satellite Communications with Time-Scaling** | IEEE ICC, 2026；DOI `10.1109/ICCC70295.2026.11680218` | **time-scaling**（时间缩放/重采样）⇒ 与本轮补偿算子 **O2（重采样）** 同类机制。 |
| ★ **Channel Estimation for OTFS Systems With Overspread Doppler Shifts** | arXiv:2608.12524（2026-08-12），IEEE TCOM 在投 | **多星链路 Doppler 过量扩展**（`|ν| > Δf/2`）⇒ DD 域多普勒**混叠**，传统 CE 失效。 |

> **对本课题的一条具体警告**：本课题单星、公共频移 `f_sat = 29 637.220476 Hz`，而 `Δf = 15 kHz` ⇒
> `Δf/2 = 7.5 kHz` ⇒ **补偿前的公共频移是过量扩展的（≈ 3.95×Δf/2）**。这正好解释了 `TIV-006`
> （理想公共多普勒知识）为何是硬前提，也解释了 `EXP-20261122-NTN-CFORESID` 里残余一旦达到 `Δν = 117.1875 Hz`
> 结论就反号。**论文必须写清这条链**，否则会被问「你们的 DD 域多普勒有没有混叠」。

### 层 D：波形选择、通用方法与边界

| 文献 | 出处 | 要点 |
|---|---|---|
| ★ **6G NTN Waveforms: A Comparison of OTFS, AFDM and OCDM in LEO Satellite Channels** | arXiv:2602.09834（2026-02），作者含 Kelner / Ziołkowski，**开源仿真框架** | 用 **TR 38.811 的 TDL-A/B/C/D** 做 BER 比较：**AFDM 与 OTFS 一致优于 OCDM**；**AFDM 在 TDL-B、TDL-C 的高 SNR 段优于 OTFS**。 |
| **On the Characterization and Evaluation of Doppler Squint in Wideband ODDM Systems** | arXiv:2508.01283 | DSE 的 ODDM 版本 ⇒ DSE 是波形无关的物理现象的普遍化。 |
| **Channel Estimation and Hybrid Precoding for Massive MIMO-OTFS System With Doubly Squint** | arXiv:2504.08569，**IEEE TCOM 已录用** | 「双重斜视」＝**波束斜视 + 多普勒斜视**；用 chirp 导频 + 峰值索引估计。 |
| **Analytical Performance Evaluation of CP-OTFS for ISAC Under High-Doppler and Large-Delay Conditions** | MDPI *Telecom*, 2026, 7(5): 106；DOI `10.3390/telecom7050106` | CP-OTFS 在高多普勒 + 大时延下的**解析**性能 ⇒ 可用于本轮 CP 预算的对照口径。 |
| **On the Use of a Two-Dimensional Cyclic Prefix in OTFS Modulation and its Implications** | TechRxiv, 2024；DOI `10.36227/techrxiv.171043279.92774290/v1` | **二维 CP** ⇒ 本轮 CP 预算讨论（文献映射 §5）可加一条对照。 |
| **Off-grid Variational Bayesian Parameter Estimation for Fractional Delay-Doppler OTFS-ISAC** | arXiv:2607.17001（2026-07-18） | 离网 VB：可分离时延/多普勒导向矢量 + **von Mises 相位模型** + 自动路径数估计。 |
| **Multiuser OTFS Channel Parameter Estimation Toward Grid-Independent Regime** | arXiv:2605.04716（2026-05-06） | MU-PCP 导频 + W-MUSIC / 矩阵笔法 ⇒ **非 SBL 的谱方法**对照。 |
| **Delay-Doppler Communications**（专著，2022） | Elsevier；DOI `10.1016/b978-0-32-385028-5.00015-3` | 「时延–多普勒通信」术语体系与信道估计章节。 |

---

## 2. 开题报告参考文献表的缺口（当前 30 条，逐条比对）

**已覆盖且写得对**（勿动）：[21] Wang DSE（TWC 2023, 22(12):8781-8796）、[22] Wang SBL 离网 + DSE
（*Tsinghua S&T* 2024, 29(6):1821-1828）、[23] You 等 LEO Massive MIMO（JSAC 2020）、
[3] Cao 等非均匀块稀疏 + 分数多普勒（TVT 2026, 75(11):29147-29152）、[4] Al-Mamori 残余多普勒 + 星历误差
（*Phys. Commun.* 2026, 79:103280）、[1] 综述（*Phys. Commun.* 2026, 79:103331）。

> **顺带核实（无需改）**：`_work/final-visible-text.txt`（2026-10-16 转储）里正文写「DSE…[10]」「…离网 SBL…[11]」
> 而它自己的参考文献表里 [8]=Wang DSE、[9]=Wang CP-OTFS、[10]=Shen、[11]=Cheng(PAICR) ⇒ **那一版编号确实错位**。
> 但**当前正本** `07_documents/开题报告/11.3开题报告_信道图与算法性能及参数修订版_20261104.docx`
> 的正文已改用 **[21][22][23]**，与参考文献表**自洽** ⇒ **不要去改 11.03 版**，旧转储不要再当依据。

**必须补进参考文献表（建议顺序）**：

| 优先级 | 文献 | 理由（答辩会被问到哪一句） |
|---|---|---|
| **P0** | Cheng 等 PAICR（arXiv:2608.03293，TWC） | 「已经有人做 DSE + CP-OTFS + LEO + 先验辅助了，你的增量在哪？」 |
| **P0** | Block Time-Varying CE for OTFS in LEO（TAES 2026） | 「块时变模型已有，你的'动态模型'新在哪？」 |
| **P0** | BEM+SBL 快时变 OTFS（VTC'24）+ BEM-UPF（WCL'25） | 「时变时延的标准做法是基展开，你为什么不用？」 |
| **P1** | Correlation Information-Aided CE（GLOBECOM 2025） | 「用结构相关性做先验，已有 LEO 版本，你的 MRF 差在哪？」 |
| **P1** | 分数时延 + DSE 联合估计（WCNC'25） | 「你的漂移与 DSE 是一回事还是两回事？」 |
| **P1** | 多帧时空 CE（ICC-W 2026） | 「跨帧轨迹信息已有人用，你怎么用？」 |
| **P2** | OTFS vs AFDM vs OCDM in LEO（arXiv:2602.09834） | 「为什么是 OTFS 而不是 AFDM？」 |
| **P2** | Improved OTFS for fractional delay+Doppler in LEO（WCL'26） | 「波形侧已有人缓解分数时延。」 |
| **P2** | Overspread Doppler CE（arXiv:2608.12524） | 「多普勒混叠你们处理了吗？」 |
| **P3** | Off-grid VB（arXiv:2607.17001）、Grid-independent MP（arXiv:2605.04716） | 离网路线的最新对手，供相关工作。 |

⇒ 参考文献表建议从 30 条扩到 **40 条左右**；P0 三组进正文「国内外研究现状」，P1/P2 进相关工作与讨论。

---

## 3. 创新性边界（由文献倒逼，**必须写进正文**）

| 不能再主张 | 理由（已核） |
|---|---|
| 「首次把 DSE 引入 OTFS 信道估计」 | Wang TWC'23 / TST'24 已做；PAICR（TWC'26）已在 CP-OTFS+LEO 上做 DSE 缓解 |
| 「首次考虑帧内时延漂移 / 帧内时变传播时延」 | BTV（TAES'26）、BEM+SBL（VTC'24/WCL'25）、多帧时空（ICC-W'26）均已做 |
| 「首次用 DSE 感知的离网 SBL」 | Wang TST'24 已做 |
| 「本课题的 NMSE 绝对电平代表物理信道精度」 | `CLM-NTN-012` 已证：整数格代理失配地板（中位 −0.25 dB / DD 域 +0.88 dB）**大于各臂上报 NMSE** |

| 可以主张（本课题的位置） | 支撑 |
|---|---|
| **① 帧内时延漂移的「模型误差」被量化，并给出公共频偏补偿后的判据** | 本轮问题 A/B/C（**待 3 项 FAIL 修好**） |
| **② 结构先验净贡献的严格配对分解**：跨两个标准信道族、三档速率、off-grid 双口径，`BG+MRF` 相对 `BG` 的增益符号逐点保持 | `CLM-NTN-005/006/009/010/011/012` |
| **③ 「支撑邻接先验」与「接收能量先验」（PAICR）在 DSE 条件下的对照** | **尚无人做**；本课题的方法学（统一观测/评分/预算）刚好适合 |
| **④ 用几何/星历给 `τ̇` 加有界先验**（区别于 BEM 的自由基系数） | 开题报告 §1.1 第三阶段已写 |

---

## 4. 标准侧的定位（可引，但要精确）

TR 38.811（V15.4.0）**自己**用了 "delay drift" 这个词，出现在 **TA/时间对齐**语境：

> P13064：「In case of satellite, the **high delay drift** of individual non-GEO satellites is quite predictable
> because the motion of the satellites follows known paths. The very fast update of the TA is neither required in
> terrestrial links, nor in GEO satellite links.」
>
> P13065：「…the **delay variation over the satellite link is much more than a TTI**. …The required TA adjustment
> range for satellite links will become larger that the TTI with any SCS selection…」

⇒ 三条可用的结论：
1. **标准承认非 GEO 有高时延漂移，且「可预测」**（因为轨道已知）⇒ 直接支持本课题「**运动学先验**」的正当性；
2. 标准把它当作 **TA 更新**问题（TA 粒度/步长见 Table 7.3.2.2.2-1），**不是**帧内信道模型 ⇒
   本课题卡 §4「逐径时延变化率是建模假设，不是标准规定」**继续成立**；
3. 标准里没有「**帧内**时延漂移」这一项 ⇒ 论文必须自己说清是**建模假设**并给边界。

---

## 5. 本轮（DELAY-DRIFT）当前状态与建议的收口顺序

**已跑通**：解析 A1/A3/A4a-d/A5/A7；边界 B1-B4c；补偿 A8a-d；性质 P1-P6；故障 3/3 全部被抓到
（`results/fault_checks.csv`，0 FAIL）⇒ **检查器有鉴别力**，这一条已过。

**未过（阻塞签字）**：

| 检查 | 读数 | 容差 | 含义 |
|---|---|---|---|
| **A6a** | **1.43296181783** | 1e-12 | 零漂移时，本轮的**静态分支与上游 `ns_propagate` 相对误差 143 %** ⇒ 本轮「静态模型」并不与上游同构 |
| **A6b** | **1.43274511030** | 5e-3 | 关掉 Newton 标定后差值**几乎不变** ⇒ 这个差异**不是**上游标定残差造成的（上游标定残差 A7 实测 ≤ 0.00103 样点） |
| **A2** | **1.46444460118** | 1e-10 | 漂移单音与**解析闭式**相对误差 146 %；但同族的 **A3/A4（频率类）以 1e-8 / 1e-3 通过** ⇒ 频率对、**幅度或相位约定对不上** |

**建议顺序**（先便宜后昂贵）：
1. **先判 A2 是「门写错」还是「实现错」**：A3/A4 已证明输出频率与 `-τ̇` 的关系精确成立 ⇒ 优先怀疑**闭式参考式
   漏相位项**（例如 `exp(j2πf₀·(c−n_int)·Ts)` 的符号/中心约定，或缺 `τ(t)` 对应的载波相位项），而不是先改 `dd_propagate`。
   **判据**：把参考式的相位残差单独打印；若「只差一个相位」⇒ 门错；若「幅度也差」⇒ 实现错。
2. **A6a/A6b 是更硬的阻塞**：在静态分支与上游**逐位对齐**之前，本轮 A/B/C 三个问题的**归因不干净**
   （分不清「漂移造成的误差」与「静态分支自身的偏差」）。优先查 `dd_propagate` 与 `ns_propagate` 的
   **CFO 符号约定、CP 切片起点、观测窗对齐、增益归一化**四处（这是最常见的四类差异源）。
3. A2/A6 修好并**重跑**五套验收 → 再 `dd_freeze`（**两次**）→ `dd_recompute_checks` → 图件 → 报告。
4. **档案状态**：`00_research/INDEX.json` 里本轮仍是 `PLANNED`（只有 2026-11-25 的建卡历史），
   而 `card.md` 已写「PLANNED → IN_PROGRESS」⇒ **状态登记滞后**，应在修好 FAIL 后按状态机补登记并重跑 `report_status.py`。

---

## 6. 对「下一步计划」的影响（本轮之后该怎么排）

1. **第三阶段的落点应当改写**：开题报告 §1.2 第三阶段现在写「建立考虑时延变化的动态信道模型」。
   文献表明 **BEM / BTV 已是现成模型** ⇒ 增量改写为「**运动学有界先验约束的 `τ̇` + DD 域支撑邻接先验**」，
   并把 **BEM+SBL（BTV）** 与 **PAICR** 列为**必比基线**（不是只与「零漂移静态模型」比）。
2. **《研究建议》§6 的实验表要并入第三阶段任务卡**：线性时延漂移 `ζ = 0.02, 0.1, 0.2, 0.5, 1.0` 扫描、
   **漂移方向正控/负控**、**随机图负控**、四邻域/各向异性/对角边/漂移轨迹边五路对照；
   报告口径除 NMSE 外须加 **支撑 IoU/F1、窗内外能量、结构方向误差、跨帧预测误差**。
   （本轮 DELAY-DRIFT **不做**这些——它是模型验证，不是 MRF 结构对照。）
3. **MP 软信息辅助**（第三阶段后半段）已有直接对照基线：Wang TCOM'22 联合贝叶斯 CE+检测、
   Sheikh TCOM'25 叠加导频贝叶斯 ⇒ 必须在相关工作里写明。
4. **先修引用**：把 §2 的 P0 三组补进开题报告参考文献与相关工作，**再**做第三阶段的实验设计——
   否则「增量在哪」这个问题会在答辩被直接问倒。

---

## 附：本次检索的可复现命令

```bash
curl -sSL "https://export.arxiv.org/api/query?search_query=abs:OTFS+AND+abs:LEO&max_results=8&sortBy=submittedDate&sortOrder=descending"
curl -sSL "https://api.crossref.org/works?query.bibliographic=Doppler+squint+OTFS+channel+estimation&filter=from-pub-date:2023-01-01&rows=8&select=title,container-title,issued,DOI"
curl -sSL "https://api.crossref.org/works/10.1109%2FTCOMM.2026.3752721"   # 逐条 DOI 回查
```
