# LIT-E-022 · Shen et al. 2019（IEEE TSP）· 深度精读与落地规划

> **文献标识（引用即用）**：W. Shen, L. Dai, J. An, P. Fan, R. W. Heath Jr.,
> "Channel Estimation for Orthogonal Time Frequency Space (OTFS) Massive MIMO",
> *IEEE Transactions on Signal Processing*, vol. 67, no. 16, pp. **4204–4217**, 15 Aug. 2019.
> **DOI: 10.1109/TSP.2019.2919411**（Crossref 核对，2026-12-01）。
> ⚠ **同课题会议前身**：同一课题先以 **"Channel Estimation for OTFS Massive MIMO", IEEE ICC 2019, pp. 1–6,
> DOI 10.1109/ICC.2019.8761362** 发表（作者含 Shuangfeng Han、I. Chih-Lin）⇒ **两版式号与页码体系不同，不可混引**（N-132）。
>
> **本地原文**：`SHARED_LITERATURE/01_论文原文/LIT-E-022_shen2019_3D_structured_sparsity.pdf`
> （SHA-256 `37b1a068…`，1 887 127 字节，**14 页**，IEEE 正式排印版，页眉 `VOL. 67, NO. 16, AUGUST 15, 2019`）。
> **页码口径**：**PDF 页 = 印刷页 − 4203**（印刷 4204 = PDF p1 … 4217 = PDF p14）。
> **用户批注版**：`01_论文原文/用户批注版/LIT-E-022_annotated_2019_Wenqian Shen_TSP …pdf`（SHA 见 JSON 索引）
> ⇒ **批注内容已提取并逐条落到本文件 §5**，是本篇的**首要阅读依据**（作者「人心难测」，共 58 条）。
> **抽取文本**：`<TMP>\e022_layout.txt`；**渲染图**：`<TMP>\e022/e022_p1…p14.png`。
>
> **本篇在项目里的位置**：**我们 DD 域算子、嵌入式导频块循环、护区尺寸与"行级"先验的文献出处所在**。
> 本轮深读的第一目的不是它的算法，而是**核对我们最核心的几条建模断言是否与原文同型**。
>
> **证据等级**：**文献声称**（本篇的模型/推导/算法）＋ **本项目事实**（我们的算子/护区/先验实现）。

---

## 0. 三条硬结论

### 0.1 ★★★ 本篇就是我们**DD 域算子、块循环嵌入式导频、护区尺寸**的文献出处 —— 三者逐项同型

**（a）二维周期卷积矩阵就是我们的 DD 算子。** 印刷 4210（PDF p7）：

```
y_{ℓ,k} = Σ_{r} Σ_{ℓ'} w_{ℓ,k} · H^{DDA}_{ℓ,k,r} · z_{−ℓ',k−k',r} + v_{ℓ,k}          (22)
y = Z_{c,r} · h_r + v                                                                  (23)
其中 Z_{c,r} ∈ C^{M_gN_g × N_gM_g}，其 (N_g+k+N_g/2+1) 元素 = z_{−ℓ',k−k',r}
```

**（b）块循环拼接矩阵就是我们的块循环嵌入式导频。** 式 (24)：

```
y = Z_{c,W} · h + v,   Z_{c,W} = [W Z_{c,−N_t}, …, W Z_{c,0}, …, W Z_{c,N_t−1}] ∈ C^{M_gN_g × M_gN_gN_t}
```

**（c）护区尺寸与我们一致。** Fig. 4 说明（印刷 4210 逐字）：

> "the guard intervals should be **N_g N_max − 1 along the Doppler dimension** and **M_g M_max − 1 along the delay dimension**"

**（d）多普勒相位与源格相位可分离。** 印刷 4208（PDF p5）式 (16)：

```
h_{κ,ℓ,p} = Σ_{i=1}^{N_p} Σ_{s_i=1}^{N_s} α_{s_i} · e^{j2π ν_{s_i} κ T_s} · p_rc( (T_s − τ_i) e^{−j2πψ_{s_i}τ_i} e^{−j2πψ_{s_i}ℓ_s} )
```

⇒ ⇒ 前一个指数是**多普勒相位**（作用在多普勒索引 κ），后一个是**源格/角度相位**（作用在时延索引 ℓ）⇒
⇒ **两者不是同一个二维 DFT 的对角化因子** ⇒ ⇒ 这就是"DD 算子不能被二维 DFT 对角化"的**根因与文献出处**（X-163）。

