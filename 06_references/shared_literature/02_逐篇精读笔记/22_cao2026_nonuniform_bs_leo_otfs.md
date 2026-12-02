# 22 · Cao 2026 TVT：LEO-OTFS 分数多普勒下的非均匀块稀疏贝叶斯信道估计

日期：2026-12-01。状态：文献学习与适用性分析；**未批准任何先验/算法为项目默认**。本文不更改估计器、不修改正式推导、不跑实验。

书目键 `cao2026nonuniform`；库编号 **LIT-E-022**。原文坐标 \(x[k,l]\) 以 \(k\) 为 Doppler、\(l\) 为 delay，与项目 \(H[d,n]\)（行 = delay、列 = Doppler）的存储方向相反；本文凡引用原文公式均保留原文坐标，凡写项目对象均显式写 \(H[d,n]\)。

## 1. 版本、阅读范围与证据等级

- 原文：Chaoqun Cao, Ming Chen, Zhaohui Yang, Yijin Pan, Yihan Cang, Liqing Shan, “Non-uniform Block Sparsity Bayesian Channel Estimation for LEO Satellite OTFS Systems With Fractional Doppler Shifts,” *IEEE Transactions on Vehicular Technology*, 2026, accepted author version, DOI **10.1109/TVT.2026.3730193**。PDF 页眉为 “accepted for publication … author’s version which has not been fully edited”，尚未给出卷期/页码；引用时须写 “accepted, DOI …”，不得虚构卷期。
- 来源 PDF：`<USER>\Desktop\LEO-OTFS 非均匀块稀疏信道估计 Non-Uniform_Block_Sparsity_Bayesian_Channel_Estimation_for.pdf`，1 102 803 B，6 页，SHA-256 `5ddd6853bc0d883eac49e453741a083c29139d7d90187d4efabcaca46e334346`。
- 入库 PDF：`01_论文原文/LIT-E-022_cao2026_nonuniform_bs_leo_otfs.pdf`，与来源 PDF 逐字节相同（同 SHA）。
- 抽取文本：`07_抽取文本_辅助/cao2026_nonuniform_bs_leo_otfs.txt`（`pdftotext -layout -enc UTF-8`，58 726 B）。**默认编码会吞掉希腊字母与上下标**，不可用于公式核对；本笔记一律以渲染页为准。
- 渲染页：`07_抽取文本_辅助/渲染图_LIT-E-022/p01.png…p06.png`（1500 px 宽）。式 (5)–(36)、Algorithm 1、Table I–III 均已回渲染页核对；Fig. 3/4 的曲线读数只作趋势记录，不复述未标注数值。
- D 侧关联：共享索引 `REF-0004`（`06_references/papers/extracted_text/2.Non-Uniform_Block_Sparsity_Bayesian_Channel_Estimation_for.txt`，57 144 B，2026-11-20，REFERENCE_ONLY）与本篇为同一文献；D 侧无 PDF。E 侧本次真实入库并编号 LIT-E-022，D 侧需同步别名/编号。
- 证据等级：**[文献定义]** 原文模型与公式；**[文献仿真]** 原文报告而未复现的性能；**[独立推导]** 本笔记的代数/结构结论；**[待验证]** 需要代码或实验确认的推断。

## 2. 系统模型与导频

### 2.1 OTFS 与 LEO 信道

原文 §II-A 给出 ISFFT/Heisenberg/Wigner/SFFT 四步（式 (1)–(4)）。DD 域符号 \(x[k,l]\)，\(k=0,\dots,N-1\) 为 Doppler，\(l=0,\dots,M-1\) 为 delay。信道为 \(P\) 条路径

\[
h(\tau,\nu)=\sum_{i=1}^{P}h_i\delta(\tau-\tau_i)\delta(\nu-\nu_i),
\qquad
h_i=A_i\tilde g_i\in\mathbb C,
\]

其中 \(A_i\) 为大尺度衰减、\(\tilde g_i\) 为小尺度衰落。定义整数 delay/Doppler 与分数多普勒

\[
k_i+\kappa_i=\nu_iNT,\qquad l_i=\tau_iM\Delta f,\qquad -\tfrac12<\kappa_i\le\tfrac12 .
\]

3GPP NTN-TDL 的 A/B/D 三类剖面用于仿真；参数按 TR 38.811 [14] 设定。

### 2.2 元素级输入输出关系

原文式 (5)：

\[
y[k,l]\approx\sum_{i=1}^{P}\sum_{q=-\hat N}^{\hat N}h_i\,
\frac{1-e^{-j2\pi(-q-\kappa_i)}}{N-Ne^{-j\frac{2\pi}{N}(-q-\kappa_i)}}\,
\varphi(l,k_i,l_i,\kappa_i)\,
x\big[[k-k_i+q]_N,[l-l_i]_M\big]+n[k,l],
\]

其中 \(\hat N\ll N\) 截断分数多普勒泄漏；\(\varphi\) 的相位取决于波形（原文式 (6)）：

\[
\varphi(l,k_i,l_i,\kappa_i)=
\begin{cases}
e^{-j2\pi\frac{l_i(k_i+\kappa_i)}{MN}}, & \text{双正交},\\[2pt]
e^{-j2\pi\frac{(l_i-l)(k_i+\kappa_i)}{MN}}, & \text{矩形}.
\end{cases}
\]

