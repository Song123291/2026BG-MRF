# LIT-E-003 · Song et al. 2023（IEEE Comms. Lett.）· 深度精读与落地规划

> **文献**：Y. Song, C. Zhang, F. Saggese, X. Lu, Z. Wang, Z. Zhu,
> "Hybrid Message Passing Channel Estimation Algorithm for Massive MIMO-OFDM Systems",
> *IEEE Communications Letters*, vol. 27, no. 6, pp. 1584–1588, June 2023.
> **DOI**：**10.1109/LCOMM.2023.3268819**
>
> **本地原文**：`SHARED_LITERATURE/01_论文原文/LIT-D-002_song2023_hmp_btsgm.pdf`
> SHA-256 `b476ea7488e106aa601c19da4e8c74f57f2878d4b78d4f801ce3b7c4a8be6a78`，2 361 055 字节，**5 页**
> ⚠ **本篇与 LIT-D-002 是同一篇**（同一个 PDF 字节），只是此前按"D 盘冻结件"与"E 盘文献"两个编号各登记了一次。
> 另有逐字节相同的第二副本：`项目迁移/results/STRUCTURE_GAIN_MECHANISM_20261021/R0/REVIEW_20261021/references/Song_2023_CL_HMP_BTSGM.pdf`（同 SHA、同字节、只读）。
>
> **渲染核对图**：`07_抽取文本_辅助/渲染图_LIT-E-003/p0001…p0005.png`（本轮新增，WinRT 逐页渲染）
> **抽取文本（仅作检索入口）**：`07_抽取文本_辅助/song2023_hmp_b_tsgm.txt`（pdftotext；**该 PDF 的抽取文本空格全部丢失、公式严重字符化**，不可直接引用）
>
> **既有笔记**：`02_逐篇精读笔记/03_song2023_hmp_b_tsgm.md`（320 行，7 节）——**本篇深度精读发现该笔记有两处实质公式抄录错误，已更正（见 §2）**。
>
> **证据等级约定**：**文献声称** / **本项目实测** / **冻结** / **待验证** / **待裁**。

---

## 0. 先说三件"上一轮记错了、这一轮核实清楚"的事

本篇的价值不在"又一个先验"（既有笔记已覆盖大部分），而在**三处归属与抄录的更正**——它们直接影响论文的相关工作章与本项目的引用纪律。

### 0.1 ★ 更正一：arm E 的先验出处**不是**"两篇论文的杂交"（`C2_LITERATURE_PROVENANCE` 结案）

| 时间 | 记录 | 判定 |
|---|---|---|
| 2026-10-16 | `BTSGM_UAMP_WINDOW_20261016/PROTOCOL.md:26-29`：「列开关来自 arXiv:1811.03316（Kuai 等，STCS，TWC 2019）…⇒ 本轮 arm E 是**两篇论文的杂交**，历史记录的单一出处表述不成立」 | **基于 arXiv/TWC 版本**，未核 CL 版原文 |
| 2026-10-21 | `项目迁移/results/STRUCTURE_GAIN_MECHANISM_20261021/R0/R0_FACTS.md:113-114`：「**2023 CL 论文不在本机磁盘上**…其内容**在此处未经验证**」；:124-127 按"必然"字样**撤回**"杂交"说法 | 撤回正确，但**理由是"未验证"不是"已验证"** |
| 2026-10-21 | `R0/REVIEW_20261021/REVIEW_AND_VERDICT_ZH.md:36`：「原附件就在用户此前提供的路径，已读取第 2 页式(6)–(10)：**包含逐列 Bernoulli 开关、强弱双高斯及列内 MC**」 | 结论正确 |
| 2026-10-21 | `R0/SOURCE_CONFLICTS.csv:3` → `C2_LITERATURE_PROVENANCE` 状态 `UNRESOLVED_NEXT_ROUND_ACTION`，下一轮动作＝"取得 2023 CL 论文，比对其先验式与实现" | **本轮完成该动作** |

**本轮核对结论（逐页渲染核对）**：
- 本篇（CL 2023）**第 2 页式 (6)** 就是
  `p(h_{l,n}|t_l,s_{l,n},ϑ_l,v_l) = δ(t_l)δ(h_{l,n}) + δ(1−t_l)[δ(s_{l,n})CN(h;0,v_l^{−1}) + δ(1−s_{l,n})CN(h;0,ϑ_l^{−1})]`，
  **含逐列 Bernoulli 开关**；式 (7) 是列级先验 `p(t_l)=γ_l^{t_l}(1−γ_l)^{1−t_l}` + `p(γ_l)=Be(γ_l;g_l,q_l)`；式 (8)–(10) 是**列内 MC**（链沿 n 方向）；式 (11) 转移概率的 Beta 先验；式 (12) `p(ϑ_l)=Ga(ϑ_l;ε_l,η_l)`、`p(v_l)=Ga(v_l;α_l,β_l)`。
