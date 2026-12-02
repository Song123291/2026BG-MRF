# 08 · Raviteja, Phan, Hong, Viterbo, *IEEE TWC* 17(10):6501–6515, 2018

> **Interference Cancellation and Iterative Detection for Orthogonal Time Frequency Space Modulation**
> P. Raviteja, Khoa T. Phan, Yi Hong, Emanuele Viterbo（Monash University）
> DOI: 10.1109/TWC.2018.2860011
> 原文提取：`03_literature/raw_text/raviteja2018_ic_iterative_detection.txt`（pdftotext -layout；正文可读，**附录 C 的式 (54)–(64) 被提取器打散**，引用需回原 PDF 核对）

> **本篇与本项目的关系**：DD 域**干扰结构**（IDI / ICI / ISI）的权威来源。
> 对 P0-4（DD 域噪声白性）与 P0-1（分数多普勒口径）都是第一手证据。

---

## 1. 一句话概括

推导 OTFS 调制解调的**显式输入输出关系**，并把干扰干净地分成三类：
**IDI**（多普勒间，理想脉冲下**也存在**，源于分数多普勒）、
**ICI**（载波间）、**ISI**（符号间，后两者**仅矩形脉冲**下出现）；
ICI/ISI 在 DD 域被化成**简单的相移**（可消除），IDI 则通过
**只保留最大 \(2N_i+1\) 项**来近似抑制。

---

## 2. 输入输出关系与三类干扰

### 2.1 定理 1（TF 域，式 9–10）

\[
Y[n,m]=\sum_{n'=0}^{N-1}\sum_{m'=0}^{M-1}H_{n,m}[n',m']\,X[n',m']
\]