这一步与项目口径 (A) 一致：**分数多普勒泄漏已经并入等效 DD 信道**，不再在估计器里另加泄漏核。

### 2.3 等效信道与非均匀块稀疏

把物理路径折叠为等效抽头（原文式 (7)–(9)）：

\[
y[k,l]=\sum_{t=0}^{l_\tau}\sum_{d=-k_\nu}^{k_\nu}\tilde h_{t,d}\,
x\big[[k-d]_N,[l-t]_M\big]+n[k,l],
\]

\[
\tilde h_{t,d}=\sum_{q=-\hat N}^{\hat N}h_{t,d+q}\,
\tilde\varphi(l,t,d,q)\,
\frac{1-e^{-j2\pi(-q-\kappa_{d+q})}}{N-Ne^{-j\frac{2\pi}{N}(-q-\kappa_{d+q})}},
\]

\[
\tilde\varphi(l,t,d,q)=
\begin{cases}
e^{-j2\pi\frac{t(d+q+\kappa_{d+q})}{MN}}, & \text{双正交},\\[2pt]
e^{j2\pi\frac{(l-t)(d+q+\kappa_{d+q})}{MN}}, & \text{矩形}.
\end{cases}
\]

当 \(t=l_i\)、\(d=k_i\) 时 \(h_{t,d}=h_i\)。由于每条物理路径的能量随 \(\kappa_i\) 泄漏到相邻 Doppler 抽头，且同一 delay 内可能有多条不可分辨路径，**固定 delay 抽头 \(t\) 上的等效 Doppler 序列 \(\{\tilde h_{t,d}\}_d\) 呈现非均匀块稀疏**：块的位置与长度均可变，且不同 \(t\) 的块结构不同（原文 Fig. 2）。这是全文的建模出发点。

### 2.4 单导频、护区与观测矩阵

原文 §II-C：单导频 \(x_p\) 位于 \((k_p,l_p)\)；多普勒护区半宽 \(k_\nu=k_{\max}+\hat N\)，时延护区半宽 \(l_\tau=l_{\max}\)；导频开销

\[
\frac{(2l_\tau+M_p)(4k_\nu+N_p)}{MN},
\qquad M_p=N_p=1\ \text{（单导频）}.
\]

**[独立推导]** 式中的 \(4k_\nu\) 不是笔误：接收窗取 \(k\in[k_p-k_\nu,k_p+k_\nu]\)、未知 Doppler 取 \(d\in[-k_\nu,k_\nu]\)，于是 \(x\) 的索引 \(k-d\in[k_p-2k_\nu,k_p+2k_\nu]\)，发射护区必须在多普勒两侧各留 \(2k_\nu\)；时延方向 \(l\in[l_p,l_p+l_\tau]\)、\(t\in[0,l_\tau]\)，索引 \(l-t\in[l_p-l_\tau,l_p+l_\tau]\)，护区各留 \(l_\tau\)。因此总开销正是 \((2l_\tau+1)(4k_\nu+1)\)。这一点与项目已有的护区几何两层口径（X-02：发射护区两轴双侧、接收窗时延单边）可对照，但**不要**把原文的 \(4k_\nu\) 直接搬成项目护区公式——项目的接收窗与导频布局不同。

原文式 (10) 写成

\[
\mathbf y=\boldsymbol\Phi\mathbf h+\mathbf n,\qquad
\mathbf y\in\mathbb C^{L},\quad \boldsymbol\Phi\in\mathbb C^{L\times L},\quad
L=(l_\tau+1)(2k_\nu+1),
\]

其中第 \((l(2k_\nu+1)+k+1)\) 行为
\(\boldsymbol\psi[k,l]=[\psi_{0,-k_\nu}[k,l],\dots,\psi_{t,d}[k,l],\dots,\psi_{l_\tau,k_\nu}[k,l]]\)，
\(\psi_{t,d}[k,l]=x[[k-d]_N,[l-t]_M]\)。

**[独立推导 · 重要]** 在单导频 \((N_p,M_p)=(1,1)\) 且护区足够的条件下，每一行只有一个非零元：\(\psi_{t,d}[k,l]\neq0\) 当且仅当 \((k-d,l-t)=(k_p,l_p)\)，即 \((t,d)=(l-l_p,k-k_p)\)，它正好落在未知量集合内。因此

\[
\boldsymbol\Phi=x_p\,\mathbf P,
\]

\(\mathbf P\) 是一个置换矩阵（按自然堆叠即单位阵的置换）。**单导频观测是逐抽头的带噪复制，不是压缩混合**；式 (11) 的 \(\ell_0\) 问题在无噪时本来就有唯一解，真正决定估计的是先验。若 \((N_p,M_p)\ne(1,1)\)（原文 Table II 的 (1,2)/(2,1)/(2,2)），一行可出现多个导频符号，\(\boldsymbol\Phi\) 才变成带状/多对角结构。这一条是判断“UAMP 全连接”类问题的关键：**单点导频的线性层是对角/置换，不是全连接；列导频或块导频才会带来稠密混合。**

## 3. 非均匀块稀疏贝叶斯先验（NNCP）