- ⇒ **列开关 + 强弱双高斯 + 列内 MC 三件套，本篇一篇全有**。arm E 的模型（`btsgm_prior.m:8-9`：`vs=[p.vs p.vl]; T=[1-p.p10 p.p10; p.p01 1-p.p01]; pi=[1-p.p10 p.p10]`）与本篇式 (9)(10) **逐项对应**（`p10=Pr(s_n=1|s_{n−1}=0)`、`π=[1−p10, p10]`）。
- ⇒ **"arm E 是两篇论文杂交"这一表述不成立，应正式结案**（此前只按"必然"字样撤回，未给出正面结论）。
- ⇒ 唯一仍成立的"跨篇"事实是：**HMP 消息规则（式 15–38、Algorithm 1）的完整推导出自前作 TWC 版**（arXiv:2212.13407），本篇是其浓缩版（本篇参考文献 [6] 即该前作）。

**同时纠正一条错误的"未在磁盘上"记录**：`R0_FACTS.md:113-114` 说 CL 论文不在本机磁盘上 —— 实测**在**（`R0/REVIEW_20261021/references/Song_2023_CL_HMP_BTSGM.pdf`，与库内 PDF 同 SHA、同字节）。⇒ 该条历史记录的事实前提是错的，应在结案记录里注明。

### 0.2 ★ 更正二：常设 Skill 规则把两篇论文的式号混为一谈

`.claude/skills/standard-extraction/SKILL.md:58` 现写：

> **式号要抄准**：B-TSGM 论文是 arXiv:2212.13407 (TWC 2024)，**式号是 (14)–(18)，不是 (6)–(10)**。

**该规则对 TWC 版成立、对本篇（CL 版）不成立**。本篇的式号体系是：先验模型 **式 (6)–(12)**、联合 PDF 分解 **(14)**、消息规则 **(15)–(38)**、Algorithm 1。**先验就是 (6)–(12)**，其中 MC 就是 (8)–(10)。⇒ 两篇论文**同号不同物**（TWC 版 (14)–(18) 是先验、CL 版 (14) 是联合 PDF）。

⇒ **建议替换文本**（**本轮未改，等用户确认**）：
> **式号要抄准**：Song 有两篇，**先分清是哪一篇**——
> `IEEE TCOM/CL 版`：`IEEE Commun. Lett. 27(6):1584-1588, 2023`（DOI 10.1109/LCOMM.2023.3268819）＝ **B-TSGM 模型出处**，先验在**式 (6)–(12)**、联合 PDF (14)、消息 (15)–(38)；
> `arXiv:2212.13407 / IEEE TWC 23(5):4596-4609, 2024` ＝ **HMP 规则完整版**，先验在 (14)–(18)。
> 引用任何式号前必须**先确认版本**，两篇不可混用式号。

### 0.3 ★ 更正三：既有笔记 `03_song2023_hmp_b_tsgm.md` 有两处**实质公式抄录错误**（已回原文更正）

| 位置 | 笔记原写 | 原文（渲染页核对） | 性质 |
|---|---|---|---|
| 式 (9)（笔记 L89-94） | `p(s_{l,n}\|s_{l,n−1}) = (1−p_l^{01})^{1−s_{l,n−1}}(p_l^{01})^{s_{l,n−1}}`（s_{l,n−1}=0 分支）<br>`(p_l^{10})^{1−s_{l,n−1}}(1−p_l^{10})^{s_{l,n−1}}`（s_{l,n−1}=1 分支） | `p(s_{l,n}\|s_{l,n−1}) = (1−p_l^{10})^{1−s_{l,n}}(p_l^{10})^{s_{l,n}}, s_{l,n−1}=0`<br>`(p_l^{01})^{1−s_{l,n}}(1−p_l^{01})^{s_{l,n}}, s_{l,n−1}=1` | **指数挂在错的状态上**（应为 s_{l,n}）+ **两分支的 p 符号互换** ⇒ 照抄会得到反向转移 |
| 式 (35)（笔记 L125-131） | `ε̂_l=ε_l+Σ B_{l,n}`；`η̂_l=η_l+Σ B_{l,n}(|μ̂^L|²+ξ̂^L)`；`α̂_l=α_l+Σ C_{l,n}`；`β̂_l=β_l+Σ C_{l,n}(|μ̂^S|²+ξ̂^S)` | `ε̂_l=ε_l+Σ B_{l,n}/β_{l,n}`；`η̂_l=η_l+Σ (B_{l,n}/β_{l,n})(|μ̂^L_{l,n}|²+ξ̂^L_{l,n})`；`α̂_l=α_l+Σ C_{l,n}/β_{l,n}`；`β̂_l=β_l+Σ (C_{l,n}/β_{l,n})(|μ̂^S_{l,n}|²+ξ̂^S_{l,n})` | **丢了权重因子 1/β_{l,n}**（β 是信念归一化常数）⇒ 照抄会得到**错误量纲的更新**（少了除以信念权重） |