### 0.2 ★★★ **「同一路径的所有子路径具有相同的时延」是文献明写的** ⇒ 我们「时延行级」先验的物理依据

印刷 4208（PDF p5）§IV-A 逐字：

> "Each dominant path is composed of **N_s subpaths**. The s_i-th subpath in the i-th dominant path has a complex
> path gain α_{s_i} and Doppler frequency ν_{s_i}. **The delays of all subpaths in the i-th dominant path can be
> regarded as the same τ_i** [41]."

⇒ ⇒ 我们的**时延行级**先验（同一时延格内的一组多普勒格构成一个"行"）⇒ 与本文的"子路径集合 {ν_{s_i}}"**同源**
⇒ ⇒ 且本文还有第三个维度：**角度维**（ULA 的空间频率 ψ_{s_i} = (d/λ)sin θ_{s_i}）
⇒ ⇒ **我们的二维 DD 域没有角度维 ⇒ 我们的先验 = 本文 3D 结构在角度维退化为单点的二维版本** ⇒ ⇒ **一句可写的定位**（X-164）。

### 0.3 ★★ 三维稀疏的三个维度**机制各不相同**，且**多普勒维用"取谷"定块心**、角度维用**提升变换** ⇒ 与我们正交的两件工具

印刷 4205（PDF p2）贡献一逐字：

> "the 3D channel is **sparse along the delay dimension**. As the **Doppler frequency of a path is usually much
> smaller than the system bandwidth, the 3D channel is block-sparse along the Doppler dimension**. The only one
> non-zero block is **concentrated around zero**, but the **length of the non-zero block is unknown**. Since the
> **angle-of-departure (AoD) spread of a path at the BS is usually small, the 3D channel is **burst-sparse along
> the angle dimension**. The lengths of non-zero bursts can be **regarded as constant**, but the **start position of
> each non-zero burst is unknown**."

**Algorithm 1（3D-SOMP，印刷 4211）**：
① **时延维**取**最大**相关（`m^(i) = arg max_m e^(m)`）；
② 固定时延后，**多普勒维在块心邻域取最小相关**（`n^(i) = arg min ‖e‖²`）—— 因为块内多普勒**相互抵消**（块稀疏 ⇒ 块心附近是"谷"）；
③ **角度维**用**提升变换** `d = L·H·e` 把突发稀疏**转成**传统块稀疏，再取支撑。

⇒ ⇒ **「块内抵消 ⇒ 用取谷定块心」是一个我们没有用过的机制**；**提升变换**（把突发稀疏转块稀疏）同理（X-165）。
⇒ ⇒ 与我们的关系：我们在**时延行**上判激活（行内多普勒集合），他们在**多普勒维**上用块谷 ⇒ **两者作用在不同维度，可叠加而非竞争** ⇒ ⇒ **可写进相关工作**（N-131）。

---

## 1. 本篇做了什么（一段话）

给出 **OTFS  Massive MIMO 的下行信道估计**框架：先证明 OTFS 大规模 MIMO 信道具有**时延–多普勒–角度三维结构化稀疏**
（时延维普通稀疏、多普勒维块稀疏且块心在 0、角度维突发稀疏）；再把下行信道估计**化为稀疏信号恢复问题**；
导频设计上是**各天线独立复高斯序列、在 DD 域完全重叠**（非正交）以省开销，导频与数据之间插**两轴护区**；
接收导频可写成**相位补偿的二维周期卷积**（式 22–24，矩阵 `Z_{c,W}`）；算法是 **3D-SOMP**（时延维最大相关 → 多普勒维块谷 → 角度维提升变换）；并分析所需导频开销。**仿真代码公开**在清华 oa.ee（`http://oa.ee.tsinghua.edu.cn/dailingong/publications/publications.html`）。

---

## 2. 与两项目的逐项对照