原文 §III-A 的层级先验（式 (12)–(16)）：

\[
p(\mathbf h\mid\boldsymbol\gamma,\tau,\mathbf Z)
=\prod_{l=0}^{L-1}\prod_{g=1}^{3}
\left\{\mathcal{CN}\left(h_l\mid 0,\tau^{-1}\gamma_{l+g-2}^{-1}\right)\right\}^{z_{l,g}},
\]

其中 \(\boldsymbol\gamma=[\gamma_0,\dots,\gamma_{L-1}]^T\) 为**局部精度**，\(\tau\) 为**全局精度**，两者相乘 \( \tau\gamma_{l+g-2}\) 才是 \(h_l\) 的精度。\(\mathbf z_l=[z_{l,1},z_{l,2},z_{l,3}]^T\) 取三种模式

\[
\mathbf z_l\in\{\mathbf e_1=[1,0,0]^T,\ \mathbf e_2=[0,1,0]^T,\ \mathbf e_3=[0,0,1]^T\},
\qquad
p(\mathbf z_l)=\frac13\sum_{g=1}^{3}\delta(\mathbf z_l-\mathbf e_g),
\]

即 \(h_l\) 的精度分别耦合到 \(\gamma_{l-1},\gamma_l,\gamma_{l+1}\)。三种模式让模型自适应地学习块边界的位置；相邻系数共享精度，形成任意长度/位置的块。超先验为

\[
p(\boldsymbol\gamma)=\prod_{l=0}^{L-1}\Gamma(\gamma_l\mid a,b),\qquad
p(\tau)=\Gamma(\tau\mid e,f),\qquad
p(\alpha)=\Gamma(\alpha\mid c,d),
\]

其中 \(\alpha\) 为噪声精度。关键耦合是

\[
p(\tau\mid\alpha)=\Gamma(\tau\mid e,\alpha).
\]

**[文献定义]** 方向性：高噪声 ⇒ \(\alpha\) 小 ⇒ \(\tau\) 的率参数小 ⇒ \(\tau\) 倾向变大 ⇒ 全局收缩增强；低噪声相反。原文称之为 noise-adaptive global shrinkage，并强调它与 \(\alpha\) 形成“负反馈”以稳定收敛。

**[独立推导 · 可辨识性]** 似然只通过 \(\tau\gamma_{l+g-2}\) 的乘积看到先验；若没有 \(p(\tau\mid\alpha)\) 与 Gamma 超先验，\(\tau\) 与 \(\gamma\) 的整体尺度不可分辨。原文用耦合与超先验打破尺度，但**不要**把 \(\hat\tau\) 与 \(\hat\gamma_l\) 的绝对值当作物理量解释；只有乘积/相对形状有直接意义。

## 4. VBI 更新与算法

隐变量 \(\boldsymbol\Theta=\{\alpha,\mathbf h,\mathbf Z,\boldsymbol\gamma,\tau\}\)，联合分布（式 (19)）

\[
p(\mathbf y,\boldsymbol\Theta)
=p(\mathbf y\mid\mathbf h,\alpha)\,
p(\mathbf h\mid\boldsymbol\gamma,\tau,\mathbf Z)\,
p(\mathbf Z)p(\boldsymbol\gamma)p(\tau\mid\alpha)p(\alpha),
\]

平均场 \(q(\boldsymbol\Theta)=q(\alpha)q(\mathbf h)q(\boldsymbol\gamma)q(\tau)q(\mathbf Z)\)。原文式 (21)–(36) 给出坐标上升更新；核心是：

\[
q^{(i+1)}(\alpha)=\Gamma(\alpha\mid c_\alpha^{(i+1)},d_\alpha^{(i+1)}),
\quad
c_\alpha^{(i+1)}=c+e+L,
\]

\[
d_\alpha^{(i+1)}=d+\hat\tau^{(i)}
+\|\mathbf y-\boldsymbol\Phi\hat{\boldsymbol\mu}^{(i)}\|_2^2
+\operatorname{tr}\left(\boldsymbol\Phi\hat{\boldsymbol\Sigma}^{(i)}\boldsymbol\Phi^H\right),
\qquad
\hat\alpha^{(i+1)}=\frac{c_\alpha^{(i+1)}}{d_\alpha^{(i+1)}};
\]

\[
q^{(i+1)}(\mathbf h)=\mathcal{CN}\left(\mathbf h\mid\hat{\boldsymbol\mu}^{(i+1)},\hat{\boldsymbol\Sigma}^{(i+1)}\right),
\]

\[
\hat{\boldsymbol\mu}^{(i+1)}=\hat\alpha^{(i+1)}\hat{\boldsymbol\Sigma}^{(i+1)}\boldsymbol\Phi^H\mathbf y,
\qquad
\hat{\boldsymbol\Sigma}^{(i+1)}
=\left(\hat\alpha^{(i+1)}\boldsymbol\Phi^H\boldsymbol\Phi+\boldsymbol\Omega^{(i)}\right)^{-1},
\]

\[
\boldsymbol\Omega^{(i)}
=\left(\boldsymbol\Psi_1^{(i)}\boldsymbol\Lambda_R^{(i)}
+\boldsymbol\Psi_2^{(i)}\boldsymbol\Lambda^{(i)}
+\boldsymbol\Psi_3^{(i)}\boldsymbol\Lambda_L^{(i)}\right)\circ\boldsymbol\Upsilon^{(i)},
\]