两处均已在 `02_逐篇精读笔记/03_song2023_hmp_b_tsgm.md` 中就地更正并标注核对来源（渲染页 p0002 / p0004）。

### 0.4 相关工作地图的两处引用冲突（本篇参考文献为准）

| 位置 | 现写 | 本篇参考文献/元数据 | 判定 |
|---|---|---|---|
| `SHARED_LITERATURE/03_横向综合/30_related_work_map.md:53` | Kuai 等，"IEEE TWC 2019 (19(11):6772-6783)" | 本篇参考文献 [8]：「X. Kuai, L. Chen, X. Yuan, A. Liu, "Structured turbo compressed sensing for downlink massive MIMO-OFDM channel estimation," **IEEE Trans. Wireless Commun., vol. 18, no. 8, pp. 3813–3826, Aug. 2019**」 | **地图错**；bib（`references.bib:112-120`，18(8):3813–3826）**对** |
| `SHARED_LITERATURE/03_横向综合/30_related_work_map.md:45` | "IEEE TWC 2023（arXiv:2212.13407）" | bib：`IEEE TWC 23(5):4596-4609, **2024**` | **地图年份错**（本篇参考文献 [6] 标的是 arXiv 2022 预印本） |

---

## 1. 论文做了什么（一段话 + 三个结构）

**massive MIMO-OFDM 的 ADD 域信道有三种取值：零 / 非零 / 近零（near-zero）**。
- BG 模型（Bernoulli-Gaussian）只能刻画"零 + 非零"；
- TSGM（两状态高斯混合）只能刻画"非零 + 近零"；
- 本文提出 **B-TSGM（Bernoulli two-state Gaussian mixture）**：用列级 Bernoulli 变量 `t_l` 表示"这一列（时延 tap）是否全零"，用逐元素两状态 `s_{l,n}` 表示"非零 vs 近零"，用 **Markov 链**刻画列内元素间的相关；并用 **HMP（Hybrid Message Passing）规则**（BP + 均值场混合）在 STCS 框架下实现。

**三个结构（写论文时的骨架）**：
1. **两层离散结构**：列级 `t_l`（粗，时延 tap 粒度）× 元素级 `s_{l,n}`（细，角域 bin 粒度）。
2. **超参三层**：转移概率 `p_l^{01},p_l^{10}` ~ Beta；活动率 `γ_l` ~ Beta；两分量**精度** `ϑ_l, v_l` ~ Gamma。
3. **消息三段**（Algorithm 1）：Part1 Right（似然 → h）→ Part2 MC（沿 n 的前向/后向消息）→ Part3 Left（s→f→t→f）。

---

## 2. 逐节深读（公式编号照抄 CL 版，页码为原文页）

### 2.1 系统模型与观测（式 1–5，p.2）

- BS ULA `N` 天线，`P` 个导频子载波，`M` 条训练序列，SCM 信道（Table I：N=256、P=64、fc=2 GHz、Δf=15 kHz、NumPaths=6）。
- 观测：`y_p^f = X_p h_p^f + ω_p^f`，`ω ~ CN(0, σ_w² I)`（**AWGN**）。
- 频域 → ADD 域：`H^d = F^H H^f B^*`，`F`（N×N）是**虚拟角域 DFT**，`B`（P×P）= `[F^H_{P×L} 0_{P×(P−L)}]` 是**部分 DFT 时延矩阵**（L = 最大时延扩展）。
- 令 `A = X F`，则 `Y^d = A H^d + Ω^d`（式 4），`Ω^d = Ω^f B^*`。

> **★ 与本项目的可比性**：本项目目标观测模型 `Y = A H + W`（`H ∈ C^{M×N}`）**形式完全一致**；差别在 `A`：
> 本文的 `A = XF` 是 **partial-DFT 结构**（FFT 可 O(N log N) 初始化）；本项目的 `A` 是 **OTFS 嵌入式导频算子 / 压缩测量矩阵，不是 DFT 结构** ⇒ 复杂度里 O(N log N) 那一项**不可迁移**（既有笔记 P2-4 已记，本轮复核成立）。

### 2.2 B-TSGM 概率模型（式 6–12，p.2–3）★核心

**(6)** `p(h_{l,n}|t_l,s_{l,n},ϑ_l,v_l) = δ(t_l)δ(h_{l,n}) + δ(1−t_l)[δ(s_{l,n})CN(h;0,v_l^{−1}) + δ(1−s_{l,n})CN(h;0,ϑ_l^{−1})]`

- `t_l`：**列级**二值（`t_l=1` 该列非零，`t_l=0` 该列全零）；
- `s_{l,n}`：逐元素二值（`s_{l,n}=1` 非零，`s_{l,n}=0` 近零）；
- **`v_l` = 非零元素的精度**（方差 = `v_l^{−1}`），**`ϑ_l` = 近零元素的精度**（方差 = `ϑ_l^{−1}`）。
  ⚠ 注意方向：Song 的"非零 ↔ **小**方差 ↔ **大**精度"；而 E 侧项目模型是 `ρ·CN(0,v_s) + (1−ρ)·CN(0,v_l)`（`v_s` 小方差、`v_l` 大方差、`ρ` 对应小方差分量）⇒ **口径相反：论文是精度、项目是方差**（见 §2.3 与 X-22）。

