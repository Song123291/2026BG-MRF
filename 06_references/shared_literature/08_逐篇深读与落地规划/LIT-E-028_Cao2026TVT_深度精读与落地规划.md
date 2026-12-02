# LIT-E-022 · Cao 2026 深度精读与落地规划

> 文献：Chaoqun Cao, Ming Chen, Zhaohui Yang, Yijin Pan, Yihan Cang, Liqing Shan,
> “Non-uniform Block Sparsity Bayesian Channel Estimation for LEO Satellite OTFS
> Systems With Fractional Doppler Shifts,” *IEEE Trans. Veh. Technol.*, 2026,
> accepted author version, DOI **10.1109/TVT.2026.3730193**。
>
> 原文：`03_literature/01_论文原文/LIT-E-022_cao2026_nonuniform_bs_leo_otfs.pdf`
> （6 页，1 102 803 B，SHA `5ddd6853…e334346`）。
> 精读笔记：`03_literature/02_逐篇精读笔记/22_cao2026_nonuniform_bs_leo_otfs.md`。
>
> 状态：2026-12-01 深读与落地规划；**未改代码、未跑实验、未批准任何先验为项目默认**。

## 0. 一句话结论

这篇论文给出了 LEO-OTFS 分数多普勒下的**元素级等效信道模型**和一套**非均匀块稀疏 VBI 先验（NNCP）**；其 VBI 更新模板可复用，但其**单导频窗口观测**（单导频时 \(\boldsymbol\Phi\) 为置换矩阵）与项目的**稠密导频**不是同一几何。落地的关键不是照搬公式，而是把“似然沿 delay、先验沿 Doppler”的 Kronecker 结构重新推导清楚。

## 1. 论文定位

- 问题：LEO 卫星高速运动 + 分数多普勒使等效 DD 信道在同一 delay 抽头内形成**任意长度/位置的非均匀块**；现有 OMP/SBL 未显式建模。
- 模型：式 (5)–(9) 的元素级 I/O；单导频 \((k_p,l_p)\)，护区 \(k_\nu=k_{\max}+\hat N\)、\(l_\tau=l_{\max}\)，开销 \((2l_\tau+1)(4k_\nu+1)/(MN)\)。
- 先验：两层精度 \(\tau\gamma_l\) + 三模式边界 \(\mathbf z_l\) + \(\tau\mid\alpha\) 噪声自适应耦合（式 (12)–(16)）。
- 推断：VBI 坐标上升（式 (21)–(36)、Algorithm 1），通用复杂度 \(\mathcal O(L^3)\)/轮。
- 验证：NTN-TDL-A/B/D、双正交/矩形、\((N_p,M_p)\in\{(1,1),(1,2),(2,1),(2,2)\}\)；报告 NMSE、BDR/BBE/BSOE、BER。

## 2. 可直接搬用清单

| 优先级 | 内容 | 用途 | 注意 |
|---|---|---|---|
| **P0** | 元素级 I/O（式 (5)–(9)）与“行内 Doppler 非均匀块”定义 | 项目系统模型/口径 (A) 的外部依据 | 原文坐标 \(x[k,l]\) 与项目 \(H[d,n]\) 方向相反 |
| **P0** | NNCP 先验模板（式 (12)–(16)） | 行内局部块先验的候选 | 参数数目大；边界耦合未解 |
| **P0** | VBI 更新形式（式 (21)–(36)） | 任何线性观测 \(\mathbf y=\boldsymbol\Phi\mathbf h+\mathbf w\) 均可套用 | 只换 \(\boldsymbol\Phi\)，不换更新结构 |
| **P1** | BDR/BBE/BSOE 指标定义 | 块结构恢复评估 | 需在项目网格上重新定义“块” |
| **P1** | Table I / NTN-TDL-A/B/D 仿真设置 | 与项目 NTN-TDL 对齐 | 原文 20 GHz、60 kHz、32×16；项目参数不同 |
| **P2** | \(\tau\mid\alpha\) 噪声自适应耦合 | 未来若允许学习噪声精度时的候选 | 与项目冻结噪声口径冲突，须先裁决 |
| **P2** | 三对角/带状求解降复杂度 | 实现优化 | 原文未做；属我们的独立推导 |

## 3. 稠密导频适配路线（核心）

### 3.1 观测几何

项目现行口径（D-021）：导频限制在**单个多普勒列**、覆盖全部 delay 行，导频序列沿 delay 为 \(p_d\)。对每个接收 Doppler 列 \(n\)：