其中 \(\boldsymbol\Psi_g=\operatorname{diag}\{\phi_{0,g},\dots,\phi_{L-1,g}\}\)，\(\phi_{l,g}=q(\mathbf z_l=\mathbf e_g)\)；\(\boldsymbol\Upsilon=\operatorname{diag}\{\hat\tau,\dots,\hat\tau\}\)；\(\boldsymbol\Lambda=\operatorname{diag}\{\hat\gamma_0,\dots,\hat\gamma_{L-1}\}\)，\(\boldsymbol\Lambda_R=\operatorname{diag}\{\hat\gamma_{L-1},\hat\gamma_0,\dots,\hat\gamma_{L-2}\}\)，\(\boldsymbol\Lambda_L=\operatorname{diag}\{\hat\gamma_1,\dots,\hat\gamma_0\}\)（右/左循环移位）。\(\circ\) 为 Hadamard 乘积。

局部精度更新：

\[
q^{(i+1)}(\gamma_l)=\Gamma\left(\gamma_l\mid(a_\gamma)_l^{(i+1)},(b_\gamma)_l^{(i+1)}\right),
\]

\[
(a_\gamma)_l^{(i+1)}=a+\sum_{g=1}^{3}\phi_{l-g+2,g}^{(i)},\qquad
(b_\gamma)_l^{(i+1)}=b+\sum_{g=1}^{3}\hat\tau^{(i)}\phi_{l-g+2,g}^{(i)}\varpi_{l-g+2}^{(i+1)},
\]

\[
\varpi_l^{(i+1)}=|\mu_l^{(i+1)}|^2+\Sigma_{l,l}^{(i+1)},\qquad
\hat\gamma_l^{(i+1)}=\frac{(a_\gamma)_l^{(i+1)}}{(b_\gamma)_l^{(i+1)}},\qquad
\widehat{\ln\gamma_l}^{(i+1)}=\psi\left((a_\gamma)_l^{(i+1)}\right)-\ln\left((b_\gamma)_l^{(i+1)}\right),
\]

\(\psi(\cdot)\) 为 digamma。全局精度：

\[
q^{(i+1)}(\tau)=\Gamma\left(\tau\mid a_\tau^{(i+1)},b_\tau^{(i+1)}\right),\qquad
a_\tau^{(i+1)}=e+\sum_{l=0}^{L-1}\sum_{g=1}^{3}\phi_{l,g}^{(i)},
\]

\[
b_\tau^{(i+1)}=\hat\alpha^{(i+1)}
+\sum_{l=0}^{L-1}\sum_{g=1}^{3}\phi_{l,g}^{(i)}\varpi_l^{(i+1)}\hat\gamma_{l+g-2}^{(i+1)},
\]

\[
\hat\tau^{(i+1)}=\frac{a_\tau^{(i+1)}}{b_\tau^{(i+1)}},\qquad
\widehat{\ln\tau}^{(i+1)}=\psi\left(a_\tau^{(i+1)}\right)-\ln\left(b_\tau^{(i+1)}\right).
\]

模式后验：

\[
\phi_{l,g}^{(i+1)}=\frac{e^{\zeta_{l,g}^{(i+1)}}}{\sum_{g'=1}^{3}e^{\zeta_{l,g'}^{(i+1)}}},\qquad
\zeta_{l,g}^{(i+1)}
=-\hat\gamma_{l+g-2}^{(i+1)}\varpi_l^{(i+1)}\hat\tau^{(i+1)}
+\widehat{\ln\gamma_{l+g-2}}^{(i+1)}
+\widehat{\ln\tau}^{(i+1)}.
\]

**算法 1**：输入 \(\mathbf y,\boldsymbol\Phi\)，按 [18] 初始化 \(\alpha^{(0)},\boldsymbol\mu^{(0)},\boldsymbol\Sigma^{(0)},\mathbf Z^{(0)},\tau^{(0)},\boldsymbol\gamma^{(0)}\)；超参数为误差容限 \(\varepsilon\) 与最大迭代数 \(N_{\max}\)；迭代 (22)→(24)/(25)→(29)→(30)→(34)/(35)/(36)，直到

\[
\frac{\|\boldsymbol\Omega^{(i+1)}-\boldsymbol\Omega^{(i)}\|^2}{\|\boldsymbol\Omega^{(i+1)}\|^2}\le\varepsilon
\quad\text{或}\quad i\ge N_{\max},
\]

输出 \(\hat{\boldsymbol\mu}^{(i+1)}\)。原文称收敛到参数化交替优化的稳定点，并强调 \(\alpha\)-\(\tau\) 负反馈增强稳定性。

**复杂度**：OMP 为 \(\mathcal O(L^2)\)、迭代 \(P\) 次；VBI 类方法的主要开销是式 (25) 的矩阵求逆，原文记为每轮 \(\mathcal O(L^3)\)，迭代次数多于 \(P\)。原文提到可用预条件共轭梯度降低求逆成本 [19]，但会带来轻微性能损失。

### 4.1 记法与表述问题（阅读时须注意）