**(7)** `p(t) = Π_l p(t_l) = Π_l γ_l^{t_l}(1−γ_l)^{1−t_l}`，`p(γ_l) = Be(γ_l; g_l, q_l)`
**(8)** `p(s) = Π_l [ p(s_{l,1}) Π_{n=2}^N p(s_{l,n}|s_{l,n−1}) ]`
**(9)** `p(s_{l,n}|s_{l,n−1}) = { (1−p_l^{10})^{1−s_{l,n}}(p_l^{10})^{s_{l,n}}, s_{l,n−1}=0 ; (p_l^{01})^{1−s_{l,n}}(1−p_l^{01})^{s_{l,n}}, s_{l,n−1}=1 }`
　（`p_l^{01} ≜ Pr(s_{l,n}=0|s_{l,n−1}=1)`，`p_l^{10} ≜ Pr(s_{l,n}=1|s_{l,n−1}=0)`；**方向 n−1 → n，沿角域 bin 索引**）
**(10)** `p(s_{l,1}) = (p_l^{10})^{s_{l,1}}(1−p_l^{10})^{1−s_{l,1}}` ⇒ **`Pr(s_{l,1}=1) = p_l^{10}`**
**(11)** `p(p_l^{01})=Be(p_l^{01};c_l,d_l)`，`p(p_l^{10})=Be(p_l^{10};e_l,f_l)`
**(12)** `p(ϑ_l)=Ga(ϑ_l;ε_l,η_l)`，`p(v_l)=Ga(v_l;α_l,β_l)` —— **Gamma 直接作用在精度上**（这就是闭式更新的来源）

### 2.3 因子图与消息规则（式 13–38 + Algorithm 1，p.3–4）

- **(13)** `h_l^{pri} = h_l + η_l`，`η_l ~ CN(0, v_l^{pri} I)` —— 把 LMMSE 模块（STCS Module A）的外信息建模成 AWGN 观测。
- **(14)** 联合 PDF 分解 `p(H^d,s,ϑ,v,t,γ,p^{10},p^{01}|Y^d) ∝ Π_l {f_ϑ f_v f_t} Π_n {f_{B_{l,n}} f_{g_{l,n}}} f_γ f_{p01} f_{p10} f_{d_{l,1}} Π_{n≥2} f_{d_{l,n}}`。
- **Fig. 2 因子图**三分区：Right part（似然）、MC part（链）、Left part（B-TSGM）。
- **(15)** `m^{BP}_{f_{B_{l,n}}→h_{l,n}} = CN(h_{l,n}; h_l^{pri}, v_l^{pri})`
- **(16)** `m^{BP}_{f_{g_{l,n}}→s_{l,n}}(s_{l,n}) = π̄_{l,n}δ(1−s_{l,n}) + (1−π̄_{l,n})δ(s_{l,n})` —— **HMP 规则**：BP 边给出对数形式，MF 边给出线性形式，两者混合。
- **(17)** `π̄_{l,n}` 与 `tmp^L / tmp^S`（含 `ψ(x) ≜ ln x − 1/(2x) − ξ_{l,n}`）
- **(18)–(24)** MC 段前向/后向消息 `λ^↓, λ^↑` 与常数 `c_1..c_4`（式 21：`c_1=exp{⟨ln(1−p_l^{01})⟩}`、`c_2=exp{⟨ln p_l^{10}⟩}`、`c_3=exp{⟨ln(1−p_l^{10})⟩}`、`c_4=exp{⟨ln p_l^{01}⟩}`）
- **(25)** 转移概率的 Beta 信念更新 `(ê_l,f̂_l,ĉ_l,d̂_l)`
- **(26)–(29)** Left part：`π̄_{l,n}`、`ξ_{l,n}`（`ξ̄` 的定义与 `Ψ` 函数）
- **(30)** **`m^{MF}_{f_{t_l}→t_l}(t_l) = δ(1−t_l)exp{ln γ_l} + δ(t_l)exp{ln(1−γ_l)}`** —— **列开关走的是均值场（MF）边**，元素级 `s` 走 BP 边。**这就是 "Hybrid" 的确切含义**（混合 BP + MF，不是 MP 与 EM 的混合）。
- **(31)** `B_{t_l} = exp{ln γ_l} / ( exp{ln γ_l} + exp{ln(1−γ_l)} Π_n (1−ξ_{l,n})/ξ_{l,n} )`
- **(32)** `ĝ_l = g_l + B_{t_l}`，`q̂_l = q_l + (1−B_{t_l})` —— **Beta 软计数**
- **(33)–(34)** `ξ_{l,n}` 的更新（`Ψ` 函数形式）
- **(35)** `ε̂_l = ε_l + Σ B_{l,n}/β_{l,n}`，`η̂_l = η_l + Σ (B_{l,n}/β_{l,n})(|μ̂^L_{l,n}|²+ξ̂^L_{l,n})`；`α̂_l = α_l + Σ C_{l,n}/β_{l,n}`，`β̂_l = β_l + Σ (C_{l,n}/β_{l,n})(|μ̂^S_{l,n}|²+ξ̂^S_{l,n})` —— **闭式 Gamma 更新（精度口径）**
- **(36)** `A_{l,n},B_{l,n},C_{l,n},β_{l,n},ξ̂^L,μ̂^L,ξ̂^S,μ̂^S` 的定义（`ξ̂^L = (v^{pri−1} + ε̂/η̂)^{−1}`、`ξ̂^S = (v^{pri−1} + α̂/β̂)^{−1}` ⇒ **精度相加**，再次印证精度口径）
- **(37)** `b(h_{l,n}) = [A_{l,n}δ(h_{l,n}) + B_{l,n}CN(h;μ̂^L,ξ̂^L) + C_{l,n}CN(h;μ̂^S,ξ̂^S)]/β_{l,n}` —— **三分量信念**（零 / 非零 / 近零）
- **(38)** 输出 `h_l^{post}`、`v_l^{post}`
- **Algorithm 1**（17 行，单层 while 固定点迭代，**无外层 EM**）：Part1（式 17）→ Part2（式 20、24、6/7 行、25）→ Part3（式 27、29、31、32、34、36、35、38）