| 本篇 | D 侧 | E 侧 | 判定 |
|---|---|---|---|
| 式 (23)(24) 的 `Z_c` / `Z_{c,W}`（二维周期卷积 / 块循环拼接） | 我们的 DD 算子与块循环嵌入式导频同型 | 同左 | ★★★ **我们的出处**（X-163） |
| Fig. 4 护区 = (N_g·N_max−1, M_g·M_max−1) | 我们的"发射保护区两轴双侧"（±2k_ν / ±l_τ） | 同左 | ★★★ **同型**（X-163） |
| §IV-A「同一路径子路径同时延」（引 [41]） | 我们的时延行级先验 | 同左 | ★★★ **行级结构的物理依据**（X-164） |
| 角度维（ULA 空间频率 ψ） | 我们无角度维 | 同左 | ★ **我们是其 3D 结构的二维退化版**（X-164、N-134） |
| 导频：分离导频开销 ∝ N_t·N_max·M_max ⇒ 必须嵌入式；再靠**非正交重叠**省开销 | 我们：嵌入式 + 保护区 + 单导频 | 同左 | ★ **两种取舍可对比**（X-166、N-133） |
| 多普勒维用**块谷**定块心；角度维用**提升变换** | 我们未用 | 同左 | ★ 两件可借的工具（X-165、N-131） |
| 理想脉冲：时间维精确、**频率维只近似成立**；矩形脉冲另见 [40] | 我们的脉冲口径（Dirac/矩形） | 同左 | ★ 波形口径的依据（X-167、N-135） |
| 仿真代码公开（清华 oa.ee） | 我们的复现义务 | 同左 | ★ **可复现性来源**（X-167） |

---

## 3. 启发 / 冲突 / 融合

| ID | 内容 |
|---|---|
| **H-90** | **我们最核心的三条建模断言（DD 算子形式、块循环嵌入式导频、两轴护区）在文献里都有同型表述** ⇒ 论文里这些设计可以**引出处**而不是自述 |
| **H-91** | **"块内抵消 ⇒ 取谷定块心"与"提升变换把突发稀疏转块稀疏"**是两件我们没用的工具（若将来做角度维/块结构估计） |
| **C-41** | 本篇是 **DD 域 + 多天线 + 3D 稀疏 + OMP 类**框架 ⇒ 与我们「DD 域 + 结构化先验 + 贝叶斯消息传递」**方法不同但模型同源** ⇒ 引用时须说清是"模型/算子同源，方法不同" |
| **F-48** | **我们的 DD 观测层文献链现在闭合**：TR 38.811/38.901（场景）· **Shen 2019（本篇：DD 算子 + 块循环导频 + 护区 + 3D 结构化稀疏）**· Raviteja 2019（泄漏核）· 刘飞 2021（泄漏核进 FIM）· Gehlot 2026（BCRLB）⇒ 五篇构成"场景 → 算子/布局 → 泄漏 → CRLB"的完整链 |

---

## 4. 落地规划（X-163 … X-167）

| 落点ID | 结论（可写进论文） | 来源 | D 侧落点 | E 侧落点 | 证据等级 | 可否进论文 |
|---|---|---|---|---|---|---|
| **X-163** | **★ 我们的 DD 观测层三件设计在文献里有同型出处**：① 观测写成**二维周期卷积**（`y = Z_{c,r}h_r + v`，`Z_c` 的元素为 `z_{−ℓ',k−k',r}`）；② 多天线用**块循环拼接** `Z_{c,W} = [W Z_{c,−N_t},…,W Z_{c,N_t−1}]`；③ 护区尺寸为 **(N_g·N_max−1, M_g·M_max−1)**（两轴）；且式 (16) 显示**多普勒相位与源格相位可分离**（`e^{j2πν_{s_i}κT_s}` 与 `p_rc(…e^{−j2πψ_{s_i}ℓ_s})`）⇒ ⇒ **这解释了 DD 算子为何不能被二维 DFT 对角化** | 本篇印刷 4210 式 (22)(23)(24) + Fig. 4；印刷 4208 式 (16) | 论文**观测层/方法章**：算子与嵌入式导频的设计**引出处**（不再自述） | E 侧同左 | 文献声称 + 本项目事实（我们实现同型） | 是（**必写**） |
| **X-164** | **★ 行级先验的物理依据有了原文**：**"同一条主要路径的所有子路径具有相同的时延"**（§IV-A，引 [41]），而其**多普勒频率与 AoD 可以各不相同** ⇒ ⇒ 我们的"时延行 = 同一路径的子路径集合"与之同源；且本文还有第三个维度（**角度维**：AoD 扩展小 ⇒ 突发稀疏）⇒ ⇒ **我们的二维 DD 先验 = 本文 3D 结构在角度维退化为单点的二维版本** | 本篇印刷 4205（贡献一）+ 4208（§IV-A） | 论文**先验建模章/引言**：行级结构的动机与"我们是其二维特例"的定位 | E 侧同左 | 文献声称 | 是（**必写**） |
| **X-165** | **★ 两件可借的工具**：① **多普勒维用"取谷"定块心**（块内多普勒相互抵消 ⇒ 块心附近是谷，Algorithm 1 用 `arg min ‖e‖²`）；② **提升变换**把角度维的突发稀疏**转成**传统块稀疏（`d = L·H·e`）⇒ ⇒ 我们若做块结构/角度维估计，这是两条与我们正交的手段 | 本篇印刷 4211（Algorithm 1） | 论文**相关工作/未来工作**（作为可借工具） | E 侧同左 | 文献声称 | 是（可选） |
| **X-166** | **★ 导频取舍可写成对照表**：分离导频因护区随路径支撑增大而**开销 ∝ N_t·N_max·M_max**（天线一多就压不住）⇒ 必须嵌入式；本文再靠**各天线独立复高斯导频、在 DD 域完全重叠**（非正交）省开销，而**我们靠保护区 + 单导频**保可分 ⇒ ⇒ 二者是不同取舍，不是同一件事 | 本篇印刷 4205（§III 末段）+ 4210（贡献二） | 论文**观测层/导频设计**（与我们的 EP 方案对照） | E 侧同左 | 文献声称 | 是（**对照项**） |
| **X-167** | **★ 波形口径与可复现来源**：理想脉冲下"收发波形的正交性质**在时间维精确成立、但在频率维只近似成立**"（印刷 4211 附近，§III/IV 交界）；非理想的实用**矩形脉冲**另见原文 [40] ⇒ ⇒ 我们谈脉冲口径时不能拿理想脉冲的结论代替矩形情形；另本篇**仿真代码公开**在清华 oa.ee ⇒ **可作我们复现对照的来源** | 本篇印刷 4211 文字 + 脚注 1（代码地址） | 论文**波形/口径声明** + 复现对照来源 | E 侧同左 | 文献声称 | 是（口径 + 来源） |