1. 原文式 (35) 排印为 \(\psi((a_\tau)_l)\)、\(\ln((b_\tau)_l)\)，多了下标 \(l\)；按式 (31)–(34) 应为 \(\psi(a_\tau)\)、\(\ln(b_\tau)\)。属排印错误，不影响算法。
2. Algorithm 1 第 7 行的收敛变量记为 \(\boldsymbol\Omega\)，与式 (25) 的精度矩阵 \(\boldsymbol\Omega\) **同名但未定义**；从上下文看它是“本轮所有隐变量估计”的集合，不是同一对象。引用时必须注明这一冲突，不能把收敛判据当作矩阵范数。
3. 原文 Table II 最后一行的标签印作 `NNC-VSBL`，正文与图例均为 `NNCP-VSBL`；同一算法，引用时用正文名。
4. 原文称式 (11) 为 compressed-sensing 问题；在单导频 \((1,1)\) 下 \(\boldsymbol\Phi\) 是置换矩阵（见 §2.4），系统是方阵且逐抽头可解。**不要把“稀疏恢复”误解为“欠定压缩测量”**；稀疏先验在这里的作用是结构化去噪与块边界学习。
5. 式 (10) 的 \(\mathbf y\) 堆叠顺序为 \(k\) 外、\(l\) 内（先固定 \(k=k_p-k_\nu\)，再遍历 \(l=l_p,\dots,l_p+l_\tau\)），而 \(\boldsymbol\Phi\) 的行号写成 \((l(2k_\nu+1)+k+1)\)（\(l\) 外、\(k\) 内）。两者不一致；对“单导频 \(\boldsymbol\Phi\) 为置换/对角”的结论无影响，但复现时必须固定一种索引顺序，否则 \(\mathbf y\) 与 \(\mathbf h\) 的对应会错位。
6. 式 (14) 给出 \(p(\tau)=\Gamma(\tau\mid e,f)\)，但联合分布 (19) 用的是 \(p(\tau\mid\alpha)=\Gamma(\tau\mid e,\alpha)\)，更新 (31)–(33) 的率参数也是 \(\hat\alpha\) 而非 \(f\)。也就是说 **\(f\) 实际不参与推断**；若论文意图同时保留两层先验，须写明层级方向（\(p(\tau)\) 与 \(p(\tau\mid\alpha)\) 不能同时作为同一个 \(\tau\) 的边际/条件先验而不说明关系）。复现时不要把 \(f\) 当作可调超参。

## 5. 仿真设置与报告结果

### 5.1 参数（Table I，渲染页核对）

| 参数 | 值 |
|---|---|
| 载频 \(f_c\) | 20 GHz |
| 子载波间隔 \(\Delta f\) | 60 kHz |
| 帧尺寸 \((M,N)\) | (32, 16) |
| LEO 轨道高度 | 1200 km |
| LEO 速度 | 7110 m/s |
| 用户最大速度 \(v_m\) | 500 km/h |
| 最小仰角 | 50° |

信道按 3GPP TR 38.811 [14] 的 NTN-TDL-A/B/D 生成；对比算法为 OMP [16]、BSBL [17]、VSBL [3]、APCSBL [8]、NCP-VSBL [18] 与本文 NNCP-VSBL。BER 采用 4-QAM + MMSE 检测（Fig. 4(b)，\((M,N)=(64,32)\)、双正交、信道估计 SNR = 15 dB、NTN-TDL-A）。

### 5.2 Table II（双正交，SNR = 10 dB，NTN-TDL-B）

| 算法 | \(N_{\rm iter}\) | \(t\) (s) | (1,1) | (1,2) | (2,1) | (2,2) |
|---|---:|---:|---:|---:|---:|---:|
| OMP | 4 | 7.34E-05 | 3.60 | 0.89 | 1.73 | 0.06 |
| BSBL | 14 | 0.0129 | 2.53 | −0.24 | 4.63 | 15.72 |
| VSBL | 401 | 0.0107 | 4.09 | 2.58 | 1.47 | 0.52 |
| APCSBL | 381 | 0.0107 | 1.81 | 0.21 | −0.02 | −1.08 |
| NCP-VSBL | 317 | 0.0113 | 2.08 | −0.69 | −1.04 | −2.72 |
| NNCP-VSBL | 373 | 0.0109 | 1.11 | −1.44 | −1.82 | −3.08 |

NMSE 单位 dB；\((N_p,M_p)\) 为导频数。原文正文报告：OMP 的 \(N_{\rm iter}\) 与 \(t\) 最小，但在 SNR = 12 dB 比 NNCP-VSBL 差 2.19 dB；BSBL/VSBL/APCSBL/NCP-VSBL 分别差 1.22/2.84/0.66/1.02 dB；NNCP-VSBL 在所有 \((N_p,M_p)\) 上取得最优 NMSE，说明对导频开销变化稳健。

### 5.3 Table III（矩形波，SNR = 10 dB，NTN-TDL-B）

| 算法 | BBE | BDR | BSOE |
|---|---:|---:|---:|
| OMP | 13.77 | 0.66 | 1.24 |
| BSBL | 9.17 | 0.79 | 0.81 |
| VSBL | 7.84 | 0.78 | 0.84 |
| APCSBL | 7.17 | 0.80 | 0.83 |
| NCP-VSBL | 8.10 | 0.81 | 0.75 |
| NNCP-VSBL | **5.17** | **0.97** | **0.63** |