### 2.4 复杂度（p.5）

> "Due to the lack of matrix inversions, the complexity of the proposed Algorithm 1 is mainly concentrated on matrix multiplication operations, which are `NP` per iteration. The partial DFT training matrix `A` can be initialized by an FFT, with complexity `O(N log N)` and storage complexity `O(N)`. Hence, the overall complexity is approximately **`O(N log N + T·NP)`**… This complexity is the same as STCS [8], while lower than that of the AMP algorithm, the latter being equals to `O(N log N + T·MNP)` [7]."

⇒ **HMP 便宜的原因是"不做矩阵求逆"**（AMP 的 `A^T(AA^T)^{−1}` 需要 P×P 求逆）。
⚠ **可迁移性**：只有 `T·NP` 这一项对我们有意义；`O(N log N)` 依赖 `A` 是 partial DFT，我们不是。

### 2.5 仿真（Table I + Fig. 3，p.5）

- 场景：SCM urban macro / suburban macro / urban micro；训练矩阵 **PDFT-RP**（partial DFT + 随机置换）。
- 初值：`{ε_l=η_l=1}`、`{α_l=1, β_l=0.01}`、`{ε_l=f_l=c_l=d_l=g_l=q_l=1}`、`λ^↑_{l,N}=1/2`、`π̄_{l,n}=1/2`；信念初值同先验。
- 指标 `NMSE = ‖Ĥ^d − H^d‖²₂/‖H^d‖²₂`；**100 次蒙特卡洛平均**。
- 基线：**AMP-NNSPL-DD [7]**（简称 AMP）与 **STCS-delay-support [8]**（简称 STCS）。
- **Fig. 3(a)**：HMP 收敛最快（三个场景）。
- **Fig. 3(b)**（M=103）：urban micro 下 HMP 全区间最优（该场景**近零元素幅度约为其他场景 3 倍**）；高 SNR 段 HMP 与 AMP 几乎相同；低 SNR 段 HMP 优于基线。
  ⚠ 原文自陈：**"STCS oscillates as the SNR increases due to the mismatch between the actual channel and the BG probability model employed, which neglects the near-zero elements."**
- **Fig. 3(c)**（SNR=10 dB）：**M < 70 时 AMP 优于 HMP**（"due to the average operation performed [7]"）；M 增大后 HMP 在所有场景最优。

### 2.6 结论章（p.5）

B-TSGM 更准确刻画 ADD 域信道；HMP-B-TSGM 在"训练序列充足"时 NMSE 最好且复杂度不高；未来工作是推广到其他稀疏结构信道。

---

## 3. 与本项目的逐项对照（把"ADD 域 ↔ DD 域"的映射写死）