### 不得声称

| ID | 内容 | 来源 |
|---|---|---|
| **N-131** | 不得把本篇的 3D-SOMP 说成与我们**行级门控**同源（他们在**多普勒维**用块谷，我们在**时延行**上判激活 ⇒ 作用维度不同，可叠加而非竞争） | X-165、C-41 |
| **N-132** | 不得混引 **ICC 2019 会议版**（6 页，DOI 10.1109/ICC.2019.8761362）与本 **TSP 版**（14 页，4204–4217）的式号/页码 | §0 抬头 |
| **N-133** | 不得把本篇的**非正交重叠导频**当作我们嵌入式导频的做法（我们用**保护区 + 单导频**） | X-166 |
| **N-134** | 不得把本篇的**角度维**结论（突发稀疏、提升变换、ULA 空间频率）直接搬到我们的**二维 DD 域**（我们无角度维） | X-164 |
| **N-135** | 不得把理想脉冲下的结论（正交性时间维精确、频率维近似）当作**矩形脉冲**下的结论（另见原文 [40]） | X-167 |

---

## 5. 用户批注要点（★ 显式登记：批注是本篇的首要阅读依据）

来源：`01_论文原文/用户批注版/LIT-E-022_annotated_…pdf`（作者「人心难测」，**58 条**：Highlight / Underline / FreeText）。

| 批注位置 | 批注（用户） | 对应的原文要点 | 落到本篇的哪一条 |
|---|---|---|---|
| p1 Highlight | 「exhibits 3D-structured sparsity: normal sparsity along the delay dimension, block sparsity along the Doppler dimension, and burst sparsity along the angle dimension」 | 摘要的 3D 结构化稀疏 | §0.3、X-164 |
| p2 FreeText | **「出发角」** | 角度维 = AoD（ULP 的物理来源） | X-164、N-134 |
| p2 Underline + FreeText | **「相位补偿二维周期卷积」** | 贡献二：接收导频 = 相位补偿的二维周期卷积 | **X-163** |
| p2 Highlight | 「of different antennas are independent complex Gaussian random sequences, which overlap to reduce the overall pilot overhead. By inserting guard intervals between pilots…」 | 贡献二：非正交 + 重叠导频 + 护区间隔 | X-166、N-133 |
| p2 Highlight | 「ited, the 3D channel is sparse along the delay dimension」/「…than the system bandwidth, the 3D channel is block-sparse…」/「spread of a path at the BS is usually small…」 | 三个维度的三种稀疏机制 | §0.3、X-164 |
| p4 Underline | 「erty of transmit/receive waveform exactly holds along the time dimension but only approximately holds along the frequency dimension. This is different from the cases with ideal waveform [34] and rectangular waveform [40].」 | 理想脉冲 vs 矩形脉冲 | X-167、N-135 |
| p5 Highlight + FreeText | **「同一条主要路径中的所有子路径具有相同的时延，但多普勒和角度可以不同」** | §IV-A 子路径分解（引 [41]） | **X-164** |
| p6 Highlight | 「D is restrictive for practice」 | 分离导频方案在实践中不可行 | X-166 |
| p7 FreeText | **「提出非正交重叠导频设计，降低导频开销」**/「不再要求不同天线的导频相互正交，而是允许它们在 DD 域完全重叠」 | 贡献二 | X-166、N-133 |
| p8 FreeText | 「时延平面上的所有多普勒和角度相关性进行累积」/「自适应块稀疏搜索」/「突发稀疏搜索」 | Algorithm 1 的三步（相关累积 → 块谷 → 提升变换） | X-165 |