BDR = 检出真实块的比例；BBE = 匹配块的平均边界索引误差；BSOE = 块数估计的绝对误差。NNCP-VSBL 的 BDR 0.97、BBE 5.17、BSOE 0.63 均最优，原文据此验证非均匀块先验在 \(\kappa_i\to\pm0.5\)（块结构更明显）时更稳健。

### 5.4 Fig. 3/4 的报告趋势（[文献仿真]）

- 双正交、NTN-TDL-A：SNR = 12 dB 时，NNCP-VSBL 比 VSBL/APCSBL/NCP-VSBL 分别好 1.93/0.48/0.69 dB。
- 双正交、NTN-TDL-B：SNR = 8 dB 时，比 OMP/BSBL/VSBL/APCSBL/NCP-VSBL 分别好 2.75/1.57/3.07/0.71/0.88 dB。
- 矩形波、NTN-TDL-A：SNR = 12 dB 时，比 OMP/BSBL/APCSBL/NCP-VSBL 分别好 1.97/3.19/3.59/4.14 dB。
- 矩形波、NTN-TDL-D：SNR = 20 dB 时达到 −10.60 dB，比次优 OMP 好 3.11 dB。
- 用户速度 900 km/h：NNCP-VSBL 为 0.43 dB，OMP 退化到 1.80 dB，其余 SBL 超过 4.9 dB。
- BER：数据 SNR = 20 dB 时 \(6.13\times10^{-4}\)，比 APCSBL 的 \(8.53\times10^{-4}\) 低约 28%，比 NCP-VSBL 的 \(8.13\times10^{-4}\) 低约 25%；以 BER \(10^{-3}\) 为目标，比 BSBL/VSBL 约有 1.0/0.5 dB 增益。

以上均为**原文报告**，本库未复现；引用时必须写“文献仿真报告”。

## 6. 独立核查：结构、复杂度与边界

### 6.1 单导频的置换观测（见 §2.4）

\((N_p,M_p)=(1,1)\) 时 \(\boldsymbol\Phi=x_p\mathbf P\)，观测逐抽头；\((N_p,M_p)\ne(1,1)\) 时 \(\boldsymbol\Phi\) 带状。这个区别直接决定“估计增益来自哪里”：单导频下增益来自先验去噪与块边界学习，而不是测量混合。

### 6.2 \(\boldsymbol\Omega\) 是三对角，原文的 \(\mathcal O(L^3)\) 偏保守

\(\boldsymbol\Lambda_R,\boldsymbol\Lambda,\boldsymbol\Lambda_L\) 都是对角矩阵的循环移位，\(\boldsymbol\Psi_g\) 为对角；三者的加权和 \(\boldsymbol\Omega\) 是**三对角（带循环边界）**。单导频时 \(\boldsymbol\Phi^H\boldsymbol\Phi=|x_p|^2\mathbf I\)，于是

\[
\hat{\boldsymbol\Sigma}^{-1}
=\hat\alpha|x_p|^2\mathbf I+\boldsymbol\Omega
\]

是三对角矩阵，可用 Thomas 算法在 \(\mathcal O(L)\) 内求解，而非 \(\mathcal O(L^3)\)。原文按通用矩阵求逆给出复杂度，并提到预条件共轭梯度；**三对角/带状求解是更直接的降复杂度路径**，可作为项目的实现备选。\((N_p,M_p)\ne(1,1)\) 时 \(\boldsymbol\Phi^H\boldsymbol\Phi\) 带状，\(\hat{\boldsymbol\Sigma}^{-1}\) 仍带状，带状 Cholesky 仍优于通用求逆。

### 6.3 边界耦合是原文承认的未解问题

原文把 \(\mathbf h\) 按 delay-major 展平（\(t\) 外、\(d\) 内），而块边界耦合沿展平索引的相邻项进行。在每个 delay 抽头的 Doppler 边缘 \(d=\pm k_\nu\)，相邻索引会跨到**下一个 delay 抽头**，物理上并非同一行的 Doppler 邻接。原文在结论中明确把 “boundary coupling” 列为未来工作。因此：

- 不要声称该先验已经正确处理二维边界；
- 若移植到项目，应改为**按 delay 行独立的循环 Doppler 耦合**（每行一个三对角块），这恰好可以绕开原文的跨行污染。

### 6.4 \(\alpha\)-\(\tau\) 双向依赖

式 (33) 的 \(b_\tau\) 含 \(\hat\alpha\)，式 (21) 的 \(d_\alpha\) 含 \(\hat\tau\)：二者互相进入对方的率参数。原文称之为负反馈并称增强稳定性；阅读时要注意这是**联合坐标上升**，不是两个独立边缘的闭式解。若在项目中固定 \(\tau\)（现有基线把噪声方差视为已知/冻结），这一耦合机制不能直接照搬。

## 7. 与本项目（稠密导频）的关系

> 用户口径：算法设计基于本文，但**不采用单导频，而采用稠密导频**。本节只做映射，不改实现。

### 7.1 可以直接搬用的部分