| 论文（B-TSGM，ADD 域） | 本项目 D/E 侧主模型（DD 域） | 判定 |
|---|---|---|
| 列 `l` = ADD 矩阵的一列 = **一个时延 tap** | 行 `d` = DD 矩阵的一行 = **一个时延格** | **语义同构**（粒度都是"时延"） |
| `t_l` ~ Bernoulli(γ_l)，`γ_l` ~ Be(g_l,q_l) | `t_d` ~ Bernoulli(γ_d)，`γ_d` ~ Be(a_{γ,d},b_{γ,d}) | **同构**（E 侧 `00_dd_research_idea.md:126-134`；D 侧行级先验是 Tang WCNC'25 式，非 Bernoulli） |
| `s_{l,n}`：逐元素两状态（零/非零/近零三分量信念，式 37） | **无显式元素级标签**；用数值责任权重 `w^(s), w^(l)` 边缘化 | **项目主动简化**（E 侧 `08_dd_uamp_bgm_full_derivation.md:1247-1248`） |
| MC 沿 **n**（角域 bin）方向，链转移 `p_l^{10}, p_l^{01}` | MC **不引入**（E 侧 `11_baseline…md:463-464` 明令禁止 Markov）；D 侧 arm E 把链**映到多普勒方向**（`mx_btsgm_arm.m:16-20`，40 时延列 × 21 多普勒格，链沿 k=−10..10） | **两侧口径不同**：E 侧禁用、D 侧是自觉改编 |
| `ϑ_l, v_l` = **精度**，Gamma 在精度上 ⇒ 闭式更新（式 35） | `v_s, v_l` = **方差**，Gamma 在方差上 ⇒ 后验是 **GIG**，**无闭式解**，走辅助目标 + MAP 正根（E 侧 `11_baseline…md` §7） | **参数化相反**（既有笔记 §2.3 判断成立，本轮复核成立） |
| 无显式混合权重（两状态由 `s` 决定） | `ρ ~ Be(1,1)` **全局共享**混合权重 | **项目新增**（边缘化的必然产物） |
| STCS Module A = LMMSE；Module B = 概率模型 + MP | Module A = **UAMP**；Module B = **BP–MF 先验模块** | **同构**，但我们处理 K×N 矩阵而非单列 |
| 复杂度 `O(N log N + T·NP)` | `A` 非 DFT ⇒ 只有 `T·NP` 可比 | **部分可迁移** |

---

## 4. 启发 / 冲突 / 融合

### 4.1 启发（H）

| ID | 内容 | 对我们的用处 |
|---|---|---|
| **H-08** | **零/非零/近零三取值**是本文的核心洞察（BG 漏掉近零 ⇒ STCS 振荡） | 我们的 `t_d`（行零）+ 双高斯（近零/非零）**正是同一结构** ⇒ 定位句："本项目模型是 B-TSGM 的边缘化简化版" |
| **H-09** | 列开关走 **MF 边**、元素态走 **BP 边**（式 30 vs 16） | 我们的 BP–MF **同名同实**（行级 t_d 走 MF 证据、元素责任权重数值化）⇒ 方法章可直接引"混合 BP/MF 消息规则"的出处 |
| **H-10** | 单层固定点迭代、**无外层 EM**（Algorithm 1） | 与我们"BP–MF 混合固定点更新，不设置外层 EM"完全一致 ⇒ **迭代骨架合法性可直接引用本文**（比引 TWC 前作更轻） |
| **H-11** | **模型失配 ⇒ 迭代振荡**（BG 忽略近零 ⇒ STCS 随 SNR 升高振荡） | 振荡必须列为**失效模式监测项**；我们的阻尼调度必须保留 |
| **H-12** | **少观测时平均法更强**（M<70 时 AMP 优于 HMP，因平均操作） | 低 SNR/少导频工况必须加"平均型 LS/AMP"对照臂 |
| **H-13** | 复杂度 `O(N log N + T·NP)`，且"**不做矩阵求逆**"才是便宜的原因 | 我们的 BP–MF/UAMP 链同样不做 P×P 求逆 ⇒ 可引用 |
| **H-14** | 三分量信念 `b(h)=[Aδ(h)+B·CN(μ̂^L)+C·CN(μ̂^S)]/β`（式 37） | 与我们的"三分量信念"说法同源（E 侧 P1-8 已登记） |

### 4.2 冲突（C）

| ID | 冲突内容 | 处置 |
|---|---|---|
| **C-13** | **精度 vs 方差口径**（论文 Γ 在精度上 ⇒ 闭式；我们在方差上 ⇒ GIG） | 已由 E 侧 §7 正确处理（辅助目标 + MAP 正根），**不照抄式 (35)**；论文里须声明这是方法代价（X-22） |
| **C-14** | **显式元素标签**：论文有 `s_{l,n}`；我们**没有**（边缘化 + 数值责任权重） | E 侧明令禁止显式标签与 Markov ⇒ 论文中必须写清"边缘化"这一步，并说明代价（失去闭式解） |
| **C-15** | **域与轴语义不同**：论文是 ADD（角-时延），链沿角域 bin；我们是 DD（时延-多普勒），E 侧无角度维 | 不得把本文结论直接搬到 DD 域（N-15） |
| **C-16** | **出处表述**：历史上写成"两篇杂交" | 已结案（§0.1）；不得复活（N-12） |
| **C-17** | **常设规则**（SKILL.md:58）把两篇论文式号混为一谈 | 登记为待用户确认的规则更正（§0.2） |

### 4.3 融合（F）