---

## 6. 阅读边界（明示）

- 本轮**逐页渲染核对**了 PDF p1–p2（贡献列表与 3D 稀疏）、p4（理想/矩形脉冲口径）、p5（式 14–16 与 §IV-A 子路径分解）、
  p7–p8（式 22–24、Fig. 4 护区、Algorithm 1）；**未逐式推导**：式 (17)–(21)（DDA 域展开与多天线块循环的中间步）、
  §V 的数值实验与 §VI 结论。**Fig. 1–3 未逐图读数**（只读了正文与图题）。
- 抽取文本**丢希腊字母与部分上下标**（`pdftotext` 对本 PDF 的中文/符号字体报 Adobe-GB1 CMap 错误）⇒ **公式一律以渲染页为准**。
- 本篇的**批注只提取了文本与高亮覆盖的原文**，**未逐条核对批注锚点坐标**；批注与正文冲突时**以原文为准**。

---

## 7. BibTeX 与引用措辞

```bibtex
@article{shen2019otfsmassivemimo,
  author  = {Wenqian Shen and Linglong Dai and Jianping An and Pingzhi Fan and
             Robert W. Heath Jr.},
  title   = {Channel Estimation for Orthogonal Time Frequency Space ({OTFS})
             Massive {MIMO}},
  journal = {IEEE Transactions on Signal Processing},
  volume  = {67}, number = {16}, pages = {4204--4217}, year = {2019}, month = aug,
  doi     = {10.1109/TSP.2019.2919411},
  note    = {同课题会议前身: IEEE ICC 2019, pp. 1--6, DOI 10.1109/ICC.2019.8761362（式号体系不同，不可混引）。
             本库权威副本: 01_论文原文/LIT-E-022_shen2019_3D_structured_sparsity.pdf；
             另有用户批注版 01_论文原文/用户批注版/LIT-E-022_annotated_*.pdf。
             深读规划: 08_逐篇深读与落地规划/LIT-E-022_Shen2019_深度精读与落地规划.md}
}
```

**正文措辞**

- 中文（算子/导频出处）：*"在 DD 域，接收导频可写成相位补偿的二维周期卷积 \(y = Z_{c,W}h + v\)，其中 \(Z_{c,W}\) 由各天线的卷积矩阵块循环拼接而成，护区在多普勒维与时延维分别取 \(N_gN_{\max}-1\) 与 \(M_gM_{\max}-1\) [Shen et al., IEEE TSP, 2019, 式 (23)(24)]。"*
- 中文（行级先验的动机）：*"OTFS 大规模 MIMO 信道在时延–多普勒–角度三个维度具有不同的结构化稀疏；同一条主要路径的所有子路径具有相同的时延，而多普勒频率与出发角各不相同 [Shen et al., 2019, §IV-A]。我们的二维 DD 先验即为该三维结构在角度维退化为单点后的版本。"*
- 英文：*"In the delay-Doppler domain the received pilots form a phase-compensated two-dimensional periodic convolution, \(y = Z_{c,W}h + v\), with the per-antenna convolution matrices concatenated in a block-circulant fashion [Shen et al., IEEE TSP, 2019, Eqs. (23)–(24)]. The subpaths of one dominant path share the same delay while their Doppler frequencies and angles of departure differ, which is the physical basis of our row-level prior."*