1. **元素级 I/O 与等效信道**：式 (5)–(9) 的口径与项目口径 (A) 一致——分数多普勒并入 \(\tilde h_{t,d}\)，观测是等效信道的线性函数。可直接作为系统模型的外部依据。
2. **非均匀块稀疏的描述**：同一 delay 抽头内、由分数多普勒和不可分辨多径形成的任意长度/位置块，与项目 NTN-TDL 的行内结构一致；可作为“行内 Doppler 非均匀块”的文献定义。
3. **NNCP 先验模板**：两层精度 \(\tau\gamma_l\) + 三模式边界 \(\mathbf z_l\) 的构造，可作为项目行级 BGM 之外的**元素级/局部块先验候选**；式 (21)–(36) 的 VBI 更新形式可整体复用，只需替换观测算子。
4. **评价指标**：BDR/BBE/BSOE 可直接用于项目的块结构恢复评估；NMSE/BER 的对比口径也可参考。
5. **LEO/NTN-TDL 仿真设置**：Table I 与 NTN-TDL-A/B/D 的组合可作为与项目 NTN-TDL 对齐的仿真参照。

### 7.2 不能直接搬用的部分

1. **单导频窗口模型**：原文的 \(\mathbf y=\boldsymbol\Phi\mathbf h+\mathbf n\) 是截断窗口、\(\boldsymbol\Phi\in\mathbb C^{L\times L}\)、单导频下为置换矩阵；项目的稠密导频不是这个几何。不能把原文的 \(L\)、护区开销、单导频可辨识性结论直接套到项目。
2. **“压缩感知”框架**：单导频方阵系统不是欠定测量；原文的 \(\ell_0\) 表述不能作为“稠密导频也需要压缩测量”的依据。
3. **\(\mathcal O(L^3)\) 复杂度结论**：原文未利用三对角/带状结构；项目若采用稠密导频，算子结构不同，复杂度须重新推导（见 §7.3）。
4. **边界耦合**：原文按展平索引耦合，跨 delay 抽头；项目若按 delay 行处理，必须改成行内循环耦合。不要把原文的 \(\boldsymbol\Omega\) 直接照抄。
5. **固定/冻结的噪声假设**：原文把 \(\alpha\) 作为可学习噪声精度，并让 \(\tau\) 与 \(\alpha\) 双向耦合；项目基线对噪声方差/白性有既有冻结口径（见 D-022、E-06），是否允许学习 \(\alpha\) 必须先裁决。

### 7.3 稠密导频下的算子结构与矩阵求解（[独立推导]，待验证）

按项目现行口径（D-021：导频限制在单个多普勒列、覆盖全部 delay 行），设导频列为 \(c\)，导频序列沿 delay 为 \(p_d\)。对每个接收 Doppler 列 \(n\)，二维循环卷积退化为沿 delay 的一维卷积：

\[
y[l,n]=\sum_{d=0}^{M-1}P[l,d]\,H[d,n]+w[l,n],
\]

其中 \(P\) 是由 \(p_d\) 构造的循环/Toeplitz 观测矩阵（每个 Doppler 列相同）。若把 \(H\) 按 **delay-major** 展平（\(d\) 外、\(n\) 内），则整体算子为

\[
\boldsymbol\Phi_{\rm dense}=P\otimes\mathbf I_N
\quad(\text{忽略 Doppler 列的置换/对齐}),
\]

于是 \(\boldsymbol\Phi_{\rm dense}^H\boldsymbol\Phi_{\rm dense}=P^HP\otimes\mathbf I_N\)。若先验按每个 delay 行内、沿 Doppler 的循环三对角耦合（即 §6.3 的修正版），则

\[
\boldsymbol\Omega_{\rm dense}=\mathbf I_M\otimes T_N,
\]

其中 \(T_N\) 为 \(N\times N\) 循环三对角。后验精度

\[
\hat{\boldsymbol\Sigma}^{-1}
=\hat\alpha\,(P^HP\otimes\mathbf I_N)+\mathbf I_M\otimes T_N
\]

是 **Kronecker 和**，可对 \(P^HP\) 与 \(T_N\) 分别特征分解后在特征域逐点求逆，避免 \(\mathcal O((MN)^3)\) 的通用求逆。若导频沿 Doppler 方向（行导频）而不是沿 delay，则 \(M,N\) 的角色互换，结论对偶。

这条路线与原文的差异是根本性的：原文的似然与先验作用在同一维（Doppler），所以 \(\boldsymbol\Phi^H\boldsymbol\Phi\) 与 \(\boldsymbol\Omega\) 可直接相加；稠密列导频下**似然沿 delay、先验沿 Doppler**，两者作用在正交维度，必须用 Kronecker/Sylvester 结构或按列分解来处理。若直接把原文的展平先验套到稠密导频的向量化上，会出现“先验邻接”和“观测邻接”不一致的错误耦合。

### 7.4 与项目现有先验的分工

- 项目现行：行级支撑 \(t_d\) + 全局 \(\rho,v_s,v_l\) 的 BGM；每行内系数在给定 \(t_d\) 后条件独立（行级先验）。
- 本文：每个等效系数一个局部精度 \(\gamma_l\) + 全局 \(\tau\) + 三模式边界；元素级、局部块先验。
- 两者不是替代关系：本文先验的参数数目为 \(L\)（或稠密导频下的 \(MN\)），远多于项目的“每行一个指示 + 3 个全局量”；它更适合建模**行内非均匀块边界**，但计算与可辨识性成本更高。建议把“行级 BGM + 行内 NNCP 局部块”作为未来消融方向，而不是直接替换现有基线。