| ID | 内容 |
|---|---|
| **F-05** | **先验层级谱系**再补一环并**闭合**：元素级两分量混合（Ouchikh 式 20）→ **列级 Bernoulli + 元素级两状态 + MC + 精度口径（Song CL 2023 式 6–12）** → 格点级共享方差 + 行/组稀疏（Srivastava 式 36/37）→ 行级门控 + 精度口径（Song Eq.32/35 —— **注意这是同一篇的另一组式子，见 §0.2 的版本口径**）→ UAMP 分层超参（Yang）→ 本项目行级 t_d + 方差口径 Gamma ⇒ **本项目位于"行级 + 方差口径"这一末端**，且是 **B-TSGM 的边缘化简化版** |
| **F-06** | **"结构化 vs 平均"的分工被文献正面确认**：平均型 AMP 在少观测时更强，结构化 MP 在多观测时更强 ⇒ 我们的对照臂设计必须有"少观测"工况 |
| **F-07** | **失配 ⇒ 振荡**是跨文献的通用失效模式（Song 观察 + 我们既有阻尼设计）⇒ 列为常设监测项 |

---

## 5. 落地规划（X-17 … X-24）

| 落点ID | 结论（可写进论文） | 来源 | D 侧落点 | E 侧落点 | 证据等级 | 可否进论文 |
|---|---|---|---|---|---|---|
| **X-17** | **arm E 的先验可归属到本篇**（式 6–12：逐列 Bernoulli 开关 + 强弱双高斯 + 列内 MC），HMP 消息规则出自前作 TWC 版；"两篇论文杂交"的说法不成立 | 本篇式 (6)–(12) 渲染核对 + `R0/REVIEW_20261021/REVIEW_AND_VERDICT_ZH.md:36` + `R0/SOURCE_CONFLICTS.csv:3` | `项目迁移/results/STRUCTURE_GAIN_MECHANISM_20261021/R0/`：给 `C2_LITERATURE_PROVENANCE` **结案**并更正 `R0_FACTS.md:113-114`（CL 论文**在**磁盘上，路径已给） | `03_横向综合/30_related_work_map.md:44-45` 同步（模型出处 vs 规则出处分行写） | 文献声称 + 本项目实测 | 是 |
| **X-18** | **"少观测时平均法优于结构化 MP"** 必须作为对照工况（论文 M<70 时 AMP 优于 HMP） | 本篇 Fig. 3(c) + §V 文字 | `00_research/ALGORITHM_BASELINE.md` 对照工况清单（增"少观测 + 平均型 LS/AMP"） | `01_constraints/00_dd_research_idea.md` §8.3（**P1-6 已登记**，本篇提供第一手证据） | 文献声称 | 是 |
| **X-19** | **模型失配 ⇒ 迭代振荡**（BG 忽略近零 ⇒ STCS 随 SNR 升高振荡）⇒ 振荡列为必测失效模式，阻尼调度必须保留 | 本篇 §V（p.5） | `ALGORITHM_BASELINE.md` / 迭代行为审计（`bgmrf-iter-crb-audit` 系列）增"振荡监测" | `11_baseline_a_uamp_bgm_bp_mf.md` §11 阻尼（**P1-7 已登记**） | 文献声称 + 本项目实测（我们已有阻尼实现） | 是 |
| **X-20** | 复杂度可迁移部分：`O(T·NP)`（**无矩阵求逆**是便宜的原因）；`O(N log N)` 依赖 `A` 是 partial DFT，**我们不可迁移** | 本篇 §V 复杂度段 | 论文复杂度章（注明 A 结构差异） | `03_literature/04_项目启发与映射/20_actionable_for_project.md` **P2-4**（已登记，本轮复核成立） | 文献声称 + 本项目事实 | 是 |
| **X-21** | **本项目模型可定位为"B-TSGM 的边缘化简化版"**：三取值（零/非零/近零）结构同构，但显式元素标签与 MC 被边缘化 | 本篇 §I/§V + 本项目 `00_dd_research_idea.md` §3 | 论文方法章/相关工作章的定位句 | 同左；E 侧 `08_dd_uamp_bgm_full_derivation.md:1247-1248` 的自述可作为该定位的内部依据 | 文献声称 + 本项目事实 | 是 |
| **X-22** | **精度口径 vs 方差口径的方法代价必须显式声明**：论文在精度上得闭式更新；我们在方差上 ⇒ 后验为 GIG、无闭式解、走辅助目标 + MAP 正根 | 本篇式 (12)(35)(36) vs E 侧 `11_baseline…md` §7 | 论文方法章"数值方法与近似边界"小节 | `11_baseline_a_uamp_bgm_bp_mf.md` §7（`08_decisions/12_dd_idea_restructuring_report.md` 已写明该近似边界） | 文献声称 + 本项目事实 | 是（必须写） |
| **X-23** | **本项目最接近"同族异族对照"的实测结论**（D 侧 EXT_BTSGM）：B-TSGM 与 BG+MRF **统计上不可区分但便宜约 130 倍**；0 dB 处 BG+MRF 优 0.43 dB（配对区间 [+0.07,+0.77]，70/70 利好 MRF），5–30 dB 区间全部跨零（10 dB 处 B-TSGM 名义更好 0.127 dB） | D 侧 `项目迁移/experiments/TDLC_SIX_ARM_REPAIRED_RERUN_20261111/report/ext_btsgm/RESULTS_ZH_EXT.md:15-20` | 同左（论文对照表的一行） | 可作为 E 侧立臂的**先验期望**（但 E 侧须自建实现） | **本项目实测**（⚠ 须注明"B-TSGM 参数为历史 W1_E 迁移集、本轮未再标定 ⇒ 不得称 B-TSGM 更好"） | 是 |
| **X-24** | **两篇 Song 论文必须分别引用**：CL 2023 = B-TSGM **模型**出处（式 6–12）；TWC 2024（arXiv:2212.13407）= HMP **规则**完整版（式 14–18） | 本篇参考文献 [6] + bib | `SHARED_LITERATURE/06_文献元数据/references.bib`（两条已并存，字段正确） | `03_literature/06_文献元数据/references.bib` 同 | 文献声称 | 是 |