\[
y[l,n]=\sum_{d=0}^{M-1}P[l,d]\,H[d,n]+w[l,n],
\]

\(P\) 为 \(p_d\) 构造的循环/Toeplitz 矩阵；每个 Doppler 列共享同一个 \(P\)。按 **delay-major** 展平 \(H\)（\(d\) 外、\(n\) 内）：

\[
\boldsymbol\Phi_{\rm dense}=P\otimes\mathbf I_N
\quad(\text{忽略 Doppler 列的置换/对齐}),
\qquad
\boldsymbol\Phi_{\rm dense}^H\boldsymbol\Phi_{\rm dense}=P^HP\otimes\mathbf I_N.
\]

这与原文的单导频窗口模型有本质区别：

| | 原文（单导频） | 项目（稠密列导频） |
|---|---|---|
| 观测 | \(\mathbf y=\boldsymbol\Phi\mathbf h+\mathbf n\)，截断窗口 | 每 Doppler 列一个 delay 卷积 \(y[:,n]=P H[:,n]\) |
| 单导频时 \(\boldsymbol\Phi\) | \(x_p\mathbf P\)（置换/对角） | 不适用 |
| 稠密时 \(\boldsymbol\Phi\) | 不适用 | \(P\otimes\mathbf I_N\)（Kronecker） |
| 似然作用维 | Doppler（与先验同维） | **delay** |
| 先验作用维 | Doppler（展平邻接） | **Doppler** |
| 后验精度 | \(\alpha\boldsymbol\Phi^H\boldsymbol\Phi+\boldsymbol\Omega\)，均为（近似）三对角/对角 | \(\alpha(P^HP\otimes\mathbf I_N)+\mathbf I_M\otimes T_N\)，Kronecker 和 |

### 3.2 先验耦合的正确写法

原文把 \(\mathbf h\) 按 delay-major 展平，块边界耦合沿展平索引进行；在 \(d=\pm k_\nu\) 处会跨到下一个 delay 抽头。项目若采用稠密列导频，应改为**每个 delay 行内、沿 Doppler 的循环三对角耦合**：

\[
\boldsymbol\Omega_{\rm dense}=\mathbf I_M\otimes T_N,
\]

\(T_N\) 为 \(N\times N\) 循环三对角（由 \(\hat\gamma\) 与三模式责任构造）。这样可绕开原文承认的 boundary coupling 问题。**不得**把原文的 \(\boldsymbol\Omega\) 原样照抄。

### 3.3 求解

\[
\hat{\boldsymbol\Sigma}^{-1}
=\hat\alpha\,(P^HP\otimes\mathbf I_N)+\mathbf I_M\otimes T_N
\]

是 Kronecker 和。对 \(P^HP\) 与 \(T_N\) 分别特征分解：
\(P^HP=U\Lambda_P U^H\)、\(T_N=V\Lambda_T V^H\)，则

\[
\hat{\boldsymbol\Sigma}
=(U\otimes V)\left(\hat\alpha\Lambda_P\oplus\Lambda_T\right)^{-1}(U\otimes V)^H,
\]

复杂度由 \(\mathcal O((MN)^3)\) 降为 \(\mathcal O(M^3+N^3+MN^2)\) 量级（具体常数待实测）。原文的 \(\mathcal O(L^3)\) 不能直接套到项目。

### 3.4 与原文“单导频”的结构对照

- 原文单导频：\(\boldsymbol\Phi=x_p\mathbf P\)，\(\boldsymbol\Phi^H\boldsymbol\Phi=|x_p|^2\mathbf I\)，\(\boldsymbol\Omega\) 三对角 ⇒ 后验三对角，Thomas \(\mathcal O(L)\)。
- 原文多导频 \((N_p,M_p)\ne(1,1)\)：\(\boldsymbol\Phi\) 带状，后验仍带状。
- 项目稠密列导频：\(\boldsymbol\Phi=P\otimes\mathbf I\)，\(\boldsymbol\Omega=\mathbf I\otimes T\)，后验 Kronecker 和，用特征域求解。
- **结论**：原文的“单点导频 + 窗口”不是项目稠密导频的特例；两者是不同算子结构。可复用的是**先验形式与 VBI 更新模板**，不是观测矩阵、维度或复杂度结论。

## 4. 与项目现有先验/基线的关系