## 8. 可引用结论与不得声称

### 8.1 可直接引用（须带式号/表号与“文献声称/仿真”标注）

1. LEO-OTFS 在分数多普勒下的元素级 I/O（式 (5)–(9)），以及“等效 DD 信道沿 Doppler 呈非均匀块稀疏”的定义（§II-B/§II-D、Fig. 2）。
2. 单导频护区开销 \((2l_\tau+M_p)(4k_\nu+N_p)/(MN)\)（§II-C；引用时注明 \(M_p=N_p=1\) 与 \(4k_\nu\) 的护区含义）。
3. NNCP 先验（式 (12)–(16)）：两层精度、三模式边界、\(\tau\mid\alpha\) 噪声自适应耦合。
4. VBI 更新模板（式 (21)–(36)、Algorithm 1）与 \(\mathcal O(L^3)\) 的通用复杂度陈述。
5. Table I 的 LEO/NTN 参数；Table II/III 的 NMSE、BDR/BBE/BSOE 对比；Fig. 3/4 的仿真趋势（全部标“文献仿真”）。
6. BDR/BBE/BSOE 三个块结构指标的定义（§IV）。

### 8.2 不得声称

1. **不得**说本文支持或验证了稠密导频；原文全程是单导频嵌入式布局。
2. **不得**把单导频的置换观测 \(\boldsymbol\Phi=x_p\mathbf P\) 说成“压缩测量”或“全连接线性层”。
3. **不得**把原文的 \(\mathcal O(L^3)\) 当作本项目稠密导测算子的复杂度；结构不同，须重新推导。
4. **不得**说本文已解决二维边界耦合；原文明确把它列为未来工作。
5. **不得**把原文的仿真数字当作本项目实测；也不得把 \(\hat\tau\)、\(\hat\gamma_l\) 的绝对值解释为物理精度（只有乘积有意义）。
6. **不得**把原文参考文献 [3] 的 X. Wang 2022 TCOM 与库内 LIT-E-015 的 Xing Wang 2026 TVT 混淆：两位作者、两篇论文、两种导频路线。
7. **不得**在未核对版本的情况下引用卷期页码：当前 PDF 是 accepted author version，只有 DOI。

## 9. 与库内文献的关系

- **LIT-E-006 / LIT-E-020 / LIT-E-021（Raviteja 2019 嵌入式导频）**：本文的单导频布局与式 (7) 直接沿用 [15]；项目已有其三份版本，注意固定引用版本。
- **LIT-E-015（Xing Wang 2026 IDIA 列导频）**：同属 LEO-OTFS、分数多普勒，但导频方向相反（列导频 = 一个 delay 行 × 全 Doppler；本文 = 单点）。两篇不可互相替代；本文可作为“单导频 + 非均匀块先验”的对照。
- **LIT-E-003（Song 2023 HMP/B-TSGM）**：同为结构化贝叶斯先验 + 消息传递，但 Song 是列级 Bernoulli + 两状态高斯 + 列内 MC；本文是元素级局部精度 + 三模式边界。可作先验粒度的对照。
- **LIT-E-004（Yang 2025 BIF-UAMP）**：项目的 UAMP 线性层来源；本文没有 UAMP，只有 VBI 矩阵求逆。二者在“线性层 + 先验”上的分工不同。
- **LIT-E-009（Raviteja 2019 脉冲成形）**：本文同时给出双正交与矩形波形的相位；与项目噪声白性口径相关，但本文不讨论噪声协方差结构。
- **参考文献 [18]（Dai, Liu, So 2019, non-uniform burst-sparsity learning）**：本文先验与初始化的直接方法祖先；库内未收录，引用时按外部文献处理。
- **参考文献 [7]（F. Liu et al. 2021 TWC, fractional Doppler MP）**：库内未收录；与 LIT-E-012（刘飞博士论文）同作者/同课题，但不是同一文献，不可混用。

## 10. 待办（E 侧登记，未执行）

- **E-27**：稠密导频下 NNCP 先验的适配性——确定向量化顺序、先验耦合维度（行内 Doppler 循环 vs 展平邻接）、与项目行级 BGM 的关系；先做公式级对照，不改代码。
- **E-28**：结构化后验求解——单导频三对角（Thomas）、稠密导频 Kronecker/Sylvester 的复杂度与数值稳定性；与现行通用求逆做基准对比。
- **E-29**：单导频 vs 稠密导频的观测算子口径——把 \(\boldsymbol\Phi=x_p\mathbf P\)（单点）与 \(\boldsymbol\Phi_{\rm dense}=P\otimes\mathbf I\)（稠密列）写成同一节的对照，供论文“系统模型”使用；避免再把单点导频说成“全连接”。
- **E-30**：块结构指标 BDR/BBE/BSOE 的项目化定义与评估脚本；只在获批后实现。

（以上登记与 `08_decisions/OPEN_ISSUES.md` 的 E-27..E-30 对应。）