### 不得声称（随文献增长）

| ID | 内容 | 来源 |
|---|---|---|
| **N-12** | 不得说 arm E 是"两篇论文的杂交"（该说法已按"必然"字样撤回，本轮给出正面结论） | §0.1 |
| **N-13** | 不得把两篇 Song 的式号混用：CL 版先验在 **(6)–(12)**、消息在 (15)–(38)；TWC 版先验在 **(14)–(18)** | §0.2 |
| **N-14** | 不得照抄既有笔记的式 (9)（指数挂在错状态、p 符号互换）与式 (35)（缺 `1/β_{l,n}` 权重）——两处已更正 | §0.3 |
| **N-15** | 不得把 ADD 域（角-时延）的结论当作 DD 域（时延-多普勒）的直接结论；链方向与轴语义都不同 | §3 |
| **N-16** | 不得引用 Kuai 2019 为 "19(11):6772-6783"（应为 **18(8):3813–3826**，以本篇参考文献 [8] 为准）；不得把 TWC 版写成 2023（应为 **2024, 23(5):4596–4609**） | §0.4 |
| **N-17** | 不得声称 arm E 是"完整 HMP 复现"（代码自述即不是：链映到多普勒、方差口径、scalar UAMP） | `mx_btsgm_arm.m:24-25` |

---

## 6. 待用户裁决（三项）

1. **常设 Skill 规则更正**（`.claude/skills/standard-extraction/SKILL.md:58`）——建议按 §0.2 的替换文本改写。**属操作性规则改动，本轮只登记未改**，等确认。
2. **相关工作地图两处冲突**（`SHARED_LITERATURE/03_横向综合/30_related_work_map.md:45` 年份、`:53` Kuai 卷期）——建议直接按本篇参考文献更正（属共享库文档，改动无副作用）。
3. **arm E 的口径适配要不要在论文里声明**——建议声明："B-TSGM 实现采用**方差口径**、链沿**多普勒方向**，属自觉改编，非完整 HMP 复现"（X-24 的配套句）。

---

## 7. BibTeX 与引用措辞

```bibtex
@article{song2023hmpbtsgm,
  author  = {Yi Song and Chuanzong Zhang and Fabio Saggese and Xinhua Lu and
             Zhongyong Wang and Zhengyu Zhu},
  title   = {Hybrid Message Passing Channel Estimation Algorithm for Massive
             {MIMO-OFDM} Systems},
  journal = {IEEE Communications Letters},
  volume  = {27}, number = {6}, pages = {1584--1588}, month = jun, year = {2023},
  doi     = {10.1109/LCOMM.2023.3268819}
}
```

**正文措辞**

- 中文（模型出处）：*"massive MIMO-OFDM 的 ADD 域信道存在零/非零/近零三种取值，Song 等人据此提出 B-TSGM 模型，用列级 Bernoulli 变量刻画时延 tap 的整体稀疏、用列内 Markov 链刻画非零与近零元素的交替，并以混合 BP/均值场消息传递实现 [Song et al., IEEE CL 2023, DOI 10.1109/LCOMM.2023.3268819, 式 (6)–(12)]。"*
- 中文（定位）：*"本文的 DD 域行级两高斯先验可视为 B-TSGM 的边缘化简化版本：保留零/非零/近零三取值结构与行级稀疏假设，但不引入显式元素级标签与马尔可夫链。"*
- 英文：*"Song et al. identified three distinct value levels—zero, non-zero, and near-zero—in the massive MIMO-OFDM angle-delay channel, and introduced the B-TSGM model with a column-level Bernoulli switch, a two-state elementwise mixture, and an intra-column Markov chain, inferred by a hybrid BP/mean-field message-passing rule [1, Eq. (6)–(12)]."*