| 维度 | 项目现行 BGM | 本文 NNCP |
|---|---|---|
| 粒度 | 行级支撑 \(t_d\) + 全局 \(\rho,v_s,v_l\) | 每个等效系数一个 \(\gamma_l\) + 全局 \(\tau\) |
| 行内结构 | 给定 \(t_d\) 后条件独立 | 局部精度邻接耦合，学习块边界 |
| 参数数 | 每行 1 个指示 + 3 个全局 | \(L\) 个局部精度（稠密导频下约 \(MN\)） |
| 推断 | UAMP + 行级 BP/MF | 纯 VBI 矩阵求逆 |
| 适用 | 行级支撑塌缩诊断、全局超参学习 | 行内非均匀块边界建模 |

**建议定位**：NNCP 不是 BGM 的替代，而是“行级 BGM 之外的行内局部块先验”候选。若要做，先做**同观测、同评分、同预算**的消融（行级 BGM vs 行级 BGM + 行内 NNCP vs 纯 NNCP），并报告参数数目与运行时间。

## 5. 建议实验（未执行，需另行批准）

1. **公式级对照**（P0）：把单导频 \(\boldsymbol\Phi=x_p\mathbf P\)、多导频带状 \(\boldsymbol\Phi\)、稠密列导频 \(P\otimes\mathbf I\) 三种算子写成同一节的对照，核验维度、置换/对齐与护区。
2. **后验求解基准**（P1）：在同一 \(H\) 网格上比较通用求逆、三对角 Thomas、Kronecker 特征分解的 NMSE 与耗时；只在合成数据上做，不碰正式基线。
3. **先验消融**（P1）：行级 BGM、行内 NNCP、二者组合；固定导频、SNR、种子；报告 BDR/BBE/BSOE 与 NMSE。
4. **噪声学习裁决**（P2）：项目是否允许学习 \(\alpha\)；若不允许，删除 \(\tau\mid\alpha\) 耦合，只保留固定噪声版本，并明确这不再是原文的 noise-adaptive 机制。
5. **边界耦合修正**（P1）：实现行内循环 \(T_N\)，与原文展平邻接做对照，验证不跨 delay 抽头。

## 6. 引用与版本注意

- 当前 PDF 是 **accepted author version**，只有 DOI，无卷期页码；引用写 “IEEE Trans. Veh. Technol., accepted, 2026, DOI 10.1109/TVT.2026.3730193”。
- 原文式 (35) 多出下标 \(l\)（排印错误）；Algorithm 1 的收敛变量 \(\boldsymbol\Omega\) 与式 (25) 的精度矩阵同名但未定义；Table II 末行标签 `NNC-VSBL` 应为 `NNCP-VSBL`。
- 式 (10) 的 \(\mathbf y\) 堆叠顺序（\(k\) 外、\(l\) 内）与 \(\boldsymbol\Phi\) 行号 \((l(2k_\nu+1)+k+1)\)（\(l\) 外、\(k\) 内）不一致；式 (14) 的 \(p(\tau)=\Gamma(\tau\mid e,f)\) 未出现在联合 (19) 与更新 (31)–(33)（率参数用 \(\alpha\)，\(f\) 不参与推断）。复现时须固定一种索引顺序，勿误用 \(f\)。
- 参考文献 [3] 的 X. Wang 2022 TCOM（VSBL）≠ 库内 LIT-E-015 的 Xing Wang 2026 TVT（IDIA 列导频）；引用时写全作者/年份/出处。
- 参考文献 [15] = Raviteja 2019 嵌入式导频（库内 LIT-E-006/020/021）；[18] = Dai/Liu/So 2019 非均匀突发稀疏（库内未收录）。
- 原文 Table II/III 与 Fig. 3/4 的数字均为**文献仿真**，不是本项目实测。

## 7. 待办映射

| 编号 | 事项 | 状态 |
|---|---|---|
| E-27 | 稠密导频下 NNCP 先验适配（向量化/耦合维/与 BGM 关系） | 登记，未执行 |
| E-28 | 三对角/Kronecker 后验求解与复杂度基准 | 登记，未执行 |
| E-29 | 单导频/多导频/稠密导频三种观测算子口径对照 | 登记，未执行 |
| E-30 | BDR/BBE/BSOE 项目化定义与评估 | 登记，未执行 |

## 8. 证据等级声明

本规划中的“原文结论”均为 **[文献定义]/[文献仿真]**；“Kronecker/Sylvester 求解”“三对角 Thomas”“稠密导频算子 \(P\otimes\mathbf I\)”均为 **[独立推导]**，尚未在项目中实现或实测。任何写入论文的句子都必须带来源与证据等级，不得把独立推导写成文献结论。