\[
H_{n,m}[n',m']=\int\!\!\int h(\tau,\nu)\,A_{g_{rx},g_{tx}}\big((n-n')T-\tau,(m-m')f-\nu\big)
e^{j2\pi(\nu+mf)((n-n')T-\tau)}e^{j2\pi\nu nT}\,d\tau d\nu
\]

### 2.2 ★ IDI 的核（理想脉冲，式 17–19）

DD 域二维卷积（式 14、30）：\(y[k,l]=\frac1{NM}\sum X[h_w]\)。
代入稀疏信道后

\[
h_w(\tau,\nu)=\sum_i h_i e^{-j2\pi\nu\tau_i}\,G(\tau,\tau_i)\,F(\nu,\nu_i)
\]

**多普勒方向**：

\[
G(\tau,\tau_i)=\frac{1}{M}\sum_{m=0}^{M-1}e^{j2\pi(\nu-\nu_i)mf},\qquad
F(\nu,\nu_i)=\frac{1}{N}\sum_{n=0}^{N-1}e^{-j2\pi(\nu-\nu_i)nT}
\]

其中（式 18）

\[
G_{NT}(\kappa-\kappa',\varepsilon)=
e^{-j2\pi(\kappa-\kappa'-\kappa_i-\varepsilon)/(NT)}
\frac{e^{-j2\pi(\kappa-\kappa'-\kappa_i-\varepsilon)/N}-1}{e^{-j2\pi(\kappa-\kappa'-\kappa_i-\varepsilon)/(NT)}-1}
\]

**上界（式 19）**：

\[
\left|\frac1N G_{NT}(\kappa-\kappa',\varepsilon)\right|
\le \frac{(N-1)|\cos\theta|+1}{N|\sin\theta|},\qquad
\theta=\frac{\pi}{N}\big(\kappa-\kappa'-\kappa_i-\varepsilon\big)
\]

- 上界在 \(\theta\to0\) 处**取峰**（即 \(\kappa=\kappa_i+\varepsilon\)），随 \(|\kappa-\kappa_i|\) 增大而下降，
  **斜率约 \(N^{-1}\)** —— \(N\) 越大衰减越快；
- **只取峰值附近 \(2N_i+1\) 项**即可（\(N_i<N\)）。论文仿真：**N = 128 时 \(N_i=10\) 性能损失可忽略**。

> ★ 这就是"分数多普勒泄漏"的**多普勒维 sinc 核**，
> 与 `notes/07` 式 (5) 的 \(w(\kappa)\)、`notes/06` 式 (4) 的 \(\psi(q,\varepsilon)\) 同族。
> **三篇独立文献给出同一族泄漏核**，可以互相印证。

### 2.3 ★ 矩形脉冲：ICI / ISI 变成相移（式 21、24）

\[
Y[n,m]=\sum_{m'}H_{n,m}[n,m']X[n,m']
+\sum_{m'}H_{n,m}[n-1,m']X[n-1,m']
\]

- 第二项 = **ICI**（同时间槽、邻载波）；
- 第三项 = **ISI**（前一时间槽、同一载波）。

DD 域结果（式 24）：

\[
y[k,l]=\sum_{i=1}^{P}\sum_{q=-N_i}^{N_i}
h_i e^{j2\pi N_i\lambda_i/M}\,\Psi_{k,l,q}(\kappa_i)\,
x[[k-\kappa_i+q]_N,[l-\lambda_i]_M]
\]

\[
\Psi_{k,l,q}(\kappa_i)=\frac1N\cdot
\begin{cases}
e^{-j2\pi(-q-\varepsilon)/N}, & l_i\le l<M\\
\frac{N}{e^{j2\pi(-q-\varepsilon)/N}-1}e^{-j2\pi(-q-\varepsilon)/N}, & l<l_i
\end{cases}
\]

> ★ **核心结论**：ICI/ISI 在时频域是干扰，在 DD 域**被转换成依赖 (k,l) 的相移**。
> **它们不是噪声。** 这是本项目 P0-4 判定时必须区分的第三类东西：
> 「白噪声 / 有色噪声 / 已知相移干扰」。

**幅度**（式 22、23）：\(|A_{\rm ici}|\) 随 \(|m'-m|\) 增大而减小（越远的载波干扰越弱）；
**多普勒越大 ⇒ 受干扰的邻载波越多**。

### 2.4 特例：无分数多普勒（式 24 特例）

\[
y[k,l]=\sum_{i=1}^{P} h_i e^{j2\pi l_i\lambda_i/M}\,
\Psi_{k,l}(\kappa_i)\,x[[k-\kappa_i]_N,[l-\lambda_i]_M]
\]

**只有循环移位 + 相位，没有 IDI**——即理想脉冲下 on-grid 信道是**干净可分离**的。

### 2.5 Remark 1（参数选取约束）

最大多普勒 \(<1/T\)、最大时延 \(<1/f\) ⇒ 由带宽 \(B=Mf\) 与时延 \(T_f=NT\) 反解 \(N,M\)。

---

## 3. MP 检测算法（§V）

- 因子图：\(NM\) 个观测节点 + \(NM\) 个变量节点，**每个节点度数 \(S=P(2N_i+1)\)**，
  远小于 \(NM\) ⇒ 稀疏；
- 观测节点→变量节点：高斯近似的干扰均值 \(\mu_{\delta,c}\)（式 30）与方差 \(\sigma^2_{\delta,c}\)（式 31）；
- 变量节点→观测节点：\(p_{c,d}(a_j)\) 后验 pmf，含**阻尼因子** \(\lambda\)（式 32）；
- 收敛判据（式 34–36）与停止条件（\(\xi=1\)、\(\xi\) 下降、达到 \(n_{\rm iter}\)）；
- **复杂度** \(O(n_{\rm iter}\,NM\,S\,Q)\)，内存 \(O(NMSQ)\)；
- 仿真：**20 次内收敛**；阻尼 **\(\lambda=0.7\)** 最优（性能与迭代数兼优）。

---

## 4. 仿真设置与结论

| 参数 | 值 |
|---|---|
| 帧尺寸 | \(M=512,\ N=128\)（低时延场景 \(M=128,\ N=16\)） |
| 调制 | 4-QAM / 16-QAM |
| 信道 | LTE EVA，\(\nu_i=\nu_{\max}\cos(\theta_i)\) |
| 理想信道估计为主 | 非理想 CE：\(\hat h_i=h_i+n_e,\ n_e\sim\mathcal{CN}(0,\sigma_e^2)\) |

**主要结论**：

1. **OTFS 优于 OFDM 约 15 dB @ BER = 1e-4**（4-QAM，理想 ICI 已知的 OFDM）；
2. 16-QAM 时 **OTFS 优于 OFDM 11 dB @ BER = 1e-3**；
3. 矩形脉冲**不做 IC/ISI 消除 ⇒ 出现误差地板**，高多普勒更严重；做了消除后 ≈ 理想脉冲；
4. **IDI 项数**：\(N_i:0\to10\) 显著改善，10 之后饱和；**\(N_i\le5\) 性能显著恶化**；
5. 低时延（\(N=16\)）：多普勒分辨率下降 ⇒ 可分辨路径变少 ⇒ 多样性损失；
6. 非理想 CE：噪声方差 −20 dB 时接近理想。

---

## 5. 对本项目的可用结论

| 编号 | 结论 | 落点 |
|---|---|---|
| **P0-4 关键补** | ★ **DD 域存在三类"非白"成分**：白噪声 / **ICI-ISI 已知相移** / **IDI sinc 泄漏**。项目把三者混为一谈"白噪声"是不准确的 | `02_research/algorithms/11_baseline_a_uamp_bgm_bp_mf.md` §4.1 第 7 条；`06_results/audits/06_observation_audit.md` |
| **P1-14 补** | **IDI 的 sinc 核与衰减上界**（式 18–19，斜率 ~ \(N^{-1}\)） | 与 `notes/06` 式 (4)、`notes/07` 式 (5) 合成同一族；可作为本项目 H 行内形状的**解析预言** |
| **P1-18** | ★ **IDI 保留窗口 \(2N_i+1\) 的判据**：N=128 时 N_i=10 足够。**本项目的多普勒网格 N 与此不同量级，须重新标定** | `02_research/observation_design/` 的算子有效支撑核算；本项目实测行内非零仅 **9 格（±4）**，与 \(2N_i+1=21\) 的典型值差一个量级 —— **必须核对** |
| **P1-19** | **ICI/ISI → 已知相移**：矩形/Dirac 脉冲下，观测层可把 ICI/ISI 显式建模为确定项，不必当作随机噪声 | `src/+ntn/+obs/otfs_operator.m`；观测层诊断 `check_dd_approximation.m` |
| **P0-1 补** | 分数多普勒的**两种可观测后果**：IDI（sinc 泄漏）与 ICI/ISI（相移）。前者影响 H 的形状，后者影响观测算子 | `08_decisions/OPEN_ISSUES.md` P0-1 |
| **P1-25** | ★★★ **DD 域"干扰预算表"**：白噪声 / ICI-ISI 已知相移 / IDI sinc 泄漏，三者分账。**九篇文献无一篇给出联合量化** | `02_research/observation_design/03_guard_and_overhead.md` 新增一节；`06_results/audits/06_observation_audit.md` |

### 明确不采纳

| 不采纳 | 原因 |
|---|---|
| **MP 检测算法本身** | 本项目只做**信道估计**，不涉及符号检测。本文的 MP 是数据检测器，与本项目的 BP–MF 不同层。可作为"本项目方法在下游符号检测上的潜在价值"的展望，不进主线。 |
| **以 \(N_i\) 截断 IDI 的近似** | 本项目若采用分支 (a)，泄漏是**精确**写进 H 的，不需要人为截断；截断会引入额外失配。 |

---

## 6. 引用与可追溯

- 原文：`03_literature/raw_text/raviteja2018_ic_iterative_detection.txt`（1261 行；附录 C 从约 990 行起）
- BibTeX：`bibliography/references.bib` → `raviteja2018ic`（本轮新增）
- 本库相关条目：
  - `notes/06`（Raviteja TVT 2019 EP）—— 同一作者群的**信道估计**篇，本文是其**检测**篇；
  - `notes/09`（Raviteja TVT 2019 脉冲成型）—— 同一作者群的**波形**篇；
  - `notes/01`（Ouchikh）—— 其式 (13) 的相位校正项 \(\theta_{\kappa,\lambda}\) 与本文的 \(\Psi_{k,l,q}\) 同源（矩形波形非双正交）。
